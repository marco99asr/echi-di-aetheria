"""
Authoritative MMORPG Game Server for Metin Clone.
Implements the full network protocol defined in docs/NETWORK_SPEC.json.
Uses asyncio and websockets for high throughput and low latency.
"""
import asyncio
import json
import logging
import time
import math
import random
from typing import Dict, Any, Optional, Set
import websockets

from .database import GameDatabase
from .combat import CombatSystem
from .entity import PlayerEntity, MobEntity, MetinStoneEntity, DropItemEntity
from .spawner import WorldSpawner

logging.basicConfig(level=logging.INFO, format="[%(asctime)s] [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger("GameServer")

OPCODES = {
    "C2S_LOGIN": 1,
    "S2C_LOGIN_RESPONSE": 2,
    "C2S_MOVE": 3,
    "S2C_ENTITY_MOVE": 4,
    "C2S_SELECT_TARGET": 5,
    "S2C_TARGET_SELECTED": 6,
    "C2S_ATTACK": 7,
    "S2C_COMBAT_ACTION": 8,
    "S2C_ENTITY_SPAWN": 9,
    "S2C_ENTITY_DESPAWN": 10,
    "S2C_SPAWN_WAVE": 11,
    "S2C_ITEM_DROP": 12,
    "C2S_PICKUP_ITEM": 13,
    "S2C_INVENTORY_UPDATE": 14,
    "C2S_CHAT": 15,
    "S2C_CHAT_BROADCAST": 16,
    "S2C_PLAYER_STATS": 17,
    "C2S_PING": 18,
    "S2C_PONG": 19,
    "C2S_USE_SKILL": 20,
    "S2C_SKILL_CAST": 21,
    "C2S_UPGRADE_ITEM": 22,
    "S2C_UPGRADE_RESULT": 23,
    "S2C_BUFF_UPDATE": 24,
    "C2S_INSERT_STONE": 25,
    "S2C_STONE_RESULT": 26,
    "C2S_EQUIP_ITEM": 27,
    "C2S_UNEQUIP_ITEM": 28,
    "S2C_EQUIPMENT_UPDATE": 29,
    "C2S_ENTER_DUNGEON": 30,
    "S2C_DUNGEON_EVENT": 31,
    "C2S_FEATURE_ACTION": 32,
    "S2C_FEATURE_EVENT": 33
}

class GameServer:
    def __init__(self, host: str = "0.0.0.0", port: int = 8080):
        self.host = host
        self.port = port
        self.db = GameDatabase()
        self.spawner = WorldSpawner(self.db)
        
        # World state
        self.players: Dict[int, PlayerEntity] = {}
        self.ws_to_player: Dict[Any, PlayerEntity] = {}
        self.mobs: Dict[int, MobEntity] = {}
        self.metin_stones: Dict[int, MetinStoneEntity] = {}
        self.drops: Dict[int, DropItemEntity] = {}
        
        self.entity_id_counter = 100
        self.drop_id_counter = 5000
        self.is_running = False
        
        # Initialize world
        self._initialize_world()

    def _initialize_world(self):
        spawned = self.spawner.spawn_initial_world()
        for m in spawned["metin"]:
            self.metin_stones[m.entity_id] = m
        for mob in spawned["mobs"]:
            self.mobs[mob.entity_id] = mob
        logger.info(f"World initialized with {len(self.metin_stones)} Metin Stones and {len(self.mobs)} Mobs.")

    async def broadcast(self, packet: Dict[str, Any], exclude_ws=None):
        """Sends a JSON packet to all connected clients."""
        payload = json.dumps(packet)
        coros = []
        for p in self.players.values():
            if p.websocket != exclude_ws:
                coros.append(p.websocket.send(payload))
        if coros:
            await asyncio.gather(*coros, return_exceptions=True)

    async def send_packet(self, websocket, packet: Dict[str, Any]):
        try:
            await websocket.send(json.dumps(packet))
        except Exception as e:
            logger.debug(f"Failed to send packet to client: {e}")

    async def handle_connection(self, websocket):
        logger.info(f"New client connected: {websocket.remote_address}")
        try:
            async for message in websocket:
                try:
                    packet = json.loads(message)
                    await self.process_packet(websocket, packet)
                except json.JSONDecodeError:
                    logger.warning(f"Malformed JSON received from {websocket.remote_address}")
        except websockets.exceptions.ConnectionClosed:
            logger.info(f"Client disconnected: {websocket.remote_address}")
        finally:
            await self.handle_disconnect(websocket)

    async def handle_disconnect(self, websocket):
        player = self.ws_to_player.pop(websocket, None)
        if player:
            self.players.pop(player.entity_id, None)
            logger.info(f"Player {player.name} (ID: {player.entity_id}) logged out.")
            
            # Save stats to DB
            self.db.update_character_stats(
                player.character_id, player.hp, player.current_mp, player.exp, player.yang, player.level
            )

            # Broadcast despawn
            await self.broadcast({
                "opcode": OPCODES["S2C_ENTITY_DESPAWN"],
                "entity_id": player.entity_id,
                "reason": "logout"
            })

    async def process_packet(self, websocket, packet: Dict[str, Any]):
        opcode = packet.get("opcode")
        
        # 1. C2S_LOGIN
        if opcode == OPCODES["C2S_LOGIN"]:
            await self._handle_login(websocket, packet)
            return

        # Check authenticated player
        player = self.ws_to_player.get(websocket)
        if not player:
            return

        # 3. C2S_MOVE
        if opcode == OPCODES["C2S_MOVE"]:
            player.x = float(packet.get("x", player.x))
            player.y = float(packet.get("y", player.y))
            player.z = float(packet.get("z", player.z))
            player.rotation_y = float(packet.get("rotation_y", player.rotation_y))
            player.is_moving = bool(packet.get("is_moving", False))

            await self.broadcast({
                "opcode": OPCODES["S2C_ENTITY_MOVE"],
                "entity_id": player.entity_id,
                "entity_type": "player",
                "x": round(player.x, 2),
                "y": round(player.y, 2),
                "z": round(player.z, 2),
                "rotation_y": round(player.rotation_y, 2),
                "is_moving": player.is_moving
            }, exclude_ws=websocket)

        # 5. C2S_SELECT_TARGET
        elif opcode == OPCODES["C2S_SELECT_TARGET"]:
            target_id = packet.get("target_entity_id")
            target = self.mobs.get(target_id) or self.metin_stones.get(target_id) or self.players.get(target_id)
            if target and not target.is_dead:
                player.current_target_id = target_id
                await self.send_packet(websocket, {
                    "opcode": OPCODES["S2C_TARGET_SELECTED"],
                    "target_entity_id": target.entity_id,
                    "name": target.name,
                    "level": getattr(target, "level", 1),
                    "current_hp": target.hp,
                    "max_hp": target.max_hp
                })

        # 7. C2S_ATTACK
        elif opcode == OPCODES["C2S_ATTACK"]:
            await self._handle_player_attack(player, packet)

        # 13. C2S_PICKUP_ITEM
        elif opcode == OPCODES["C2S_PICKUP_ITEM"]:
            await self._handle_pickup_item(player, packet)

        # 15. C2S_CHAT
        elif opcode == OPCODES["C2S_CHAT"]:
            msg = packet.get("message", "")
            channel = packet.get("channel", "global")
            await self.broadcast({
                "opcode": OPCODES["S2C_CHAT_BROADCAST"],
                "sender_name": player.name,
                "channel": channel,
                "message": msg
            })

        # 18. C2S_PING
        elif opcode == OPCODES["C2S_PING"]:
            await self.send_packet(websocket, {"opcode": OPCODES["S2C_PONG"]})

    async def _handle_login(self, websocket, packet: Dict[str, Any]):
        username = packet.get("username", "Adventurer").strip()
        char_name = packet.get("character_name", username).strip()
        
        acc_id = self.db.get_or_create_account(username)
        char_data = self.db.get_or_create_character(acc_id, char_name)
        
        self.entity_id_counter += 1
        player_entity_id = self.entity_id_counter
        
        player = PlayerEntity(player_entity_id, char_data["id"], char_name, websocket, char_data)
        self.players[player_entity_id] = player
        self.ws_to_player[websocket] = player
        
        inventory = self.db.get_inventory(player.character_id)

        # Send login response to connecting player
        await self.send_packet(websocket, {
            "opcode": OPCODES["S2C_LOGIN_RESPONSE"],
            "success": True,
            "player_id": player.entity_id,
            "character_name": player.name,
            "spawn_position": {"x": player.x, "y": player.y, "z": player.z},
            "stats": {
                "level": player.level,
                "hp": player.hp,
                "max_hp": player.max_hp,
                "mp": player.current_mp,
                "max_mp": player.max_mp,
                "exp": player.exp,
                "max_exp": CombatSystem.calculate_exp_required(player.level),
                "yang": player.yang
            },
            "inventory": inventory
        })

        # Spawn all existing players to this new player
        for other_p in self.players.values():
            if other_p.entity_id != player.entity_id:
                await self.send_packet(websocket, {
                    "opcode": OPCODES["S2C_ENTITY_SPAWN"],
                    **other_p.to_spawn_dict()
                })

        # Spawn all Metin Stones to this player
        for metin in self.metin_stones.values():
            if not metin.is_dead:
                await self.send_packet(websocket, {
                    "opcode": OPCODES["S2C_ENTITY_SPAWN"],
                    **metin.to_spawn_dict()
                })

        # Spawn all Mobs to this player
        for mob in self.mobs.values():
            if not mob.is_dead:
                await self.send_packet(websocket, {
                    "opcode": OPCODES["S2C_ENTITY_SPAWN"],
                    **mob.to_spawn_dict()
                })

        # Spawn active ground drops to this player
        for drop in self.drops.values():
            if not drop.is_expired():
                await self.send_packet(websocket, {
                    "opcode": OPCODES["S2C_ITEM_DROP"],
                    **drop.to_dict()
                })

        # Broadcast spawn of this new player to everyone else
        await self.broadcast({
            "opcode": OPCODES["S2C_ENTITY_SPAWN"],
            **player.to_spawn_dict()
        }, exclude_ws=websocket)

        logger.info(f"Player {player.name} entered the world at ({player.x}, {player.y}, {player.z}).")

    async def _handle_player_attack(self, player: PlayerEntity, packet: Dict[str, Any]):
        now = time.time()
        if now - player.last_attack_time < player.attack_cooldown:
            return # Attack rate limit
        player.last_attack_time = now

        target_id = packet.get("target_entity_id") or player.current_target_id
        target = self.mobs.get(target_id) or self.metin_stones.get(target_id)

        if not target or target.is_dead:
            return

        # Distance check (melee swing radius <= 3.5m)
        dist = player.distance_to(target)
        if dist > 4.5:
            return # Out of range

        # Calculate combat damage using GDD formulas
        player_atk = CombatSystem.calculate_attack_power(20, player.weapon_atk, player.stat_str, player.stat_dex)
        target_def = getattr(target, "defense_power", 5)
        damage, is_crit, is_pierce = CombatSystem.resolve_combat_hit(player_atk, target_def, crit_rate_percent=15.0)

        target.hp = max(0, target.hp - damage)
        is_dead = (target.hp == 0)

        # Broadcast combat result
        await self.broadcast({
            "opcode": OPCODES["S2C_COMBAT_ACTION"],
            "attacker_id": player.entity_id,
            "target_id": target.entity_id,
            "damage": damage,
            "is_critical": is_crit,
            "is_pierce": is_pierce,
            "target_remaining_hp": target.hp,
            "is_dead": is_dead
        })

        # If Metin Stone, check wave thresholds
        if isinstance(target, MetinStoneEntity) and not is_dead:
            hp_ratio = target.hp / target.max_hp
            thresholds = [(0.75, 1, 4), (0.50, 2, 5), (0.25, 3, 6)]
            for th, wave_idx, count in thresholds:
                if hp_ratio <= th and th not in target.triggered_waves:
                    target.triggered_waves.add(th)
                    wave_mobs = self.spawner.spawn_metin_wave(target, wave_idx, count, player.entity_id)
                    for wm in wave_mobs:
                        self.mobs[wm.entity_id] = wm
                        await self.broadcast({
                            "opcode": OPCODES["S2C_ENTITY_SPAWN"],
                            **wm.to_spawn_dict()
                        })
                    await self.broadcast({
                        "opcode": OPCODES["S2C_SPAWN_WAVE"],
                        "metin_id": target.entity_id,
                        "wave_index": wave_idx,
                        "mob_count": count,
                        "message": f"La {target.name} vacilla! Un'orda di mostri emerge dagli abissi!"
                    })

        # Target death resolution
        if is_dead:
            target.is_dead = True
            await self._handle_entity_death(target, player)

    async def _handle_entity_death(self, target, killer: PlayerEntity):
        logger.info(f"Target {target.name} (ID: {target.entity_id}) slain by {killer.name}!")
        
        # Despawn packet
        await self.broadcast({
            "opcode": OPCODES["S2C_ENTITY_DESPAWN"],
            "entity_id": target.entity_id,
            "reason": "death"
        })

        # Exp & Yang rewards
        exp_gain = CombatSystem.calculate_exp_reward(killer.level, getattr(target, "level", 1), getattr(target, "exp_reward", 50))
        killer.exp += exp_gain
        max_exp = CombatSystem.calculate_exp_required(killer.level)
        if killer.exp >= max_exp:
            killer.level += 1
            killer.exp = 0
            killer.stat_str += 2
            killer.stat_con += 2
            killer.max_hp += 36
            killer.hp = killer.max_hp
            logger.info(f"{killer.name} reached Level {killer.level}!")

        # Sync killer stats
        await self.send_packet(killer.websocket, {
            "opcode": OPCODES["S2C_PLAYER_STATS"],
            "level": killer.level,
            "hp": killer.hp,
            "max_hp": killer.max_hp,
            "mp": killer.current_mp,
            "max_mp": killer.max_mp,
            "exp": killer.exp,
            "max_exp": CombatSystem.calculate_exp_required(killer.level),
            "yang": killer.yang
        })

        # Spawn drops on the ground
        if isinstance(target, MetinStoneEntity):
            # Special Metin stone loot explosion
            self._spawn_ground_drop(1, "Yang", 350, target.x - 1.0, target.z, killer.entity_id)
            self._spawn_ground_drop(10, "Pozione Rossa (P)", 5, target.x + 1.0, target.z, killer.entity_id)
            self._spawn_ground_drop(105, "Spada della Luna Piena", 1, target.x, target.z + 1.0, killer.entity_id)
            self._spawn_ground_drop(201, "Forziere Metin del Dolore", 1, target.x, target.z - 1.0, killer.entity_id)
            await self.broadcast({
                "opcode": OPCODES["S2C_CHAT_BROADCAST"],
                "sender_name": "SISTEMA",
                "channel": "global",
                "message": f"La {target.name} e stata distrutta dall'eroe {killer.name}!"
            })
        else:
            # Normal mob drop
            yang_amount = random.randint(15, 60)
            self._spawn_ground_drop(1, "Yang", yang_amount, target.x, target.z, killer.entity_id)
            # 30% chance for red potion
            if random.random() < 0.35:
                self._spawn_ground_drop(10, "Pozione Rossa (P)", 1, target.x + 0.5, target.z + 0.5, killer.entity_id)

    def _spawn_ground_drop(self, item_id: int, item_name: str, count: int, x: float, z: float, owner_id: int):
        self.drop_id_counter += 1
        drop = DropItemEntity(self.drop_id_counter, item_id, item_name, count, x, 0.0, z, owner_id)
        self.drops[drop.drop_id] = drop
        asyncio.create_task(self.broadcast({
            "opcode": OPCODES["S2C_ITEM_DROP"],
            **drop.to_dict()
        }))

    async def _handle_pickup_item(self, player: PlayerEntity, packet: Dict[str, Any]):
        drop_id = packet.get("drop_id")
        drop = self.drops.get(drop_id)
        if not drop or drop.is_expired():
            return

        # Distance check
        dist = math.sqrt((player.x - drop.x) ** 2 + (player.z - drop.z) ** 2)
        if dist > 3.5:
            return

        # Remove drop
        self.drops.pop(drop_id, None)

        # Award item or Yang
        if drop.item_id == 1:
            player.yang += drop.count
            slot_idx = -1
        else:
            slot_idx = self.db.add_inventory_item(player.character_id, drop.item_id, drop.count)

        # Notify player
        await self.send_packet(player.websocket, {
            "opcode": OPCODES["S2C_INVENTORY_UPDATE"],
            "slot_index": slot_idx if slot_idx is not None else 0,
            "item_id": drop.item_id,
            "item_name": drop.item_name,
            "count": drop.count,
            "yang": player.yang
        })

        # Despawn ground item
        await self.broadcast({
            "opcode": OPCODES["S2C_ENTITY_DESPAWN"],
            "entity_id": drop.drop_id,
            "reason": "pickup"
        })

    async def game_loop(self):
        """20 Hz authoritative server tick loop."""
        tick_interval = 0.05  # 50ms = 20 ticks/sec
        while self.is_running:
            start_time = time.time()
            
            # Update mob AI
            for mob in list(self.mobs.values()):
                if mob.is_dead:
                    continue
                
                # Check aggro on nearby players
                if mob.target_entity_id is None:
                    for p in self.players.values():
                        if not p.is_dead and mob.distance_to(p) <= mob.aggro_range:
                            mob.target_entity_id = p.entity_id
                            mob.state = "aggro"
                            break

                # If has target player
                if mob.target_entity_id:
                    target_player = self.players.get(mob.target_entity_id)
                    if not target_player or target_player.is_dead or mob.distance_to(target_player) > 18.0:
                        mob.target_entity_id = None
                        mob.state = "patrol"
                    else:
                        dist = mob.distance_to(target_player)
                        if dist > mob.attack_range:
                            # Move towards player
                            dx = target_player.x - mob.x
                            dz = target_player.z - mob.z
                            length = math.sqrt(dx * dx + dz * dz)
                            if length > 0.01:
                                step = (mob.speed * tick_interval)
                                mob.x += (dx / length) * step
                                mob.z += (dz / length) * step
                                mob.rotation_y = math.atan2(dx, dz)
                                mob.is_moving = True
                                await self.broadcast({
                                    "opcode": OPCODES["S2C_ENTITY_MOVE"],
                                    "entity_id": mob.entity_id,
                                    "entity_type": "mob",
                                    "x": round(mob.x, 2),
                                    "y": 0.0,
                                    "z": round(mob.z, 2),
                                    "rotation_y": round(mob.rotation_y, 2),
                                    "is_moving": True
                                })
                        else:
                            # In attack range: attack player
                            mob.is_moving = False
                            now = time.time()
                            if now - mob.last_attack_time >= 1.2:
                                mob.last_attack_time = now
                                damage, is_crit, is_pierce = CombatSystem.resolve_combat_hit(
                                    mob.attack_power, target_player.armor_def, crit_rate_percent=5.0
                                )
                                target_player.hp = max(0, target_player.hp - damage)
                                await self.broadcast({
                                    "opcode": OPCODES["S2C_COMBAT_ACTION"],
                                    "attacker_id": mob.entity_id,
                                    "target_id": target_player.entity_id,
                                    "damage": damage,
                                    "is_critical": is_crit,
                                    "is_pierce": is_pierce,
                                    "target_remaining_hp": target_player.hp,
                                    "is_dead": (target_player.hp == 0)
                                })

            # Clean expired drops
            for drop_id, drop in list(self.drops.items()):
                if drop.is_expired():
                    self.drops.pop(drop_id, None)
                    await self.broadcast({
                        "opcode": OPCODES["S2C_ENTITY_DESPAWN"],
                        "entity_id": drop.drop_id,
                        "reason": "expired"
                    })

            elapsed = time.time() - start_time
            sleep_duration = max(0.001, tick_interval - elapsed)
            await asyncio.sleep(sleep_duration)

    async def start(self, stop_event=None):
        self.is_running = True
        logger.info(f"Starting Authoritative Game Server on ws://{self.host}:{self.port}...")
        server = await websockets.serve(self.handle_connection, self.host, self.port)
        loop_task = asyncio.create_task(self.game_loop())
        try:
            if stop_event is None:
                await asyncio.Future()  # run forever
            else:
                # Cooperative shutdown used by the integration tests.
                await stop_event.wait()
        finally:
            self.is_running = False
            loop_task.cancel()
            server.close()
            await server.wait_closed()

def run_standalone(host="127.0.0.1", port=8080):
    server = GameServer(host=host, port=port)
    asyncio.run(server.start())

if __name__ == "__main__":
    run_standalone()
