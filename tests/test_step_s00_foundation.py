"""Step S00 Definition of Done checks: Master GDD, AUDIT_2026, ADRs, Progress, and Legacy Archive."""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def test_master_gdd_complete():
    gdd_dir = ROOT / "docs" / "master_gdd"
    expected = [
        "00_INDICE.md",
        "01_Visione_Lore_MondoDinamico.md",
        "02_Classi_Razze_Combat.md",
        "03_Progressione_Farming_Economia.md",
        "04_LevelDesign_Dungeon_Raid_Guerra.md",
        "05_Arte_Modelli3D_VFX.md",
        "06_Item_Boss_Cavalcature_Quest_Eventi.md",
        "07_QoL_UX_UI.md",
        "08_Architettura_Tecnica.md",
        "09_Roadmap_Step_LLM.md",
        "MASTER_GDD_COMPLETO.md",
    ]
    for fname in expected:
        p = gdd_dir / fname
        assert p.exists(), f"Missing Master GDD file: {p}"
        assert p.stat().st_size > 5_000, f"Master GDD file unexpectedly small: {p}"


def test_s00_governance_and_adr_records():
    for rel in ("docs/AUDIT_2026.md", "DECISIONS.md", "PROGRESS.md", "KNOWN_ISSUES.md", "docs/legacy/README.md"):
        p = ROOT / rel
        assert p.exists(), f"Missing S00 deliverable: {rel}"
        assert p.stat().st_size > 300, f"S00 deliverable unexpectedly empty: {rel}"

    decisions = (ROOT / "DECISIONS.md").read_text(encoding="utf-8")
    for adr in ("ADR-001", "ADR-002", "ADR-003", "ADR-004", "ADR-005"):
        assert adr in decisions, f"Missing {adr} in DECISIONS.md"

    legacy_files = list((ROOT / "docs" / "legacy").glob("*.*"))
    assert len(legacy_files) >= 12, "Legacy snapshot directory should archive pre-Master-GDD files"
