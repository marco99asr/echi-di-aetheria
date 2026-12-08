# 08 — Architettura Tecnica Godot + Node.js

---

## 1. Principi architetturali

1. **Server autoritativo.** Il client è una "vista" con predizione locale: posizione, danni, drop, cooldown, economia vengono decisi e validati dal server.
2. **Dati come fonte di verità.** Tutte le definizioni (classi, skill, item, mob, loot, zone, eventi, tabelle XP) vivono in `shared/data/` con schema validato e vengono esportate sia al server sia al client Godot.
3. **Monolite modulare prima, servizi dopo.** Si parte con pochi processi Node ben separati per responsabilità; si scala orizzontalmente aggiungendo processi di zona/canale, non riscrivendo.
4. **Tutto ciò che tocca l'economia è transazionale** (PostgreSQL) e loggato.
5. **Osservabilità dal giorno 1:** log strutturati, metriche, tracing degli eventi economici.
6. **LLM-friendly:** moduli piccoli (< 400 righe), interfacce tipizzate, test per ogni regola di gioco, convenzioni scritte (§13).

---

## 2. Vista d'insieme

```mermaid
flowchart TB
    subgraph Client["Client Godot 4"]
        UI["UI / HUD"]
        NET["NetClient (WebSocket binario)"]
        SIM["Predizione movimento + interpolazione"]
        DATA["res://data (export da shared)"]
    end

    subgraph Edge["Edge"]
        GW["Gateway HTTP (Fastify): login, account, personaggi, shop"]
        LB["Load balancer / Router WebSocket"]
    end

    subgraph Game["Processi di gioco (Node.js + TypeScript)"]
        Z1["Zone Server: zona A canale 1"]
        Z2["Zone Server: zona A canale 2"]
        ZF["Zone Server: Fenditura"]
        INST["Instance Server: dungeon / raid / guerre di clan"]
    end

    subgraph Services["Servizi di supporto"]
        CHAT["Chat & Social (party, clan, amici)"]
        MKT["Market & Mail"]
        WSD["World State Director + Event Scheduler"]
        MM["Matchmaking"]
        ADMIN["Admin / GM API"]
    end

    subgraph Storage["Dati"]
        PG[("PostgreSQL")]
        RD[("Redis: sessioni, pub/sub, cache, classifiche")]
        OBJ[("Object storage: log, replay, backup")]
    end

    NET -->|HTTPS| GW
    NET -->|WSS| LB
    LB --> Z1
    LB --> Z2
    LB --> ZF
    LB --> INST
    Z1 <--> RD
    Z2 <--> RD
    ZF <--> RD
    INST <--> RD
    CHAT <--> RD
    WSD <--> RD
    MM <--> RD
    GW --> PG
    Z1 --> PG
    INST --> PG
    MKT --> PG
    ADMIN --> PG
```

---

## 3. Divisione delle responsabilità

| Ambito | Client Godot | Server Node.js |
|---|---|---|
| Input e camera | ✅ Completo | — |
| Movimento | Predizione locale, interpolazione degli altri, correzione dolce | **Autoritativo**: validazione velocità/teleport, collisione con navmesh, correzione |
| Targeting | Selezione e UI | Valida portata, linea di vista (semplificata), stato del bersaglio |
| Skill | Avvio animazione/VFX in predizione, queue input | **Valida** CD, GCD, MP, portata; calcola danni ed effetti; invia risultati |
| Danni/cure/CC | Solo visualizzazione (numeri, hitstop, shake) | **Calcolo completo** con le formule (cap. 02) |
| IA dei mob | Animazioni e interpolazione | **Completa** (FSM, aggro, pathfinding) |
| Loot e drop | Visualizzazione, auto-loot (richiesta) | **Rolling**, proprietà, assegnazione transazionale |
| Inventario/equip | UI, drag&drop (richieste) | **Stato autoritativo**, validazione, persistenza |
| Upgrade/crafting | UI e animazioni | **RNG lato server**, consumo materiali atomico |
| Economia/mercato | UI | **Transazioni PostgreSQL** |
| Eventi mondiali | Effetti, musica, cielo | WSD decide e pubblica |
| Chat | UI, filtri locali | Instradamento, moderazione, rate limit |
| Shop premium | UI | Gateway + provider di pagamento (sandbox fino al legale) |

---

## 4. Stack tecnologico (scelte consigliate)

