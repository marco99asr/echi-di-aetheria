# AUDIT TECNICO DEL REPOSITORY — STEP S00 (Dicembre 2026)

> **Riferimento Roadmap:** [`docs/master_gdd/09_Roadmap_Step_LLM.md`](./master_gdd/09_Roadmap_Step_LLM.md) — **Step S00**
> **Obiettivo:** Inventario completo di ciò che esiste nel workspace, verifica dell'ambiente di sviluppo reale e classificazione formale (**KEEP / EVOLVE / MIGRATE / ARCHIVE**) prima di creare il nuovo monorepo server nello Step S01.

---

## 1. Ambiente Host Rilevato

| Strumento | Stato Rilevato | Impatto Architetturale |
|---|---|---|
| **Sistema Operativo** | Windows (PowerShell) | Concatenare comandi CLI con `;` (mai `&&`). Path normalizzati POSIX/Windows nei tool Node/Python. |
| **Node.js** | `v24.19.0` (installato e attivo) | Compatibile e superiore al requisito Node 22 LTS; supporto nativo TypeScript strip/ESM moderno e WebSocket. |
| **npm** | `11.17.0` (installato e attivo) | Supporta nativamente **workspaces** (`npm workspaces`) senza richiedere installazioni globali. |
| **pnpm** | Non installato globalmente | Vedi **ADR-001**: usare `npm workspaces` nativo (o `npx pnpm` locale) così `npm test` / `npm run dev` funzionano out-of-the-box. |
| **Docker** | Non installato sull'host | **Scoperta critica (ADR-002):** oltre a fornire `docker-compose.yml` per ambienti con Docker/produzione, il layer DB/Cache locale userà **PGlite** (PostgreSQL 16 WASM su file, zero demoni esterni) + adapter Redis in-memory di fallback quando `DATABASE_URL` / `REDIS_URL` non sono definiti. |
| **Python + PyTest** | Python `3.11.9`, `pytest 9.0.1`, `PIL`, `numpy` | Usato per pipeline asset (`tools/build_aaa_assets.py`), linter statico GDScript 4 e quality gate (`35/35` verdi). |

---

## 2. Inventario Modulare del Workspace

### 2.1 `game_client/` — Client Godot 4.7 (Forward Plus)

