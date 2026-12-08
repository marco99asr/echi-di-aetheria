# 09 — Roadmap a Step per lavorare con un LLM

---

## 1. Come funziona

- **38 step sequenziali** (S00–S37) raggruppati in **10 fasi**. Ogni step è pensato per **1–3 sessioni** di lavoro con un LLM.
- Ogni step ha: **Obiettivo · Cosa produrre · Definition of Done (DoD) · Prompt del prossimo step**.
- Dopo la Fase 4 si attiva la **"Content Factory"** (§4): template ripetibili per aggiungere zone, boss, set, cavalcature ed eventi senza riprogettare i sistemi.
- **Milestone giocabili:** M1 (fine Fase 2: combattimento online con 2 giocatori), M2 (fine Fase 4: 1–50 giocabile), M3 (fine Fase 6: Fenditura), M4 (fine Fase 7: 150), M5 (lancio).

### 1.1 File di contesto da mantenere nella root

| File | Contenuto | Chi lo aggiorna |
|---|---|---|
| `PROGRESS.md` | Step completati, step corrente, stato test, problemi aperti | LLM a fine step |
| `DECISIONS.md` | ADR numerati (ADR-001, ADR-002…) | LLM quando prende decisioni strutturali |
| `docs/master_gdd/*` | Questo documento (fonte del design) | Umano (o LLM su richiesta esplicita) |
| `shared/data/*` | Dati di gioco | LLM negli step di contenuto |
| `KNOWN_ISSUES.md` | Bug noti e debito tecnico | LLM |

### 1.2 Prompt master (da usare all'inizio di OGNI sessione)

```text
Sei il Lead Developer di AETHERIA (MMORPG tab-target, client Godot 4, server Node.js/TypeScript).
Prima di scrivere codice:
1. Leggi docs/master_gdd/00_INDICE.md, il capitolo di design pertinente e lo step [SXX] in docs/master_gdd/09_Roadmap_Step_LLM.md.
2. Leggi PROGRESS.md, DECISIONS.md e KNOWN_ISSUES.md.
3. Riassumi in 5 righe cosa farai e quali file toccherai; poi procedi.
Regole: uno step per sessione; dati in shared/data; test per ogni regola; nessun numero magico;
convenzioni del cap. 08 §13. A fine lavoro: esegui tutti i test, aggiorna PROGRESS.md
(e DECISIONS.md se serve), elenca i file modificati e scrivi il prompt per lo step successivo.
Step di oggi: [SXX — titolo].
Note aggiuntive: [eventuali richieste specifiche].
```

### 1.3 Panoramica delle fasi

```mermaid
flowchart LR
    F0["Fase 0 Fondamenta S00-S02"] --> F1["Fase 1 Rete e Persistenza S03-S05"]
    F1 --> F2["Fase 2 Combat Core S06-S09"]
    F2 --> F3["Fase 3 Progressione e Item S10-S12"]
    F3 --> F4["Fase 4 Contenuto 1-50 S13-S18"]
    F4 --> F5["Fase 5 Social ed Economia S19-S21"]
    F5 --> F6["Fase 6 PvP e Fenditura S22-S26"]
    F6 --> F7["Fase 7 Endgame 51-150 S27-S30"]
    F7 --> F8["Fase 8 Estetica e LiveOps S31-S33"]
    F8 --> F9["Fase 9 Produzione e Lancio S34-S37"]
```

---

## 2. Gli Step

### FASE 0 — Fondamenta e allineamento

#### S00 — Audit del repository e ADR di partenza
- **Obiettivo:** capire cosa riusare del prototipo e fissare le decisioni base.
- **Produrre:** `docs/AUDIT_2026.md` (inventario di `game_client/`, `game_server/`, `tests/`, `docs/`: cosa tenere, migrare, archiviare); `DECISIONS.md` con ADR-001 (monorepo TS), ADR-002 (PostgreSQL+Redis), ADR-003 (protocollo binario), ADR-004 (client Godot evoluto, modalità offline mantenuta); `PROGRESS.md` aggiornato; spostamento dei vecchi doc in `docs/legacy/`.
- **DoD:** tutti i test esistenti ancora verdi (35 PyTest + backend Node + audit); ADR approvati dall'utente.
- **Prompt successivo:** *"Esegui S01: crea il monorepo pnpm con TypeScript strict, pacchetti shared/gateway/zone/services, Docker Compose con PostgreSQL e Redis, lint e Vitest, senza toccare game_client e game_server."*

