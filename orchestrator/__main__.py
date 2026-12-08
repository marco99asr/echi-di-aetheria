"""
Run the orchestrator:

    python run_orchestrator.py --status
    python run_orchestrator.py --audit
    python run_orchestrator.py --plan
    python run_orchestrator.py --triage "1. Bug..."
    python run_orchestrator.py --pipeline

Default model: gemma4:12b (override with --model or OLLAMA_MODEL).
"""
from __future__ import annotations

import argparse
import os
import sys

# Ensure UTF-8 console output on Windows (the studio prints box-drawing chars).
for _stream in (sys.stdout, sys.stderr):
    try:
        _stream.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass

# Ensure project root is importable when invoked as a script.
root_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
if root_dir not in sys.path:
    sys.path.insert(0, root_dir)

from orchestrator.config import OrchestratorConfig
from orchestrator.ollama_client import DEFAULT_MODEL, OllamaClient
from orchestrator.quality_gates import ProjectAuditor
from orchestrator.roadmap import Roadmap
from orchestrator.workspace import Workspace


def _build_config(args) -> OrchestratorConfig:
    config = OrchestratorConfig()
    if args.model:
        config.default_model = args.model
        config.coder_model = args.model
    if args.offline:
        config.offline = True
    if args.no_parallel:
        config.parallel_agents = False
    if args.max_failures is not None:
        config.max_sprint_failures = args.max_failures
    if args.min_score is not None:
        config.min_audit_score = args.min_score
    if args.pull_model:
        config.auto_pull_model = True
    return config


def _print_status(config: OrchestratorConfig) -> int:
    client = OllamaClient(
        base_url=config.ollama_base_url,
        default_model=config.default_model,
        timeout=config.timeout_seconds,
        offline=config.offline,
    )
    workspace = Workspace(config.project_root, config.state_dir)
    auditor = ProjectAuditor(config, workspace)
    roadmap = Roadmap(workspace)

    print("\n=== STATUS ORCHESTRATORE - ECHI DI AETHERIA ===")
    print(f"Ollama: {config.ollama_base_url} | Connesso: {'SI' if client.is_connected else 'NO'}")
    print(f"Modello orchestratore: {config.default_model}")
    print(f"Modello coder: {config.coder_model}")
    print(client.model_diagnostic(config.default_model))
    installed = client.list_models()
    print(f"Modelli installati: {', '.join(installed) if installed else 'nessuno'}")
    if config.default_model not in installed and installed:
        print(f"  -> Per installare il modello richiesto: ollama pull {config.default_model}")
    print(f"Client LLM: {client.describe()}")

    report = auditor.audit(runtime=False)
    stats = roadmap.stats()
    print("\n--- Progetto ---")
    print(f"Roadmap: {stats.completed}/{stats.total} completati | {stats.open} aperti | {stats.blocked} bloccati | {stats.epics} epiche")
    print(f"Audit: score {report.score}/100 | errori {len(report.errors)} | warning {len(report.warnings)}")
    for finding in report.errors[:8]:
        print(f"  [ERRORE] {finding.code}: {finding.message}")
    for finding in report.warnings[:5]:
        print(f"  [WARN]   {finding.code}: {finding.message}")
    print("\nSuggerimento: esegui `python run_orchestrator.py --audit` per il report completo.\n")
    return 0


def _print_audit(config: OrchestratorConfig, runtime: bool, markdown: bool) -> int:
    workspace = Workspace(config.project_root, config.state_dir)
    auditor = ProjectAuditor(config, workspace)
    report = auditor.audit(runtime=runtime)
    ok, reasons = report.gate(config.min_audit_score)

    if markdown:
        print(report.to_markdown())
    else:
        print("\n=== AUDIT QUALITA PROGETTO ===")
        print(f"Playability score: {report.score}/100 (soglia {config.min_audit_score})")
        print(f"Errori: {len(report.errors)} | Warning: {len(report.warnings)}")
        print("\nDefinition of Done:")
        for label, done in report.checks.items():
            print(f"  {'[x]' if done else '[ ]'} {label}")
        if report.gaps:
            print("\nGap:")
            for gap in report.gaps:
                print(f"  - {gap}")
        if report.errors:
            print("\nErrori:")
            for finding in report.errors:
                location = f" ({finding.location})" if finding.location else ""
                print(f"  - [{finding.code}] {finding.message}{location}")
        if report.warnings:
            print("\nWarning:")
            for finding in report.warnings[:20]:
                print(f"  - [{finding.code}] {finding.message}")
        print(f"\nEsito gate: {'SUPERATO' if ok else 'FALLITO'}")
        for reason in reasons:
            print(f"  - {reason}")
        print()
    return 0 if ok else 1


