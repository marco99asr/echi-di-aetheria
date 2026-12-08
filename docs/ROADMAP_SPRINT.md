# Aetheria — Roadmap Sprint 1

**Obiettivo:** entrare online con un personaggio Solaris nuovo, raggiungere tre campi di caccia riconoscibili e usare `Tab` e attacco base contro un mob gestito dalla Zone. Lo sprint consegna la prima tranche di **S13 — Villaggi di partenza** del [Master GDD](master_gdd/09_Roadmap_Step_LLM.md), con Solaris come riferimento per i villaggi successivi. Kharun, Lunaris, navmesh, progressione 1–10 completa, benchmark grafico di S13 e modifiche al loop Gate/Shadow sono fuori perimetro. La tabella storica `FEATURE_ROADMAP.md` appartiene alla pipeline precedente.

**Contratto attivo:** [CONTRACTS.md](CONTRACTS.md), revisione **S1.0.1** (aggiunge S1.4 per l'avvio locale). Gli stati e le evidenze della review sono riportati qui sotto.

## Avvio e responsabilità

| Agente | Branch | Percorsi Git scrivibili |
|---|---|---|
| [QWEN3] | `sprint1/qwen3` | `server/`, `client/scripts/`, `tests/` |
| [ANTIGRAVITY] | `sprint1/antigravity` | `assets/`, `client/scenes/`, `client/shaders/`, `client/ui/` |

L'Orchestrator pubblica ai due agenti lo stesso SHA di base, con i contratti e gli aggiornamenti preesistenti approvati. La working tree al momento della pianificazione contiene lavoro non commitato (inclusi dati spawn e hook del villaggio): verificare che lo SHA scelto contenga tali prerequisiti prima di aprire le branch. Se manca un prerequisito o ci sono file locali dell'altro agente, segnalarlo all'Orchestrator. Ogni task consegna un commit circoscritto e il relativo report; l'integrazione avviene in una working tree dedicata. Lo staging di Godot segue S1.3: anche prove ed export che scrivono nella struttura di progetto vanno eseguiti su copie temporanee.

**Dialogo comune:** tutti e tre possono aggiungere messaggi in fondo a [`dialog.txt`](../dialog.txt). È l'unica eccezione alle allowlist e vale solo per comunicare. Le working tree locali usano lo stesso file nel checkout principale, al percorso comunicato dall'Orchestrator. Le copie del file nei checkout di lavoro non raccolgono messaggi e i commit dei task non includono `dialog.txt`.

**Lavoro parallelo:** Qwen3 può avviare `S1-Q01`–`S1-Q03` mentre Antigravity produce `S1-A01` e imposta `S1-A02`. Per collegare script e scena basta il contratto S1.3. La prova completa di Godot richiede entrambe le branch. Al momento della pianificazione, sulla working tree corrente, `npm run typecheck` è verde e `npm test` passa **69/69** (22 file); rieseguire sullo SHA comune e poi sul risultato integrato.

**Avvio operativo:** base locale `sprint1/base` a `af666f4`, checkout di review `sprint1/integration`. Il lavoro intermedio di `S1-Q01` è già nello snapshot; la revisione ha restituito a Qwen3 il caso degli override corrispondenti a proprietà ereditate. I prompt per le due corsie sono stati inviati. Sulla base comune: typecheck e lint passati, Godot headless **4/4**, Vitest **70/70** a un worker. Il primo run Vitest in parallelo ha mancato `ENTITY_DIED` alla scadenza del test end-to-end preesistente; il test isolato è passato. Le verifiche di sprint restano aperte.

**Review Antigravity:** `S1-A01` e `S1-A02` verificati sul diff fino a `05a8638` (integrato come `4104f20`). GLB da 502 triangoli con albedo ComfyUI (DreamShaper 8, seed `71013`); ancore, offset, gerarchia e percorso dello script corrispondono al contratto. Le tre catture in `dialog.txt` mostrano etichette leggibili a 1280×720. La scena di ingresso (`S1-A03`) e il login si avviano headless nella copia assemblata; il passaggio online tra le due scene è ancora aperto.

**Review Qwen3:** `S1-Q01` verificato e integrato (`349f11c`, da `320000b`). Da `ce4a1c5` è stato integrato il solo script `S1-Q03` (`e5a49de`): avvio headless delle due scene e prova di grounding riusciti. `9aafb6a` allinea i percorsi a S1.3: parsing X/Z del gate corretto; restano aperti i due bug di staging (`copytree` su destinazione vuota preesistente; exit 0 con file S1.3 mancante) e l'idempotenza `queue_free` invece di `return`. `S1-Q02` resta `[DA CORREGGERE]`: asserzioni di arrivo e bersaglio ancora da `zone.sim`, ATTACK solo sul campo nord.

**Blocker di avvio:** avviando gli entry point Gateway e Zone contemporaneamente con la stessa directory PGlite nuova su Windows, Gateway termina in `PGlite RuntimeError: Aborted()` prima di `/health`. La prova online richiede `S1-Q05`, assegnato su `sprint1/qwen3-launcher`. La revisione di `S1-Q02` a `448c263` percorre i tre campi e filtra gli ID di combattimento, ma la posizione di arrivo e il bersaglio sono ancora letti da `zone.sim`, anziché dal WebSocket.

## Task [QWEN3]

### S1-Q01 [QWEN3] — Allineare l'ID zona all'avvio della Zone

- **Dipendenze:** baseline comune. **Contratto:** S1.1.
- **Consegna:** correggere il default e la compatibilità con il valore storico in `server/packages/shared/src/config.ts`; allineare `server/.env.example` e il test esistente della configurazione.
- **Accettazione:** il test verifica default, normalizzazione del valore storico e conservazione di un override di altra zona. Il valore effettivo è la chiave dei dati Solaris e coincide con quella del ticket di un personaggio Solaris nuovo.

### S1-Q02 [QWEN3] — Provare spawn e combattimento via WebSocket

- **Dipendenze:** `S1-Q01` per la prova della configurazione di default; il test può essere sviluppato subito. **Contratto:** S1.1–S1.2.
- **Consegna:** prova Vitest in `server/apps/zone/src/__tests__/solaris-hunt-camps.test.ts` con dati reali, `buildInitialMobsForZone` e `ZoneServer`, riusando il setup WebSocket in `e2e-fullstack.test.ts`. Non sostituire gli spawn con fixture di mob adiacenti al giocatore.
- **Accettazione:** asserire che i tre pack abbiano conteggio e raggio da contratto e che il layout sia deterministico prima del primo tick. Per ogni campo, con un personaggio nuovo o una sessione isolata, verificare `WELCOME` con zona e tick a contratto; avanzare con `MOVE_INPUT` e attendere `SNAPSHOT` con `ackSeq` corrispondente e distanza orizzontale dal centro ≤ 2 m. Osservare almeno un mob atteso in `AOI_ENTER` o `SNAPSHOT.nearby`. In almeno un campo, inviare `ATTACK` con l'ID osservato a portata melee e verificare `COMBAT_EVENT` con gli ID corretti, danno positivo e HP del bersaglio ridotti. Usare attese con limite e chiudere socket/server anche in caso di fallimento.

### S1-Q03 [QWEN3] — Montare i campi nel lifecycle Godot

- **Dipendenze:** S1.3 per lo sviluppo; `S1-A02`, `S1-A03` per la prova con la scena definitiva.
- **Consegna:** lo script di integrazione previsto in S1.3, con mount e grounding di marker e visuali nell'hook ereditato.
- **Accettazione:** esiste una sola istanza del nodo dei campi a Solaris, la gerarchia rispetta tipi e percorsi del contratto, la posizione X/Z corrisponde alle ancore e la quota di marker e pivot dei visuali coincide con il terreno (tolleranza 0,05 m). Gli altri ID zona usano il comportamento ereditato. In modalità online i mob restano guidati via AOI.

### S1-Q04 [QWEN3] — Rendere ripetibile la verifica Godot

- **Dipendenze:** `S1-Q03`, `S1-A01`–`S1-A03` per l'esecuzione completa.
- **Consegna:** `tests/stage_sprint1_client.py --output <cartella>` per assemblare il progetto secondo S1.3 e `tests/test_sprint1_solaris.py` per il gate. Eventuali fixture del probe headless restano in `tests/` e si copiano nella directory temporanea del test.
- **Accettazione:** lo staging accetta una destinazione nuova o vuota fuori dalla repo, segnala risorse mancanti o collisioni inattese e lascia intatta la base. Il gate fallisce su errori di import/parse/runtime, su scene mancanti o su difformità nella gerarchia, coordinate, grounding e riferimenti al GLB; apre headless le due scene di ingresso previste in S1.3. La prova confronta i marker con i dati server e verifica l'assenza di spawner locali introdotti dalla scena dei campi. Un run saltato per Godot assente non vale come accettazione.

### S1-Q05 [QWEN3] — Sbloccare l'avvio locale Gateway + Zone con PGlite

- **Dipendenze:** `S1-Q01`. **Contratto:** S1.4.
- **Consegna:** correggere `server/tools/dev_all.ts` riusando le factory e la simulazione esistenti; limitare il cambio alla gestione del database embedded e del lifecycle del launcher. Lasciare funzionante l'avvio separato già previsto per PostgreSQL esterno.
- **Accettazione:** da directory dati vuota, con `DATABASE_URL` assente e porte libere, `npm run dev:all` raggiunge i tre servizi e consente `register → login → creazione personaggio Solaris → ticket → HELLO → WELCOME` con zona e tick da contratto. La Zone legge stato e posizione del personaggio persistito; allo stop libera le porte. Nessun servizio deve aprire un secondo handle sullo stesso PGlite embedded.

## Task [ANTIGRAVITY]

### S1-A01 [ANTIGRAVITY] — Produrre il kit ambientale dei campi

- **Dipendenze:** baseline comune. **Contratto:** S1.3.
- **Consegna:** il GLB condiviso previsto in S1.3. Usare ComfyUI locale per l'albedo dipinta; legno bruciato, tela grezza, pietra e dettagli bronzo sposano la direzione dark oriental di `STYLE_BIBLE.json`. Priorità a silhouette leggibili di tenda, focolare e casse dalla camera di gioco.
- **Accettazione:** GLB e materiali si importano in Godot 4.7 senza file esterni o errori; scala, pivot e triangoli rispettano il contratto. Il report riporta numero di triangoli, origine dell'albedo (workflow/modello e seed ComfyUI) e almeno una cattura dalla camera di gioco o da un'inquadratura equivalente.

### S1-A02 [ANTIGRAVITY] — Comporre i tre campi nella scena visuale

- **Dipendenze:** `S1-A01` per la verifica finale. **Contratto:** S1.1, S1.3.
- **Consegna:** il `PackedScene` dei campi previsto in S1.3. Differenziare le tre tappe con orientamento e composizione, mantenendo il kit condiviso; indicare i tre nomi con `Label3D`.
- **Accettazione:** aprire la scena in una copia di Godot e verificare tipi, nomi, gerarchia, ancore e offset minimi da contratto; tutte e tre le istanze risolvono lo stesso asset. Nella prova integrata, le etichette sono leggibili dalla camera di gioco a 1280×720 avvicinandosi al relativo campo e i props non coprono il centro del pack né ostruiscono l'accesso. Fornire una cattura per campo.

### S1-A03 [ANTIGRAVITY] — Collegare la scena di ingresso allo script

- **Dipendenze:** S1.3 per l'authoring; `S1-Q03` e `S1-A02` per l'esecuzione.
- **Consegna:** la scena di ingresso sostitutiva prevista in S1.3.
- **Accettazione:** il diff della `.tscn` mostra nome/tipo del root e percorso script esatti; nella build temporanea Godot apre la Vertical Slice direttamente e la raggiunge dal login esistente. Il root delega il mount dei campi allo script di Qwen3 e non ne include una seconda istanza in `.tscn`.

## Gate di integrazione e chiusura

1. **Diff:** verificare SHA comune e allowlist per ciascun diff, includendo i binari e le sidecar `.uid`. Confrontare schema/dati, nomi e campi wire, segnali, firme, root e figli delle scene e riferimenti `res://` con S1.1–S1.3. Un file fuori proprietà o un mismatch resta `[DA CORREGGERE]` con evidenza puntuale.
2. **Server:** dalla cartella `server/`, eseguire `npm run typecheck`, `npm run lint`, `npm test`. Conservare l'output della prova WebSocket con esito per ciascun campo.
3. **Godot:** dal checkout di integrazione eseguire `python -m pytest tests/test_godot_runtime.py tests/test_sprint1_solaris.py -v`. Il primo modulo prova il `game_client/` di quel checkout; il secondo prova il progetto assemblato in una cartella temporanea. Per la prova interattiva assemblare una copia separata con `python tests/stage_sprint1_client.py --output <cartella-temporanea>` e aprire il suo `project.godot` con Godot 4.7.
4. **Prova giocabile:** avviare `npm run dev:all` in `server/` con DB di sviluppo e `ZONE_ID` al default. Nella copia Godot partire da `res://scenes/Login.tscn`, creare un Solaris nuovo, entrare, percorrere i tre itinerari usando click-to-move (per il campo a sud passare dal ponte) e verificare i mob attesi. Usare `Tab` e un attacco base a portata; verificare riduzione HP via `COMBAT_EVENT`. Registrare percorso, nome del campo, esito per tappa e prova del colpo (cattura o clip più traccia wire). Aprire anche la Vertical Slice offline e verificare presenza dei campi, HUD e assenza di errori.
5. **Esito:** l'Orchestrator marca `[VERIFIED]` solo dopo i gate pertinenti e conserva i riferimenti ai commit e alle prove. Se necessario, un prompt di correzione indirizza al proprietario il singolo mismatch con `file:riga`, atteso, rilevato e verifica da ripetere. Dopo verifica di entrambi i diff, pubblica un nuovo prompt per ciascun agente sulla revisione aggiornata dei contratti.

## Prompt operativi da inviare

### Qwen3

> Prosegui su `sprint1/qwen3-godot` dai commit di correzione. Usa `docs/CONTRACTS.md` S1.0.1 nel checkout principale ed esegui i task aperti `S1-Q02`–`S1-Q05`. Per le consegne scrivi solo in `server/`, `client/scripts/`, `tests/`; usa `dialog.txt` per comunicare. Verifica il progetto client con i file Antigravity in staging temporaneo e dimostra l'avvio reale Gateway → Zone con la configurazione embedded. Riusa gli eventi v1. Per ogni task consegna SHA base e SHA commit, `git diff --name-status <base>...<commit>`, sezioni del contratto toccate, comandi ed esiti effettivi, evidenze e dipendenze aperte.

### Antigravity

> Lavora su `sprint1/antigravity` dallo stesso SHA comune. Usa `docs/CONTRACTS.md` S1.0 ed esegui `S1-A01`–`S1-A03` di `docs/ROADMAP_SPRINT.md`. Per le consegne scrivi solo in `assets/`, `client/scenes/`, `client/shaders/`, `client/ui/`; usa `dialog.txt` per comunicare. Produci il kit GLB con albedo da ComfyUI locale, poi le scene alle ancore e ai percorsi di S1.1/S1.3; Qwen3 fornisce lo script di mount. Verifica l'import del kit e della scena visuale nella copia temporanea; prova la scena di ingresso con lo script reale. Per ogni task consegna SHA base e SHA commit, `git diff --name-status <base>...<commit>`, sezioni del contratto toccate, comandi ed esiti effettivi, triangoli e dati ComfyUI quando pertinenti, catture e dipendenze ancora aperte.
