"""Contract and integrity tests for Phase 2 JSON databases, Autoloads, and 5x9 grid specs."""

import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
CLIENT_DIR = ROOT / "game_client"
DATA_DIR = CLIENT_DIR / "data"


def _load_json(name: str) -> dict:
    path = DATA_DIR / name
    assert path.exists(), f"Missing JSON database: {path}"
    return json.loads(path.read_text(encoding="utf-8"))


def test_items_json_contract():
    doc = _load_json("items.json")
    items = doc.get("items", [])
    assert len(items) >= 15

    ids = set()
    footprints = set()
    required_keys = {
        "id",
        "name",
        "type",
        "equip_slot",
        "rarity",
        "grid_w",
        "grid_h",
        "stackable",
        "max_stack",
        "sell_value",
    }
    valid_types = {"weapon", "armor", "consumable", "material", "skill_book", "spirit_stone", "scroll"}

    for item in items:
        assert required_keys.issubset(item.keys()), f"Missing fields on item {item.get('id')}"
        iid = item["id"]
        assert iid not in ids, f"Duplicate item id: {iid}"
        ids.add(iid)
        assert item["type"] in valid_types
        assert item["grid_w"] == 1
        assert item["grid_h"] in {1, 2, 3}
        footprints.add((item["grid_w"], item["grid_h"]))

    assert {(1, 1), (1, 2), (1, 3)}.issubset(footprints), "Must include 1x1, 1x2, and 1x3 footprints"


def test_upgrade_table_json_contract():
    items_by_id = {it["id"]: it for it in _load_json("items.json")["items"]}
    doc = _load_json("upgrade_table.json")
    assert doc.get("max_level") == 9
    scroll_id = doc.get("blessed_scroll_id")
    assert scroll_id in items_by_id

    rules = doc.get("rules", [])
    assert [r["from_level"] for r in rules] == list(range(9))
    for r in rules:
        assert 0.0 < r["success_rate"] <= 1.0
        assert r["yang_cost"] > 0
        for mat in r.get("materials", []):
            assert mat["item_id"] in items_by_id, f"Unknown upgrade material {mat['item_id']}"
            assert mat["qty"] >= 1
        if r["from_level"] <= 2:
            assert r["destroy_on_fail"] is False
        else:
            assert r["destroy_on_fail"] is True


def test_mobs_and_skills_json_contracts():
    items_by_id = {it["id"]: it for it in _load_json("items.json")["items"]}
    mobs = _load_json("mobs.json").get("mobs", [])
    assert len(mobs) >= 5
    for m in mobs:
        assert m["max_hp"] > 0
        for drop in m.get("loot_table", []):
            assert drop["item_id"] in items_by_id, f"Unknown mob drop {drop['item_id']} on {m['id']}"
        if m["archetype"] == "metin_stone":
            assert m.get("wave_thresholds") == [0.75, 0.50, 0.25]

    skills = _load_json("skills.json").get("skills", [])
    warrior_skills = [s for s in skills if s.get("class_id") == "warrior"]
    assert [s["slot"] for s in sorted(warrior_skills, key=lambda s: s["slot"])] == [1, 2, 3, 4]


def test_autoloads_registered_without_class_name_shadowing():
    godot_text = (CLIENT_DIR / "project.godot").read_text(encoding="utf-8")
    autoloads = {}
    in_autoload = False
    for raw_line in godot_text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith(";"):
            continue
        if line.startswith("[") and line.endswith("]"):
            in_autoload = (line == "[autoload]")
            continue
        if in_autoload and "=" in line:
            k, v = line.split("=", 1)
            autoloads[k.strip()] = v.strip()

    expected = ["DataManager", "GameManager", "InventoryManager", "CombatManager"]
    for name in expected:
        assert name in autoloads, f"Autoload `{name}` missing in project.godot"
        rel_path = autoloads[name].strip('"').lstrip("*").replace("res://", "")
        script_path = CLIENT_DIR / rel_path
        assert script_path.exists(), f"Missing autoload script: {script_path}"
        src = script_path.read_text(encoding="utf-8")
        assert not re.search(rf"^\s*class_name\s+{name}\b", src, flags=re.MULTILINE), (
            f"Autoload script {rel_path} must NOT declare `class_name {name}`"
        )

    # Ensure no other .gd script declares a conflicting global class_name
    for gd_file in list((CLIENT_DIR / "scripts").rglob("*.gd")) + list((CLIENT_DIR / "src").rglob("*.gd")):
        src = gd_file.read_text(encoding="utf-8")
        for name in expected:
            assert not re.search(rf"^\s*class_name\s+{name}\b", src, flags=re.MULTILINE), (
                f"{gd_file.relative_to(ROOT)} declares conflicting `class_name {name}`"
            )