def _print_plan(config: OrchestratorConfig) -> int:
    workspace = Workspace(config.project_root, config.state_dir)
    auditor = ProjectAuditor(config, workspace)
    roadmap = Roadmap(workspace)
    report = auditor.audit(runtime=False)
    stats = roadmap.stats()

    print("\n=== PIANO DI SVILUPPO (goal-driven) ===")
    print(f"Playability: {report.score}/100 | Errori: {len(report.errors)} | Gap DoD: {len(report.gaps)}")
    print(f"Roadmap: {stats.completed}/{stats.total} completati, {stats.blocked} bloccati")
    print("\nProssimi task previsti:")
    retryable = roadmap.retryable()
    if retryable:
        print(f"  1. [RETRY] {retryable[0].id} {retryable[0].title}")
    if report.errors:
        print("  2. [REMEDIATION] Correggere i quality gate falliti:")
        for finding in report.errors[:5]:
            print(f"       - [{finding.code}] {finding.message}")
    if report.gaps:
        print("  3. [VERTICAL SLICE] Gap di gameplay:")
        for gap in report.gaps[:5]:
            print(f"       - {gap}")
    task = roadmap.next_open()
    if task:
        print(f"  4. [ROADMAP] {task.id} {task.title} ({task.epic})")
    print()
    return 0


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Echi di Aetheria - Autonomous met1n2-style Game Studio (default model: gemma4:12b)"
    )
    parser.add_argument("--pipeline", "--studio", "--continuous", "-p", "-c", action="store_true",
                        help="Avvia la pipeline multi-agente in ciclo (default)")
    parser.add_argument("--once", action="store_true", help="Esegui un singolo sprint e termina")
    parser.add_argument("--interval", type=int, default=3, help="Secondi tra sprint (default: 3)")
    parser.add_argument("--max-sprints", type=int, default=None, help="Numero massimo di sprint")
    parser.add_argument("--triage", "-t", type=str, default=None, help="Note grezze per il triage settimanale")
    parser.add_argument("--interactive", "-i", action="store_true", help="Triage interattivo")
    parser.add_argument("--dispatch", "-d", action="store_true", help="Esegui i task del triage")
    parser.add_argument("--status", "-s", action="store_true", help="Stato Ollama, modello e progetto")
    parser.add_argument("--audit", "--doctor", action="store_true", help="Esegui l'audit qualita e il quality gate")
    parser.add_argument("--runtime", action="store_true", help="Con --audit: esegue anche Node.js test e PyTest")
    parser.add_argument("--markdown", action="store_true", help="Con --audit: stampa il report in Markdown")
    parser.add_argument("--plan", action="store_true", help="Mostra il prossimo piano di sviluppo goal-driven")
    parser.add_argument("--model", "-m", type=str, default=None,
                        help=f"Modello Ollama (default: {DEFAULT_MODEL})")
    parser.add_argument("--pull-model", action="store_true", help="Scarica il modello mancante con ollama pull")
    parser.add_argument("--offline", action="store_true", help="Nessuna chiamata LLM: usa template deterministici")
    parser.add_argument("--no-parallel", action="store_true", help="Disabilita le chiamate agente in parallelo")
    parser.add_argument("--max-failures", type=int, default=None, help="Sprint consecutivi falliti prima dello stop")
    parser.add_argument("--min-score", type=int, default=None, help="Soglia minima di playability (default 80)")

    args = parser.parse_args()
    config = _build_config(args)

    if args.pull_model:
        client = OllamaClient(base_url=config.ollama_base_url, default_model=config.default_model,
                              timeout=config.timeout_seconds)
        ok = client.ensure_model(config.default_model, auto_pull=True)
        print(f"Modello {config.default_model}: {'pronto' if ok else 'non disponibile'}")
        if not ok:
            sys.exit(1)

    if args.status:
        sys.exit(_print_status(config))

    if args.audit:
        sys.exit(_print_audit(config, runtime=args.runtime, markdown=args.markdown))

    if args.plan:
        sys.exit(_print_plan(config))

    if args.triage:
        from orchestrator.weekly_triage import WeeklyTriageRunner
        WeeklyTriageRunner(config).run_triage(args.triage, execute_tasks=args.dispatch)
        return

    if args.interactive:
        from orchestrator.weekly_triage import WeeklyTriageRunner
        runner = WeeklyTriageRunner(config)
        print("\n=== ECHI DI AETHERIA - ORCHESTRATOR INTERACTIVE SESSION ===")
        print("Inserisci la lista di punti/bug/desiderata (INVIO due volte per terminare):")
        lines = []
        while True:
            try:
                line = input()
                if not line and lines and lines[-1] == "":
                    break
                lines.append(line)
            except EOFError:
                break
        raw_input = "\n".join(lines).strip()
        if raw_input:
            runner.run_triage(raw_input, execute_tasks=args.dispatch)
        else:
            print("Nessun input fornito.")
        return

    # Default: autonomous studio.
    from orchestrator.autonomous_studio import AutonomousStudioEngine

    max_sprints = 1 if args.once else args.max_sprints
    engine = AutonomousStudioEngine(config=config, interval_seconds=args.interval)
    engine.start_studio_loop(max_sprints=max_sprints)


if __name__ == "__main__":
    main()
