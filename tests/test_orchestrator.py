"""
Tests the Multi-Agent Orchestrator logic.
"""
import pytest
from orchestrator.config import OrchestratorConfig
from orchestrator.ollama_client import OllamaClient
from orchestrator.agents import OrchestratorAgent

def test_orchestrator_initialization():
    config = OrchestratorConfig()
    client = OllamaClient(
        base_url=config.ollama_base_url,
        default_model=config.default_model,
        offline=True,
    )
    orchestrator = OrchestratorAgent(client)
    assert orchestrator.name == "Orchestrator"
    assert orchestrator.role == "Project Manager & Master Router"

def test_triage_decomposition_structure():
    config = OrchestratorConfig()
    client = OllamaClient(
        base_url=config.ollama_base_url,
        default_model=config.default_model,
        offline=True,
    )
    orchestrator = OrchestratorAgent(client)
    
    test_notes = (
        "1. Il tab-target non aggancia il Cane Selvaggio.\n"
        "2. La texture della roccia Metin del Dolore e troppo scura.\n"
        "3. Aggiungere il calcolo dei critici nel server."
    )
    result = orchestrator.triage_weekly_notes(test_notes)
    assert "markdown_report" in result
    assert len(result["markdown_report"]) > 0