| Componente | Scelta | Motivazione |
|---|---|---|
| Linguaggio server | **TypeScript** su Node.js 22 LTS | Tipi condivisi con gli schemi dati, refactoring sicuro con LLM |
| Monorepo | **pnpm workspaces** | Pacchetti `shared`, `gateway`, `zone`, `services` con dipendenze condivise |
| HTTP | **Fastify** | Veloce, schema JSON nativo |
| WebSocket | **`ws`** (fase 1) → **uWebSockets.js** se servono >2k connessioni per processo | `ws` è semplice e stabile; uWS per la scala |
| Serializzazione | **Protocollo binario custom** con definizioni generate (o MessagePack in fase 1) | Banda ridotta per 20 Hz × centinaia di entità |
| Validazione schemi | **Zod** (+ export JSON Schema) | Unico schema per dati, messaggi e API |
| Database | **PostgreSQL 16** | Transazioni, JSONB per dati flessibili, affidabilità |
| ORM/Query | **Kysely** (query builder tipizzato) + migrazioni SQL | Controllo esplicito delle query transazionali |
| Cache/pub-sub | **Redis 7** | Sessioni, presenza, messaggi tra processi, classifiche (sorted set), rate limit |
| Navmesh server | **recast-navigation-js** (WASM) | Pathfinding mob e validazione movimento; navmesh esportata dalle scene Godot |
| Test | **Vitest** (server) + PyTest esistenti + **GUT** (Godot) | Continuità con i test attuali |
| Container | **Docker Compose** (dev) → Kubernetes/Nomad (prod, più avanti) | Crescita graduale |
| Osservabilità | **Pino** (log) + **Prometheus/Grafana** + OpenTelemetry | Standard |
| CI | GitHub Actions / GitLab CI | Lint, test, build client headless |

---

## 5. Rete

### 5.1 Connessione
1. Il client fa login via HTTPS al **Gateway** → riceve un **token di sessione** (JWT breve, 15 min, + refresh) e la lista personaggi.
2. Selezione personaggio → il Gateway chiede al **Router** quale processo ospita la zona/canale e restituisce un **ticket di ingresso** monouso (Redis, TTL 30 s).
3. Il client apre WSS verso il processo di zona presentando il ticket.
4. Cambio zona/canale: il server salva lo stato, emette un nuovo ticket, il client si riconnette al nuovo processo (schermata di caricamento).

### 5.2 Tick e frequenze

| Elemento | Frequenza |
|---|---|
| Tick di simulazione della zona | **20 Hz** (50 ms) |
| Snapshot entità vicine (< 40 m) | 20 Hz |
| Snapshot entità medie (40–80 m) | 10 Hz |
| Snapshot entità lontane (80–150 m, solo AOI Fenditura) | 4 Hz |
| Input movimento dal client | 20 Hz (con numero di sequenza) |
| Persistenza write-behind | Ogni 30 s + eventi critici immediati |
| WSD | Ogni 60 s |

### 5.3 Area Of Interest (AOI)
- Griglia di celle **32 × 32 m**; ogni giocatore riceve le entità delle celle entro il raggio (default 3 celle ≈ 96–150 m).
- Prioritizzazione nella Fenditura: bersaglio, party, attaccanti e strutture sempre inclusi; gli altri giocatori campionati per distanza con un **budget di byte per client** (es. 12 KB/s in massa).

### 5.4 Movimento
- Il client invia `MoveInput {seq, dir, flags}` (non posizioni assolute) a 20 Hz; oppure `MoveTo {seq, target}` per il click-to-move.
- Il server simula il movimento sulla navmesh con la velocità del personaggio (base, cavalcatura, buff).
- Il server invia `PositionAck {seq, pos}`; il client riconcilia (re-simula gli input non confermati). Errore < 0,5 m → correzione dolce; > 2 m → snap.
- **Anti-speedhack:** il server non accetta mai una posizione dal client; i dash/teleport sono solo effetti di skill eseguite dal server.

### 5.5 Catalogo messaggi (estratto)

| Direzione | Messaggio | Contenuto principale |
|---|---|---|
| C→S | `MoveInput` | seq, direzione, sprint, salto |
| C→S | `SelectTarget` | entityId |
| C→S | `UseSkill` | skillId, targetId / posizione, seq |
| C→S | `AutoAttack` | on/off, targetId |
| C→S | `PickupLoot` | lootId(s) |
| C→S | `InventoryMove` / `Equip` / `UseItem` | slot, uuid |
| C→S | `UpgradeItem` | uuid, papiro sì/no |
| C→S | `Chat` | canale, testo |
| C→S | `Interact` | npcId / objectId |
| S→C | `Snapshot` | entità (id, pos, rot, anim, hp%, flags) delta-compresse |
| S→C | `SkillResult` | caster, skill, bersagli, danni, crit/traf, effetti |
| S→C | `EntitySpawn` / `EntityDespawn` | dati statici dell'entità |
| S→C | `StatsUpdate` | statistiche derivate |
| S→C | `InventoryDelta` | modifiche all'inventario |
| S→C | `LootSpawn` | id, item, proprietario, timer |
| S→C | `WorldEvent` | Monolito, invasione, boss, stato zona |
| S→C | `SystemMessage` | testo, gravità |

