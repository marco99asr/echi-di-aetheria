"""
Multi-player Bot Simulator for testing the authoritative met1n2 game server.
Simulates realistic client behavior: movement, tab-target, combat, wave defense, and item pickup.
"""
import asyncio
import json
import logging
import random
import websockets
from typing import Dict, Any, Optional

logging.basicConfig(level=logging.INFO, format="[%(asctime)s] [BOT] %(message)s")
logger = logging.getLogger("BotClient")

class MetinBot:
    def __init__(self, username: str, server_url: str = "ws://127.0.0.1:8080"):
        self.username = username
        self.server_url = server_url
        self.player_id: Optional[int] = None
        self.x = 0.0
        self.z = 0.0
        self.hp = 750
        self.max_hp = 750
        self.level = 1
        self.yang = 0
        self.known_entities: Dict[int, Dict[str, Any]] = {}
        self.target_id: Optional[int] = None
        self.ground_drops: Dict[int, Dict[str, Any]] = {}
        self.ws = None
        self.running = False
        self.metin_stone_id: Optional[int] = None

    async def connect_and_login(self):
        self.ws = await websockets.connect(self.server_url)
        self.running = True
        
        # Send login
        login_packet = {
            "opcode": 1, # C2S_LOGIN
            "username": self.username,
            "character_name": self.username
        }
        await self.ws.send(json.dumps(login_packet))
        
        # Receive loop
        asyncio.create_task(self._listen_loop())
        await asyncio.sleep(0.5)

    async def _listen_loop(self):
        try:
            async for raw in self.ws:
                msg = json.loads(raw)
                opcode = msg.get("opcode")
                
                # S2C_LOGIN_RESPONSE
                if opcode == 2:
                    self.player_id = msg.get("player_id")
                    self.x = msg["spawn_position"]["x"]
                    self.z = msg["spawn_position"]["z"]
                    self.hp = msg["stats"]["hp"]
                    self.yang = msg["stats"]["yang"]
                    logger.info(f"[{self.username}] Logged in as Player ID {self.player_id} at ({self.x}, {self.z})")

                # S2C_ENTITY_SPAWN
                elif opcode == 9:
                    eid = msg.get("entity_id")
                    self.known_entities[eid] = msg
                    if msg.get("entity_type") == "metin":
                        self.metin_stone_id = eid
                        logger.info(f"[{self.username}] Spotted {msg.get('name')} at ({msg['position']['x']}, {msg['position']['z']})")

                # S2C_ENTITY_DESPAWN
                elif opcode == 10:
                    eid = msg.get("entity_id")
                    self.known_entities.pop(eid, None)
                    self.ground_drops.pop(eid, None)

                # S2C_SPAWN_WAVE
                elif opcode == 11:
                    logger.info(f"[{self.username}] ALERT! {msg.get('message')} (Wave {msg.get('wave_index')})")

                # S2C_COMBAT_ACTION
                elif opcode == 8:
                    if msg.get("attacker_id") == self.player_id:
                        crit = " [CRITICO!]" if msg.get("is_critical") else ""
                        logger.info(f"[{self.username}] Hit target for {msg.get('damage')}{crit} damage! (Remaining HP: {msg.get('target_remaining_hp')})")

                # S2C_ITEM_DROP
                elif opcode == 12:
                    drop_id = msg.get("drop_id")
                    self.ground_drops[drop_id] = msg
                    logger.info(f"[{self.username}] Ground drop spawned: {msg.get('item_name')} x{msg.get('count')}")

                # S2C_INVENTORY_UPDATE
                elif opcode == 14:
                    self.yang = msg.get("yang", self.yang)
                    logger.info(f"[{self.username}] Inventory updated: {msg.get('item_name')} x{msg.get('count')} (Total Yang: {self.yang})")

                # S2C_CHAT_BROADCAST
                elif opcode == 16:
                    logger.info(f"[{self.username}] CHAT [{msg.get('sender_name')}]: {msg.get('message')}")

        except Exception as e:
            if self.running:
                logger.error(f"[{self.username}] Connection error: {e}")

    async def move_to(self, target_x: float, target_z: float):
        self.x = target_x
        self.z = target_z
        await self.ws.send(json.dumps({
            "opcode": 3, # C2S_MOVE
            "x": self.x,
            "y": 0.0,
            "z": self.z,
            "rotation_y": 0.0,
            "is_moving": True
        }))

    async def select_target(self, target_id: int):
        self.target_id = target_id
        await self.ws.send(json.dumps({
            "opcode": 5, # C2S_SELECT_TARGET
            "target_entity_id": target_id
        }))

    async def attack(self, target_id: int):
        await self.ws.send(json.dumps({
            "opcode": 7, # C2S_ATTACK
            "target_entity_id": target_id
        }))

    async def pickup_drop(self, drop_id: int):
        await self.ws.send(json.dumps({
            "opcode": 13, # C2S_PICKUP_ITEM
            "drop_id": drop_id
        }))

    async def chat(self, message: str):
        await self.ws.send(json.dumps({
            "opcode": 15, # C2S_CHAT
            "channel": "global",
            "message": message
        }))

    async def close(self):
        self.running = False
        if self.ws:
            await self.ws.close()
