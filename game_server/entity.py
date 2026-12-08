"""
Game World Entities: Player, Mob, MetinStone, DropItem.
"""
import time
import math
import random
from typing import Optional, List, Dict, Any

class Entity:
    def __init__(self, entity_id: int, entity_type: str, name: str, x: float, y: float, z: float, hp: int, max_hp: int):
        self.entity_id = entity_id
        self.entity_type = entity_type
        self.name = name
        self.x = x
        self.y = y
        self.z = z
        self.rotation_y = 0.0
        self.hp = hp
        self.max_hp = max_hp
        self.is_dead = False
        self.is_moving = False

    def distance_to(self, other: 'Entity') -> float:
        return math.sqrt((self.x - other.x) ** 2 + (self.z - other.z) ** 2)

    def to_spawn_dict(self) -> Dict[str, Any]:
        return {
            "entity_id": self.entity_id,
            "entity_type": self.entity_type,
            "template_id": getattr(self, "template_id", 0),
            "name": self.name,
            "level": getattr(self, "level", 1),
            "hp": self.hp,
            "max_hp": self.max_hp,
            "position": {"x": round(self.x, 2), "y": round(self.y, 2), "z": round(self.z, 2)},
            "rotation_y": round(self.rotation_y, 2)
        }


class PlayerEntity(Entity):
    def __init__(self, entity_id: int, character_id: int, name: str, websocket, char_data: Dict[str, Any]):
        super().__init__(
            entity_id=entity_id,
            entity_type="player",
            name=name,
            x=char_data.get("pos_x", 0.0),
            y=char_data.get("pos_y", 0.0),
            z=char_data.get("pos_z", 0.0),
            hp=char_data.get("current_hp", 750),
            max_hp=char_data.get("max_hp", 750)
        )
        self.character_id = character_id
        self.websocket = websocket
        self.level = char_data.get("level", 1)
        self.exp = char_data.get("exp", 0)
        self.yang = char_data.get("yang", 500)
        self.stat_str = char_data.get("stat_str", 15)
        self.stat_dex = char_data.get("stat_dex", 10)
        self.stat_int = char_data.get("stat_int", 5)
        self.stat_con = char_data.get("stat_con", 15)
        self.current_mp = char_data.get("current_mp", 250)
        self.max_mp = char_data.get("max_mp", 250)
        
        # Calculated combat attributes
        self.weapon_atk = 20
        self.armor_def = 10
        self.current_target_id: Optional[int] = None
        self.last_attack_time = 0.0
        self.attack_cooldown = 0.8  # Seconds between swings


class MobEntity(Entity):
    def __init__(self, entity_id: int, template_id: int, template_data: Dict[str, Any], x: float, y: float, z: float):
        super().__init__(
            entity_id=entity_id,
            entity_type="mob",
            name=template_data["name"],
            x=x,
            y=y,
            z=z,
            hp=template_data["max_hp"],
            max_hp=template_data["max_hp"]
        )
        self.template_id = template_id
        self.level = template_data.get("level", 1)
        self.attack_power = template_data.get("attack_power", 20)
        self.defense_power = template_data.get("defense_power", 5)
        self.speed = template_data.get("speed", 3.5)
        self.aggro_range = template_data.get("aggro_range", 6.0)
        self.attack_range = template_data.get("attack_range", 2.0)
        self.exp_reward = template_data.get("exp_reward", 30)
        self.spawn_x = x
        self.spawn_z = z
        self.target_entity_id: Optional[int] = None
        self.state = "patrol" # patrol, aggro, attack, returning
        self.last_attack_time = 0.0
        self.last_patrol_change = time.time()
        self.patrol_target_x = x
        self.patrol_target_z = z


class MetinStoneEntity(Entity):
    def __init__(self, entity_id: int, template_id: int, template_data: Dict[str, Any], x: float, y: float, z: float):
        super().__init__(
            entity_id=entity_id,
            entity_type="metin",
            name=template_data["name"],
            x=x,
            y=y,
            z=z,
            hp=template_data["max_hp"],
            max_hp=template_data["max_hp"]
        )
        self.template_id = template_id
        self.level = template_data.get("level", 5)
        self.defense_power = template_data.get("defense_power", 20)
        self.attack_power = 0
        self.triggered_waves = set()  # Track waves already spawned: e.g. {0.75, 0.50, 0.25}


class DropItemEntity:
    def __init__(self, drop_id: int, item_id: int, item_name: str, count: int, x: float, y: float, z: float, owner_player_id: int, lifetime: float = 60.0):
        self.drop_id = drop_id
        self.item_id = item_id
        self.item_name = item_name
        self.count = count
        self.x = x
        self.y = y
        self.z = z
        self.owner_player_id = owner_player_id
        self.created_at = time.time()
        self.lifetime = lifetime

    def is_expired(self) -> bool:
        return (time.time() - self.created_at) > self.lifetime

    def to_dict(self) -> Dict[str, Any]:
        return {
            "drop_id": self.drop_id,
            "item_id": self.item_id,
            "item_name": self.item_name,
            "count": self.count,
            "position": {"x": round(self.x, 2), "y": round(self.y, 2), "z": round(self.z, 2)},
            "owner_player_id": self.owner_player_id,
            "despawn_seconds": round(max(0.0, self.lifetime - (time.time() - self.created_at)), 1)
        }
