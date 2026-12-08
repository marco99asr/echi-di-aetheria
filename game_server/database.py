"""
Database layer for Metin Clone.
Uses SQLite for local zero-dependency testing, fully compliant with docs/DB_SCHEMA.sql.
"""
import os
import sqlite3
import logging
from typing import Dict, Any, List, Optional

logger = logging.getLogger("Database")

class GameDatabase:
    def __init__(self, db_path: Optional[str] = None):
        if db_path is None:
            base_dir = os.path.dirname(os.path.abspath(__file__))
            db_path = os.path.join(base_dir, "metin_game.db")
        self.db_path = db_path
        self._init_db()

    def _get_connection(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        return conn

    def _init_db(self):
        """Initializes tables and seeds base data from DB_SCHEMA.sql if needed."""
        schema_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "DB_SCHEMA.sql")
        conn = self._get_connection()
        cursor = conn.cursor()
        
        if os.path.exists(schema_path):
            with open(schema_path, "r", encoding="utf-8") as f:
                schema_sql = f.read()
            cursor.executescript(schema_sql)
            conn.commit()
            logger.info("Database schema initialized and verified.")
        else:
            logger.warning(f"Schema file not found at {schema_path}")
        conn.close()

    def get_or_create_account(self, username: str) -> int:
        """Gets or creates an account by username."""
        conn = self._get_connection()
        cursor = conn.cursor()
        cursor.execute("SELECT id FROM accounts WHERE username = ?", (username,))
        row = cursor.fetchone()
        if row:
            account_id = row["id"]
        else:
            cursor.execute("INSERT INTO accounts (username, password_hash) VALUES (?, ?)", (username, "mock_hash"))
            conn.commit()
            account_id = cursor.lastrowid
        conn.close()
        return account_id

    def get_or_create_character(self, account_id: int, character_name: str) -> Dict[str, Any]:
        """Gets or creates a character with default stats and starter equipment."""
        conn = self._get_connection()
        cursor = conn.cursor()
        cursor.execute("SELECT * FROM characters WHERE name = ?", (character_name,))
        row = cursor.fetchone()
        if row:
            char_data = dict(row)
        else:
            cursor.execute("""
                INSERT INTO characters (
                    account_id, name, class_type, level, exp, yang,
                    stat_str, stat_dex, stat_int, stat_con,
                    current_hp, max_hp, current_mp, max_mp,
                    pos_x, pos_y, pos_z, rotation_y
                ) VALUES (?, ?, 'WARRIOR', 1, 0, 1000, 15, 10, 5, 15, 750, 750, 250, 250, 0.0, 0.0, 0.0, 0.0)
            """, (account_id, character_name))
            char_id = cursor.lastrowid
            
            # Grant starter items
            cursor.execute("INSERT INTO inventories (character_id, slot_index, item_id, count) VALUES (?, 0, 101, 1)", (char_id,)) # Spada +0
            cursor.execute("INSERT INTO inventories (character_id, slot_index, item_id, count) VALUES (?, 1, 10, 10)", (char_id,))  # 10 Pozioni Rosse
            conn.commit()
            
            cursor.execute("SELECT * FROM characters WHERE id = ?", (char_id,))
            char_data = dict(cursor.fetchone())

        conn.close()
        return char_data

    def get_inventory(self, character_id: int) -> List[Dict[str, Any]]:
        """Retrieves character's inventory items with item template details."""
        conn = self._get_connection()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT inv.slot_index, inv.item_id, inv.count, 
                   t.name as item_name, t.type as item_type, t.icon_file
            FROM inventories inv
            JOIN item_templates t ON inv.item_id = t.id
            WHERE inv.character_id = ?
            ORDER BY inv.slot_index ASC
        """, (character_id,))
        rows = [dict(r) for r in cursor.fetchall()]
        conn.close()
        return rows

    def add_inventory_item(self, character_id: int, item_id: int, count: int = 1) -> Optional[int]:
        """Adds an item into the first free slot."""
        conn = self._get_connection()
        cursor = conn.cursor()
        
        # Check if already present and stackable (e.g. potion)
        cursor.execute("SELECT id, slot_index, count FROM inventories WHERE character_id = ? AND item_id = ?", (character_id, item_id))
        existing = cursor.fetchone()
        if existing and item_id in [1, 10, 20]: # Stackable currencies/consumables
            new_count = existing["count"] + count
            cursor.execute("UPDATE inventories SET count = ? WHERE id = ?", (new_count, existing["id"]))
            conn.commit()
            slot = existing["slot_index"]
            conn.close()
            return slot

        # Find first empty slot (0 to 19)
        cursor.execute("SELECT slot_index FROM inventories WHERE character_id = ?", (character_id,))
        occupied = {r["slot_index"] for r in cursor.fetchall()}
        free_slot = None
        for s in range(20):
            if s not in occupied:
                free_slot = s
                break
        
        if free_slot is not None:
            cursor.execute("INSERT INTO inventories (character_id, slot_index, item_id, count) VALUES (?, ?, ?, ?)",
                           (character_id, free_slot, item_id, count))
            conn.commit()
        
        conn.close()
        return free_slot

    def update_character_stats(self, character_id: int, hp: int, mp: int, exp: int, yang: int, level: int):
        conn = self._get_connection()
        cursor = conn.cursor()
        cursor.execute("""
            UPDATE characters 
            SET current_hp = ?, current_mp = ?, exp = ?, yang = ?, level = ?
            WHERE id = ?
        """, (hp, mp, exp, yang, level, character_id))
        conn.commit()
        conn.close()

    def get_mob_template(self, mob_id: int) -> Optional[Dict[str, Any]]:
        conn = self._get_connection()
        cursor = conn.cursor()
        cursor.execute("SELECT * FROM mob_templates WHERE id = ?", (mob_id,))
        row = cursor.fetchone()
        conn.close()
        return dict(row) if row else None

    def get_mob_drops(self, mob_template_id: int) -> List[Dict[str, Any]]:
        conn = self._get_connection()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT dt.item_template_id, dt.drop_chance_percent, dt.min_count, dt.max_count,
                   it.name as item_name
            FROM drop_tables dt
            JOIN item_templates it ON dt.item_template_id = it.id
            WHERE dt.mob_template_id = ?
        """, (mob_template_id,))
        rows = [dict(r) for r in cursor.fetchall()]
        conn.close()
        return rows
