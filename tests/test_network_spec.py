"""
Validates network packet opcodes and structure against docs/NETWORK_SPEC.json.
"""
import os
import json
import pytest
from game_server.server import OPCODES

def test_network_spec_integrity():
    spec_path = os.path.join(os.path.dirname(__file__), "..", "docs", "NETWORK_SPEC.json")
    assert os.path.exists(spec_path)

    with open(spec_path, "r", encoding="utf-8") as f:
        spec = json.load(f)

    spec_opcodes = spec.get("opcodes", {})
    # Verify server OPCODES match spec OPCODES
    for name, code in OPCODES.items():
        assert name in spec_opcodes, f"Opcode {name} missing in NETWORK_SPEC.json"
        assert spec_opcodes[name] == code, f"Opcode value mismatch for {name}: {code} vs {spec_opcodes[name]}"
