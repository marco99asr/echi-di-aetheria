"""
Weekly Triage Workflow.
Implements the exact user flow requested in the specification:
User provides raw notes -> Orchestrator decomposes -> Tasks are assigned to specialist agents.
"""
import sys
import json
import logging
from typing import Dict, Any, Optional
from .ollama_client import OllamaClient
from .config import OrchestratorConfig
from .agents import (
    OrchestratorAgent,
    GameDesignerAgent,
    ArchitectAgent,
    ServerDevAgent,
    ClientDevAgent,
    AssetArtistAgent,
    QAAgent
)

logger = logging.getLogger("WeeklyTriage")

class WeeklyTriageRunner:
    def __init__(self, config: Optional[OrchestratorConfig] = None):
        self.config = config or OrchestratorConfig()
        self.client = OllamaClient(
            base_url=self.config.ollama_base_url,
            default_model=self.config.default_model,
            timeout=self.config.timeout_seconds
        )
        self.orchestrator = OrchestratorAgent(self.client)
        self.agents = {
            "Client Developer": ClientDevAgent(self.client, model=self.config.coder_model),
            "Server Developer": ServerDevAgent(self.client, model=self.config.coder_model),
            "Game Designer": GameDesignerAgent(self.client),
            "Database Administrator": ArchitectAgent(self.client),
            "2D Artist": AssetArtistAgent(self.client),
            "3D Artist": AssetArtistAgent(self.client),
            "QA Tester": QAAgent(self.client)
        }

    def run_triage(self, raw_notes: str, execute_tasks: bool = False) -> Dict[str, Any]:
        """Runs the triage process on user notes."""
        print("\n========================================================")
        print(" [ORCHESTRATOR] Avvio Triage Settimanale del Progetto...")
        print("========================================================\n")
        print(f"Modello LLM in uso: {self.config.default_model}")
        print(f"Server Ollama: {self.config.ollama_base_url} (Connesso: {self.client.is_connected})\n")
        print(f"--- NOTE GREZZE RICEVUTE DALL'UTENTE ---\n{raw_notes.strip()}\n")
        
        result = self.orchestrator.triage_weekly_notes(raw_notes)
        markdown_plan = result["markdown_report"]
        tasks_data = result["structured_tasks"]

        print("\n--- PIANO DI INTERVENTO GENERATO DALL'ORCHESTRATORE ---\n")
        print(markdown_plan)

        task_execution_results = []
        if execute_tasks and tasks_data and "tasks" in tasks_data:
            print("\n========================================================")
            print(" [DISPATCH] Inoltro dei task agli agenti specialisti...")
            print("========================================================\n")
            for task in tasks_data["tasks"]:
                agent_role = task.get("target_agent")
                priority = task.get("priority", "MEDIO")
                title = task.get("title", "")
                instructions = task.get("instructions", "")
                
                print(f"\n--> Assegnazione a [{agent_role}] (Priorita: {priority}): {title}")
                agent = self.agents.get(agent_role)
                if agent:
                    agent_prompt = f"Hai ricevuto il seguente task dal Project Manager:\n\nTitolo: {title}\nPriorita: {priority}\nIstruzioni: {instructions}\n\nFornisci la soluzione tecnica dettagliata o il codice/modifica necessaria."
                    agent_output = agent.run(agent_prompt)
                    task_execution_results.append({
                        "task_id": task.get("id"),
                        "agent": agent_role,
                        "title": title,
                        "output": agent_output
                    })
                    print(f"    [OK] Agente [{agent_role}] ha completato l'elaborazione.")
                else:
                    print(f"    [ATTENZIONE] Nessun agente registrato per il ruolo: {agent_role}")

        return {
            "orchestrator_report": markdown_plan,
            "tasks": tasks_data,
            "execution_results": task_execution_results
        }