| Percorso | Contenuto Attuale | Verdetto | Azione Pianificata |
|---|---|---|---|
| `project.godot` | Config Godot 4.7 Forward+, 4 Autoload registrati, `main_scene = VerticalSlice.tscn` | **EVOLVE** | Aggiungere `NetClient` e `SessionManager` in Fase 1 (S03–S04) preservando i 4 Autoload attuali. |
| `src/autoload/{DataManager,GameManager,InventoryManager,CombatManager}.gd` | Core loop single-player/sandbox: statistiche GDD, griglia `5×9`, upgrade `+0..+9`, combo 4-hit, 4 skill, loot | **EVOLVE** | Mantenere la modalità locale per test rapidi; aggiungere modalità `ONLINE_AUTHORITATIVE` in cui inoltrano intenti a `NetClient` e applicano i delta del server (ADR-004). |
| `src/world/{ProceduralTerrain,OrientalArchitectureBuilder,OrientalFoliageBuilder,VillagePrototypeWorld}.gd` | Terreno heightfield `128×128` con collisione trimesh, torrente, `6.200` fili d'erba `MultiMesh`, pagode Hanok a tetti curvi, ponte in pietra, alberi organici | **KEEP & REUSE** | Riutilizzare direttamente come base del **Villaggio 1 di Solaris** nello Step S13 + estrarre tool di export navmesh in S08. |
| `src/player/{PlayerController3D,PlayerAvatarBuilder}.gd` | Movimento WASD con priorità su Click-to-Move, camera orbitale, spadone scolpito, interazione NPC, guardie input UI | **EVOLVE** | Collegare l'invio `MoveInput (20 Hz)` + predizione/riconciliazione in S04 e targeting server in S06. |
| `src/combat/{EnemyAI,MetinStone,MobModelBuilder,CombatVFXBuilder,LootDrop,FloatingDamageText}.gd` | FSM mob, silhouette 3D lupo/cinghiale/orco, Rocce Metin scolpite con frammenti orbitanti, fendenti `SurfaceTool` | **EVOLVE** | In modalità online le entità diventano *View* interpolate guidate dagli snapshot del server; VFX e modelli restano 100% validi. |
| `src/ui/{MetinUITheme,MetinHUD,LiquidOrbWidget,MinimapWidgetUI,InventoryPanelUI,BlacksmithModalUI,CharacterStatusModalUI,TargetFrameUI,ItemTooltipUI}.gd` | Tema bronzo/ossidiana, sfere vetrose HP/MP, 4 sfere EXP, minimappa circolare + Atlante `[M]`, paperdoll + griglia `5×9`, Fabbro a due colonne, tooltip | **KEEP & EVOLVE** | Base UI ufficiale del gioco: estendere con Login/CharacterCreate (S03), Chat multi-tab e Clan (S19), Mercato (S20). |
| `assets/{shaders,textures,ui/metin_icons}` | 8 shader custom (`.gdshader`), 21 mappe PBR seamless (albedo/normal/roughness), 32 icone RPG dipinte RGBA `192×192`, `paperdoll_warrior.png`, `world_map_aetheria.png` | **KEEP** | Patrimonio artistico già verificato da `test_aaa_visual_overhaul.py`. |
| `data/{items,mobs,skills,upgrade_table}.json` | Database JSON puliti usati dalla Vertical Slice | **MIGRATE** | In S02 diventano artefatti **generati automaticamente** da `server/packages/shared/data/` tramite `export_godot.ts`. |
| `scripts/*` & `scenes/{Main,World,Player,Mob,MetinStone,UI/HUD}.tscn` | Vecchio prototipo client collegato a `game_server/` legacy | **ARCHIVE (Fase 2)** | Mantenuti intatti fino a S06 per non rompere `test_gdscript_static.py` e l'audit legacy; poi ritirati. |

---

### 2.2 `game_server/` — Backend Prototipo Attuale

| Percorso | Contenuto Attuale | Verdetto | Azione Pianificata |
|---|---|---|---|
| `server.js` + `src/{websocket_server,combat,skills,spawner,blacksmith,sockets,equipment,dungeon,loot,database,entity,constants}.js` | Server Node.js CommonJS con WebSocket RFC 6455 custom, tick, Monoliti a ondate, buff con scadenza, persistenza JSON atomica + `.bak`, slash commands (`/help`, `/stats`, `/who`, `/pos`, `/unstuck`, `/dungeon`), `/health` | **MIGRATE (Riferimento)** | **Non modificare con nuove feature.** Usare come specifica comportamentale di riferimento per riscrivere i sistemi in TypeScript tipizzato dentro `server/` (S01–S12). |
| `src/features/feature_*.js` (53 file) | Moduli generati dagli sprint autonomi precedenti | **FREEZE** | Congelati per mantenere verde `test_backend.js` durante la transizione; sostituiti da dati dichiarativi in `shared/data/`. |
| `*.py` (`server.py`, `combat.py`, `database.py`, `entity.py`, `spawner.py`) | Primissimo prototipo Python pre-Node.js | **LEGACY** | Mantenuti solo dove importati da `tests/test_combat_math.py`; sostituiti gradualmente dai test Vitest su `shared`. |
| `test_backend.js` | Suite end-to-end autoritativa (multiplayer 2 bot, Monolito, drop, skill, forgia, pietre, DB recovery, slash commands) | **KEEP AS GATE** | Resta attiva come rete di sicurezza finché i test Vitest di S03–S12 non coprono il 100% delle stesse capacità. |

---

### 2.3 `tests/`, `tools/` & `orchestrator/`