#### S01 — Monorepo e tooling
- **Obiettivo:** avere l'impalcatura server moderna funzionante.
- **Produrre:** `server/` con `pnpm-workspace.yaml`, `packages/shared`, `apps/gateway`, `apps/zone`, `apps/services`; `tsconfig` strict; ESLint/Prettier; Vitest; `docker-compose.yml` (postgres:16, redis:7); script `pnpm dev`, `pnpm test`; CI base.
- **DoD:** `pnpm test` verde con un test di esempio per pacchetto; `docker compose up` avvia PG e Redis; README di sviluppo.
- **Prompt successivo:** *"Esegui S02: definisci gli schemi Zod dei dati di gioco e la pipeline di export verso Godot."*

#### S02 — Schemi dati condivisi e pipeline di export
- **Obiettivo:** un'unica fonte di verità per i dati.
- **Produrre:** `packages/shared/src/schemas/` (Item, Mob, Skill, Class, Race, LootTable, Zone, XpTable, UpgradeRule, Event, Balance); migrazione di `items.json`, `mobs.json`, `skills.json`, `upgrade_table.json` del client in `shared/data/`; `tools/export_godot.ts` che scrive `game_client/data/`; test di validazione e di "export aggiornato".
- **DoD:** dati validati in CI; il client Godot carica i dati esportati senza modifiche al `DataManager` (o con modifiche minime testate); test PyTest di contratto ancora verdi.
- **Prompt successivo:** *"Esegui S03: Gateway di autenticazione e gestione personaggi con PostgreSQL, più schermata di login/selezione in Godot."*

### FASE 1 — Rete e persistenza

#### S03 — Gateway: account, login, personaggi
- **Obiettivo:** login reale e creazione personaggi persistenti.
- **Produrre:** migrazioni SQL (`accounts`, `characters`); endpoint Fastify `POST /auth/register`, `/auth/login`, `/auth/refresh`, `GET/POST /characters`; argon2id; JWT; rate limit; scene Godot `Login.tscn`, `CharacterSelect.tscn`, `CharacterCreate.tscn` (razza, genere, Regno, classe) con stile `MetinUITheme`.
- **DoD:** test Vitest su registrazione/login/errori; da Godot si crea un account, un personaggio, e lo si vede nella lista dopo il riavvio.
- **Prompt successivo:** *"Esegui S04: Zone Server con tick 20 Hz, protocollo binario, ticket di ingresso, replica del movimento e AOI."*

#### S04 — Zone Server: tick, protocollo, movimento, AOI
- **Obiettivo:** due client si vedono muovere nello stesso mondo.
- **Produrre:** `apps/zone` con loop 20 Hz, ECS minimo (Position, Movement, NetSession), codec binario + `gen_protocol.ts` → `Protocol.gd`; ticket Redis; `NetClient.gd` (Autoload) con predizione e riconciliazione; interpolazione delle entità remote; AOI a celle 32 m.
- **DoD:** 2 client Godot si muovono e si vedono fluidi con 100 ms di latenza simulata; test di codec; test di riconciliazione; bot headless (script Node) che simula 50 client in movimento con tick p99 < 20 ms.
- **Prompt successivo:** *"Esegui S05: persistenza dei personaggi e degli item su PostgreSQL con write-behind e transazioni."*

#### S05 — Persistenza e modello degli item
- **Obiettivo:** nulla si perde, nulla si duplica.
- **Produrre:** tabelle `item_instances`, `economy_ledger`; repository Kysely; `PersistenceSystem` (write-behind 30 s + salvataggio immediato su eventi critici); caricamento/salvataggio a login/logout/cambio zona; test di concorrenza (due transazioni sullo stesso item).
- **DoD:** kill del processo di zona → al riavvio il personaggio torna con perdita ≤ 30 s di posizione/XP e nessuna perdita di item; test anti-dupe verdi.
- **Prompt successivo:** *"Esegui S06: targeting tab-target e auto-attacco autoritativi lato server, con UI di target nel client."*

### FASE 2 — Combat core (Milestone M1)

