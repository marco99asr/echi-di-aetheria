# Archivio Documentazione Legacy (Pre-Master GDD)

> **Stato:** DEPRECATO — Congelato allo **Step S00** (Dicembre 2026).
> **Nuova Fonte di Verità Progettuale:** [`docs/master_gdd/00_INDICE.md`](../master_gdd/00_INDICE.md) e [`docs/master_gdd/MASTER_GDD_COMPLETO.md`](../master_gdd/MASTER_GDD_COMPLETO.md).

Questa cartella conserva lo snapshot storico dei documenti e cataloghi generati durante il prototipo iniziale (`AUTONOMOUS_ITERATIONS.md`, `GDD.md`, `NETWORK_SPEC.json`, `FEATURES.json`, `DB_SCHEMA.sql`, ecc.).

## Nota di Compatibilità (ADR-005)
Le copie attive in `docs/` vengono mantenute temporaneamente in sola lettura per garantire il funzionamento al 100% dei test di regressione preesistenti (`tests/test_network_spec.py`, `game_server/test_backend.js`, `python run_orchestrator.py --audit`) durante la Fase 0–2 della migrazione verso `server/packages/shared/data/`. Non modificare più manualmente questi file per nuove feature: ogni nuovo design o schema dati va definito secondo `docs/master_gdd/`.