Ogni messaggio ha un **ID numerico** definito in `shared/protocol/messages.ts`; un generatore produce anche `res://src/net/Protocol.gd` per il client.

---

## 6. Simulazione lato server

### 6.1 Struttura di un Zone Server

```
zone-server/
  src/
    main.ts              # bootstrap, connessione Redis/PG, caricamento dati zona
    loop/Tick.ts         # loop 20 Hz con budget e misura del tempo
    ecs/                 # entità e componenti (Position, Health, Combat, AI, Loot...)
    systems/
      MovementSystem.ts
      CombatSystem.ts
      SkillSystem.ts
      AISystem.ts
      SpawnSystem.ts
      MonolithSystem.ts
      LootSystem.ts
      BuffSystem.ts
      AOISystem.ts
      PersistenceSystem.ts
    net/                 # sessioni, codec, rate limiting
    nav/                 # navmesh (recast WASM)
```

- **ECS leggero** (array di componenti per tipo) per performance prevedibili.
- **Budget del tick:** 50 ms; obiettivo medio < 15 ms; allarme se p99 > 35 ms.
- **Capacità target per processo:** 300 giocatori + 3.000 mob attivi (con IA a riposo per i mob senza giocatori vicini).

### 6.2 Flusso di risoluzione di una skill

```mermaid
sequenceDiagram
    participant C as Client Godot
    participant Z as Zone Server
    participant DB as PostgreSQL
    C->>C: Input tasto 2 (Vortice della Spada) + animazione predetta
    C->>Z: UseSkill(skillId, targetId, seq)
    Z->>Z: Valida GCD, CD, MP, stato (stun/silence), portata
    alt valida
        Z->>Z: Raccogli bersagli in area, calcola danni (formule cap. 02)
        Z->>Z: Applica danni, knockback, minaccia, morti
        Z-->>C: SkillResult(bersagli, danni, crit, effetti)
        Z-->>C: Snapshot aggiornati agli altri client nell'AOI
        opt mob morto
            Z->>Z: Roll loot (tabelle + pity)
            Z-->>C: LootSpawn
        end
    else non valida
        Z-->>C: SkillRejected(motivo) -> il client annulla l'animazione
    end
    Z->>DB: (asincrono) aggiornamento XP/stato ogni 30 s
```

### 6.3 IA dei mob
- FSM: `IDLE → PATROL → CHASE → ATTACK → KNOCKBACK → RETURN → DEAD` (coerente con `EnemyAI.gd` del prototipo, ora lato server).
- **Pathfinding** sulla navmesh solo quando necessario; inseguimento diretto se la linea è libera.
- **Sleep:** i mob in celle senza giocatori entro 2 celle non vengono simulati.
- **Cap attaccanti** per giocatore (15) gestito dal sistema di aggro.

---

## 7. Persistenza

### 7.1 Schema PostgreSQL (estratto)