| Percorso | Contenuto Attuale | Verdetto | Azione Pianificata |
|---|---|---|---|
| `tests/test_gdscript_static.py` | Linter statico GDScript 4 (zero `Object.get(k, def)` a 2 argomenti, cast esplicito `get_node_or_null`, contratti segnali) | **KEEP (Obbligatorio)** | Eseguito ad ogni singolo step che tocca `.gd`. |
| `tests/test_aaa_visual_overhaul.py`, `test_phase2_core.py`, `test_phase3_combat.py`, `test_phase4_vertical_slice.py` | 20+ test su asset PBR, 32 icone, 8 shader, contratti JSON, UI `MOUSE_FILTER_STOP` e FSM | **KEEP (Obbligatorio)** | Proteggono la qualità visiva e strutturale del client Godot 4. |
| `tools/build_aaa_assets.py` | Pipeline Python (`PIL` + `numpy`) per texture PBR Sobel normal/roughness e slicing/alpha-keying icone | **KEEP & EXTEND** | Riutilizzabile nella *Content Factory* per futuri set di icone e texture bioma. |
| `orchestrator/` + `run_orchestrator.py` | Studio multi-agente Ollama + `quality_gates.py` (`--audit` 100/100) | **KEEP** | Mantenuto funzionante; `--audit` continua a girare nei controlli di non-regressione. |
| `gemini_ollama.html` + `gemini_ui_server.js` | Web UI locale per chat/vision con modelli Ollama | **KEEP (Utility)** | Strumento autonomo opzionale, nessuna interferenza col gioco. |

---

### 2.4 `docs/` — Documentazione

| Percorso | Ruolo | Verdetto |
|---|---|---|
| `docs/master_gdd/00_INDICE.md` … `09_Roadmap_Step_LLM.md` + `MASTER_GDD_COMPLETO.md` | **Master Design & Engineering Document** (~185 KB, 38 step) | **FONTE DI VERITÀ UNICA** |
| `docs/AUDIT_2026.md` | Questo documento di audit | **ATTIVO** |
| `docs/concept_art/` | Concept art panoramica 3D e mappa top-down di Solaris/Aetheria | **KEEP** |
| `docs/legacy/` | Snapshot congelato di tutti i documenti pre-Master GDD | **ARCHIVED** |
| `docs/{NETWORK_SPEC,FEATURES,drops,world_zones,ASSET_MANIFEST,items,mobs,skills,blacksmith,STYLE_BIBLE}.json` + `GDD.md`, `FEATURE_ROADMAP.md`, `DB_SCHEMA.sql` | File letti direttamente da `quality_gates.py`, `test_network_spec.py` e `game_server/` | **FROZEN IN-PLACE (ADR-005)** fino a S08 |

---

## 3. Rischi Identificati e Mitigazioni Immediate

1. **Assenza di Docker e `pnpm` globali sulla macchina locale:**
   - *Mitigazione:* `server/` userà `npm workspaces` standard (compatibile con `npm 11.17` installato) + `PGlite` (vero motore PostgreSQL 16 WASM persistito in `.local_pgdata/`) e bus Redis in-memory per sviluppo immediato con un solo comando `npm run dev`, affiancato da `docker-compose.yml` per chi usa Docker o va in staging/produzione (**ADR-001**, **ADR-002**).
2. **Accoppiamento dei test legacy a `docs/*.json` e `game_server/`:**
   - *Mitigazione:* il nuovo backend nasce nella directory pulita **`server/`** senza toccare `game_server/` né rimuovere le copie in `docs/` durante le Fasi 0–1 (**ADR-005**). Zero rotture, migrazione controllata.
3. **Divergenza dati tra Server TypeScript e Client Godot:**
   - *Mitigazione:* già dallo Step **S02**, `server/packages/shared/data/` diventa l'unico punto di modifica e genera `game_client/data/*.json` con verifica automatica nei test (**ADR-003**).