#### S06 — Targeting e auto-attacco
- **Obiettivo:** combattimento base online.
- **Produrre:** `CombatSystem` server (combo 4 colpi, velocità d'attacco, portata con tolleranza, formula danni del cap. 02 §3.9); messaggi `SelectTarget`, `AutoAttack`, `SkillResult`; client: Tab/Shift+Tab/F, frame bersaglio con ToT (riuso `TargetFrameUI`), numeri di danno da `SkillResult`.
- **DoD:** test della formula (casi normali, critico, trafiggente, mitigazione con livello); due giocatori possono colpire un mob di prova e vedere gli stessi HP.
- **Prompt successivo:** *"Esegui S07: sistema skill data-driven per le 4 classi e 8 specializzazioni con GCD, cooldown, MP, gradi e risorse secondarie."*

#### S07 — Skill data-driven, classi e specializzazioni
- **Obiettivo:** tutte le skill del cap. 02 definite in dati ed eseguibili.
- **Produrre:** `shared/data/skills/*.json` per 4 classi × 2 spec (6 attive + ultimate + 2 passive + Interruzione); `SkillSystem` con forme (single, cono, cerchio, linea, dash, buff, evocazione), GCD 0,75 s, queue input 300 ms, risorse (Furia, Concentrazione, Corruzione, Armonia); gradi Novizio/M/G/L con scalatura; client: hotbar 1–8, animazioni segnaposto e hook VFX.
- **DoD:** test per ogni forma e per ogni risorsa; ogni skill di ogni spec si può lanciare in un'arena di test; il prototipo offline continua a funzionare.
- **Prompt successivo:** *"Esegui S08: IA dei mob lato server con spawner, aggro, leash, cap attaccanti e navmesh esportata da Godot."*

#### S08 — IA dei mob, spawner e navmesh
- **Obiettivo:** mondo popolato e "pullabile".
- **Produrre:** `AISystem` (FSM del cap. 08 §6.3), `SpawnSystem` (pack, respawn, élite), minaccia e cap 15 attaccanti; esportazione navmesh da Godot (`tools/export_navmesh.gd`) → recast WASM sul server; sleep dei mob lontani.
- **DoD:** 3.000 mob in una zona con 50 bot, tick p99 < 35 ms; un giocatore può tirare 15 mob e ucciderli in AoE; test di leash e di cap.
- **Prompt successivo:** *"Esegui S09: pass sul feel del combattimento (hitstop, shake, numeri, contatore Massacro, audio a layer, VFX per grado)."*

#### S09 — Combat feel pass
- **Obiettivo:** il combattimento deve "sentirsi" met1n2 moderno.
- **Produrre:** hitstop e shake configurabili (cap. 02 §3.7), raggruppamento numeri in AoE, contatore Massacro + bonus Catena (server), colori VFX per grado, audio a 3 layer, opzioni di accessibilità (riduzione shake/flash, opacità VFX altrui).
- **DoD:** video/registrazione di un pull da 15 mob giudicato soddisfacente dall'utente; nessun effetto client influenza il server; opzioni salvate.
- **Prompt successivo:** *"Esegui S10: tabella XP 1–150 generata dalle ancore, livelli, punti statistica e modificatori XP."* → **Milestone M1 raggiunta.**

### FASE 3 — Progressione e item

#### S10 — XP, livelli e statistiche 1–150
- **Obiettivo:** curva di progressione completa e bilanciabile.
- **Produrre:** `tools/gen_xp_table.ts` (ancore del cap. 03 §2.2, interpolazione log) → `shared/data/xp_table.json`; modificatori (differenza livello, party, Catena, Riposata, catch-up, cap +200%); punti statistica 3/2/1 e cap 90→120; penalità di morte; UI personaggio con simulatore punti.
- **DoD:** test che verificano tempi cumulativi stimati (1→50 ≈ 14 h, 50→100 ≈ 154 h, 100→150 ≈ 507 h con KPM di riferimento); test dei modificatori e del cap.
- **Prompt successivo:** *"Esegui S11: inventario/equip autoritativi, sistema bonus casuali e loot table con pity."*

#### S11 — Inventario, equipaggiamento, bonus, loot
- **Obiettivo:** il ciclo uccidi → droppa → equipaggia online.
- **Produrre:** inventario 5×9 multipagina server-side (riuso logica `InventoryGridData`), Borsa Materiali/Libri/Missioni; equip con ricalcolo statistiche; generazione bonus casuali per tier; `LootSystem` con tabelle del cap. 03 §7, pity, proprietà 15 s, auto-loot ad area e filtri; client: `InventoryPanelUI` collegata al server, tooltip con confronto.
- **DoD:** test di loot con seed deterministico (distribuzione attesa ±2% su 100k roll); test pity; nessun item creato fuori dal server.
- **Prompt successivo:** *"Esegui S12: Fabbro +0..+9 con pity, papiri, ritiro bonus, incastonamento pietre spirituali."*

#### S12 — Upgrade, bonus reroll, pietre spirituali
- **Obiettivo:** il sink e la tensione dell'upgrade.
- **Produrre:** `UpgradeService` transazionale (tabella cap. 03 §4.1, costi per tier, pity per oggetto, Papiro Consacrato); oggetti di reroll/aggiunta/blocco bonus; trapano e pietre spirituali +0..+4; ledger economico; client: `BlacksmithModalUI` collegata al server.
- **DoD:** test statistici delle probabilità (100k tentativi); test di distruzione/protezione; ogni operazione genera una riga di ledger.
- **Prompt successivo:** *"Esegui S13: greybox e poi arte dei 3 villaggi di partenza con NPC base."*

### FASE 4 — Contenuto 1–50 (Milestone M2)

#### S13 — Villaggi di partenza (×3)
- **Obiettivo:** tre esperienze di inizio con identità di Regno.
- **Produrre:** zone `village1_solaris`, `village1_kharun`, `village1_lunaris` (greybox con metriche cap. 04 §2 → arte con kit modulari del cap. 05 §9); 3 campi di grind per villaggio; NPC funzionali (Fabbro, Alchimista, Istruttore, Guardia); pietre di viaggio; navmesh esportata; spawn dati.
- **DoD:** si gioca dal livello 1 al 10 in ciascun villaggio con un personaggio nuovo; 60 fps sul PC target; bot di movimento senza blocchi su navmesh.
- **Prompt successivo:** *"Esegui S14: sistema di quest (principali, di zona, giornaliere) con tracker, dialoghi e onboarding dei primi 60 minuti."*

#### S14 — Sistema di quest e onboarding
- **Obiettivo:** guidare il giocatore senza muri di testo.
- **Produrre:** `QuestService` con i 14 template del cap. 06 §5.2 in dati; dialoghi a nodi (≤ 300 caratteri); tracker con distanza/direzione; percorso guidato; consegna automatica; onboarding del cap. 07 §6; Atto I fino al livello 20.
- **DoD:** un nuovo giocatore arriva al 10 seguendo solo il tracker; test sui template e sulle condizioni di completamento.
- **Prompt successivo:** *"Esegui S15: Monoliti lato server e World State Director v1 con Corruzione di zona."*

#### S15 — Monoliti e World State Director v1
- **Obiettivo:** il mondo inizia a reagire.
- **Produrre:** `MonolithSystem` (8 varianti, ondate 75/50/25%, fascio di luce), servizio WSD con Corruzione e stati Pacifica/Inquieta/Corrotta (cap. 01 §C.2), persistenza `world_state`, eventi `WorldEvent` al client (cielo, musica, icone mappa).
- **DoD:** test della macchina a stati con eventi simulati; in gioco, non distruggere Monoliti porta la zona a "Inquieta" con effetti visibili.
- **Prompt successivo:** *"Esegui S16: istanze di dungeon, party e i primi due dungeon (Grotta dei Lupi Ombra e Tempio del Serpente) con punteggio S/A/B/C."*

#### S16 — Party, istanze e primi dungeon
- **Produrre:** party fino a 8 (XP condivisa), Instance Server, ingresso con chiave/CD, loot personale, punteggio di fine dungeon; dungeon 1 e 2 del cap. 04 §6.2 con boss data-driven (template §6.4).
- **DoD:** 5 giocatori (o bot) completano entrambi i dungeon; test del punteggio; istanze distrutte correttamente.
- **Prompt successivo:** *"Esegui S17: cavalcature tier 1–3 con quest, validazione velocità lato server, stalla account-wide."*

#### S17 — Cavalcature v1
- **Produrre:** scheletro equino + 3 cavalli per Regno; tier di velocità (cap. 06 §3.1) validati sul server; evocazione istantanea; stamina sprint; quest "Licenza da Cavaliere"; stalla e collezione; smonta forzato.
- **DoD:** velocità non falsificabile (test); un giocatore al 25 ottiene il cavallo e attraversa una zona in 2–3 minuti.
- **Prompt successivo:** *"Esegui S18: zone condivise 25–50 (Valle dei Serpenti, Deserto, Monte Hakuren, Foresta Cremisi), Pagoda dell'Eclissi e world boss Ignivar."*

#### S18 — Zone 25–50, Pagoda, primo world boss
- **Produrre:** 4 zone condivise con eventi dinamici (2 catene per zona), PvP opt-in con Stendardo di Guerra, dungeon 3–5 (Pagoda a 9 piani, cap. 04 §6.3), world boss Ignivar (cap. 04 §7.3) con scaling e ricompense per contributo.
- **DoD:** percorso 1→50 completo e giocabile in ~20 h; test del world boss con 100 bot; nessuna zona sotto i 50 fps.
- **Prompt successivo:** *"Esegui S19: chat, party avanzato, clan e amici."* → **Milestone M2 raggiunta.**

### FASE 5 — Social ed economia

#### S19 — Chat, clan, amici
- **Produrre:** servizio Chat (canali Generale/Regno/Clan/Party/Privato/Sistema), slash command (porting da `game_server`), moderazione; Clan (fondazione, ruoli, livello, edifici base, calendario); amici e blocchi.
- **DoD:** test di instradamento e rate limit; un clan di 20 bot comunica cross-canale.
- **Prompt successivo:** *"Esegui S20: scambio, posta, Mercato del Regno, bancarelle offline e dashboard economica."*

#### S20 — Commercio ed economia
- **Produrre:** scambio diretto a doppia conferma, posta, casa d'aste con storico e buy order, bancarelle offline, tasse (cap. 03 §8), dashboard admin con KPI (massa monetaria, paniere, Gini, faucet/sink).
- **DoD:** test transazionali (nessun dupe sotto concorrenza, 1.000 scambi paralleli simulati); dashboard con dati reali dei bot.
- **Prompt successivo:** *"Esegui S21: QoL pack 1 (filtri loot avanzati, ordinamento, vendita rapida, anello del teletrasporto, agenda dell'avventuriero, preset)."*

#### S21 — QoL pack 1
- **Produrre:** tutte le voci **P0/P1** del cap. 07 §4 non ancora implementate; impostazioni salvate sul server.
- **DoD:** checklist P0/P1 completata e testata; nessuna regressione.
- **Prompt successivo:** *"Esegui S22: regole PvP, duelli, flag di Regno e diminishing returns dei CC."*

### FASE 6 — PvP e Fenditura (Milestone M3)

#### S22 — Fondamenta PvP
- **Produrre:** duelli, flag PvP opt-in, regole di attaccabilità per Regno, DR dei CC (cap. 02 §3.4), riduzioni PvP del danno/cure, Onore base, nessuna perdita XP in PvP.
- **DoD:** test delle regole di attaccabilità e DR; 20v20 bot in zona condivisa senza errori.
- **Prompt successivo:** *"Esegui S23: La Fenditura (Bassa) con avamposti catturabili, basi invulnerabili, artefatti e boss PvPvE."*

#### S23 — La Fenditura: avamposti e artefatti
- **Produrre:** zona Bassa Fenditura (cap. 04 §9.2–9.3), cattura avamposti, respawn/teleport/vendor degli avamposti, 3 artefatti, boss della Fenditura, Influenza dei Regni → Benedizioni nel mondo (cap. 01 §C.8), AOI prioritizzata con budget di banda.
- **DoD:** 300 bot (100 per Regno) nella zona con tick p99 < 40 ms e banda per client < 15 KB/s; test di cattura e Influenza.
- **Prompt successivo:** *"Esegui S24: assedio di fortezza in modalità Corsa con settori, ticket, armi d'assedio e Stendardo di Raduno."*

#### S24 — Assedio modalità Corsa
- **Produrre:** finestre d'assedio programmate, settori A/B/C (cap. 04 §9.4), ticket, respawn a ondate, ariete/balista/catapulta autoritative, Stendardo di Raduno, ricompense per contributo.
- **DoD:** un assedio completo con bot si conclude correttamente in entrambi gli esiti; test della logica di settori e ticket.
- **Prompt successivo:** *"Esegui S25: Guerra di Clan istanziata 20v20 in modalità Conquista con matchmaking ELO."*

#### S25 — Conquista e matchmaking
- **Produrre:** modalità Conquista (5 bandiere, ticket, bleed, cap. 04 §9.5), matchmaking per rating dei clan, normalizzazione delle statistiche (cap. 02 §3.12), Corsa delle Reliquie.
- **DoD:** test del bleed e della normalizzazione; match completi con bot.
- **Prompt successivo:** *"Esegui S26: ranghi dell'Abisso, Guerra dei Regni domenicale, bilanciamento della popolazione e Alta Fenditura con Cittadella."*

#### S26 — Ranghi, eventi di guerra, bilanciamento
- **Produrre:** Punti Abisso con DR, ranghi e decadimento (cap. 04 §9.9), ricompense di rango, Guerra dei Regni, Benedizione degli Sfavoriti, code per Regno, Alta Fenditura con 2 fortezze e Cittadella a 3 Regni.
- **DoD:** test di DR e decadimento; simulazione di popolazioni sbilanciate (300/150/80) con buff corretti.
- **Prompt successivo:** *"Esegui S27: Mondo 2 Sottomondo di Cristallo con 5 zone, 4 dungeon e il raid Trono di Vel'Zhara."* → **Milestone M3 raggiunta.**

### FASE 7 — Midgame/Endgame 51–150 (Milestone M4)

#### S27 — Mondo 2 e primi raid
- **Produrre:** Portale Antico, 5 zone del Mondo 2 (Content Factory: Nuova Zona), dungeon 6–9, raid Nido di Brace e Vetta di Glacirath (10) e Trono di Vel'Zhara (20), lockout per boss, Atto II.
- **DoD:** percorso 50→95 giocabile; raid completati con 10/20 bot-tester o tester umani.
- **Prompt successivo:** *"Esegui S28: sistemi endgame (Risveglio, bonus rari, Pietre Draconiche, Fascia del Retaggio)."*

#### S28 — Sistemi endgame
- **Produrre:** Risveglio ★1–★5, bonus draconici 6–7, pannello Pietre Draconiche con alchimia, Fascia del Retaggio (cap. 03 §4.2–4.6), relativi sink economici.
- **DoD:** test probabilistici; simulazione di potenza: le Pietre non superano il 15% della potenza totale.
- **Prompt successivo:** *"Esegui S29: Mondi 3 e 4, raid 4–6, livello 150 e classe Lanciere del Vento."*

#### S29 — Mondi 3–4, raid finali, quinta classe
- **Produrre:** Arcipelago di Brace e Regno dell'Eclissi (Content Factory), dungeon 10–14, raid Cratere di Sylvanthe, Cittadella di Xal-Morith, Cuore del Vuoto, Atti III–IV, classe Lanciere del Vento con trasformazione.
- **DoD:** percorso 95→150 completo; raid finale testato; bilanciamento della nuova classe nei limiti di DPS ±7% rispetto alle altre.
- **Prompt successivo:** *"Esegui S30: mondo dinamico v2 (invasioni, carovane, ecologia, progetti server-wide, capitoli stagionali)."*

#### S30 — Mondo dinamico v2
- **Produrre:** stati Invasa/Liberata/Caduta, invasioni con NPC salvabili, carovane con impatto sui prezzi, ecologia (Alfa, diradamento, migrazioni notturne), progetti server-wide e statue dei Primi, Cronaca del Server, eventi reattivi all'economia (cap. 01 §C.5–C.11).
- **DoD:** simulazione di 7 giorni accelerati del WSD con log degli stati; nessuna zona bloccata in uno stato.
- **Prompt successivo:** *"Esegui S31: guardaroba/transmog, costumi e pipeline delle skin premium."* → **Milestone M4 raggiunta.**

### FASE 8 — Estetica e LiveOps

#### S31 — Guardaroba, costumi, collezioni
- **Produrre:** sistema costumi a sovrapposizione, transmog, tinture a 3 canali, collezioni account-wide (cavalcature, pet, titoli), regola di leggibilità PvP dei costumi (cap. 05 §6), prime 6 skin (2 per tier).
- **DoD:** cambio estetico senza alcuna variazione di statistiche (test); collezioni persistenti per account.
- **Prompt successivo:** *"Esegui S32: shop premium, Battle Pass e Patto del Viandante in sandbox di pagamento, rispettando le linee rosse."*

#### S32 — Shop, Battle Pass, abbonamento
- **Produrre:** Frammenti di Stella (saldo transazionale), catalogo shop con etichette "Estetico/Comodità", limiti settimanali, Battle Pass 50 livelli (free + premium), Patto del Viandante, provider di pagamento **in sandbox**, scambio limitato dei costumi premium sul mercato (cap. 03 §8.6).
- **DoD:** test automatico che nessun oggetto dello shop modifichi statistiche di combattimento; audit delle linee rosse superato.
- **Prompt successivo:** *"Esegui S33: Scheduler degli eventi data-driven con eventi giornalieri, settimanali e stagionali."*

#### S33 — Eventi e LiveOps
- **Produrre:** Scheduler che legge `shared/data/events/`; Ora del Tesoro, invasioni programmate, Quiz dell'Oracolo, Torneo di Pesca, primo evento stagionale completo (es. Notte delle Lanterne) con gettoni, negozio e conversione finale.
- **DoD:** un evento si attiva e si disattiva da dati senza deploy; test del calendario.
- **Prompt successivo:** *"Esegui S34: strumenti GM, anti-cheat di base e telemetria anti-bot."*

### FASE 9 — Produzione e lancio (Milestone M5)

#### S34 — GM tools e anti-cheat
- **Produrre:** API e pannello admin (cerca giocatore, ispeziona inventario e ledger, ban/mute, rollback item), telemetria anti-bot e coda di revisione, rate limit completi, 2FA TOTP.
- **DoD:** scenari di cheat simulati (speed, flood, dupe tentato) rilevati e bloccati nei test.
- **Prompt successivo:** *"Esegui S35: load test con bot, canali dinamici, osservabilità (Prometheus/Grafana)."*

#### S35 — Scala e osservabilità
- **Produrre:** bot di carico realistici (grind, chat, mercato, Fenditura), canali dinamici, metriche e dashboard, alert sul tick, backup automatici PG.
- **DoD:** 3.000 CCU simulati su un server con tick p99 < 40 ms in tutte le zone; ripristino da backup testato.
- **Prompt successivo:** *"Esegui S36: polish, onboarding finale, accessibilità e localizzazione IT/EN."*

#### S36 — Polish, accessibilità, localizzazione
- **Produrre:** tutte le voci di accessibilità P0/P1, localizzazione completa IT/EN con chiavi, pass di performance (cap. 05 §12), bug bash.
- **DoD:** 0 bug bloccanti, 60 fps sul PC target nelle capitali piene, testi tutti localizzati.
- **Prompt successivo:** *"Esegui S37: checklist alpha chiusa → beta → lancio."*

#### S37 — Alpha chiusa, beta, lancio
- **Produrre:** checklist di lancio (legale, privacy/GDPR, termini, pagamenti reali, supporto, community), piano di wipe tra alpha e beta, monitoraggio KPI (retention D1/D7/D30, tempo al 50, partecipazione Fenditura), piano della Stagione 1.
- **DoD:** alpha con 200 tester per 2 settimane senza perdita di dati; beta aperta; lancio.
- **Prompt successivo:** *"Avvia la Stagione 1 con la Content Factory: prepara il capitolo 'Le Mura di Hakuren'."* → **Milestone M5.**

---

## 3. Tabella riassuntiva

| Step | Titolo | Fase | Dipende da |
|---|---|---|---|
| S00 | Audit e ADR | 0 | — |
| S01 | Monorepo e tooling | 0 | S00 |
| S02 | Schemi dati e export | 0 | S01 |
| S03 | Gateway e personaggi | 1 | S02 |
| S04 | Zone Server e movimento | 1 | S03 |
| S05 | Persistenza e item | 1 | S04 |
| S06 | Targeting e auto-attacco | 2 | S05 |
| S07 | Skill e classi | 2 | S06 |
| S08 | IA mob e navmesh | 2 | S06 |
| S09 | Combat feel | 2 | S07, S08 |
| S10 | XP e statistiche | 3 | S09 |
| S11 | Inventario, bonus, loot | 3 | S10 |
| S12 | Upgrade e pietre | 3 | S11 |
| S13 | Villaggi di partenza | 4 | S12 |
| S14 | Quest e onboarding | 4 | S13 |
| S15 | Monoliti e WSD v1 | 4 | S14 |
| S16 | Party e dungeon | 4 | S15 |
| S17 | Cavalcature v1 | 4 | S14 |
| S18 | Zone 25–50 e world boss | 4 | S16, S17 |
| S19 | Chat e clan | 5 | S18 |
| S20 | Commercio ed economia | 5 | S19 |
| S21 | QoL pack 1 | 5 | S20 |
| S22 | Fondamenta PvP | 6 | S21 |
| S23 | Fenditura: avamposti | 6 | S22 |
| S24 | Assedio Corsa | 6 | S23 |
| S25 | Conquista e matchmaking | 6 | S24 |
| S26 | Ranghi e Cittadella | 6 | S25 |
| S27 | Mondo 2 e raid | 7 | S26 |
| S28 | Sistemi endgame | 7 | S27 |
| S29 | Mondi 3–4 e quinta classe | 7 | S28 |
| S30 | Mondo dinamico v2 | 7 | S29 |
| S31 | Guardaroba e collezioni | 8 | S30 |
| S32 | Shop e Battle Pass | 8 | S31 |
| S33 | Eventi e LiveOps | 8 | S32 |
| S34 | GM tools e anti-cheat | 9 | S33 |
| S35 | Scala e osservabilità | 9 | S34 |
| S36 | Polish e localizzazione | 9 | S35 |
| S37 | Alpha, beta, lancio | 9 | S36 |

> **Parallelizzazione possibile:** S17 in parallelo con S15–S16; S31 (arte delle skin) può partire in pipeline artistica già dalla Fase 4.

---

## 4. Content Factory — template ripetibili

Dopo S18 l'aggiunta di contenuti segue template fissi. Ogni template è un prompt pronto.

### 4.1 Nuova Zona
- **Input:** nome, fascia di livello, bioma, Regno/neutrale, 3 landmark, famiglie di mob.
- **Produrre:** greybox con metriche (cap. 04 §2) → `shared/data/zones/<id>.json` (spawn, pack, Monoliti, pietre di viaggio, eventi dinamici ×2+, missioni ×15+), scena Godot, navmesh, arte con i kit del bioma.
- **DoD:** bot di attraversamento senza blocchi; TTL della fascia rispettato in simulazione; 60 fps.
- **Prompt:** *"Content Factory — Nuova Zona: [nome], livelli [X–Y], bioma [..], landmark [..], mob [..]. Segui il template 4.1 del cap. 09."*

### 4.2 Nuovo Boss
- **Input:** nome, luogo, livello, tipo (dungeon/raid/world), tema.
- **Produrre:** definizione dati (fasi, abilità con telegrafi, add, interruzioni, barra Stagger, enrage, loot con oggetto firmato e pity), concept/specifica 3D (cap. 05 §8.2), test di simulazione del combattimento.
- **DoD:** TTK nel range del cap. 02 §3.10 con composizione standard; ogni abilità ha un telegrafo leggibile.
- **Prompt:** *"Content Factory — Nuovo Boss: [..]. Template 4.2."*

### 4.3 Nuovo Set di Armatura
- **Input:** tier, classe/i, tema visivo.
- **Produrre:** dati degli item (statistiche per tier, bonus di set), specifica visiva (silhouette, materiali, palette, 6 fit), icone, fonte di drop.
- **DoD:** statistiche coerenti con la curva di potenza (test); riconoscibile in silhouette rispetto al tier precedente.

### 4.4 Nuova Cavalcatura
- **Input:** nome, scheletro base, fonte (gioco/shop/evento).
- **Produrre:** dati (nessuna statistica, velocità dal tier del personaggio), specifica 3D, VFX, voce di collezione.
- **DoD:** test che verifica l'assenza di vantaggi di velocità.

### 4.5 Nuovo Evento
- **Input:** nome, periodo, tema, zone coinvolte.
- **Produrre:** `shared/data/events/<id>.json` (date, spawn, mini-giochi, gettoni, negozio, conversione), asset decorativi, missioni a tema.
- **DoD:** attivazione/disattivazione da dati; conversione dei gettoni testata.

### 4.6 Nuova Skin Premium
- **Input:** tema, tier (Comune/Eroica/Mitica/Leggendaria).
- **Produrre:** specifica (cap. 05 §6), verifica leggibilità PvP, voce di catalogo con etichetta "Estetico".
- **DoD:** test "nessuna statistica"; approvazione visiva dell'utente.

---

## 5. Prompt di emergenza (quando qualcosa va storto)

| Situazione | Prompt |
|---|---|
| Test rossi dopo uno step | *"I test X falliscono dopo SXX. Non aggiungere feature: trova la causa, correggi, spiega la correzione e aggiungi un test di regressione."* |
| Contesto perso | *"Ricostruisci lo stato del progetto leggendo PROGRESS.md, DECISIONS.md e il cap. 09; dimmi a che step siamo e cosa manca per chiuderlo."* |
| Performance scarse | *"Profila la zona [..] (client e server), elenca i 5 maggiori costi con numeri e proponi correzioni in ordine di impatto/costo."* |
| Bilanciamento | *"Con i dati di telemetria allegati, confronta TTL/TTK/Yang-ora con i target del cap. 02–03 e proponi modifiche solo ai file di shared/data/balance."* |
| Divergenza design/codice | *"Confronta l'implementazione di [sistema] con il capitolo [..] e produci una tabella delle differenze; chiedimi conferma prima di cambiare."* |
