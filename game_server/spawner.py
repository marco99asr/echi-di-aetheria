"""
World Spawner and Metin Stone Wave Manager.
"""
import math
import random
import logging
from typing import Dict, List, Optional
from .entity import MobEntity, MetinStoneEntity

logger = logging.getLogger("Spawner")

class WorldSpawner:
    def __init__(self, db, entity_id_counter: int = 1000):
        self.db = db
        self.next_entity_id = entity_id_counter

    def allocate_id(self) -> int:
        self.next_entity_id += 1
        return self.next_entity_id

    def spawn_initial_world(self) -> Dict[str, List]:
        """Spawns the central Metin Stone and roaming wild dogs."""
        metin_template = self.db.get_mob_template(8001) or {
            "name": "Roccia Metin del Dolore",
            "max_hp": 10000,
            "defense_power": 20,
            "level": 5
        }
        # Central Metin Stone at (0, 0, 15)
        metin_id = self.allocate_id()
        metin = MetinStoneEntity(metin_id, 8001, metin_template, 0.0, 0.0, 15.0)

        # Roaming Wild Dogs
        dog_template = self.db.get_mob_template(101) or {
            "name": "Cane Selvaggio",
            "max_hp": 240,
            "attack_power": 22,
            "defense_power": 6,
            "speed": 3.5,
            "level": 1
        }
        
        mobs = []
        # Spawn 8 dogs scattered around the zone
        for i in range(8):
            angle = (2 * math.pi / 8) * i
            dist = random.uniform(10.0, 25.0)
            x = math.cos(angle) * dist
            z = math.sin(angle) * dist + 15.0
            mob_id = self.allocate_id()
            mob = MobEntity(mob_id, 101, dog_template, x, 0.0, z)
            mobs.append(mob)

        return {"metin": [metin], "mobs": mobs}

    def spawn_metin_wave(self, metin: MetinStoneEntity, wave_index: int, mob_count: int, target_player_id: Optional[int]) -> List[MobEntity]:
        """Spawns protective pack of mobs around the Metin stone targeting the attacker."""
        mob_id_template = 101 if wave_index < 3 else 102
        template = self.db.get_mob_template(mob_id_template) or {
            "name": "Cane Selvaggio Ferocissimo" if wave_index >= 3 else "Cane Selvaggio Difensore",
            "max_hp": 300,
            "attack_power": 25,
            "defense_power": 8,
            "speed": 4.0,
            "level": 2
        }

        wave_mobs = []
        for i in range(mob_count):
            angle = (2 * math.pi / mob_count) * i + random.uniform(-0.2, 0.2)
            dist = random.uniform(3.0, 5.0)
            x = metin.x + math.cos(angle) * dist
            z = metin.z + math.sin(angle) * dist
            
            new_id = self.allocate_id()
            mob = MobEntity(new_id, mob_id_template, template, x, 0.0, z)
            mob.target_entity_id = target_player_id
            mob.state = "aggro"
            wave_mobs.append(mob)

        logger.info(f"Metin wave {wave_index} triggered! Spawned {mob_count} defenders.")
        return wave_mobs
