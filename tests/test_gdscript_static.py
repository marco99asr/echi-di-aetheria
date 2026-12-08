"""Static safety checks for Godot 4 GDScript files under game_client/."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
CLIENT_DIR = ROOT / "game_client"
SCRIPTS_DIR = CLIENT_DIR / "scripts"
SRC_DIR = CLIENT_DIR / "src"
NETWORK_MANAGER = SCRIPTS_DIR / "NetworkManager.gd"

NODE_OBJECT_NAMES = {
    "gm",
    "self",
    "child",
    "node",
    "chosen",
    "target",
    "current_target",
    "nearest_drop",
    "local_player",
    "world",
    "other",
    "p",
    "weapon",
    "t",
    "t_node",
    "caster_node",
}


def _iter_gd_files():
    files = list(SCRIPTS_DIR.rglob("*.gd"))
    if SRC_DIR.exists():
        files.extend(SRC_DIR.rglob("*.gd"))
    return sorted(files)


def test_no_two_arg_get_on_node_objects():
    """In Godot 4, Object.get(property) takes at most 1 argument (unlike Dictionary.get)."""
    pattern = re.compile(r"\b([A-Za-z_][A-Za-z0-9_]*)\.get\(\s*[^,)]+\s*,")
    violations = []
    for gd_file in _iter_gd_files():
        for lineno, line in enumerate(gd_file.read_text(encoding="utf-8").splitlines(), start=1):
            stripped = line.split("#", 1)[0]
            for match in pattern.finditer(stripped):
                receiver = match.group(1)
                if receiver in NODE_OBJECT_NAMES:
                    violations.append(f"{gd_file.relative_to(ROOT)}:{lineno}: {line.strip()}")
    assert not violations, "Two-arg Object.get() calls found:\n" + "\n".join(violations)


def test_no_untyped_get_node_or_null_visible_assignment():
    """Ensure `var x := get_node_or_null(...)` is cast before accessing `.visible`."""
    decl_re = re.compile(r"var\s+([A-Za-z_][A-Za-z0-9_]*)\s*:=\s*get_node_or_null\([^)]+\)\s*$")
    violations = []
    for gd_file in _iter_gd_files():
        lines = gd_file.read_text(encoding="utf-8").splitlines()
        for idx, line in enumerate(lines):
            m = decl_re.search(line.split("#", 1)[0])
            if not m:
                continue
            var_name = m.group(1)
            window = "\n".join(lines[idx + 1 : idx + 6])
            if re.search(rf"\b{re.escape(var_name)}\.visible\b", window):
                violations.append(f"{gd_file.relative_to(ROOT)}:{idx + 1}: {line.strip()}")
    assert not violations, "Unsafe `.visible` on `Node` from `get_node_or_null()`:\n" + "\n".join(violations)


def test_network_manager_signal_and_method_contract():
    """Every `network.<signal>.connect(...)` and `network.<method>(...)` must exist on NetworkManager."""
    nm_src = NETWORK_MANAGER.read_text(encoding="utf-8")
    declared_signals = set(re.findall(r"^\s*signal\s+([A-Za-z_][A-Za-z0-9_]*)", nm_src, flags=re.MULTILINE))
    declared_methods = set(re.findall(r"^\s*func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", nm_src, flags=re.MULTILINE))

    sig_call_re = re.compile(r"\bnetwork\.([A-Za-z_][A-Za-z0-9_]*)\.connect\(")
    meth_call_re = re.compile(r"\bnetwork\.([A-Za-z_][A-Za-z0-9_]*)\s*\(")

    missing_signals = []
    missing_methods = []
    for gd_file in _iter_gd_files():
        if gd_file == NETWORK_MANAGER:
            continue
        for lineno, line in enumerate(gd_file.read_text(encoding="utf-8").splitlines(), start=1):
            code = line.split("#", 1)[0]
            for m in sig_call_re.finditer(code):
                sig = m.group(1)
                if sig not in declared_signals:
                    missing_signals.append(f"{gd_file.relative_to(ROOT)}:{lineno}: missing signal `{sig}`")
            for m in meth_call_re.finditer(code):
                meth = m.group(1)
                if meth not in declared_methods:
                    missing_methods.append(f"{gd_file.relative_to(ROOT)}:{lineno}: missing method `{meth}`")

    assert not missing_signals, "Broken NetworkManager signals:\n" + "\n".join(missing_signals)
    assert not missing_methods, "Broken NetworkManager methods:\n" + "\n".join(missing_methods)


def test_four_skills_wired_in_client_hud_and_controls():
    """All 4 active skills must be bound in PlayerController and displayed in UIManager."""
    pc_src = (SCRIPTS_DIR / "PlayerController.gd").read_text(encoding="utf-8")
    ui_src = (SCRIPTS_DIR / "UIManager.gd").read_text(encoding="utf-8")
    for key in ("KEY_1", "KEY_2", "KEY_3", "KEY_4"):
        assert key in pc_src, f"{key} missing from PlayerController.gd"
    assert "[1, 2, 3, 4]" in ui_src, "SkillBar in UIManager.gd must expose all 4 skills"
