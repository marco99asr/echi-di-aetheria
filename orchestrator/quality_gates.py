"""
Quality gates for "Echi di Aetheria".

The original studio marked a sprint ``[VERIFIED]`` as soon as a generic Node
self-test returned ``true``. That is not enough: a feature can exist as a file
while being unreachable in game, and generated content can silently break the
data catalogs.

This module audits the *whole playable stack*:

* JSON catalogs (items, mobs, skills, zones, network spec, feature catalog);
* cross references (icons/models/zones/drops/opcodes);
* Node.js syntax and Python client integration files;
* a Definition of Done that measures how much of the met1n2-like gameplay loop
  is actually implemented.

It returns a single :class:`AuditReport` with errors, warnings and a 0-100
playability score. The studio uses it both as a pre-sprint planner and as the
final release gate.
"""
from __future__ import annotations

import datetime
import hashlib
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Callable, Dict, Iterable, List, Optional, Tuple

from . import catalog
from .workspace import Workspace, iter_files


# ---------------------------------------------------------------------------
# Report model
# ---------------------------------------------------------------------------

@dataclass
class Finding:
    code: str
    message: str
    level: str = "error"          # error | warning | info
    location: str = ""
    hint: str = ""

    def as_dict(self) -> Dict[str, str]:
        return {
            "code": self.code,
            "message": self.message,
            "level": self.level,
            "location": self.location,
            "hint": self.hint,
        }


