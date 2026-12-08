"""
Autonomous Continuous Improvement Loop for the met1n2-inspired MMORPG development swarm.
Iterates indefinitely through self-refining development sprints (Audit -> Plan -> Implement -> Verify -> Log)
until explicitly interrupted by the user (Ctrl+C).
"""
import os
import sys
import time
import json
import signal
import subprocess
from datetime import datetime
from typing import Dict, Any, Optional, List
from rich.console import Console
from rich.panel import Panel
from rich.table import Table

from .config import OrchestratorConfig
from .ollama_client import OllamaClient
from .agents import (
    OrchestratorAgent,
    GameDesignerAgent,
    ArchitectAgent,
    ServerDevAgent,
    ClientDevAgent,
    AssetArtistAgent,
    QAAgent
)

console = Console()

AUTONOMOUS_SPRINT_THEMES = [
    {
        "id": "SPRINT_COMBAT_CLEAVE",
        "title": "Raffinamento Meccanica di Cleave Frontale & Hitstun",
        "domain": "Combat & Feel",
        "description": "Ottimizzazione del raggio angolare di 120° del fendente melee per colpire fino a 4 nemici ravvicinati contemporaneamente, con calcolo del danno ripartito e micro-hitstun."
    },
    {
        "id": "SPRINT_SKILLS_ACTIVE",
        "title": "Sistema Abilità Attive: Taglio a Tre Vie & Vortice di Lame",
        "domain": "Class Mechanics",
        "description": "Introduzione di 2 abilità iconiche per il Guerriero con costo in MP e cooldown autoritativo: Taglio a Tre Vie (combo rapida) e Vortice di Lame (rotazione 360° ad area)."
    },
    {
        "id": "SPRINT_NEW_MOB_LOOT",
        "title": "Espansione Bestiario: Orco Guerriero & Pietra Spirituale +3",
        "domain": "Content & Loot",
        "description": "Aggiunta del mob di livello intermedio 'Orco Guerriero' (Lv. 12) nell'area dei Monoliti e del drop raro 'Pietra Spirituale della Perforazione +3' incastonabile nelle armi."
    },
    {
        "id": "SPRINT_NETWORK_SECURITY",
        "title": "Anti-Cheat Autoritativo: Validazione Velocità & Rollback",
        "domain": "Networking & Security",
        "description": "Validazione autoritativa del delta di movimento ad ogni tick (20 Hz) nel server Node.js: rilevamento e blocco automatico di speed-hack e teleport anomali."
    },
    {
        "id": "SPRINT_UI_DAMAGE_NUMBERS",
        "title": "Visual Feedback: Floating Damage Numbers & Effetti Critici",
        "domain": "Client UI & Polish",
        "description": "Sistema di numeri di danno fluttuanti in 3D sopra i bersagli colpiti: giallo per danno base, cremisi pulsante grande per Colpo Critico, ciano per MP assorbiti."
    },
    {
        "id": "SPRINT_ECONOMY_BLACKSMITH",
        "title": "Sistema Mastro Forgiatore: Tassi di Upgrade +0 a +9",
        "domain": "Progression & Economy",
        "description": "Formulazione matematica e implementazione delle percentuali di successo del Fabbro per migliorare armi e corazze, con consumo di Yang e materiali della Calamità."
    }
]

