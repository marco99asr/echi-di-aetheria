"""
Specialized Agent implementations for the Metin Clone development swarm.
"""
import json
import logging
from typing import Dict, Any, List, Optional
from . import structured
from .ollama_client import OllamaClient
from .config import OrchestratorConfig
from .prompt_templates import (
    ORCHESTRATOR_SYSTEM_PROMPT,
    GAME_DESIGNER_SYSTEM_PROMPT,
    ARCHITECT_DBA_SYSTEM_PROMPT,
    SERVER_DEV_SYSTEM_PROMPT,
    CLIENT_DEV_SYSTEM_PROMPT,
    ASSET_ARTIST_SYSTEM_PROMPT,
    QA_ENGINEER_SYSTEM_PROMPT,
    ARTIST_2D_SYSTEM_PROMPT,
    ARTIST_3D_SYSTEM_PROMPT,
    INTEGRATOR_SYSTEM_PROMPT,
    UX_DESIGNER_SYSTEM_PROMPT,
    BUG_HUNTER_SYSTEM_PROMPT
)

logger = logging.getLogger("Agents")

class BaseAgent:
    def __init__(self, name: str, role: str, system_prompt: str, client: OllamaClient, model: Optional[str] = None):
        self.name = name
        self.role = role
        self.system_prompt = system_prompt
        self.client = client
        self.model = model or client.default_model

    def run(self, user_prompt: str, temperature: float = 0.3) -> str:
        logger.info(f"Agent [{self.name} - {self.role}] running with model '{self.model}'...")
        return self.client.chat(self.system_prompt, user_prompt, model=self.model, temperature=temperature)

    def run_json(
        self,
        user_prompt: str,
        schema: Optional[Dict[str, Any]] = None,
        temperature: float = 0.2,
        retries: int = 1,
    ) -> Optional[Dict[str, Any]]:
        """Runs the agent and returns a schema-validated JSON object."""
        logger.info(f"Agent [{self.name}] JSON task with model '{self.model}'...")
        return self.client.chat_json(
            self.system_prompt,
            user_prompt,
            schema=schema,
            model=self.model,
            temperature=temperature,
            retries=retries,
        )


class OrchestratorAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__(
            name="Orchestrator",
            role="Project Manager & Master Router",
            system_prompt=ORCHESTRATOR_SYSTEM_PROMPT,
            client=client,
            model=model
        )

    def triage_weekly_notes(self, raw_notes: str) -> Dict[str, Any]:
        """Processes raw user notes and produces a structured sprint plan."""
        prompt = f"""Ecco la lista grezza di problemi, bug e desiderata segnalati dall'utente umano:

{raw_notes}

Analizza i punti, scomponili nei reparti tecnici competenti, stabilisci le priorità (BLOCCANTE, MEDIO, BASSO) e genera il Piano di Intervento Settimanale con il relativo blocco JSON.
"""
        response_text = self.run(prompt)

        # Extract JSON block if present (robust against markdown/prose).
        parsed_json = structured.extract_json_object(response_text)
        if parsed_json is None:
            logger.warning("Impossibile estrarre un JSON valido dal triage dell'orchestratore.")

        return {
            "markdown_report": response_text,
            "structured_tasks": parsed_json
        }


class GameDesignerAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("GameDesigner", "Lead Game Designer", GAME_DESIGNER_SYSTEM_PROMPT, client, model)


class ArchitectAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("Architect", "Lead Architect & DBA", ARCHITECT_DBA_SYSTEM_PROMPT, client, model)


class ServerDevAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("ServerDev", "Server Developer", SERVER_DEV_SYSTEM_PROMPT, client, model)


class ClientDevAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("ClientDev", "Client Developer", CLIENT_DEV_SYSTEM_PROMPT, client, model)


class AssetArtistAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("AssetArtist", "Technical Artist & Asset Pipeline Director", ASSET_ARTIST_SYSTEM_PROMPT, client, model)


class QAAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("QAEval", "QA & Automation Engineer", QA_ENGINEER_SYSTEM_PROMPT, client, model)


class Artist2DAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("Artist2D", "Grafico 2D - Concept & UI Icon Artist", ARTIST_2D_SYSTEM_PROMPT, client, model)


class Artist3DAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("Artist3D", "Grafico 3D - 3D Modeler & Mesh Technical Artist", ARTIST_3D_SYSTEM_PROMPT, client, model)


class LeadIntegratorAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("Integrator", "Lead System Integrator (Server + Client + World)", INTEGRATOR_SYSTEM_PROMPT, client, model)


class UXDesignerAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("UXDesigner", "Lead UX/UI & World Layout Designer", UX_DESIGNER_SYSTEM_PROMPT, client, model)


class BugHunterAgent(BaseAgent):
    def __init__(self, client: OllamaClient, model: Optional[str] = None):
        super().__init__("BugHunter", "Autonomous Bug Hunter & Self-Healing Debugger", BUG_HUNTER_SYSTEM_PROMPT, client, model)