```sql
CREATE TABLE accounts (
  id            BIGSERIAL PRIMARY KEY,
  email         CITEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,           -- argon2id
  kingdom       SMALLINT,                -- Regno per server
  premium_balance INTEGER NOT NULL DEFAULT 0,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  banned_until  TIMESTAMPTZ
);

CREATE TABLE characters (
  id          BIGSERIAL PRIMARY KEY,
  account_id  BIGINT NOT NULL REFERENCES accounts(id),
  name        CITEXT UNIQUE NOT NULL,
  race        SMALLINT NOT NULL,
  class       SMALLINT NOT NULL,
  spec        SMALLINT,
  level       SMALLINT NOT NULL DEFAULT 1,
  exp         BIGINT NOT NULL DEFAULT 0,
  stats       JSONB NOT NULL,            -- vit,int,str,dex, punti liberi
  yang        BIGINT NOT NULL DEFAULT 0 CHECK (yang >= 0),
  zone_id     TEXT NOT NULL,
  pos         JSONB NOT NULL,
  skills      JSONB NOT NULL,            -- gradi, pity di lettura
  version     INTEGER NOT NULL DEFAULT 0 -- optimistic locking
);

CREATE TABLE item_instances (
  uuid         UUID PRIMARY KEY,
  item_id      TEXT NOT NULL,            -- riferimento a shared/data/items
  owner_char   BIGINT REFERENCES characters(id),
  container    TEXT NOT NULL,            -- inventory|equipment|materials|bank|market|mail
  slot         INTEGER,
  count        INTEGER NOT NULL DEFAULT 1,
  upgrade      SMALLINT NOT NULL DEFAULT 0,
  upgrade_pity SMALLINT NOT NULL DEFAULT 0,
  stars        SMALLINT NOT NULL DEFAULT 0,
  bonuses      JSONB NOT NULL DEFAULT '[]',
  sockets      JSONB NOT NULL DEFAULT '[]',
  bound        BOOLEAN NOT NULL DEFAULT false,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  version      INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE economy_ledger (            -- ogni movimento di valore
  id          BIGSERIAL PRIMARY KEY,
  ts          TIMESTAMPTZ NOT NULL DEFAULT now(),
  char_id     BIGINT,
  kind        TEXT NOT NULL,             -- loot|vendor|trade|market|upgrade|teleport|shop...
  yang_delta  BIGINT NOT NULL DEFAULT 0,
  item_uuid   UUID,
  meta        JSONB
);

CREATE TABLE guilds (...);
CREATE TABLE guild_members (...);
CREATE TABLE market_listings (...);
CREATE TABLE mail (...);
CREATE TABLE world_state (zone_id TEXT, channel SMALLINT, state JSONB, PRIMARY KEY (zone_id, channel));
CREATE TABLE abyss_ranks (...);
CREATE TABLE collections (account_id BIGINT, kind TEXT, entry_id TEXT, PRIMARY KEY (account_id, kind, entry_id));
```

### 7.2 Regole transazionali
- **Scambio, mercato, upgrade, posta, shop:** transazione unica con `SELECT ... FOR UPDATE` sugli item coinvolti e verifica della `version`; scrittura immediata, non write-behind.
- **XP, posizione, cooldown:** write-behind ogni 30 s e al logout/cambio zona.
- **Anti-dupe:** un item esiste in un solo `container` (vincolo applicativo + controllo del ledger); ogni `uuid` è immutabile.
- **Crash di un processo di zona:** al riavvio si riparte dall'ultimo salvataggio (perdita massima 30 s di XP/posizione, **mai** di oggetti/Yang perché transazionali).

---

## 8. Sicurezza e anti-cheat di base

| Minaccia | Contromisura |
|---|---|
| Speedhack / teleport | Movimento simulato sul server; il client invia solo input |
| Packet spam / flood | Rate limit per tipo di messaggio (token bucket per sessione), disconnessione automatica |
| Manipolazione di danni/cooldown | Calcolati solo dal server |
| Duplicazione oggetti | Transazioni, UUID, ledger, controlli di consistenza notturni |
| Bot di farming | Telemetria: varianza dei tempi di reazione, percorsi ripetuti, ore continue senza chat/interazioni, rapporti; coda di revisione GM; ban a ondate |
| Account sharing / furto | Argon2id, 2FA opzionale (TOTP), notifiche di nuovo dispositivo |
| RMT | Limiti di scambio per account nuovi, tassa sugli oggetti premium, analisi dei flussi di Yang anomali dal ledger |
| Exploit di geometria | Navmesh server come unica verità per le posizioni valide |
| Injection | Query parametrizzate (Kysely), validazione Zod di ogni messaggio |

> L'anti-cheat lato client (anti-debug, memoria) è **fuori scopo** nelle prime fasi: il server autoritativo copre la maggior parte dei casi.

---

## 9. Istanze, matchmaking e servizi

- **Instance Server:** processi che ospitano dungeon, raid e guerre di clan; un processo gestisce N istanze piccole. Creazione su richiesta del Matchmaking, distruzione a fine attività + 5 min.
- **Matchmaking:** code per attività (dungeon per ruolo, guerre di clan per rating ELO, arena), su Redis; produce un `InstanceTicket`.
- **Chat & Social:** processo separato; canali Regno/Clan/Party/Privato via Redis pub/sub; moderazione (filtro parole, mute, report).
- **Market & Mail:** servizio transazionale con API interna; gli Zone Server lo chiamano via RPC (Redis streams o HTTP interno).
- **World State Director + Scheduler:** unico processo leader (lock Redis); legge lo stato delle zone, applica le regole (cap. 01), pubblica eventi; lo Scheduler legge `shared/data/events/` e attiva gli eventi a calendario.

---

## 10. Scalabilità graduale

