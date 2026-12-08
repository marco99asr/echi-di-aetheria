"""Unit tests for the orchestrator infrastructure (no network, no LLM)."""
from __future__ import annotations

from orchestrator import catalog, structured
from orchestrator.roadmap import Roadmap
from orchestrator.workspace import Workspace


def test_extract_json_from_markdown_and_repair():
    raw = """Ecco il piano:
```json
{
  "sprint_name": "Test",
  "tasks": [{"id": 1, "title": "Fare cosa",},],
}
```"""
    data = structured.extract_json_object(raw)
    assert data is not None
    assert data["sprint_name"] == "Test"
    assert data["tasks"][0]["title"] == "Fare cosa"


def test_validate_schema_reports_and_accepts():
    schema = {
        "type": "object",
        "required": ["name", "level"],
        "properties": {
            "name": {"type": "string", "min_len": 2},
            "level": {"type": "integer", "min": 1, "max": 10},
        },
    }
    assert structured.validate_schema({"name": "Ok", "level": 5}, schema) == []
    errors = structured.validate_schema({"name": "X", "level": 0}, schema)
    assert len(errors) == 2


def test_workspace_snapshot_restores_modified_and_created_files(tmp_path):
    ws = Workspace(str(tmp_path), str(tmp_path / ".teamagent"))
    ws.write_text("docs/existing.txt", "before")
    snapshot = ws.snapshot(["docs/existing.txt", "docs/new.txt"], label="unit")

    ws.write_text("docs/existing.txt", "after")
    ws.write_text("docs/new.txt", "created")
    snapshot.restore()

    assert ws.read_text("docs/existing.txt") == "before"
    assert not ws.exists("docs/new.txt")


def test_roadmap_parses_and_marks_tasks(tmp_path):
    ws = Workspace(str(tmp_path), str(tmp_path / ".teamagent"))
    ws.write_text(
        "docs/FEATURE_ROADMAP.md",
        "# Roadmap\n\n### Epic 1: Test\n"
        "- [ ] **1.1 Prima cosa** - `[NOT_STARTED]`\n"
        "- [ ] **1.2 Seconda cosa** - `[NOT_STARTED]`\n",
    )
    roadmap = Roadmap(ws)
    tasks = roadmap.tasks()
    assert [t.id for t in tasks] == ["1.1", "1.2"]
    assert roadmap.next_open().id == "1.1"

    assert roadmap.mark("1.1", "[VERIFIED]", completed=True)
    task = next(t for t in roadmap.tasks() if t.id == "1.1")
    assert task.completed is True
    assert task.status == "VERIFIED"


def test_loot_catalog_generates_reachable_drop_tables(tmp_path):
    ws = Workspace(str(tmp_path), str(tmp_path / ".teamagent"))
    items = [
        {"id": 10, "name": "Pozione", "type": "consumable"},
        {"id": 11, "name": "Frammento", "type": "material"},
    ]
    mobs = [
        {"id": 100, "name": "Lupo", "type": "monster", "level": 5},
        {"id": 101, "name": "Orso", "type": "monster", "level": 20},
    ]
    ws.write_json("docs/items.json", items)
    ws.write_json("docs/mobs.json", mobs)

    catalog.ensure_catalog_defaults(ws, items)
    drops = catalog.load_drops(ws)
    assert "mob_100" in drops["tables"]
    assert "mob_101" in drops["tables"]
    valid_ids = {item["id"] for item in items}
    for table in drops["tables"].values():
        assert table
        assert all(entry["item_id"] in valid_ids for entry in table)