@dataclass
class AuditReport:
    findings: List[Finding] = field(default_factory=list)
    checks: Dict[str, bool] = field(default_factory=dict)
    score: int = 0
    gaps: List[str] = field(default_factory=list)
    runtime_ok: Optional[bool] = None
    timestamp: str = field(default_factory=lambda: datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"))

    @property
    def errors(self) -> List[Finding]:
        return [f for f in self.findings if f.level == "error"]

    @property
    def warnings(self) -> List[Finding]:
        return [f for f in self.findings if f.level == "warning"]

    def add(self, finding: Finding) -> None:
        self.findings.append(finding)

    def error(self, code: str, message: str, location: str = "", hint: str = "") -> None:
        self.add(Finding(code, message, "error", location, hint))

    def warning(self, code: str, message: str, location: str = "", hint: str = "") -> None:
        self.add(Finding(code, message, "warning", location, hint))

    def gate(self, min_score: int = 80) -> Tuple[bool, List[str]]:
        reasons: List[str] = []
        if self.errors:
            reasons.extend(f"[{f.code}] {f.message}" for f in self.errors[:12])
        if self.score < min_score:
            reasons.append(f"Playability score {self.score}/100 inferiore alla soglia {min_score}")
        if self.runtime_ok is False:
            reasons.append("Test runtime (Node.js/PyTest) falliti")
        return (not reasons), reasons

    def summary_line(self) -> str:
        status = "OK" if not self.errors else f"{len(self.errors)} errori"
        return (
            f"Score {self.score}/100 | {len(self.checks)} capability | "
            f"{status} | {len(self.warnings)} warning"
        )

    def to_markdown(self, title: str = "Audit Qualita Progetto") -> str:
        lines = [f"# {title}", "", f"- **Data:** {self.timestamp}", f"- **Playability score:** `{self.score}/100`", ""]
        lines.append("## Definition of Done")
        lines.append("")
        for name, ok in self.checks.items():
            lines.append(f"- {'[x]' if ok else '[ ]'} {name}")
        if self.gaps:
            lines += ["", "## Gap residui", ""]
            lines += [f"- {gap}" for gap in self.gaps]
        if self.findings:
            lines += ["", "## Findings", ""]
            for finding in self.findings:
                badge = {"error": "ERRORE", "warning": "WARN", "info": "INFO"}.get(finding.level, "INFO")
                location = f" (`{finding.location}`)" if finding.location else ""
                lines.append(f"- **{badge}** [{finding.code}] {finding.message}{location}")
        return "\n".join(lines) + "\n"


# ---------------------------------------------------------------------------
# Auditor
# ---------------------------------------------------------------------------

ALLOWED_ITEM_TYPES = set(catalog.ITEM_TYPES)
ALLOWED_MOB_TYPES = set(catalog.MOB_TYPES)

REQUIRED_JSON = [
    "docs/items.json",
    "docs/mobs.json",
    "docs/skills.json",
    "docs/world_zones.json",
    "docs/NETWORK_SPEC.json",
    "docs/ASSET_MANIFEST.json",
]

# Capability -> (weight, required opcodes, optional content probe)
DOD_CAPABILITIES: List[Dict[str, Any]] = [
    {"key": "login", "label": "Autenticazione e sessione personaggio", "weight": 5, "opcodes": ["C2S_LOGIN"]},
    {"key": "movement", "label": "Movimento autoritativo a 20 Hz", "weight": 8, "opcodes": ["C2S_MOVE"]},
    {"key": "targeting", "label": "Tab-targeting ostile", "weight": 7, "opcodes": ["C2S_SELECT_TARGET"]},
    {"key": "cleave", "label": "Combattimento melee e Cleave ad area", "weight": 10, "opcodes": ["C2S_ATTACK"]},
    {"key": "crit_pierce", "label": "Critici x2 e colpi trafiggenti", "weight": 5, "files": ["game_server/src/combat.js"], "probes": ["isCritical", "isPierce"]},
    {"key": "monolith", "label": "Assedio Monoliti con ondate a soglia", "weight": 10, "opcodes": ["S2C_SPAWN_WAVE"], "files": ["game_server/server.js"], "probes": ["triggeredWaves"]},
    {"key": "loot", "label": "Loot fisico a terra e raccolta (Z)", "weight": 7, "opcodes": ["S2C_ITEM_DROP", "C2S_PICKUP_ITEM"]},
    {
        "key": "survival",
        "label": "Morte, respawn e continuita del mondo",
        "weight": 6,
        "opcodes": ["S2C_PLAYER_DEATH", "S2C_PLAYER_RESPAWN"],
        "files": ["game_server/server.js"],
        "probes": ["_killPlayer", "_respawnPlayer", "respawnAt", "isInsideSafeZone"],
    },
    {
        "key": "consumables",
        "label": "Consumabili curativi e recupero fuori combattimento",
        "weight": 5,
        "opcodes": ["C2S_USE_ITEM"],
        "files": ["game_server/server.js"],
        "probes": ["_handleUseItem", "_regeneratePlayers", "HP_REGEN_PER_SEC"],
    },
    {
        "key": "economy",
        "label": "Mercante, vendita bottino ed economia circolare",
        "weight": 5,
        "opcodes": ["C2S_SELL_ITEM", "S2C_SELL_RESULT"],
        "files": ["game_server/server.js"],
        "probes": ["_handleSellItem", "VENDOR_RADIUS", "sell_value"],
    },
    {"key": "inventory", "label": "Inventario persistente", "weight": 5, "opcodes": ["S2C_INVENTORY_UPDATE"]},
    {"key": "skills", "label": "Abilita attive con MP e cooldown", "weight": 7, "opcodes": ["C2S_USE_SKILL", "S2C_SKILL_CAST"]},
    {"key": "buffs", "label": "Buff e aura persistenti", "weight": 3, "opcodes": ["S2C_BUFF_UPDATE"]},
    {"key": "blacksmith", "label": "Forgia +0..+9", "weight": 5, "opcodes": ["C2S_UPGRADE_ITEM", "S2C_UPGRADE_RESULT"]},
    {"key": "sockets", "label": "Incastonamento pietre spirituali", "weight": 3, "opcodes": ["C2S_INSERT_STONE"]},
    {"key": "equipment", "label": "Equipaggiamento e ricalcolo statistiche", "weight": 5, "opcodes": ["C2S_EQUIP_ITEM", "S2C_EQUIPMENT_UPDATE"]},
    {"key": "dungeon", "label": "Dungeon a piani / boss", "weight": 4, "opcodes": ["C2S_ENTER_DUNGEON"]},
    {"key": "chat", "label": "Chat globale di regno", "weight": 2, "opcodes": ["C2S_CHAT"]},
]

DATA_WEIGHTS = {"assets": 6, "drops": 4, "client": 4}


class ProjectAuditor:
    def __init__(self, config, workspace: Optional[Workspace] = None):
        self.config = config
        self.ws = workspace or Workspace(config.project_root, getattr(config, "state_dir", None))
        self.root = Path(config.project_root)
        self._js_cache_path = self.ws.state_dir / "js_syntax_cache.json"
        self.last_report: Optional[AuditReport] = None

    # ------------------------------------------------------------------
    # Loading helpers
    # ------------------------------------------------------------------
    def _load_json(self, relative: str, expected: type, report: AuditReport) -> Any:
        path = self.root / relative
        if not path.exists():
            report.error("json_missing", f"File dati mancante: {relative}", relative)
            return None
        try:
            with open(path, "r", encoding="utf-8") as handle:
                data = json.load(handle)
        except Exception as exc:
            report.error("json_invalid", f"JSON non valido in {relative}: {exc}", relative)
            return None
        if not isinstance(data, expected):
            report.error("json_invalid", f"{relative} deve contenere {expected.__name__}", relative)
            return None
        return data

    def _read(self, relative: str) -> str:
        path = self.root / relative
        if not path.exists():
            return ""
        return path.read_text(encoding="utf-8", errors="replace")

    # ------------------------------------------------------------------
    # Node syntax
    # ------------------------------------------------------------------
    def _load_js_cache(self) -> Dict[str, Any]:
        try:
            relative = str(self._js_cache_path.relative_to(self.root).as_posix())
        except ValueError:
            return {}
        data = self.ws.read_json_lenient(relative, {})
        return data if isinstance(data, dict) else {}

    def _save_js_cache(self, cache: Dict[str, Any]) -> None:
        try:
            relative = str(self._js_cache_path.relative_to(self.root).as_posix())
            self.ws.write_json(relative, cache)
        except Exception:
            pass

    def _node_check(self, relative: str, cache: Dict[str, Any]) -> Tuple[bool, str]:
        path = self.root / relative
        try:
            mtime = path.stat().st_mtime
        except OSError:
            return False, "missing"
        entry = cache.get(relative)
        if isinstance(entry, dict) and abs(float(entry.get("mtime", 0)) - mtime) < 0.001:
            return bool(entry.get("ok")), str(entry.get("error", ""))
        try:
            result = subprocess.run(
                ["node", "--check", str(path)],
                cwd=str(self.root),
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=30,
            )
            ok = result.returncode == 0
            error = (result.stderr or result.stdout or "").strip()[:600]
        except FileNotFoundError:
            ok, error = True, "node non installato: check saltato"
        except Exception as exc:
            ok, error = False, str(exc)
        cache[relative] = {"mtime": mtime, "ok": ok, "error": error, "checked_at": datetime.datetime.now().isoformat()}
        return ok, error

    # ------------------------------------------------------------------
    # Main audit
    # ------------------------------------------------------------------
    def audit(self, runtime: bool = False, include_js_syntax: bool = True) -> AuditReport:
        report = AuditReport()

        items = self._load_json("docs/items.json", list, report)
        mobs = self._load_json("docs/mobs.json", list, report)
        skills = self._load_json("docs/skills.json", list, report)
        zones = self._load_json("docs/world_zones.json", dict, report)
        net_spec = self._load_json("docs/NETWORK_SPEC.json", dict, report)
        for relative in REQUIRED_JSON:
            if not (self.root / relative).exists():
                report.error("json_missing", f"Documento obbligatorio mancante: {relative}", relative)

        items = items if isinstance(items, list) else []
        mobs = mobs if isinstance(mobs, list) else []
        skills = skills if isinstance(skills, list) else []
        zones = zones if isinstance(zones, dict) else {}
        net_spec = net_spec if isinstance(net_spec, dict) else {}

        self._check_items(items, report)
        self._check_mobs(mobs, items, zones, report)
        self._check_skills(skills, report)
        self._check_zones(zones, mobs, report)
        self._check_network(net_spec, report)
        self._check_feature_catalog(report)
        self._check_client(report)
        if include_js_syntax:
            self._check_js_syntax(report)

        score, checks, gaps = self._compute_dod(report, items, mobs, zones)
        report.score = score
        report.checks = checks
        report.gaps = gaps

        if runtime:
            ok, detail = self.run_runtime_tests()
            report.runtime_ok = ok
            if not ok:
                report.error("tests_failed", f"Test runtime falliti: {detail}", "node/pytest")

        self.last_report = report
        return report

    # ------------------------------------------------------------------
    # Items
    # ------------------------------------------------------------------
    def _check_items(self, items: List[Dict[str, Any]], report: AuditReport) -> None:
        seen_ids = set()
        seen_names = set()
        missing_icons: List[str] = []
        missing_models: List[str] = []
        invalid_models: List[str] = []
        icon_hashes: Dict[str, str] = {}
        for item in items:
            item_id = item.get("id")
            name = str(item.get("name", "")).strip()
            if not isinstance(item_id, int):
                report.error("item_invalid", f"Oggetto senza ID intero: {name or item}", "docs/items.json")
                continue
            if item_id in seen_ids:
                report.error("duplicate_id", f"ID oggetto duplicato: {item_id}", "docs/items.json")
            seen_ids.add(item_id)
            if not name:
                report.error("item_invalid", f"Oggetto #{item_id} senza nome", "docs/items.json")
            elif name.lower() in seen_names:
                report.warning("item_name_duplicate", f"Nome oggetto duplicato: {name}", "docs/items.json")
            seen_names.add(name.lower())
            item_type = str(item.get("type", ""))
            if item_type not in ALLOWED_ITEM_TYPES:
                report.warning("item_type", f"Oggetto #{item_id} con tipo non standard '{item_type}'", "docs/items.json")
            try:
                if int(item.get("sell_value", 0)) < 0:
                    report.warning("item_invalid", f"Valore di vendita negativo per #{item_id}", "docs/items.json")
            except (TypeError, ValueError):
                report.warning("item_invalid", f"Valore di vendita non numerico per #{item_id}", "docs/items.json")

            icon_name = item.get("icon_file") or f"icon_{item_id}.png"
            model_name = item.get("model_file") or f"prop_{item_id}.glb"
            icon_rel = f"game_client/assets/icons/{icon_name}"
            model_rel = f"game_client/assets/models/{model_name}"
            icon_path = self.root / icon_rel
            model_path = self.root / model_rel
            if not icon_path.exists():
                missing_icons.append(f"#{item_id} {name}")
            else:
                digest = hashlib.sha256(icon_path.read_bytes()).hexdigest()
                if digest in icon_hashes:
                    report.warning("duplicate_icon", f"Icona duplicata per #{item_id} (uguale a {icon_hashes[digest]})", icon_rel)
                icon_hashes[digest] = f"#{item_id}"
            if not model_path.exists():
                missing_models.append(f"#{item_id} {name}")
            elif model_path.read_bytes()[:4] != b"glTF":
                invalid_models.append(f"#{item_id}")

        if missing_icons:
            report.error("missing_asset", f"{len(missing_icons)} icone 2D mancanti (es. {', '.join(missing_icons[:5])})", "game_client/assets/icons", "Eseguire python -m scripts_pipeline.sync_items")
        if missing_models:
            report.error("missing_asset", f"{len(missing_models)} modelli 3D mancanti (es. {', '.join(missing_models[:5])})", "game_client/assets/models", "Eseguire python -m scripts_pipeline.sync_items")
        if invalid_models:
            report.error("invalid_asset", f"{len(invalid_models)} modelli .glb con header non valido (es. {', '.join(invalid_models[:5])})", "game_client/assets/models")

    # ------------------------------------------------------------------
    # Mobs & drops
    # ------------------------------------------------------------------
    def _check_mobs(
        self,
        mobs: List[Dict[str, Any]],
        items: List[Dict[str, Any]],
        zones: Dict[str, Any],
        report: AuditReport,
    ) -> None:
        seen_ids = set()
        seen_names = set()
        missing_models: List[str] = []
        monsters: List[Dict[str, Any]] = []
        for mob in mobs:
            mob_id = mob.get("id")
            name = str(mob.get("name", "")).strip()
            if not isinstance(mob_id, int):
                report.error("mob_invalid", f"Entita senza ID intero: {name or mob}", "docs/mobs.json")
                continue
            if mob_id in seen_ids:
                report.error("duplicate_id", f"ID entita duplicato: {mob_id}", "docs/mobs.json")
            seen_ids.add(mob_id)
            if not name:
                report.error("mob_invalid", f"Entita #{mob_id} senza nome", "docs/mobs.json")
            elif name.lower() in seen_names:
                report.warning("mob_name_duplicate", f"Nome entita duplicato: {name}", "docs/mobs.json")
            seen_names.add(name.lower())

            mob_type = str(mob.get("type", "monster"))
            if mob_type not in ALLOWED_MOB_TYPES:
                report.warning("mob_type", f"Entita #{mob_id} con tipo non standard '{mob_type}'", "docs/mobs.json")
            if mob_type in ("monster", "boss"):
                monsters.append(mob)
                level = mob.get("level", 1)
                if not isinstance(level, (int, float)) or not (1 <= level <= 200):
                    report.warning("mob_stats", f"Entita #{mob_id} con livello anomalo: {level}", "docs/mobs.json")
                for stat in ("max_hp", "attack_power", "defense_power"):
                    value = mob.get(stat)
                    if not isinstance(value, (int, float)) or value <= 0:
                        report.warning("mob_stats", f"Entita #{mob_id}: {stat} non valido ({value})", "docs/mobs.json")

            model_name = mob.get("model_file") or f"mob_{mob_id}.glb"
            model_rel = f"game_client/assets/models/{model_name}"
            if not (self.root / model_rel).exists():
                missing_models.append(f"#{mob_id} {name}")
        if missing_models:
            report.error("missing_asset", f"{len(missing_models)} modelli 3D entita mancanti (es. {', '.join(missing_models[:5])})", "game_client/assets/models", "Eseguire python -m scripts_pipeline.sync_items")

        # Zone assignment / safe zone
        assigned: Dict[int, List[str]] = {}
        for zone in zones.get("zones", []) if isinstance(zones.get("zones"), list) else []:
            if not isinstance(zone, dict):
                continue
            zone_id = str(zone.get("id", ""))
            zone_mobs = zone.get("assigned_mobs", [])
            if not isinstance(zone_mobs, list):
                continue
            if zone.get("is_safe_zone") and zone_mobs:
                report.error("safe_zone_mob", f"La zona sicura {zone_id} contiene mostri ostili: {zone_mobs}", "docs/world_zones.json")
            for mob_id in zone_mobs:
                if mob_id not in seen_ids:
                    report.error("zone_ref", f"Zona {zone_id} referenzia un mostro inesistente: {mob_id}", "docs/world_zones.json")
                assigned.setdefault(mob_id, []).append(zone_id)

        unassigned = [
            f"#{mob.get('id')} {mob.get('name')}"
            for mob in monsters
            if mob.get("id") not in assigned
        ]
        if unassigned:
            report.error("missing_zone_assignment", f"{len(unassigned)} mostri non assegnati a nessuna zona (es. {', '.join(unassigned[:5])})", "docs/world_zones.json")

        # Drops coverage
        drops = catalog.load_drops(self.ws)
        tables = drops.get("tables", {})
        item_ids = {item.get("id") for item in items}
        missing_tables: List[str] = []
        for mob in monsters:
            key = f"mob_{mob.get('id')}"
            table = tables.get(key)
            if not table:
                missing_tables.append(f"#{mob.get('id')} {mob.get('name')}")
                continue
            for entry in table:
                if not isinstance(entry, dict) or entry.get("item_id") not in item_ids:
                    report.warning("drop_ref", f"Tabella {key} referenzia un item inesistente: {entry}", "docs/drops.json")
        if missing_tables:
            report.error("missing_drop_table", f"{len(missing_tables)} mostri senza tabella di drop (es. {', '.join(missing_tables[:5])})", "docs/drops.json")

    # ------------------------------------------------------------------
    # Skills
    # ------------------------------------------------------------------
    def _check_skills(self, skills: List[Dict[str, Any]], report: AuditReport) -> None:
        seen = set()
        for skill in skills:
            skill_id = skill.get("id")
            if not isinstance(skill_id, int):
                report.error("skill_invalid", f"Abilita senza ID: {skill.get('name')}", "docs/skills.json")
                continue
            if skill_id in seen:
                report.error("duplicate_id", f"ID abilita duplicato: {skill_id}", "docs/skills.json")
            seen.add(skill_id)
            if not str(skill.get("name", "")).strip():
                report.error("skill_invalid", f"Abilita #{skill_id} senza nome", "docs/skills.json")
            if not isinstance(skill.get("mp_cost", 0), (int, float)) or skill.get("mp_cost", 0) < 0:
                report.warning("skill_invalid", f"Abilita #{skill_id}: costo MP non valido", "docs/skills.json")
            if not isinstance(skill.get("cooldown_sec", 0), (int, float)) or skill.get("cooldown_sec", 0) <= 0:
                report.warning("skill_invalid", f"Abilita #{skill_id}: cooldown non valido", "docs/skills.json")

    # ------------------------------------------------------------------
    # Zones
    # ------------------------------------------------------------------
    def _check_zones(self, zones: Dict[str, Any], mobs: List[Dict[str, Any]], report: AuditReport) -> None:
        entries = zones.get("zones", [])
        if not isinstance(entries, list) or not entries:
            report.error("zones_invalid", "docs/world_zones.json non contiene zone", "docs/world_zones.json")
            return
        seen = set()
        mob_by_id = {m.get("id"): m for m in mobs if isinstance(m.get("id"), int)}
        for zone in entries:
            if not isinstance(zone, dict):
                report.error("zones_invalid", "Zona non valida (atteso oggetto)", "docs/world_zones.json")
                continue
            zone_id = str(zone.get("id", "")).strip()
            if not zone_id:
                report.error("zones_invalid", "Zona senza ID", "docs/world_zones.json")
                continue
            if zone_id in seen:
                report.error("duplicate_id", f"ID zona duplicato: {zone_id}", "docs/world_zones.json")
            seen.add(zone_id)
            bounds = zone.get("bounds", {})
            if not isinstance(bounds, dict) or not all(k in bounds for k in ("min_x", "max_x", "min_z", "max_z")):
                report.error("zones_invalid", f"Zona {zone_id} senza bounds completi", "docs/world_zones.json")
            else:
                if bounds["min_x"] >= bounds["max_x"] or bounds["min_z"] >= bounds["max_z"]:
                    report.error("zones_invalid", f"Zona {zone_id} con bounds invertiti", "docs/world_zones.json")
            for mob_id in zone.get("assigned_mobs", []) if isinstance(zone.get("assigned_mobs"), list) else []:
                mob = mob_by_id.get(mob_id)
                if not mob:
                    continue
                min_level = zone.get("min_level", 0)
                max_level = zone.get("max_level", 999)
                mob_level = mob.get("level", 1)
                if isinstance(min_level, (int, float)) and isinstance(max_level, (int, float)):
                    if not (min_level <= mob_level <= max_level):
                        report.warning(
                            "zone_level_mismatch",
                            f"Mostro #{mob_id} Lv.{mob_level} assegnato a {zone_id} ({min_level}-{max_level})",
                            "docs/world_zones.json",
                        )

    # ------------------------------------------------------------------
    # Network spec vs server
    # ------------------------------------------------------------------
    def _server_opcodes(self) -> Dict[str, int]:
        content = self._read("game_server/server.js")
        block_match = re.search(r"export const OPCODES\s*=\s*\{(.*?)\};", content, re.DOTALL)
        block = block_match.group(1) if block_match else content
        opcodes: Dict[str, int] = {}
        for name, value in re.findall(r"([A-Z][A-Z0-9_]+)\s*:\s*(\d+)", block):
            opcodes[name] = int(value)
        return opcodes

    def _check_network(self, net_spec: Dict[str, Any], report: AuditReport) -> None:
        spec_opcodes = net_spec.get("opcodes", {})
        if not isinstance(spec_opcodes, dict) or not spec_opcodes:
            report.error("protocol_mismatch", "NETWORK_SPEC.json senza tabella opcodes", "docs/NETWORK_SPEC.json")
            return
        server_opcodes = self._server_opcodes()
        if not server_opcodes:
            report.error("protocol_mismatch", "Impossibile leggere OPCODES da game_server/server.js", "game_server/server.js")
            return
        for name, value in server_opcodes.items():
            if name not in spec_opcodes:
                report.error("protocol_mismatch", f"Opcode {name}={value} presente nel server ma assente nella spec", "docs/NETWORK_SPEC.json")
            elif spec_opcodes[name] != value:
                report.error("protocol_mismatch", f"Opcode {name}: spec={spec_opcodes[name]} server={value}", "docs/NETWORK_SPEC.json")
        for name, value in spec_opcodes.items():
            if name not in server_opcodes:
                report.warning("protocol_mismatch", f"Opcode {name}={value} documentato ma non implementato nel server", "docs/NETWORK_SPEC.json")

        all_values = list(server_opcodes.values())
        if len(all_values) != len(set(all_values)):
            report.error("protocol_mismatch", "Opcode duplicati nel server", "game_server/server.js")

        protocols = net_spec.get("feature_protocols", {})
        if isinstance(protocols, dict):
            used = set(spec_opcodes.values())
            feature_opcodes: Dict[int, str] = {}
            for feature_id, protocol in protocols.items():
                if not isinstance(protocol, dict):
                    report.warning("feature_catalog", f"Protocollo feature non valido: {feature_id}", "docs/NETWORK_SPEC.json")
                    continue
                for key in ("opcode_request", "opcode_response"):
                    value = protocol.get(key)
                    if not isinstance(value, int):
                        report.warning("feature_catalog", f"Protocollo {feature_id}: {key} non valido", "docs/NETWORK_SPEC.json")
                    elif value in used and value not in (32, 33):
                        report.error("protocol_mismatch", f"Protocollo {feature_id}: opcode {value} in conflitto", "docs/NETWORK_SPEC.json")
                    elif value not in (32, 33):
                        # Legacy protocols all share the generic 32/33 pair; new
                        # features must allocate unique opcodes from 40+.
                        if value in feature_opcodes:
                            report.error(
                                "protocol_mismatch",
                                f"Opcode feature {value} duplicato tra {feature_opcodes[value]} e {feature_id}",
                                "docs/NETWORK_SPEC.json",
                            )
                        else:
                            feature_opcodes[value] = str(feature_id)

    # ------------------------------------------------------------------
    # Feature catalog
    # ------------------------------------------------------------------
    def _check_feature_catalog(self, report: AuditReport) -> None:
        if not (self.root / catalog.FEATURES_FILE).exists():
            report.warning("feature_catalog", "docs/FEATURES.json non esiste ancora (verra creato dal primo sprint)", catalog.FEATURES_FILE)
            return
        catalog_data = catalog.load_feature_catalog(self.ws)
        features = catalog_data.get("features", [])
        if not isinstance(features, list):
            report.error("feature_catalog", "docs/FEATURES.json non contiene la lista features", catalog.FEATURES_FILE)
            return
        seen = set()
        seen_actions = set()
        for feature in features:
            if not isinstance(feature, dict):
                report.error("feature_catalog", "Record feature non valido", catalog.FEATURES_FILE)
                continue
            feature_id = str(feature.get("feature_id", "")).strip()
            if not feature_id:
                report.error("feature_catalog", "Feature senza feature_id", catalog.FEATURES_FILE)
                continue
            if feature_id in seen:
                report.error("duplicate_id", f"Feature duplicata: {feature_id}", catalog.FEATURES_FILE)
            seen.add(feature_id)
            kind = feature.get("kind", "world_system")
            if kind not in catalog.FEATURE_KINDS:
                report.warning("feature_catalog", f"Feature {feature_id}: kind non standard '{kind}'", catalog.FEATURES_FILE)
            for key in ("server_module", "client_module"):
                rel = feature.get(key)
                if rel and not (self.root / str(rel)).exists():
                    report.error("feature_catalog", f"Feature {feature_id}: file mancante {rel}", catalog.FEATURES_FILE)
            action = str(feature.get("action", "")).strip().upper()
            if action:
                if action in seen_actions:
                    report.warning("feature_catalog", f"Azione duplicata tra feature: {action}", catalog.FEATURES_FILE)
                seen_actions.add(action)

        # Every generated module must be indexed, otherwise the journal/registry
        # show content that the studio cannot reason about.
        module_ids = set()
        for directory, pattern in (
            (self.root / "game_server/src/features", "feature_*.js"),
            (self.root / "game_client/scripts/features", "feature_*.gd"),
        ):
            if directory.exists():
                module_ids.update(path.stem for path in directory.glob(pattern))
        missing = sorted(module_ids - seen)
        if missing:
            report.warning(
                "feature_catalog",
                f"{len(missing)} moduli feature non indicizzati in docs/FEATURES.json (es. {', '.join(missing[:5])})",
                catalog.FEATURES_FILE,
                "Eseguire il backfill del catalogo o il prossimo sprint di integrazione",
            )

    # ------------------------------------------------------------------
    # Client integration
    # ------------------------------------------------------------------
    def _check_client(self, report: AuditReport) -> None:
        gd_files = [
            "game_client/scripts/GameData.gd",
            "game_client/scripts/FeatureRegistryClient.gd",
            "game_client/scripts/PlayerController.gd",
            "game_client/scripts/WorldBuilder.gd",
        ]
        for relative in gd_files:
            if not (self.root / relative).exists():
                report.error("client_registry", f"Script client mancante: {relative}", relative)

        player_controller = self._read("game_client/scripts/PlayerController.gd")
        if player_controller and "visual_model.rotation.y" not in player_controller:
            report.error("client_registry", "PlayerController.gd non disaccoppia la rotazione visiva dalla camera", "game_client/scripts/PlayerController.gd")

        feature_dir = self.root / "game_client/scripts/features"
        feature_files = sorted(feature_dir.glob("feature_*.gd")) if feature_dir.exists() else []
        class_names: Dict[str, str] = {}
        invalid: List[str] = []
        for path in feature_files:
            content = path.read_text(encoding="utf-8", errors="replace")
            relative = path.relative_to(self.root).as_posix()
            if "extends" not in content or "FEATURE_ID" not in content:
                invalid.append(relative)
            match = re.search(r"class_name\s+([A-Za-z0-9_]+)", content)
            if match:
                if match.group(1) in class_names:
                    report.error("gdscript_invalid", f"class_name duplicato: {match.group(1)} ({relative} e {class_names[match.group(1)]})", relative)
                class_names[match.group(1)] = relative
            if not _balanced_brackets(content):
                report.error("gdscript_invalid", f"Parentesi graffe non bilanciate in {relative}", relative)
        if invalid:
            report.error("gdscript_invalid", f"{len(invalid)} controller GDScript non validi (es. {', '.join(invalid[:3])})", "game_client/scripts/features")

        registry = self._read("game_client/scripts/FeatureRegistryClient.gd")
        if registry:
            missing_refs = [
                path.name for path in feature_files
                if f"features/{path.name}" not in registry
            ]
            if missing_refs:
                report.warning("client_registry", f"{len(missing_refs)} feature non registrate in FeatureRegistryClient.gd (es. {', '.join(missing_refs[:3])})", "game_client/scripts/FeatureRegistryClient.gd")

    # ------------------------------------------------------------------
    # Node syntax
    # ------------------------------------------------------------------
    def _check_js_syntax(self, report: AuditReport) -> None:
        cache = self._load_js_cache()
        targets: List[str] = []
        for base in ("game_server/server.js", "game_server/test_backend.js", "game_server/mock_client.js"):
            if (self.root / base).exists():
                targets.append(base)
        for path in iter_files(self.root / "game_server/src"):
            if path.suffix == ".js":
                targets.append(path.relative_to(self.root).as_posix())
        failures: List[str] = []
        for relative in targets:
            ok, error = self._node_check(relative, cache)
            if not ok:
                failures.append(f"{relative}: {error.splitlines()[0] if error else 'errore'}")
        self._save_js_cache(cache)
        if failures:
            report.error("js_syntax", f"{len(failures)} file JS non validi: {failures[0]}", "game_server")

    # ------------------------------------------------------------------
    # Definition of Done / playability score
    # ------------------------------------------------------------------
    def _compute_dod(
        self,
        report: AuditReport,
        items: List[Dict[str, Any]],
        mobs: List[Dict[str, Any]],
        zones: Dict[str, Any],
    ) -> Tuple[int, Dict[str, bool], List[str]]:
        server_opcodes = self._server_opcodes()
        checks: Dict[str, bool] = {}
        gaps: List[str] = []
        score = 0.0
        max_score = float(sum(c["weight"] for c in DOD_CAPABILITIES) + sum(DATA_WEIGHTS.values()))

        for capability in DOD_CAPABILITIES:
            ratio = 1.0
            reasons: List[str] = []
            for opcode in capability.get("opcodes", []):
                if opcode not in server_opcodes:
                    ratio = min(ratio, 0.0)
                    reasons.append(f"opcode {opcode} assente")
            for relative in capability.get("files", []):
                content = self._read(relative)
                if not content:
                    ratio = min(ratio, 0.0)
                    reasons.append(f"{relative} mancante")
                    continue
                for probe in capability.get("probes", []):
                    if probe not in content:
                        ratio = min(ratio, 0.5)
                        reasons.append(f"{relative} non contiene '{probe}'")
            checks[capability["label"]] = ratio >= 1.0
            score += capability["weight"] * ratio
            if ratio < 1.0:
                gaps.append(f"{capability['label']}: " + ", ".join(reasons[:2] if reasons else ["incompleto"]))

        # Data completeness (fraction of items/mobs with assets).
        total_entities = max(1, len(items) + len(mobs))
        with_assets = 0
        for item in items:
            item_id = item.get("id")
            icon_name = item.get("icon_file") or f"icon_{item_id}.png"
            model_name = item.get("model_file") or f"prop_{item_id}.glb"
            icon = self.root / "game_client/assets/icons" / icon_name
            model = self.root / "game_client/assets/models" / model_name
            with_assets += 1 if icon.exists() and model.exists() else 0
        for mob in mobs:
            mob_id = mob.get("id")
            model_name = mob.get("model_file") or f"mob_{mob_id}.glb"
            model = self.root / "game_client/assets/models" / model_name
            with_assets += 1 if model.exists() else 0
        assets_ratio = with_assets / total_entities
        checks["Asset 2D/3D completi per tutti i contenuti"] = assets_ratio >= 0.999
        score += DATA_WEIGHTS["assets"] * assets_ratio
        if assets_ratio < 0.999:
            gaps.append(f"Asset mancanti: {total_entities - with_assets} entita senza icona/modello")

        # Drop coverage for monsters.
        drops = catalog.load_drops(self.ws)
        tables = drops.get("tables", {})
        monsters = [m for m in mobs if m.get("type") in ("monster", "boss")]
        covered = sum(1 for m in monsters if tables.get(f"mob_{m.get('id')}"))
        drops_ratio = covered / max(1, len(monsters))
        checks["Loot table data-driven per ogni mostro"] = drops_ratio >= 0.999
        score += DATA_WEIGHTS["drops"] * drops_ratio
        if drops_ratio < 0.999:
            gaps.append(f"Loot: {len(monsters) - covered} mostri senza drop table")

        # Client integration files.
        client_ok = all((self.root / rel).exists() for rel in (
            "game_client/scripts/GameData.gd",
            "game_client/scripts/FeatureRegistryClient.gd",
            "game_client/scripts/PlayerController.gd",
            "game_client/scripts/WorldBuilder.gd",
        ))
        checks["Integrazione client Godot 4 (GameData + Feature Registry)"] = client_ok
        score += DATA_WEIGHTS["client"] * (1.0 if client_ok else 0.0)
        if not client_ok:
            gaps.append("Client: GameData/FeatureRegistry/PlayerController/WorldBuilder incompleti")

        normalized = 100.0 * (score / max(1.0, max_score))
        return int(round(max(0.0, min(100.0, normalized)))), checks, gaps

    # ------------------------------------------------------------------
    # Runtime tests
    # ------------------------------------------------------------------
    def run_runtime_tests(self) -> Tuple[bool, str]:
        node_ok, node_out = self._run(["node", "game_server/test_backend.js"], timeout=90)
        py_ok, py_out = self._run(
            [sys.executable, "-m", "pytest", "tests/test_combat_math.py", "tests/test_network_spec.py", "-q"],
            timeout=90,
        )
        ok = node_ok and py_ok
        detail = "Node.js + PyTest OK"
        if not ok:
            snippet = (node_out if not node_ok else py_out).strip().splitlines()
            detail = " | ".join(snippet[-3:])[:400]
        return ok, detail

    def _run(self, command: List[str], timeout: int) -> Tuple[bool, str]:
        try:
            result = subprocess.run(
                command,
                cwd=str(self.root),
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=timeout,
            )
            return result.returncode == 0, (result.stdout or "") + (result.stderr or "")
        except Exception as exc:
            return False, str(exc)


# ---------------------------------------------------------------------------
# Sprint artifact validation
# ---------------------------------------------------------------------------

def validate_sprint_artifacts(config, ws: Workspace, ctx: Dict[str, Any]) -> List[Finding]:
    """Checks that the artifacts produced in a sprint are real and reachable."""
    findings: List[Finding] = []
    root = Path(config.project_root)

    def error(code: str, message: str, location: str = "") -> None:
        findings.append(Finding(code, message, "error", location))

    item = ctx.get("new_item") or {}
    mob = ctx.get("new_mob") or {}
    feature = ctx.get("feature") or {}
    item_id = item.get("id")
    mob_id = mob.get("id")

    items = ws.read_json_lenient("docs/items.json", [])
    mobs = ws.read_json_lenient("docs/mobs.json", [])
    if not any(entry.get("id") == item_id for entry in items if isinstance(entry, dict)):
        error("sprint_item_missing", f"L'oggetto generato #{item_id} non e presente in docs/items.json", "docs/items.json")
    if not any(entry.get("id") == mob_id for entry in mobs if isinstance(entry, dict)):
        error("sprint_mob_missing", f"L'entita generata #{mob_id} non e presente in docs/mobs.json", "docs/mobs.json")

    for key, default in (("icon_file", f"icon_{item_id}.png"), ("model_file", f"prop_{item_id}.glb")):
        name = item.get(key) or default
        rel = f"game_client/assets/icons/{name}" if key == "icon_file" else f"game_client/assets/models/{name}"
        if not (root / rel).exists():
            error("missing_asset", f"Asset mancante: {rel}", rel)
    mob_model = f"game_client/assets/models/{mob.get('model_file') or f'mob_{mob_id}.glb'}"
    if not (root / mob_model).exists():
        error("missing_asset", f"Modello del mob mancante: {mob_model}", mob_model)

    server_module = feature.get("server_module") or ctx.get("js_file")
    client_module = feature.get("client_module") or ctx.get("gd_file")
    if not server_module or not (root / server_module).exists():
        error("sprint_module_missing", f"Modulo server non trovato: {server_module}", str(server_module))
    if not client_module or not (root / client_module).exists():
        error("sprint_module_missing", f"Modulo client non trovato: {client_module}", str(client_module))

    net_spec = ws.read_json_lenient("docs/NETWORK_SPEC.json", {})
    protocols = net_spec.get("feature_protocols", {}) if isinstance(net_spec, dict) else {}
    feature_id = feature.get("feature_id") or ctx.get("feature_id")
    if not isinstance(protocols, dict) or feature_id not in protocols:
        error("sprint_protocol_missing", f"Protocollo di rete assente per {feature_id}", "docs/NETWORK_SPEC.json")

    catalog_entry = ctx.get("catalog_entry") or {}
    if not catalog_entry:
        error("feature_catalog", "Nessun record scritto in docs/FEATURES.json", "docs/FEATURES.json")

    zones = ws.read_json_lenient("docs/world_zones.json", {"zones": []})
    zone_id = ctx.get("zone")
    zone = next((z for z in zones.get("zones", []) if z.get("id") == zone_id), None) if isinstance(zones, dict) else None
    if zone is None:
        error("missing_zone_assignment", f"Zona assegnata inesistente: {zone_id}", "docs/world_zones.json")
    elif mob_id not in (zone.get("assigned_mobs") or []):
        error("missing_zone_assignment", f"Il mob #{mob_id} non e stato assegnato alla zona {zone_id}", "docs/world_zones.json")
    elif zone.get("is_safe_zone"):
        error("safe_zone_mob", f"Zona sicura {zone_id} non puo contenere mostri", "docs/world_zones.json")

    drops = catalog.load_drops(ws)
    if not drops.get("tables", {}).get(f"mob_{mob_id}"):
        error("missing_drop_table", f"Il mob #{mob_id} non ha una loot table", "docs/drops.json")

    js_ok = True
    if server_module and (root / server_module).exists():
        try:
            result = subprocess.run(
                ["node", "--check", str(root / server_module)],
                cwd=str(root), capture_output=True, text=True, timeout=30,
                encoding="utf-8", errors="replace",
            )
            js_ok = result.returncode == 0
            if not js_ok:
                error("js_syntax", f"Modulo server non valido: {(result.stderr or '').strip()[:200]}", str(server_module))
        except Exception as exc:
            error("js_syntax", f"Impossibile validare {server_module}: {exc}", str(server_module))

    return findings


def _balanced_brackets(source: str) -> bool:
    """Very small bracket balance check that ignores strings and comments."""
    depth_curly = depth_paren = depth_square = 0
    in_string = False
    escape = False
    quote = ""
    in_line_comment = False
    index = 0
    while index < len(source):
        char = source[index]
        nxt = source[index + 1] if index + 1 < len(source) else ""
        if in_line_comment:
            if char == "\n":
                in_line_comment = False
            index += 1
            continue
        if in_string:
            if escape:
                escape = False
            elif char == "\\":
                escape = True
            elif char == quote:
                in_string = False
            index += 1
            continue
        if char == "#":
            in_line_comment = True
            index += 1
            continue
        if char in ('"', "'"):
            in_string = True
            quote = char
            index += 1
            continue
        if char == "{":
            depth_curly += 1
        elif char == "}":
            depth_curly -= 1
        elif char == "(":
            depth_paren += 1
        elif char == ")":
            depth_paren -= 1
        elif char == "[":
            depth_square += 1
        elif char == "]":
            depth_square -= 1
        if min(depth_curly, depth_paren, depth_square) < 0:
            return False
        index += 1
    return depth_curly == 0 and depth_paren == 0 and depth_square == 0