| Fase | CCU target | Configurazione |
|---|---|---|
| **Prototipo / Alpha interna** | 50–200 | 1 VM: Gateway + 3–5 Zone Server + PG + Redis in Docker Compose |
| **Alpha chiusa** | 500–1.000 | 2–3 VM: canali multipli, Fenditura dedicata, PG gestito |
| **Beta / Lancio** | 3.000–5.000 per server | Orchestratore (Nomad/K8s), autoscaling dei canali, repliche di lettura PG, Redis dedicato |
| **Multi-server** | N × 5.000 | Server di gioco separati ("mondi" con nomi), account globali, possibile Fenditura cross-server in futuro |

**Canali dinamici:** quando un canale supera l'80% della capienza si apre un nuovo canale; quando due canali sono sotto il 20% vengono uniti al prossimo riavvio della zona.

---

## 11. Client Godot — architettura

```
game_client/
  src/
    autoload/        # DataManager, GameManager, InventoryManager, CombatManager (già esistenti) + NetClient, SessionManager
    net/             # Protocol.gd (generato), Codec, NetClient, Interpolation, Reconciliation
    world/           # Zone loader, terreno, architettura, fogliame (esistenti)
    entities/        # PlayerView, RemotePlayerView, MobView, LootView, MonolithView
    combat/          # VFX, numeri di danno, telegrafi (esistenti, diventano solo "vista")
    ui/              # HUD e finestre (esistenti)
    data/            # export da shared/data
```

- **Modalità duale durante la migrazione:** il `CombatManager` attuale (logica locale) resta per la modalità offline/vertical slice; in modalità online diventa un adattatore che invia richieste e applica `SkillResult`.
- **Interpolazione:** buffer di 100 ms per le entità remote; estrapolazione massima 200 ms.
- **Caricamento zone:** scene di zona separate (`res://scenes/zones/*.tscn`) caricate in background.

---

## 12. Pipeline dei dati condivisi

```
shared/data/*.json  ──(validazione Zod in CI)──►  server (import diretto)
                    └──(tools/export_godot.ts)──►  game_client/data/*.json
shared/protocol/*.ts ──(tools/gen_protocol.ts)──►  game_client/src/net/Protocol.gd
```

- I file `game_client/data/items.json`, `mobs.json`, `skills.json`, `upgrade_table.json` esistenti diventano **generati**: le modifiche si fanno solo in `shared/data/`.
- Un test di CI verifica che l'export sia aggiornato (nessuna divergenza tra server e client).

---

## 13. Convenzioni per lavorare con un LLM

1. **Un modulo = una responsabilità**, file sotto le 400 righe; se cresce, si divide.
2. **Ogni regola di gioco ha un test** (formula danni, curva XP, drop con pity, upgrade, cattura avamposti).
3. **Nessun numero magico nel codice:** i valori di bilanciamento stanno in `shared/data/balance/*.json`.
4. **Ogni messaggio di rete ha schema Zod** e test di encode/decode.
5. **ADR obbligatorio** per ogni scelta strutturale (`DECISIONS.md`, formato: Contesto / Decisione / Alternative / Conseguenze).
6. **GDScript:** tipi espliciti, niente `Object.get(k, default)` a 2 argomenti, cast `as Node3D/Control` prima di `.visible`, nessun `class_name` uguale a un Autoload (regole già verificate da `tests/test_gdscript_static.py`).
7. **TypeScript:** `strict: true`, nessun `any` implicito, ESLint + Prettier.
8. **PowerShell su Windows:** concatenare i comandi con `;`.

---

## 14. Migrazione dal prototipo attuale

| Componente attuale | Destino |
|---|---|
| `game_client/` (Vertical Slice AAA) | **Evoluto**: diventa il client online; la scena offline resta come "sandbox" di test |
| `game_server/` (Node JS, WS custom, DB JSON) | **Riferimento funzionale**: le sue feature (combattimento, buff, Monoliti, chat, `/health`) vengono portate nel nuovo monorepo TS modulo per modulo; i test backend esistenti vengono convertiti in Vitest |
| DB JSON atomico | **Sostituito** da PostgreSQL (script di migrazione per eventuali personaggi di test) |
| WebSocket RFC 6455 custom | **Sostituito** da `ws`/uWS (più robusto e mantenuto) |
| `tests/` PyTest | **Mantenuti** (test statici e di contratto dati) + nuovi test Vitest/GUT |
| `docs/` esistenti (GDD, NETWORK_SPEC, ecc.) | **Archiviati** in `docs/legacy/` con riferimento a questo Master Document |

La migrazione avviene negli **Step 00–05** della roadmap, mantenendo sempre verde la suite di test.
