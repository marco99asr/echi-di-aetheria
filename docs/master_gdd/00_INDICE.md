# AETHERIA: Guerra dei Tre Regni
## Master Design & Engineering Document (GDD + Architettura + Roadmap)

> **Versione:** 1.0 — Dicembre 2026
> **Ruoli:** Lead Game Designer · Technical Architect · Game Director
> **Stack:** Client **Godot 4.x** (GDScript) · Backend **Node.js 22 LTS + TypeScript** · PostgreSQL · Redis
> **Genere:** MMORPG 3D tab-target, grind/farming met1n2-like modernizzato, mondo persistente dinamico, guerra tra Regni stile Abyss/Battlefield (senza volo).

---

## 0.1 Come usare questo documento con un LLM

Questo documento è progettato per essere **eseguito a step**. Ogni capitolo è autonomo e linkabile.

**Regole operative (da incollare all'inizio di ogni sessione):**
1. Leggi `00_INDICE.md` (questo file), il capitolo pertinente allo step e `09_Roadmap_Step_LLM.md` → step corrente.
2. Leggi `PROGRESS.md` e `DECISIONS.md` (registro delle decisioni architetturali, ADR) nella root del progetto.
3. **Uno step per sessione.** Non anticipare step futuri se non esplicitamente richiesto.
4. **I dati sono la fonte di verità:** classi, skill, item, mob, zone, tabelle XP, drop vivono in `shared/data/*.json` validati da schema. Il codice legge i dati, non li hardcoda.
5. Ogni step termina con: test verdi, aggiornamento `PROGRESS.md`, eventuale nuovo ADR in `DECISIONS.md`, e il **prompt del prossimo step** già pronto.
6. Quando un valore numerico in questo documento è "indicativo", va implementato come **parametro configurabile** e bilanciato con la telemetria.

---

## 0.2 Indice dei capitoli

| # | File | Contenuto |
|---|---|---|
| 01 | [01_Visione_Lore_MondoDinamico.md](01_Visione_Lore_MondoDinamico.md) | Visione, pilastri, ritmo sessioni, storia, Regni, antagonisti, **World State Director** e mondo che cambia |
| 02 | [02_Classi_Razze_Combat.md](02_Classi_Razze_Combat.md) | Razze, 4+1 classi con 2 specializzazioni, skill, sistema tab-target, feel, formule 1–150 |
| 03 | [03_Progressione_Farming_Economia.md](03_Progressione_Farming_Economia.md) | Curva XP 1–50 rapida / 51–150 lenta, tabelle, upgrade, bonus, crafting, drop, valute, anti-inflazione, regole shop |
| 04 | [04_LevelDesign_Dungeon_Raid_Guerra.md](04_LevelDesign_Dungeon_Raid_Guerra.md) | Mondi, zone, metriche, hub, free roaming, dungeon, raid, world boss, **La Fenditura** (Abyss + Battlefield Rush/Conquista) |
| 05 | [05_Arte_Modelli3D_VFX.md](05_Arte_Modelli3D_VFX.md) | Analisi reference, art bible, palette, proporzioni, pipeline Blender→Godot, armature, skin premium, cavalcature, boss, VFX, budget |
| 06 | [06_Item_Boss_Cavalcature_Quest_Eventi.md](06_Item_Boss_Cavalcature_Quest_Eventi.md) | Cataloghi: armi, set armature, boss, cavalcature, skin shop, pet, quest secondarie, calendario eventi |
| 07 | [07_QoL_UX_UI.md](07_QoL_UX_UI.md) | HUD, finestre, Quality of Life prioritizzata, accessibilità, onboarding |
| 08 | [08_Architettura_Tecnica.md](08_Architettura_Tecnica.md) | Client/Server split, servizi Node, protocollo, tick, AOI, DB schema, sicurezza, scalabilità, migrazione dal prototipo |
| 09 | [09_Roadmap_Step_LLM.md](09_Roadmap_Step_LLM.md) | 38 step sequenziali con Obiettivo / Output / Definition of Done / Prompt successivo + template "Content Factory" |

---

## 0.3 I 5 Pilastri (sintesi)

1. **Potere visibile** — Ogni ora di gioco produce un cambiamento percepibile: un livello, un +1, una skill che diventa Maestro, un'armatura nuova che si vede da lontano.
2. **Grind con ritmo** — Il farming è il cuore, ma è spezzato in cicli da 30 secondi, 5 minuti, 20 minuti e 60 minuti, ognuno con una ricompensa chiara.
3. **Il Regno conta** — Appartenere a un Regno (fazione) ha conseguenze: territorio, buff, rivalità, storia.
4. **Un mondo che respira** — Zone che si corrompono, invasioni, carovane, avamposti conquistati, capitoli stagionali che modificano il mondo in modo permanente.
5. **Facile da imparare, profondo da padroneggiare** — Tab-target leggibile, 8 tasti principali, ma una profondità enorme in build, bonus, upgrade e gestione delle masse di mostri.

---

## 0.4 Analisi delle immagini di riferimento allegate

| # | Reference | Cosa osservo | Cosa integriamo | Cosa evitiamo |
|---|---|---|---|---|
| 1 | met1n2 – battaglia di massa | Decine di giocatori a cavallo, nameplate colorati per Regno/gilda, aure di skill verdi/azzurre, minimappa circolare in alto a destra, barra compatta in basso | **Guerra dei Regni** di massa, combattimento a cavallo, colori di Regno sui nameplate, LOD dei nameplate | Caos illeggibile: limitiamo VFX alleati a opacità 40% e nameplate a 30 visibili |
| 2 | met1n2 – Drago Rosso nel deserto | World boss gigantesco (scala 15–20× il player), barra HP in alto al centro, decine di player che lo assaltano, fiamme | **World Boss open world** con barra HP raid, contributo danni, fasi | Boss che "stanno fermi": aggiungiamo telegrafi, fasi e add |
| 3 | met1n2 – mappa dei 3 Regni | 3 Regni (rosso a sud, ocra a nord-ovest, blu/verde a est) e una zona neutra centrale bruna | **Tre Regni + zona contesa centrale (La Fenditura)**, stendardi e stemmi per Regno | Copia 1:1 di nomi/stemmi: tutto rinominato e ridisegnato |
| 4 | met1n2 – key art (pagoda luminosa, non-morti) | Palette tramonto viola/arancio, pagoda con luce sulla cima, armature ornate con gemme turchesi e spuntoni, sacerdote non-morto come leader | **Pagoda dell'Eclissi** (dungeon a 9 piani), antagonista **Xal-Morith**, linguaggio visivo delle armature high-tier (gemme turchesi, spallacci enormi) | Sovraccarico di dettagli che non leggono a distanza di gioco |
| 5 | vov – collezione 30° anniversario | Cavalcature (leone celeste, orso corazzato), set estetici (transmog), pet, oggetti decorativi housing | **Collezioni account-wide**: cavalcature, costumi, pet, decorazioni casa clan | Vendere potere: lo shop resta estetico |
| 6 | Paesaggio stilizzato (pini, rovine, fasci di luce verdi) | Stile painterly stilizzato, colori saturi ma armoniosi, **fasci di luce verticali** che segnalano obiettivi | Fasci di luce come **segnalatori di eventi dinamici/Monoliti** visibili da lontano | Fogliame troppo denso che uccide FPS |
| 7 | vov D&D – portale verde | Portale di pietra monumentale con energia verde, montagne | **Portali Antichi** che collegano i 4 mondi | — |
| 8 | vov The War Within – caverne | Bioma sotterraneo blu/viola bioluminescente, nemici insettoidi (ragni) | **Mondo 2: Sottomondo di Cristallo**, boss **Regina Chitinea** | — |
| 9 | Drago volante viola | Drago cavalcabile con ali enormi | Draghi come **cavalcature terrestri** (corrono, saltano, planata breve di 2 s non controllabile) e come **taxi su rotte fisse** | **Il volo libero:** escluso per scelta di design (protegge PvP, level design e mondo) |
| 10 | Hub stilizzato caldo | Città hub con scalinate, bracieri, tracker missioni a destra, minimappa in alto a destra | Layout HUD (tracker destra, minimappa alto-destra), **hub con punti focali verticali** | Tracker che copre metà schermo: max 5 voci, collassabile |
| 11 | Dragon Nest – dungeon | Party frames a sinistra, minotauro boss, archi di fendente bianchi, contatore **"2087 POINTS"** | **Punteggio dungeon (S/A/B/C)**, contatore combo/massacro, VFX fendente ad arco | Stile chibi: manteniamo proporzioni eroiche |
| 12 | Concept fortezza montana | Fortezza con stendardi blu, ponte di corda, lanterne, pioggia, luce drammatica | **Fortezze della Fenditura**, illuminazione drammatica con meteo, lanterne come linguaggio di "zona sicura" | — |
| 13 | Gameplay foresta scura | Camera alta, nameplate puliti, hotbar centrale con barre HP/MP ai lati | Nameplate minimal, barre HP/MP integrate alla hotbar | — |
| 14 | MMO moderno – valle | Elite con barra HP sopra la testa, quest tracker con obiettivi, notifiche, minimappa con nome zona | **Mob Elite** con cornice speciale, tracker con distanza e direzione | Notifiche spam: coda massima 3 |
| 15 | Canyon desertico | Canyon rossi, cielo terso, armi sulla schiena | Bioma **Deserto di Sabbiarossa**, armi riposte sulla schiena visibili | — |

**Sintesi direzione artistica:** *"Stilizzato-painterly eroico"* — la leggibilità e il calore orientale di met1n2, la cura e la saturazione controllata dello stile Warcraft, l'illuminazione drammatica dei concept moderni. Dettagli completi nel capitolo 05.

> **Nota IP:** met1n2, World of Warcraft, Aion, Dragon Nest e Battlefield sono **riferimenti di design**. Nomi, stemmi, modelli, mappe e lore di AETHERIA sono originali.

---

## 0.5 Punto di partenza: stato attuale del repository

Il progetto non parte da zero. Nel workspace esistono già:

- `game_client/` — Godot 4.7 Forward+: Vertical Slice (`scenes/VerticalSlice.tscn`) con terreno scolpito, villaggio Hanok, Monoliti, mob, combo 4 colpi, 4 skill, inventario 5×9, Fabbro +0..+9, HUD con sfere HP/MP, minimappa, 8 shader custom, 4 Autoload (`DataManager`, `GameManager`, `InventoryManager`, `CombatManager`).
- `game_server/` — Node.js autoritativo con WebSocket RFC 6455 custom, DB JSON atomico, combattimento, buff, Monoliti a ondate, chat con slash command, endpoint `/health`, 53 feature caricate.
- `tests/` — 35 test PyTest + test backend Node (tutti verdi) + audit qualità 100/100.

La roadmap (capitolo 09) prevede allo **Step 00** un audit e la decisione formale (ADR) su cosa riutilizzare: il client Godot viene evoluto, il backend viene migrato gradualmente verso un monorepo TypeScript con PostgreSQL/Redis mantenendo i test esistenti come rete di sicurezza.

---

## 0.6 Glossario

| Termine | Significato |
|---|---|
| **Regno** | Una delle 3 fazioni giocabili (Solaris, Kharun, Lunaris) |
| **Clan** | Gilda di giocatori (max 60 membri, cresce di livello) |
| **Monolito** | Pietra corrotta caduta dal cielo nelle zone; distrutta evoca ondate (equivalente funzionale delle "Metin") |
| **La Fenditura** | Zona PvPvE centrale persistente (equivalente funzionale dell'Abyss) |
| **WSD** | World State Director — servizio server che gestisce lo stato dinamico del mondo |
| **TTL** | Time To Level — minuti/ore attesi per salire di un livello |
| **TTK** | Time To Kill — secondi attesi per uccidere un bersaglio |
| **AOI** | Area Of Interest — area entro cui il server invia aggiornamenti al client |
| **Canale** | Copia parallela di una zona (CH1–CH6) per distribuire la popolazione |
| **Yang** | Valuta principale scambiabile (oro) |
| **Frammenti di Stella** | Valuta premium dello shop |
| **Onore** | Valuta PvP vincolata al personaggio |
| **DoD** | Definition of Done — criteri di completamento di uno step |
| **ADR** | Architecture Decision Record — registro di una decisione tecnica |
