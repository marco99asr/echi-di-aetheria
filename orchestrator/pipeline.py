"""
Multi-Agent Sequential Pipeline (Waterfall / Agile).
Coordinates the 5 macro phases defined in the architecture specification.
"""
import os
import json
import logging
from typing import Dict, Any, Optional
from .ollama_client import OllamaClient
from .config import OrchestratorConfig
from .agents import (
    GameDesignerAgent,
    ArchitectAgent,
    ServerDevAgent,
    ClientDevAgent,
    AssetArtistAgent,
    QAAgent
)

logger = logging.getLogger("Pipeline")

class DevelopmentPipeline:
    def __init__(self, config: Optional[OrchestratorConfig] = None):
        self.config = config or OrchestratorConfig()
        self.client = OllamaClient(
            base_url=self.config.ollama_base_url,
            default_model=self.config.default_model,
            timeout=self.config.timeout_seconds
        )
        self.game_designer = GameDesignerAgent(self.client)
        self.architect = ArchitectAgent(self.client)
        self.server_dev = ServerDevAgent(self.client, model=self.config.coder_model)
        self.client_dev = ClientDevAgent(self.client, model=self.config.coder_model)
        self.asset_artist = AssetArtistAgent(self.client)
        self.qa_engineer = QAAgent(self.client)

    def run_phase_1_vision(self) -> str:
        """Phase 1: Generates/Validates Master Game Design Document."""
        print("\n[FASE 1 - VISIONE & GAME DESIGN] Esecuzione Game Designer...")
        prompt = (
            "Verifica la consistenza delle regole di combattimento, mobbing con Cleave e Monoliti della Calamità per il Vertical Slice di 'Echi di Aetheria'. "
            "Assicurati che la formula del danno, dei colpi critici (2x), trafiggenti e delle ondate difensive sia coerente con docs/GDD.md."
        )
        return self.game_designer.run(prompt)

    def run_phase_2_specs(self) -> str:
        """Phase 2: Verifies Network Specs & DB Schema."""
        print("\n[FASE 2 - SPECIFICHE TECNICHE] Esecuzione Software Architect & DBA...")
        prompt = (
            "Revisiona NETWORK_SPEC.json e la persistenza dati. Assicurati che ogni azione del client Godot (muovi, target, attacca, raccogli) "
            "abbia il rispettivo pacchetto autoritativo lato server Node.js."
        )
        return self.architect.run(prompt)

    def run_phase_3_core(self) -> Dict[str, str]:
        """Phase 3: Code development coordination."""
        print("\n[FASE 3 - SVILUPPO CORE] Esecuzione Server Dev (Node.js) & Client Dev (Godot 4)...")
        server_res = self.server_dev.run("Analizza i pacchetti C2S_ATTACK e S2C_SPAWN_WAVE per l'assedio al Monolito della Calamità nel server Node.js autoritativo.")
        client_res = self.client_dev.run("Analizza l'implementazione del raycast per il Tab-Targeting e il fendente Cleave in GDScript per Godot 4.")
        return {"server": server_res, "client": client_res}

    def run_phase_4_assets(self) -> str:
        """Phase 4: Asset pipeline generation."""
        print("\n[FASE 4 - ASSET & PIPELINE GRAFICA] Esecuzione Asset Artist...")
        prompt = (
            "Genera i parametri e i prompt ComfyUI e Trellis/Hunyuan per l'oggetto 'Lama Mezzaluna d'Argento' e il mostro 'Segugio d'Ombra' "
            "secondo STYLE_BIBLE.json."
        )
        return self.asset_artist.run(prompt)

    def run_phase_5_verification(self) -> str:
        """Phase 5: Automated QA test plan & execution."""
        print("\n[FASE 5 - VERIFICA & QA] Esecuzione QA Tester...")
        prompt = (
            "Definisci i test case per verificare che due client connessi al server Node.js vedano lo stesso Monolito della Calamità "
            "e ricevano l'evento di ondata mostri al 75% di HP."
        )
        return self.qa_engineer.run(prompt)