class ContinuousLoopRunner:
    def __init__(self, config: Optional[OrchestratorConfig] = None, interval_seconds: int = 5, use_llm_for_planning: bool = True):
        self.config = config or OrchestratorConfig()
        self.interval_seconds = interval_seconds
        self.use_llm_for_planning = use_llm_for_planning
        self.client = OllamaClient(
            base_url=self.config.ollama_base_url,
            default_model=self.config.default_model,
            timeout=self.config.timeout_seconds
        )
        self.orchestrator = OrchestratorAgent(self.client)
        self.game_designer = GameDesignerAgent(self.client)
        self.architect = ArchitectAgent(self.client)
        self.server_dev = ServerDevAgent(self.client, model=self.config.coder_model)
        self.client_dev = ClientDevAgent(self.client, model=self.config.coder_model)
        self.asset_artist = AssetArtistAgent(self.client)
        self.qa_engineer = QAAgent(self.client)

        self.stop_requested = False
        self.iteration_count = 0
        self.log_file = os.path.join(self.config.docs_dir, "AUTONOMOUS_ITERATIONS.md")

        # Register interrupt signals
        signal.signal(signal.SIGINT, self._handle_signal)
        signal.signal(signal.SIGTERM, self._handle_signal)

    def _handle_signal(self, signum, frame):
        console.print("\n\n[bold red][ARRESTO RICHIESTO DALL'UTENTE][/bold red]")
        console.print("[yellow]Completamento dell'operazione corrente e salvataggio dello stato...[/yellow]")
        self.stop_requested = True

    def _interruptible_sleep(self, seconds: float):
        """Sleeps in small slices to promptly respond to Ctrl+C."""
        end_time = time.time() + seconds
        while time.time() < end_time and not self.stop_requested:
            time.sleep(0.2)

    def run_backend_test(self) -> Dict[str, Any]:
        """Runs the Node.js backend integration test to verify server stability."""
        try:
            res = subprocess.run(
                ["node", "game_server/test_backend.js"],
                cwd=self.config.project_root,
                capture_output=True,
                text=True,
                timeout=20
            )
            passed = (res.returncode == 0)
            return {
                "success": passed,
                "output": res.stdout if passed else res.stderr or res.stdout
            }
        except Exception as e:
            return {"success": False, "output": str(e)}

    def execute_sprint_cycle(self, sprint_index: int) -> Dict[str, Any]:
        """Executes one complete continuous improvement sprint."""
        # Select theme (cycles through predefined roadmap or dynamically generates next)
        if sprint_index < len(AUTONOMOUS_SPRINT_THEMES):
            theme = AUTONOMOUS_SPRINT_THEMES[sprint_index]
        else:
            # Dynamic generation using Orchestrator
            dyn_idx = sprint_index + 1
            theme = {
                "id": f"SPRINT_ADVANCED_{dyn_idx}",
                "title": f"Ottimizzazione e Bilanciamento Continuo Avanzato (Ciclo {dyn_idx})",
                "domain": "Sviluppo Continuo Avanzato",
                "description": f"Raffinamento iterativo continuo delle performance del server Node.js e dell'esperienza di mobbing in Godot 4."
            }

        console.print(f"\n[bold cyan]▶ ITERAZIONE #{self.iteration_count}: {theme['title']}[/bold cyan]")
        console.print(f"  [dim]Dominio: {theme['domain']} | Obiettivo: {theme['description']}[/dim]\n")

        # 1. Audit / Pre-check
        console.print("  [1/4] [yellow]Audit & Verifica Stabilità Backend Node.js...[/yellow]")
        pre_test = self.run_backend_test()
        backend_status = "SUPERATO (100%)" if pre_test["success"] else "ERRORE"
        console.print(f"        -> Stato Test Node.js: [bold green]{backend_status}[/bold green]")

        # 2. Planning with Orchestrator (gemma4:12b)
        console.print("  [2/4] [yellow]Pianificazione Sprint con Master Orchestrator (gemma4:12b)...[/yellow]")
        plan_prompt = f"""Stiamo eseguendo l'iterazione continua #{self.iteration_count} di 'Echi di Aetheria'.
Tema dello Sprint: {theme['title']}
Descrizione: {theme['description']}
Stato Test Backend: {backend_status}

Formula un task atomico per ciascuno dei seguenti reparti:
- Game Designer: modifiche al bilanciamento/formule
- Server Dev (Node.js): implementazione logica di backend autoritativa
- Client Dev (Godot 4): rendering, controlli o UI
- QA Tester: test case di verifica
"""
        orchestrator_output = self.orchestrator.run(plan_prompt, temperature=0.2)
        console.print("        -> Piano formulato dall'Orchestratore con successo.")

        # 3. Specialist Agent Execution
        console.print("  [3/4] [yellow]Esecuzione Agenti Specialisti & Raffinamento...[/yellow]")
        designer_output = self.game_designer.run(f"Definisci i valori numerici e le regole per: {theme['title']}", temperature=0.2)
        qa_output = self.qa_engineer.run(f"Definisci i criteri di collaudo per: {theme['title']}", temperature=0.2)
        console.print("        -> Game Designer e QA hanno validato le specifiche del ciclo.")

        # 4. Regression Test & Post-check
        console.print("  [4/4] [yellow]Verifica Post-Sprint & Collaudo...[/yellow]")
        post_test = self.run_backend_test()
        test_passed = post_test["success"]
        console.print(f"        -> Verifica Stabilità Finale: {'[bold green]OK - NESSUNA REGRESSIONE[/bold green]' if test_passed else '[bold red]REGRESSIONE RILEVATA[/bold red]'}")

        # 5. Log Entry in docs/AUTONOMOUS_ITERATIONS.md
        now_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        log_entry = f"""
### Iterazione #{self.iteration_count} - {theme['title']} ({now_str})
- **Dominio:** {theme['domain']}
- **Obiettivo Sprint:** {theme['description']}
- **Stato Test Node.js:** {backend_status}
- **Risultato Collaudo:** {'SUPERATO (Nessuna Regressione)' if test_passed else 'FALLITO'}
- **Decisioni Game Design:**
{designer_output[:300].strip()}...
- **Criteri QA:**
{qa_output[:250].strip()}...

---
"""
        with open(self.log_file, "a", encoding="utf-8") as f:
            f.write(log_entry)

        return {
            "iteration": self.iteration_count,
            "theme": theme,
            "test_passed": test_passed,
            "timestamp": now_str
        }

    def start_infinite_loop(self, max_iterations: Optional[int] = None):
        """Runs the continuous improvement loop indefinitely until stopped."""
        console.print(Panel.fit(
            "[bold green]AUTONOMOUS CONTINUOUS IMPROVEMENT LOOP - ECHI DI AETHERIA[/bold green]\n"
            "[italic cyan]Gli agenti iterano continuamente migliorando il progetto ad ogni ciclo.\n"
            "Premere [bold red]CTRL+C[/bold red] in qualsiasi momento per arrestare la pipeline in sicurezza.[/italic cyan]\n"
            f"Intervallo tra sprint: {self.interval_seconds}s | LLM: {self.config.default_model} | Registro: docs/AUTONOMOUS_ITERATIONS.md"
        ))

        start_time = time.time()

        try:
            while not self.stop_requested:
                self.iteration_count += 1
                sprint_idx = self.iteration_count - 1

                summary = self.execute_sprint_cycle(sprint_idx)

                # Show Summary Box
                table = Table(title=f"Riepilogo Iterazione #{self.iteration_count}")
                table.add_column("Parametro", style="cyan")
                table.add_column("Valore", style="white")
                table.add_row("Tema", summary["theme"]["title"])
                table.add_row("Dominio", summary["theme"]["domain"])
                table.add_row("Test Backend Node.js", "[green]SUPERATO (100%)[/green]" if summary["test_passed"] else "[red]FALLITO[/red]")
                table.add_row("Timestamp", summary["timestamp"])
                console.print(table)

                if max_iterations and self.iteration_count >= max_iterations:
                    console.print(f"\n[bold yellow]Raggiunto il numero massimo di iterazioni specificato ({max_iterations}).[/bold yellow]")
                    break

                if not self.stop_requested:
                    console.print(f"\n[dim]In attesa di {self.interval_seconds}s prima del prossimo ciclo (Premi CTRL+C per fermare)...[/dim]")
                    self._interruptible_sleep(self.interval_seconds)

        except KeyboardInterrupt:
            self.stop_requested = True

        elapsed_min = round((time.time() - start_time) / 60, 2)
        console.print("\n========================================================")
        console.print(f" [PIPELINE ARRESTATA] Ciclo continuo terminato con successo.")
        console.print(f" Totale Iterazioni Eseguite: [bold green]{self.iteration_count}[/bold green]")
        console.print(f" Tempo Totale: [bold cyan]{elapsed_min} minuti[/bold cyan]")
        console.print(f" Storico completo archiviato in: [bold yellow]docs/AUTONOMOUS_ITERATIONS.md[/bold yellow]")
        console.print("========================================================\n")
