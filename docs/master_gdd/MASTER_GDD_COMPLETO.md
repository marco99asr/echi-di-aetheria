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


---

# 01 — Visione, Tone & Identità · Storia, Lore e Mondo Dinamico

---

# PARTE A — VISIONE

## A.1 Elevator pitch

> *"Raduni venti lupi corrotti, li spazzi via con un Vortice della Spada, la tua lama +9 brucia d'oro, un Monolito precipita all'orizzonte con un fascio di luce viola. La sera il tuo Regno sfonda le mura della Fortezza di Kaldra nella Fenditura, settore dopo settore, e il tuo nome entra nella classifica degli Ufficiali."*

AETHERIA è un MMORPG 3D tab-target che prende il **ritmo di grinding semplice e soddisfacente di met1n2**, lo veste con una **direzione artistica stilizzata moderna**, lo inserisce in un **mondo persistente che cambia** e lo corona con una **guerra tra Regni** persistente e a modalità (Conquista / Corsa) in stile Abyss + Battlefield, **interamente a terra**.

## A.2 Perché la formula met1n2 funziona — e cosa modernizziamo

| Elemento | Perché funziona | Come lo modernizziamo |
|---|---|---|
| Tirare masse di mostri e spazzarli in AoE | Efficienza visibile, dopamina continua, skill expression semplice ("quanti ne reggo?") | Cap di aggro attivi (15), contatore **Massacro**, hitstop, bonus XP a catena, mob che si raggruppano in modo naturale |
| Rocce Metin | Obiettivo breve (2–5 min) dentro il grind, loot concentrato | **Monoliti** con 8 varianti, ondate a soglie, impatto sulla **Corruzione di zona** |
| Upgrade +0..+9 con rischio rottura | Tensione, economia di materiali, sink di Yang | Probabilità sempre visibili, **pity** per oggetto, Papiro di protezione ottenibile in gioco |
| Bonus casuali sugli oggetti | Caccia infinita al "pezzo perfetto" | Reroll totale, aggiunta bonus, **blocco di 1 bonus** a costo crescente |
| Libri abilità → Maestro → Gran Maestro | Progressione lunga, orizzontale, sempre qualcosa da fare | Pity sui fallimenti di lettura, libri scambiabili, gradi con VFX visibilmente diversi |
| Regni e guerra | Identità, rivalità, storie emergenti | **La Fenditura** persistente + modalità istanziate bilanciate |
| Controlli semplici | Accessibile anche a chi non gioca MMO | Tab-target + click-to-move + WASD con priorità chiara (WASD annulla il percorso) |

**Problemi storici di met1n2 che risolviamo esplicitamente:**

| Problema | Soluzione AETHERIA |
|---|---|
| Pay-to-win (statistiche nello shop) | Shop **solo estetico + comodità con equivalente in gioco**; "linee rosse" scritte (cap. 03) |
| Bot e farming automatizzato | Server autoritativo, euristiche comportamentali, nessun "auto-hunt" ufficiale, revisione GM |
| Grind piatto e vuoto oltre il 75 | Endgame a strati: dungeon a punteggio, raid, Fenditura, Risveglio, Pietre Draconiche, eventi dinamici |
| UI datata, inventari pieni | QoL moderne: borsa materiali illimitata, filtri loot, ordinamento, mercato con ricerca |
| Poca narrativa | Trama in 4 atti, capitoli stagionali che cambiano il mondo in modo permanente |

## A.3 I pilastri di design (con "test di validazione")

Ogni feature proposta deve superare almeno 2 di questi test.

| Pilastro | Domanda di validazione |
|---|---|
| **1. Potere visibile** | Dopo 1 ora con questa feature, il giocatore *vede* di essere più forte (numeri, aspetto, velocità)? |
| **2. Grind con ritmo** | La feature si inserisce in un ciclo con ricompensa chiara entro 30 s / 5 min / 20 min / 60 min? |
| **3. Il Regno conta** | La feature rafforza l'appartenenza al Regno o crea rivalità positiva? |
| **4. Mondo che respira** | La feature lascia una traccia nel mondo (stato zona, NPC, mappa, classifica)? |
| **5. Facile/profondo** | Si capisce in 10 secondi? Offre ottimizzazione per 100 ore? |

## A.4 Ritmo delle sessioni — i 5 cicli annidati

| Ciclo | Durata | Attività tipica | Ricompensa |
|---|---|---|---|
| **Micro** | 20–40 s | Tirare un gruppo di 6–15 mob, AoE, raccogliere | XP, Yang, materiali, contatore Massacro |
| **Breve** | 3–6 min | Distruggere un Monolito, completare un evento di zona | Bauletto, libro abilità (raro), riduzione Corruzione |
| **Medio** | 15–30 min | Dungeon a 5, missione di caccia, carovana | Equip, materiali upgrade, punteggio S/A/B |
| **Lungo** | 45–90 min | World boss, assedio della Fenditura, raid | Loot unico, Onore, avanzamento Regno |
| **Meta** | Settimana / Stagione | Raid lockout, classifica Abisso, capitolo stagionale | Titoli, skin di rango, cambiamenti permanenti del mondo |

**Sessione tipo da 60 minuti (giocatore livello 70):** 5' gestione inventario/mercato → 25' grind in zona con 2 Monoliti → 20' dungeon con il clan → 10' consegna missioni giornaliere e lettura libri abilità.

## A.5 Sensazione di potere — la scala visibile

| Ogni... | Cosa cambia visivamente |
|---|---|
| Livello | Numeri di danno più alti, +punti statistica, notifica a schermo con colonna di luce |
| 10 livelli | Nuovo **tier di armatura** con silhouette diversa (cap. 05/06) |
| Grado skill | Il VFX della skill cambia colore e dimensione: Novizio (bianco) → Maestro (azzurro) → Gran Maestro (oro) → Leggendario (viola con particelle) |
| Upgrade arma | +7 bagliore azzurro, +8 rune viola scorrevoli, +9 aura oro-fuoco con scintille |
| Cavalcatura | Cavallo base (25) → corazzato (40) → da guerra (55) → esotiche (70+) |
| Rango Abisso | Titolo sopra il nome, mantello di rango, aura ai piedi per i ranghi Ufficiali |

## A.6 Equilibrio solo / gruppo / massa

| Modalità | % contenuto | XP/ora relativa | Ricompense distintive |
|---|---|---|---|
| **Solo** (grind, Monoliti, quest, missioni di caccia) | 55% | 100% (base) | Materiali, Yang, libri, equip di tier |
| **Gruppo 2–5** (dungeon, elite, party grind) | 30% | 115–130% (bonus party) | Equip da dungeon, set, pezzi rari |
| **Massa 10–200** (raid, world boss, Fenditura, invasioni) | 15% | 80–110% | Oggetti unici, cavalcature, titoli, Onore, buff di Regno |

**Regola d'oro:** il contenuto di massa **non deve essere la fonte di XP più efficiente**, altrimenti diventa obbligatorio. Deve dare **cose che non si ottengono altrove** (identità, prestigio, estetica unica, influenza sul mondo).

## A.7 Target e posizionamento

- **Pubblico primario:** ex giocatori di met1n2/Silkroad/Aion (25–40 anni) che vogliono quel feeling con grafica e QoL moderne.
- **Pubblico secondario:** giocatori di ARPG/MMO casual attratti da collezioni, estetica, cavalcature.
- **Piattaforma:** PC (Windows/Linux) al lancio; client Godot permette in futuro Steam Deck (controller) e macOS.
- **Modello di business:** Free-to-play con shop cosmetico, Battle Pass stagionale e abbonamento opzionale "Patto del Viandante" (solo comodità con equivalenti in gioco). Dettagli e linee rosse nel cap. 03.

---

# PARTE B — STORIA E LORE

## B.1 Cosmologia

Il mondo di **Aetheria** è nato dall'**Aether**, l'energia luminosa che scorre sotto la terra lungo vene chiamate **Correnti**. Al centro del continente, nel punto in cui tutte le Correnti convergono, gli antichi costruirono la **Cittadella del Sigillo**: un faro (la pagoda luminosa della key art) che manteneva l'equilibrio tra Aether e il suo opposto, l'**Eclissi** — una forza di vuoto che consuma luce, memoria e vita.

Mille anni prima del gioco, durante la **Notte Spezzata**, il Sigillo si incrinò. La Cittadella sprofondò creando **La Fenditura**, una ferita di terra spaccata che separa i tre territori abitati. Da allora l'Eclissi filtra nel mondo sotto forma di **Monoliti**: frammenti di roccia nera percorsa da magma viola che precipitano dal cielo, corrompono la terra e animano i morti.

## B.2 Linea temporale

| Era | Evento | Conseguenza in gioco |
|---|---|---|
| Era dei Draghi Primevi | 4 Draghi custodi (Fuoco, Ghiaccio, Giada, Vuoto) proteggono le Correnti | I 4 draghi sono i boss finali dei mondi 1–4 |
| Era del Faro | Costruzione della Cittadella del Sigillo | Rovine e tecnologia "aetherica" ovunque (portali, ascensori) |
| La Notte Spezzata | Il Sigillo si incrina, la Cittadella sprofonda | Nasce la Fenditura (zona PvP centrale) |
| Era delle Ceneri | Gli umani si dividono in 3 Regni rivali per il controllo dei frammenti del Sigillo | Rivalità tra Regni, motivazione della guerra |
| Era presente (anno 1012 P.N.) | Il **Culto dell'Eclissi** risveglia i Draghi corrotti e accelera la pioggia di Monoliti | Trama principale del gioco |

## B.3 I Tre Regni

| | **Regno di Solaris** | **Impero di Kharun** | **Dominio di Lunaris** |
|---|---|---|---|
| Colore | Cremisi e oro (rosso) | Ocra e bronzo (giallo) | Giada e argento (blu-verde) |
| Posizione | Sud (pianure fertili, fiume, pagode) | Nord-Ovest (steppe, altopiani, canyon) | Est (foreste di giada, laghi, nebbie) |
| Cultura | Disciplina, ordine monastico, culto del Sole | Clan di cavalieri, onore marziale, forgiatori | Mistici, studiosi, alleanza con gli spiriti |
| Capitale | **Hwaseong del Sole** | **Karak-Tor** | **Yeolin dei Mille Laghi** |
| Leader | Imperatrice Sohwa | Gran Khan Torvald Ashkar | Arcimaga Lien-Yu |
| Stemma | Fenice su sole | Due grifoni affrontati | Drago di giada su onda |
| Architettura | Hanok/pagode con tetti curvi rossi, legno laccato | Fortezze di pietra ocra, tende di feltro, stendardi | Padiglioni su palafitte, ponti, lanterne azzurre |
| Identità di gameplay | Bonus collettivi in difesa (+5% DEF quando difendono avamposti propri) | Bonus collettivi in attacco d'assedio (+10% danno alle strutture) | Bonus collettivi in mobilità/logistica (teletrasporto avamposti −20% costo/cooldown) |

> I bonus di Regno sono **piccoli e situazionali**, attivi solo nella Fenditura, per dare sapore senza creare un Regno "migliore".

**Scelta del Regno:** alla creazione del primo personaggio; tutti i personaggi dello stesso account su uno stesso server appartengono allo stesso Regno (evita spionaggio). Cambio Regno: una volta ogni 90 giorni con quest dedicata, mai durante una stagione di guerra.

## B.4 Antagonisti e figure chiave

| Figura | Ruolo | Dove appare |
|---|---|---|
| **Xal-Morith, l'Araldo Velato** | Gran Sacerdote del Culto dell'Eclissi, non-morto in vesti cerimoniali (ispirato alla key art). Vuole spegnere il Faro per sempre | Antagonista principale; avatar nella Pagoda dell'Eclissi, boss finale del Mondo 4 |
| **Ignivar, il Drago Cremisi** | Drago Primevo del Fuoco corrotto, dormiente sotto il Deserto di Sabbiarossa | World boss Mondo 1, raid "Nido di Brace" |
| **Glacirath, la Zanna Bianca** | Drago del Ghiaccio, imprigionato nel Monte Hakuren | Boss finale Mondo 1 (raid 10) |
| **Regina Chitinea Vel'Zhara** | Sovrana degli insettoidi del Sottomondo | Raid Mondo 2 |
| **Sylvanthe, la Giada Avvelenata** | Drago della Giada, trasforma foreste in veleno | Mondo 3 |
| **Umbraxis, il Vuoto che Divora** | Drago del Vuoto, forma finale dell'Eclissi | Raid finale Mondo 4 (livello 150) |
| **Maestro Baek** | Mentore NPC comune ai 3 Regni, ex guardiano del Faro | Tutorial e trama |
| **Il Mercante Senza Volto** | NPC neutrale che commercia con tutti i Regni nel Porto di Nefer | Hub neutrale, eventi economici |

## B.5 Trama portante in 4 Atti

| Atto | Mondo | Livelli | Sintesi | Climax |
|---|---|---|---|---|
| **I — La Pioggia Nera** | Aetheria (continente) | 1–60 | I Monoliti cadono sempre più spesso; il giocatore scopre il Culto e la profezia del Faro. I Regni si accusano a vicenda | Liberazione di Glacirath dal controllo del Culto; apertura del primo Portale Antico |
| **II — Le Radici del Mondo** | Sottomondo di Cristallo | 55–95 | Sotto la terra il Culto prosciuga le Correnti di Aether usando gli insettoidi | Caduta della Regina Chitinea; scoperta che i Regni stessi usano frammenti del Sigillo come armi |
| **III — Mare di Brace** | Arcipelago di Brace | 90–125 | Isole vulcaniche e pirati-alchimisti; corsa ai frammenti del Sigillo tra Regni | Purificazione di Sylvanthe; tregua instabile tra i Regni |
| **IV — L'Eclissi** | Regno dell'Eclissi | 120–150 | Il mondo rovesciato dove la luce è veleno; Xal-Morith tenta il rituale finale | Raid contro Umbraxis; il destino del Faro dipende dalla **stagione** (vedi B.7) |

## B.6 Erogazione della narrativa (regole)

- **Niente muri di testo:** massimo 300 caratteri per nodo di dialogo, massimo 4 nodi prima di un'azione.
- **Cutscene in-engine brevi** (15–45 s) solo per i climax di capitolo, saltabili.
- **Narrativa ambientale:** rovine, cadaveri, diari raccoglibili (collezione "Pagine del Faro", 120 pagine).
- **Voce del mondo:** gli NPC delle città commentano lo stato della zona (es. "Le carovane non arrivano da due giorni..." se la Corruzione è alta).

## B.7 Narrativa stagionale (il mondo evolve)

Ogni **Stagione** (12 settimane) è un capitolo con un obiettivo server-wide. L'esito, deciso dalle azioni dei giocatori, modifica il mondo **in modo permanente** fino alla stagione successiva o per sempre.

Esempio Stagione 1 — *"Le Mura di Hakuren"*:
- Obiettivo server: consegnare 50 milioni di "Pietre di Rinforzo" (materiale di farming) e uccidere 2 milioni di non-morti.
- Se completato prima della settimana 10: le mura del Monte Hakuren vengono ricostruite → nuovo hub permanente con portale, vendor e quest.
- Se fallito: il Monte cade sotto l'Eclissi → per la stagione successiva la zona diventa "Invasa" con mob élite e loot migliore, e un nuovo dungeon di riconquista.

**Entrambi gli esiti sono contenuto**, nessuno è una punizione pura.

---

# PARTE C — IL MONDO DINAMICO

## C.1 World State Director (WSD)

Il **WSD** è un servizio server (cap. 08) che ogni **60 secondi** valuta lo stato di ogni zona e canale, e pubblica eventi. Gestisce:

1. Stato e Corruzione delle zone
2. Pioggia di Monoliti
3. Eventi dinamici di zona (catene)
4. Invasioni e assedi PvE
5. Carovane commerciali
6. Ecologia dei mostri (Alfa, migrazioni)
7. Meteo e ciclo giorno/notte
8. Influenza dei Regni (dalla Fenditura)
9. Progetti server-wide stagionali
10. Eventi reattivi all'economia

## C.2 Stati di zona e Corruzione

Ogni zona (per canale) ha una **Corruzione** da 0 a 100.

```mermaid
stateDiagram-v2
    [*] --> Pacifica
    Pacifica --> Inquieta: Corruzione >= 40
    Inquieta --> Pacifica: Corruzione < 30
    Inquieta --> Corrotta: Corruzione >= 70
    Corrotta --> Inquieta: Corruzione < 60
    Corrotta --> Invasa: Corruzione = 100
    Invasa --> Liberata: Evento Invasione vinto
    Invasa --> Caduta: Evento Invasione perso
    Liberata --> Pacifica: dopo 6 ore
    Caduta --> Corrotta: dopo 2 ore (Corruzione 80)
```

**Variazioni di Corruzione (valori indicativi, configurabili):**

| Azione / Evento | Δ Corruzione |
|---|---|
| Monolito presente e non distrutto (ogni 10 min) | +1 |
| Monolito distrutto | −3 |
| World boss di zona non sconfitto entro la finestra | +8 |
| World boss sconfitto | −15 |
| Ogni 200 mob del Culto/non-morti uccisi | −1 |
| Evento dinamico di zona fallito | +4 |
| Evento dinamico di zona completato | −4 |
| Decadimento naturale con zona "Pacifica" | −1 ogni 30 min |

**Effetti per stato:**

| Stato | Effetti sul mondo | Effetti per il giocatore |
|---|---|---|
| **Pacifica** | Mondo normale, NPC tranquilli, carovane regolari | — |
| **Inquieta** | Cielo leggermente violaceo, Monoliti +50% frequenza, mob +10% danno | +10% drop materiali Eclissi |
| **Corrotta** | Nebbia viola, mob Élite corrotti (5% degli spawn), 1 vendor della città fugge, la musica cambia | +20% XP dai mob corrotti, quest "Purificazione" disponibili |
| **Invasa** | Evento Invasione di 30 minuti: il villaggio/hub della zona è assediato | Ricompense evento (bauli, Marchi di Zona, chance cavalcatura rara) |
| **Liberata** | Festa in città, fuochi d'artificio, bandiere | **Prosperità** 6 h: +10% XP, +5% drop, vendor −10% |
| **Caduta** | Il villaggio è occupato: niente vendor, punto di respawn spostato | Dungeon/evento di riconquista con loot +25% |

## C.3 Pioggia di Monoliti

- Ogni zona/canale genera una "ondata di caduta" ogni **20–40 minuti** (random uniforme), con **3–6 Monoliti** in punti di spawn predefiniti (8–14 per zona).
- Un **fascio di luce verticale** (reference immagine 6) visibile da 400 m segnala la caduta, 10 secondi prima dell'impatto, con un suono di tuono e un'icona sulla minimappa.
- Il Monolito ha HP scalati sul livello della zona e **ondate di difensori** al 75%/50%/25% (già implementato nel prototipo).
- **8 varianti:** Dolore (base), Battaglia (difensori élite), Ombra (invisibilità ciclica), Brace (zona di fuoco a terra), Gelo (rallentamento), Giada (cura i mob vicini), Avidità (molto Yang, pochi HP, scappa!), **Re dei Monoliti** (raro, 1% — mini-boss di gruppo con loot garantito di libro abilità).
- **Loot:** tabella dedicata con libri abilità (0,8–3%), pietre spirituali, materiali di upgrade, Yang, scrigni.

## C.4 Eventi dinamici di zona (catene free roaming)

Ogni zona ha **6–10 catene di eventi** che il WSD avvia in base a condizioni (ora del giorno, stato zona, popolazione).

Esempio — *Deserto di Sabbiarossa, catena "La Carovana del Sale"*:
1. **Scorta** (8 min): una carovana parte dall'oasi; i banditi attaccano in 3 punti.
2. **Se riuscito →** "Il mercato dell'oasi": un mercante rarissimo vende per 20 minuti oggetti scontati.
3. **Se fallito →** "I banditi festeggiano": accampamento con capo bandito élite e bottino della carovana recuperabile.
4. Entrambi gli esiti portano al passo finale **"Il Re delle Dune"** (boss di zona).

**Ricompense:** contributo personale (danno + cure + obiettivi) → oro/argento/bronzo con soglie minime per evitare AFK.

## C.5 Invasioni e assedi PvE

Quando una zona diventa **Invasa**:
- Il villaggio della zona viene circondato da 3 ondate di forze del Culto (8 min ciascuna) + un **Generale dell'Eclissi** finale.
- Le guardie NPC combattono e possono morire; ogni NPC salvato aumenta la ricompensa finale (+2% ciascuno).
- **Esito:** se vinto → stato Liberata; se perso → stato Caduta.
- Le invasioni sono **annunciate su tutto il server** 5 minuti prima, con teletrasporto gratuito al villaggio per chi è nella fascia di livello.

## C.6 Carovane commerciali

- Ogni ora reale partono carovane tra capitali, villaggi e il Porto di Nefer.
- Le carovane portano merci che **influenzano i prezzi dei vendor NPC** della destinazione (±10%).
- Possono essere **scortate** (PvE, contro banditi) o, nella Fenditura e nelle zone di confine, **assaltate da altri Regni** (PvP).
- Una carovana distrutta crea scarsità temporanea → evento "Rifornimento urgente" con quest di raccolta ben pagate.

## C.7 Ecologia dei mostri

- Il server conta le uccisioni per **specie × zona × ora**.
- Se una specie viene cacciata oltre una soglia (es. 3.000 lupi/h su un canale) → spawna un **Alfa** (élite con nome, loot raro, annuncio di zona) e la specie si "dirada" (−30% spawn) per 20 minuti, mentre aumentano i suoi predatori o una specie rivale. Questo **sposta naturalmente** i giocatori ed evita campi sempre identici.
- **Migrazioni notturne:** di notte alcune specie si spostano (es. i non-morti escono dai cimiteri verso le strade).

## C.8 Influenza dei Regni

Il controllo degli avamposti nella Fenditura (cap. 04) produce **Influenza** per ogni Regno. Effetti sul resto del mondo:

| Influenza del Regno | Effetto nelle zone del Regno |
|---|---|
| ≥ 33% degli avamposti | **Benedizione del Regno I:** +5% XP |
| ≥ 50% | **Benedizione II:** +10% XP, +5% Yang |
| ≥ 66% + Cittadella | **Benedizione III:** +10% XP, +10% Yang, accesso al World Boss del Regno |
| < 15% (sotto pressione) | **Spirito di Resistenza:** +15% Onore guadagnato e quest di contrattacco |

## C.9 Progetti server-wide e monumenti

- **Progetti comunitari:** barre di avanzamento server per ricostruire ponti, fari, mura (materiali donati + uccisioni). Completati → cambiamento permanente (nuovi hub, scorciatoie, vendor).
- **Statue dei Primi:** il primo gruppo del server che uccide un boss di raid ottiene una statua con i nomi nella capitale del proprio Regno per l'intera stagione.
- **Cronaca del Server:** un registro in-game (libro nella capitale) che elenca automaticamente gli eventi storici (primi kill, conquiste, invasioni).

## C.10 Ciclo giorno/notte e meteo

- **1 giorno di gioco = 2 ore reali** (80 minuti di giorno, 40 di notte).
- **Notte:** spawn di non-morti e mob notturni rari (+15% XP su di essi), lanterne accese, visibilità ridotta (minimappa resta piena), Monoliti più luminosi.
- **Meteo per bioma:** pioggia (reference immagine 12), neve, tempeste di sabbia (visibilità ridotta, mob del deserto +10% velocità), nebbia della giada.
- Il meteo ha **effetti leggeri e leggibili** (mai punitivi): es. la pioggia potenzia le skill di fulmine dello Sciamano del 5%.

## C.11 Eventi reattivi all'economia

Il WSD legge i KPI economici (cap. 03) e crea eventi correttivi:
- Prezzo medio del minerale di ferro > soglia → evento "Vena Ricca" in una miniera (+100% minerale per 1 h).
- Troppi Yang in circolazione → evento "Asta del Mercante Senza Volto" (oggetti estetici rari venduti solo per Yang: sink).
- Troppo pochi Papiri Consacrati sul mercato → Monoliti con +50% chance di Papiro per 2 h.

## C.12 Modello dati dello stato del mondo (esempio)

```json
{
  "zoneId": "desert_sabbiarossa",
  "channel": 2,
  "corruption": 72,
  "state": "CORRUPTED",
  "stateSince": "2026-12-02T19:40:00Z",
  "activeMonoliths": [
    { "id": "mono_8812", "variant": "brace", "hpRatio": 0.43, "spawnPoint": 5 }
  ],
  "activeEvents": [
    { "chainId": "salt_caravan", "step": 2, "endsAt": "2026-12-02T20:15:00Z" }
  ],
  "ecology": { "desert_scorpion": { "killsLastHour": 3120, "alphaSpawned": true } },
  "weather": "sandstorm",
  "timeOfDay": "night",
  "kingdomInfluenceBuff": { "solaris": "BLESSING_II" },
  "prosperityUntil": null
}
```


---

# 02 — Classi, Razze e Combat System (Tab-Target)

---

## 1. Razze

### 1.1 Principi
- Le razze sono **identità estetica e narrativa**, con passivi **minimi** (mai più del 2–5% su statistiche non decisive).
- **Tutte le combinazioni razza × classe sono permesse** (2 generi ciascuna).
- **Vincolo tecnico chiave:** tutte le razze condividono **lo stesso scheletro umanoide** (`SkeletonProfileHumanoid` di Godot), con varianti di proporzione via scala ossa + blend shape. Così armature e animazioni si riutilizzano (cap. 05).

### 1.2 Razze al lancio

| Razza | Aspetto | Proporzioni | Passivo (piccolo) | Personalizzazione distintiva |
|---|---|---|---|---|
| **Umani (Hanren)** | Tratti asiatico-eurasiatici, versatili | Base (1,0) — 7,5 teste | +3% XP dalle missioni | Tatuaggi di clan, acconciature lunghe |
| **Elfi Lunari (Sylvae)** | Orecchie lunghe, pelle chiara o azzurrina, occhi luminosi | Più slanciati (+4% altezza, −6% larghezza spalle) | +3% velocità fuori combattimento | Segni lunari sul viso, capelli argento/blu |
| **Draconidi (Ryuujin)** | Corna, scaglie su collo e braccia, coda corta | Più massicci (+3% altezza, +6% spalle) | +5% resistenza al fuoco | Corna (12 forme), colore scaglie, coda (attachment osseo) |

### 1.3 Razza post-lancio
| **Volpidi (Kitsune)** | Orecchie e 1–3 code di volpe | Leggermente più bassi (−3%) | +5% velocità di raccolta (mestieri) | Numero/colore code (estetica sbloccabile) |

> **Perché solo 3+1:** ogni razza aggiuntiva moltiplica il lavoro di fitting delle armature (cap. 05). Con 3 razze × 2 generi = **6 fit** per ogni pezzo d'armatura, gestibili.

---

## 2. Classi

### 2.1 Panoramica

| Classe | Fantasy | Armatura | Armi | Ruoli (spec A / spec B) | Risorsa secondaria |
|---|---|---|---|---|---|
| **Guerriero** | Il muro d'acciaio / la tempesta di lame | Pesante | Spada a una mano, Spadone a due mani | Tank-Bruiser / DPS AoE melee | **Furia** (0–100) |
| **Ninja** | Ombra letale / arciere del vento | Leggera | Pugnali doppi, Arco | DPS single-target melee / DPS ranged | **Concentrazione** (5 cariche) |
| **Sura** | Guerriero maledetto / stregone oscuro | Media | Spada runica, Catalizzatore | Bruiser magico / Caster AoE | **Corruzione** (0–10 stack) |
| **Sciamano** | Voce del drago / guaritore | Leggera | Ventaglio, Campanella | DPS magico + buff / Healer | **Armonia** (0–100) |
| **Lanciere del Vento** *(espansione, Step 29)* | Cavaliere-lancia, trasformazione in bestia | Media | Lancia, Alabarda | Bruiser mobile / DPS a cavallo | **Ferocia** |

**Specializzazione:** scelta al **livello 10** con quest dedicata (resettabile in città, costo in Yang crescente). Prima del 10 il personaggio usa 3 skill comuni della classe.

**Trinità morbida:** tutto il contenuto **fino al livello 50 e i dungeon normali** sono completabili con qualsiasi composizione. Raid e dungeon eroici premiano (ma non obbligano) Tank + Healer.

### 2.2 Struttura delle skill
Per ogni specializzazione:
- **6 skill attive** (sbloccate ai livelli 10, 12, 15, 18, 22, 26)
- **1 Ultimate** al livello 50 (cooldown 90–180 s)
- **2 passive** (livelli 30 e 70)
- **3 skill di cavalcatura** comuni (livello 55, cap. 06)
- **1 skill di Interruzione** comune a tutte le classi (livello 20): interrompe cast nemici, CD 15 s (fondamentale per le meccaniche dei boss)

### 2.3 GUERRIERO

**Meccanica — Furia:** si genera con colpi inflitti (+3) e subiti (+2). Le skill "finisher" consumano Furia per effetti potenziati. Decade di 5/s fuori combattimento.

**Spec A — Corpo d'Acciaio (Tank / Bruiser)**

| Skill | Liv. | Tipo | Effetto (Novizio → Leggendario) | CD | MP |
|---|---|---|---|---|---|
| Carica Possente | 10 | Dash + stun | Scatto 12 m, stun 1,0 → 2,0 s, danno 150 → 320% | 12 s | 40 |
| Ruggito di Sfida | 12 | AoE taunt | Provoca tutti i nemici entro 8 → 12 m per 4 s | 18 s | 50 |
| Corpo Forte | 15 | Buff | +DEF 15 → 45%, immunità knockback, 60 s | 45 s | 75 |
| Terremoto | 18 | AoE | Colpisce il terreno, 6 m, atterra (knockdown) 1,5 s | 16 s | 70 |
| Pelle di Ferro | 22 | Difensiva | −30 → −50% danno subito per 8 s | 60 s | 60 |
| Colpo dello Scudo (Finisher, 50 Furia) | 26 | Single | 300 → 600% danno, silenzio 3 s | 10 s | 30 |
| **Ult. Bastione del Drago** | 50 | Party | Scudo al party = 25% HP max del Guerriero per 10 s | 120 s | 150 |

**Spec B — Mente Affilata (DPS AoE / Grinder)** *(la "spec da massacro" iconica)*

| Skill | Liv. | Tipo | Effetto | CD | MP |
|---|---|---|---|---|---|
| Taglio a Tre Vie | 10 | Cono 3 colpi | 3 × 70 → 140% in cono 90°, 4 m | 10 s | 40 |
| Vortice della Spada | 12 | AoE attorno | 235 → 480%, raggio 4,8 m, knockback 2,5 m | 14 s | 60 |
| Aura della Spada | 15 | Buff | +ATK fisso + 80% STR per 60 s | 45 s | 80 |
| Lama Cadente | 18 | Salto AoE | Balzo 10 m, 200 → 420% raggio 3 m | 15 s | 55 |
| Furia Cieca | 22 | Buff | +25% velocità d'attacco, +10% danno subito, 20 s | 60 s | 50 |
| Onda Spezzante (Finisher, 60 Furia) | 26 | Linea | Onda 12 m × 3 m, 380 → 700% | 12 s | 40 |
| **Ult. Tempesta di Lame** | 50 | Canalizzata | 6 s di rotazione in movimento, 12 colpi × 90% raggio 5 m | 150 s | 200 |

### 2.4 NINJA

**Meccanica — Concentrazione:** 5 cariche generate da attacchi base e skill "generatrici"; le skill "consumatrici" scalano con le cariche spese.

**Spec A — Lama d'Ombra (Assassino melee)**

| Skill | Liv. | Effetto | CD |
|---|---|---|---|
| Agguato | 10 | Dalla furtività o alle spalle: 300 → 650%, +2 Concentrazione | 11 s |
| Colpo Rapido | 12 | 3 colpi veloci 60 → 120%, +1 Concentrazione ciascuno | 6 s |
| Velo d'Ombra | 15 | Furtività 10 s (fuori combattimento) / 3 s in combattimento con riduzione aggro | 30 s |
| Lama Avvelenata | 18 | Veleno 12 s, 40 → 90% al secondo | 14 s |
| Danza dei Pugnali | 22 | Consuma cariche: AoE 4 m, 100% + 60% per carica | 12 s |
| Passo dell'Ombra | 26 | Teletrasporto alle spalle del bersaglio (20 m), +30% crit 4 s | 18 s |
| **Ult. Mille Tagli** | 50 | Invulnerabile 2,5 s, colpisce fino a 8 bersagli 10 volte | 120 s |

**Spec B — Freccia del Vento (Arciere)**

| Skill | Liv. | Effetto | CD |
|---|---|---|---|
| Freccia Infuocata | 10 | 220 → 460% + bruciatura | 8 s |
| Pioggia di Frecce | 12 | AoE a terra 6 m (a distanza 25 m), 5 tick | 16 s |
| Tiro Ripetuto | 15 | 5 frecce rapide sul bersaglio, +1 Concentrazione ciascuna | 10 s |
| Freccia Esplosiva | 18 | Consuma cariche: esplosione 4 m | 12 s |
| Passo Leggero | 22 | Salto all'indietro 10 m + 30% velocità 4 s | 15 s |
| Trappola di Rovi | 26 | Radice 3 s in area 5 m | 20 s |
| **Ult. Falco Celeste** | 50 | Un falco spirituale colpisce in linea per 30 m, 1200% + penetrazione | 120 s |

### 2.5 SURA

**Meccanica — Corruzione:** ogni skill offensiva aggiunge 1 stack (max 10): +3% danno per stack, ma −0,5% HP al secondo per stack oltre il 5°. Skill "Purga" consuma gli stack per cura o esplosione. Rischio/ricompensa leggibile.

**Spec A — Lama Maledetta (Bruiser magico melee)**

| Skill | Liv. | Effetto | CD |
|---|---|---|---|
| Schiocco di Dita | 10 | AoE magica 2,4 m, 185 → 400%, knockback | 9 s |
| Vortice del Drago Nero | 12 | Trascina i nemici verso di sé (5 m) + danno | 16 s |
| Lama Incantata | 15 | Buff: aggiunge danno magico al 40 → 90% dell'INT ai colpi base, 60 s | 45 s |
| Paura | 18 | AoE fear 2 s (mob) / 1 s (PvP) | 25 s |
| Armatura Oscura | 22 | Riflette 10 → 25% del danno melee per 15 s | 50 s |
| Purga Esplosiva | 26 | Consuma stack: esplosione 4 m, 80% per stack | 10 s |
| **Ult. Eclissi Personale** | 50 | 10 s: stack al massimo senza perdita HP, +20% vampirismo | 150 s |

**Spec B — Magia Nera (Caster AoE)**

| Skill | Liv. | Effetto | CD | Cast |
|---|---|---|---|---|
| Colpo Oscuro | 10 | 250 → 520% a distanza 25 m | 6 s | 0,8 s |
| Fiamma Infernale | 12 | Linea di fuoco 15 m | 12 s | istantaneo |
| Spirito Maligno | 15 | Evoca uno spirito che attacca per 20 s | 30 s | 1,0 s |
| Globo Oscuro | 18 | Proiettile lento che esplode (5 m) | 14 s | istantaneo |
| Onda Oscura | 22 | AoE attorno 6 m + rallentamento 40% | 16 s | istantaneo |
| Purga Vitale | 26 | Consuma stack: cura del 2% HP per stack | 15 s | istantaneo |
| **Ult. Meteora Nera** | 50 | Meteora a terra (8 m) dopo 1,5 s, 1500% | 140 s | 1,5 s |

### 2.6 SCIAMANO

**Meccanica — Armonia:** si genera curando o colpendo; a 100 attiva la passiva "Risonanza" (le prossime 3 skill costano 0 MP e hanno +30% efficacia).

**Spec A — Voce del Drago (DPS magico + buff offensivi)**

| Skill | Liv. | Effetto | CD |
|---|---|---|---|
| Ruggito del Drago | 10 | Cono 6 m, 210 → 450%, knockback | 12 s |
| Fulmine del Drago | 12 | Catena su 4 → 6 bersagli | 9 s |
| Benedizione del Drago | 15 | Buff party: +10 → 20% crit, 5 min | 60 s |
| Talismano Volante | 18 | Proiettile rimbalzante 3 bersagli | 8 s |
| Spirito Tuonante | 22 | Totem 15 s che colpisce in area | 25 s |
| Riflesso | 26 | Buff party: riflette 10% danno, 5 min | 60 s |
| **Ult. Ascesa del Drago Celeste** | 50 | Si trasforma 12 s: tutte le skill diventano AoE | 150 s |

**Spec B — Mano Curatrice (Healer)**

| Skill | Liv. | Effetto | CD |
|---|---|---|---|
| Cura | 10 | Cura istantanea 300 → 650% del potere magico | 2 s |
| Rapidità | 12 | Buff: +10 → 20% velocità d'attacco e movimento, 5 min | 60 s |
| Fortificazione | 15 | Buff: +12 → 25% DEF, 5 min | 60 s |
| Purificazione | 18 | Rimuove 2 effetti negativi | 8 s |
| Cerchio Sacro | 22 | Area di cura continua 8 m, 10 s | 20 s |
| Resurrezione | 26 | Fuori combattimento istantanea, in combattimento 3 s di cast | 60 s |
| **Ult. Grazia di Aether** | 50 | Cura il party del 60% e rianima i morti entro 15 m con 30% HP | 180 s |

### 2.7 Lanciere del Vento (espansione)
Bruiser mobile con lancia; meccanica **Ferocia** che a 100 permette una trasformazione in **Bestia del Vento** per 15 s (nuovo set di skill). Pensato per la **cavalleria nella Fenditura**: bonus del 15% alle skill montate.

---

## 3. Combat System Tab-Target

### 3.1 Acquisizione del bersaglio

| Input | Azione |
|---|---|
| `Tab` | Cicla tra i nemici entro 30 m, ordinati per **distanza pesata dalla direzione della camera** (cono frontale 120° prioritario) |
| `Shift+Tab` | Ciclo inverso |
| `F` | Bersaglio nemico più vicino |
| `Click sinistro` su entità | Seleziona; doppio click = attacca/insegue |
| `Ctrl+Tab` | Cicla tra alleati del party (per gli healer) |
| `Alt` + tasto skill | Lancia la skill su se stessi (self-cast) |
| `Shift+F` | **Focus target** (secondo bersaglio fisso con frame dedicato) |

- **Bersaglio del bersaglio** mostrato nel frame (utile per vedere chi tanka).
- Il bersaglio resta selezionato anche fuori portata fino a 50 m (poi si deseleziona).
- **Priorità WASD** (già implementata): qualsiasi input WASD annulla click-to-move e inseguimento automatico.

### 3.2 Attacco base e combo
- **Combo base a 4 colpi** (moltiplicatori 1,00 / 1,05 / 1,15 / 1,45, il 4° con knockback 3,4 m e stagger 0,35 s — già nel `CombatManager` del prototipo).
- Tenere premuto `Spazio` (o click destro sul bersaglio) esegue l'auto-attacco continuo, con la combo che si azzera dopo 1,1 s senza colpi.
- Velocità d'attacco: intervallo base 0,52 s ÷ (Velocità/100), range 75–180%.

### 3.3 Skill: GCD, cast, cooldown
- **GCD (Global Cooldown):** 0,75 s per le skill attive (non per auto-attacco, pozioni, Interruzione).
- **Il 75% delle skill è istantaneo**; i cast massimi sono 1,5 s (eccetto canalizzate). Muoversi interrompe solo i cast, non le istantanee.
- **Queue di input:** 300 ms — una skill premuta durante il GCD viene eseguita appena possibile (fondamentale per il feel su rete).
- **Portata:** melee 3,2 m, ranged 25–30 m; la verifica di portata è server-side con tolleranza +0,5 m per compensare latenza.
- **Orientamento:** non richiesto per le skill single-target (tab-target puro). I **coni e le linee** si orientano automaticamente verso il bersaglio selezionato al momento del lancio.

### 3.4 Controllo (CC) e Diminishing Returns

| Categoria | Esempi | PvE | PvP (DR) |
|---|---|---|---|
| Stun / Knockdown | Carica Possente, Terremoto | Durata piena; i boss hanno barra "Stagger" | 100% → 50% → 25% → immune per 15 s |
| Root / Slow | Trappola di Rovi, Onda Oscura | Piena | DR separato, stesso schema |
| Fear / Silenzio | Paura, Colpo dello Scudo | Piena | DR separato |
| Knockback | Vortice, 4° colpo | Piena (eccetto immuni) | Ridotto del 50% |

**Boss:** non vengono storditi direttamente; ogni CC riempie una **barra Stagger**: quando è piena il boss è stordito 5 s e subisce +30% danno (incentiva la coordinazione senza meccaniche complesse).

### 3.5 Aggro e minaccia
- Minaccia = danno × 1,0 + cure × 0,5 + modificatori (tank spec ×3, Ruggito di Sfida = cima della lista per 4 s).
- I mob cambiano bersaglio solo se un altro supera il 110% (melee) o 130% (ranged) della minaccia del bersaglio attuale.
- **Leash:** i mob tornano allo spawn se trascinati oltre 25–30 m dal loro punto, rigenerando la vita.

### 3.6 Comportamento dei mob e design del "pull"
Il cuore della soddisfazione met1n2: **raccogliere tanti mob e spazzarli via**.

| Parametro | Valore indicativo |
|---|---|
| Mob in un gruppo (pack) | 4–8 |
| Distanza tra pack | 20–35 m |
| Raggio di aggro (vista) | 8–12 m (mob passivi: 0) |
| **Cap di attaccanti simultanei** su un giocatore | 15 (gli altri orbitano attorno in attesa) |
| Velocità mob | 85–95% della velocità del giocatore a piedi (si possono "tirare") |
| Respawn | 30–60 s (campi di grind), 3–10 min (élite), 1–4 h (boss di zona) |
| Danno del mob | Calibrato per far perdere ~25–35% HP con un pull di 10 mob del proprio livello, prima di spazzarli |

**Tipologie di mob:**
- **Normali** (70% degli spawn), **Veloci** (bassi HP, arrivano prima), **Robusti** (2× HP, lenti), **Caster** (stanno indietro: obbligano a muoversi), **Élite** (cornice d'oro, 8× HP, loot migliore), **Alfa** (ecologia, cap. 01), **Corrotti** (stato di zona).

### 3.7 Feedback e "feel" del combattimento

| Elemento | Specifica |
|---|---|
| **Hitstop** | Colpo normale 0 ms · critico 60 ms · 4° colpo combo 80 ms · kill di Élite/boss 120 ms (solo sul client che colpisce, mai sul server) |
| **Camera shake** | Ampiezza 0,05–0,25 m, durata 0,1–0,3 s; disattivabile; mai per colpi di altri giocatori |
| **Numeri di danno** | Bianchi (normale), gialli grandi con "CRIT!" (critico), azzurri "TRAF!" (trafiggente), rossi (danno subito), verdi (cure). Raggruppamento: in AoE i numeri si sommano in un unico numero grande se > 8 bersagli |
| **Reazioni al colpo** | Flash bianco/rosso del materiale 0,12 s, micro-knockback 0,2 m, animazione "hit" sui mob normali |
| **Contatore Massacro** | Ispirato al "POINTS" di Dragon Nest (ref. 11): kill entro 8 s l'una dall'altra aumentano il contatore; a 10/25/50/100 kill appare un banner ("MASSACRO!", "FURIA DI GUERRA!") e il bonus **Catena** dà +1% XP ogni 10 kill (max +15%) |
| **Audio** | 3 layer per impatto: "whoosh" dell'arma + impatto del materiale (carne/metallo/pietra) + "sweetener" a bassa frequenza sui critici |
| **Skill VFX** | Il colore e la scala cambiano per grado (Novizio → Leggendario, cap. 05) |
| **Morte dei mob** | Ragdoll leggero/dissolvenza in 1,5 s, Yang che "salta" verso il giocatore se l'auto-loot è attivo |

### 3.8 Animazioni di combattimento — regole di timing

| Fase | Durata tipica | Note |
|---|---|---|
| Anticipazione | 80–150 ms | Leggibilità; più lunga nelle skill pesanti |
| Frame d'impatto | 1 frame | Il client mostra l'impatto quando arriva la conferma del server o dopo 120 ms di predizione |
| Recupero | 150–350 ms | Annullabile con movimento o con un'altra skill dopo il 60% |
| Root motion | **Disattivato** | La posizione è autoritativa sul server; gli scatti (Carica, Balzo) sono interpolati dal server |

### 3.9 Statistiche e formule (scalate 1–150)

**Statistiche base:** VIT, INT, STR, DEX (coerenti con il prototipo e `GDD_Core.md`).

**Punti statistica:** 3 per ogni level-up fino al 50 (147), 2 dal 51 al 100 (100), 1 dal 101 al 150 (50) → **totale 297 punti** distribuibili, oltre ai valori base di classe. **Cap per statistica:** 90 al livello 90, poi +1 ogni 2 livelli → **120 al livello 150**. Con ~297 punti e 4 cap da 120 il giocatore **deve scegliere** (identità di build).

**Statistiche derivate (formule di riferimento):**

```
HP_max   = base_classe + 38 × (L−1) + 40 × VIT + bonus_equip
MP_max   = base_classe + 18 × (L−1) + 20 × INT + bonus_equip
ATK_fis  = 2 × L + 2 × STR + 0,6 × DEX + ATK_arma(upgrade) + buff
ATK_mag  = 2 × L + 2,4 × INT + 0,4 × DEX + ATK_mag_arma + buff
DEF_fis  = L + VIT + 0,35 × DEX + DEF_armatura + buff
Crit     = 5% + 0,25% × DEX + bonus  (cap 65%)
Traf.    = 3% + bonus (cap 50%)
VelAtk   = 100 + 0,35 × DEX + bonus  (75–180)
```

**Mitigazione (scala con il livello per evitare l'immunità):**

```
Riduzione = DEF / (DEF + 50 + 12 × L_attaccante)
Danno     = ATK_roll × moltiplicatore_skill × (1 − Riduzione) × varianza(0,95–1,05)
            × (2 se critico) × modificatori (forte contro mostri/umani, resistenze)
Trafiggente: ignora il 70% della DEF
```

*Esempio:* livello 100, DEF 1.600 del bersaglio → Riduzione = 1600 / (1600 + 50 + 1200) = 56%.

**Bonus "Forte contro"** (fondamentali nel gioco tipo met1n2): Forte contro Mostri, contro Non-morti, contro Animali, contro Orchi, contro Demoni, contro Umani (PvP). Valori tipici 5–30%. Rendono significativa la scelta dell'equip per zona.

### 3.10 Target di TTK (Time To Kill)

| Situazione | Livelli 1–50 | Livelli 51–150 |
|---|---|---|
| Mob normale, solo, attacco base | 2–4 colpi (1,5–3 s) | 3–6 colpi (2–4 s) |
| Pull di 10 mob con AoE | 2–3 skill (5–8 s) | 3–5 skill (8–14 s) |
| Élite di livello pari | 15–25 s | 25–45 s |
| Monolito, solo | 60–120 s + ondate | 120–240 s + ondate |
| Boss di dungeon (gruppo 5) | 90–150 s | 3–6 min |
| World boss (50–200 player) | 8–12 min | 10–20 min |
| PvP 1v1 equipaggiamento pari | 8–12 s | 10–15 s |

### 3.11 Gradi delle skill e libri

| Grado | Livelli skill | Come si avanza | VFX |
|---|---|---|---|
| **Novizio** | 1–20 | Punti skill (1 per livello) | Bianco |
| **Maestro** | M1–M10 | **Libri abilità** (drop da mob/Monoliti); lettura: 1 libro ogni 12 h, chance di successo 55% → 30% | Azzurro |
| **Gran Maestro** | G1–G10 | **Pergamene dello Spirito** (boss, dungeon), chance 35% → 15%, consumano anche un oggetto di "Esorcismo" opzionale per +10% | Oro |
| **Leggendario** | L | Quest epica personale per skill + **Cristallo Leggendario** (raid/Fenditura) | Viola con particelle |

- **Pity di lettura:** ogni fallimento dà +5% alla prossima lettura dello stesso grado (max +25%).
- **Pergamena della Concentrazione** (ottenibile in gioco e nello shop con limite settimanale): azzera l'attesa di 12 h. *Nota bilanciamento:* è comodità, ma accelera il potere → **limite di 3/settimana dallo shop**, illimitato solo da drop in gioco.

### 3.12 PvP: normalizzazione
- **Fenditura aperta:** statistiche reali + bonus "Abisso" (DEF PvP dagli equip guadagnati nel PvP).
- **Modalità istanziate (Guerra di Clan, Arena):** livelli portati al massimo della fascia, statistiche base normalizzate, l'equip conta al **70%** (riduce il divario senza annullare la progressione).
- Riduzione globale del danno PvP del 35% e delle cure del 20% per allungare il TTK rispetto al PvE.


---

# 03 — Progressione (1–50 vs 51–150), Farming, Drop & Economia

---

## 1. Filosofia della curva

| Fascia | Obiettivo emotivo | Durata target (gioco attivo) | Fonti di XP |
|---|---|---|---|
| **1–50 "Scoperta"** | Scorrevole, sempre una novità ogni 30–60 min (skill, zona, cavalcatura, dungeon) | **~14 h di grind puro / ~20 h reali** con quest | Quest 40%, mob 45%, dungeon 15% |
| **51–100 "Maestria"** | Il gioco "vero": build, upgrade, gruppi, Fenditura | **~150 h** | Mob 50%, dungeon/eventi 30%, quest/missioni 20% |
| **101–150 "Leggenda"** | Prestigio, raid, ottimizzazione, livelli che "pesano" | **~500 h** (≈ 300–350 h con bonus e catch-up) | Mob 45%, raid/dungeon 25%, eventi/Fenditura 30% |

> Il livello 150 **non deve essere necessario** per godersi l'endgame: raid e Fenditura hanno fasce dal 90 in su; il 150 è un traguardo di prestigio con sblocchi estetici e la Ultimate al grado Leggendario.

---

## 2. Curva XP — formula e tabella

### 2.1 Modello
Invece di una formula arbitraria, l'XP richiesta deriva dal **tempo desiderato per livello (TTL)**:

```
XP_mob(L)      = round(15 × L^1.2 + 10)            # XP di un mob normale di livello L
KPM(L)         = 6 (1–20) · 8 (21–50) · 10 (51–100) · 12 (101–150)   # kill al minuto attese
XP_richiesta(L) = XP_mob(L) × KPM(L) × TTL(L)       # XP per passare da L a L+1
```

Il TTL è definito su **ancore** e interpolato logaritmicamente tra un'ancora e l'altra. Uno script (`tools/gen_xp_table.ts`, Step 10) genera `shared/data/xp_table.json` con 149 righe.

### 2.2 Tabella delle ancore

| Livello | TTL target | XP mob | KPM | XP richiesta (L→L+1) |
|---|---|---|---|---|
| 1 | 1,5 min | 25 | 6 | 225 |
| 5 | 3 min | 114 | 6 | 2.052 |
| 10 | 5 min | 248 | 6 | 7.440 |
| 20 | 10 min | 556 | 6 | 33.360 |
| 30 | 18 min | 898 | 8 | 129.312 |
| 40 | 28 min | 1.265 | 8 | 283.360 |
| 50 | 42 min | 1.650 | 8 | 554.400 |
| **51** | **80 min** (salto di fascia) | 1.689 | 10 | 1.351.200 |
| 60 | 110 min | 2.052 | 10 | 2.257.200 |
| 70 | 2,5 h | 2.466 | 10 | 3.699.000 |
| 80 | 3,3 h | 2.893 | 10 | 5.786.000 |
| 90 | 4,3 h | 3.331 | 10 | 8.660.600 |
| 100 | 5,5 h | 3.778 | 10 | 12.467.400 |
| 110 | 7 h | 4.233 | 12 | 21.334.320 |
| 120 | 8,7 h | 4.695 | 12 | 29.296.800 |
| 130 | 10,7 h | 5.163 | 12 | 39.651.840 |
| 140 | 13,3 h | 5.637 | 12 | 54.115.200 |
| 149 | 16,7 h | 6.091 | 12 | 73.092.000 |

**Tempo cumulativo stimato (grind puro):** 1→50 ≈ 14 h · 50→100 ≈ 154 h · 100→150 ≈ 507 h.

### 2.3 Modificatori di XP

| Modificatore | Valore |
|---|---|
| **Differenza di livello mob − giocatore** | ≥ +10: 120% (cap) · +5..+9: 110% · −4..+4: 100% · −5..−9: 70% · −10..−14: 30% · ≤ −15: 5% |
| **Party** (entro 40 m) | XP totale × (1 + 0,10 × (membri − 1)), divisa in proporzione al livello; max 8 membri (+70%) |
| **Catena / Massacro** | +1% ogni 10 kill consecutive (max +15%) |
| **XP Riposata** | 5% della barra ogni 8 h offline (in città: ogni 6 h), accumulo max 150% di una barra; raddoppia l'XP dei mob finché non si esaurisce |
| **Prosperità di zona / Benedizione del Regno** | +5–10% (cap. 01) |
| **Anello dell'Esperienza** | +20%/+50% per 1–3 h (drop da eventi e shop; **stessi valori** in gioco e shop) |
| **Catch-up "Eco dei Veterani"** | Se l'account ha un personaggio ≥ L+20: +50% XP sui personaggi sotto il livello 100 |
| **Catch-up stagionale** | Dalla Stagione 2: XP richiesta −25% per i livelli 1–90 |
| **Cap totale dei moltiplicatori** | +200% (evita esplosioni combinando tutto) |

### 2.4 Penalità di morte
- Livelli 1–29: nessuna.
- Livelli 30–89: −2% della barra corrente (mai perdita di livello).
- Livelli 90+: −3% della barra corrente; protetta da **Amuleto del Viandante** (drop + ricompense missioni giornaliere, 5 cariche).
- Morte in PvP / Fenditura / eventi: **nessuna perdita XP** (non disincentivare il PvP).

---

## 3. Tier di equipaggiamento per livello

| Tier | Liv. | Fonte principale | Identità visiva (cap. 05) |
|---|---|---|---|
| T1 | 1 | Iniziale | Stoffa/pelle grezza |
| T2 | 10 | Vendor villaggio, quest | Pelle rinforzata, primi colori del Regno |
| T3 | 20 | Drop zone 15–25, quest | Cuoio e piastre leggere |
| T4 | 30 | Drop Valle dei Serpenti, dungeon 1 | Lamellare semplice, tabarro |
| T5 | 40 | Drop deserto, dungeon 2–3 | Lamellare decorato |
| T6 | 50 | Pagoda dell'Eclissi, world boss | Prima armatura "eroica" (gemme, rifiniture d'oro) |
| T7 | 55–60 | Sottomondo, craft | Cristalli bioluminescenti |
| T8 | 65–70 | Dungeon Mondo 2 | Chitina + metallo |
| T9 | 75 | Raid 1 + Fenditura | Set di raid con bonus 2/4 pezzi |
| T10 | 85–90 | Mondo 2 endgame | Effetto particellare leggero |
| T11 | 95–105 | Mondo 3 | Ossidiana e brace |
| T12 | 110–115 | Raid 2–3 | Silhouette spettacolari, spallacci enormi |
| T13 | 120–130 | Mondo 4 | Materiali "rovesciati" (luce nera) |
| T14 | 135–145 | Raid 4 + Alta Fenditura | Set con bonus 2/4/6 |
| T15 (Mitico) | 150 | Raid finale Umbraxis | Armatura animata (rune che scorrono, aura) |

**Gioielli** (collana, bracciale, orecchini) e **scudo/elmo/stivali** seguono tier ogni ~15 livelli.

---

## 4. Upgrade e miglioramento degli oggetti

### 4.1 Raffinazione +0 → +9 (Fabbro)
Coerente con `upgrade_table.json` del prototipo (rottura da +3 in su). Valori di riferimento:

| Da → A | Successo | Costo Yang (T6, liv. 50) | Materiali | Fallimento |
|---|---|---|---|---|
| +0 → +1 | 100% | 10.000 | — | — |
| +1 → +2 | 95% | 20.000 | — | Resta +1 |
| +2 → +3 | 90% | 40.000 | 1 Frammento di Ferro | Resta +2 |
| +3 → +4 | 80% | 80.000 | 2 Frammenti | **Distrutto** (o −1 con Papiro) |
| +4 → +5 | 70% | 150.000 | 1 Pelliccia + | Distrutto |
| +5 → +6 | 55% | 250.000 | 1 Perla Bianca | Distrutto |
| +6 → +7 | 40% | 400.000 | 1 Perla Blu | Distrutto |
| +7 → +8 | 28% | 650.000 | 1 Perla Rossa | Distrutto |
| +8 → +9 | 18% | 1.000.000 | 2 Perle Rosse + 1 Scaglia di Drago | Distrutto |

- **Costi scalati per tier:** moltiplicatore 0,2 (T1) → 6,0 (T15).
- **Pity per oggetto:** ogni fallimento salva +2% sull'oggetto (campo `upgradePity`), max +20%, azzerato al successo. Visibile nel tooltip.
- **Papiro Consacrato:** impedisce la distruzione (−1 livello). Fonti: Monoliti, dungeon, missioni settimanali, shop (limite 5/settimana).
- **Pergamena del Fabbro Maestro:** +10% successo (raro, solo in gioco).

### 4.2 Risveglio (dal T9 in su, oggetti +9)
- 5 Stelle (★1–★5), ognuna +4% statistiche base dell'oggetto.
- Successo 60/45/35/25/15%; il fallimento **consuma solo i materiali**, mai l'oggetto.
- Materiale: **Essenza Abissale** (Fenditura, raid) — collega PvE e PvP endgame.

### 4.3 Sistema dei bonus casuali
- Ogni arma/armatura/gioiello ha fino a **5 bonus casuali** (slot sbloccati: 1–2 al drop, gli altri con oggetti).
- Dal T9: **2 bonus rari** aggiuntivi (slot 6–7, "Bonus Draconici").

| Oggetto | Effetto | Fonte |
|---|---|---|
| Pergamena del Mutamento | Ritira tutti i bonus | Drop comune/medio, mercato |
| Benedizione del Mutamento | Aggiunge 1 bonus (fino a 4) | Drop raro |
| Pietra del Destino | Aggiunge il 5° bonus (chance 30%) | Boss/eventi |
| Sigillo di Ferma | Blocca 1 bonus durante il ritiro (costo crescente: 1, 2, 4 sigilli) | Missioni di caccia, Fenditura |
| Mutamento Draconico | Ritira i bonus rari 6–7 | Raid |

**Pool di bonus (esempi, valori T6 → T15):** HP max (+500 → +4.000), Forte contro Mostri (5 → 25%), Forte contro Umani (5 → 15%), Critico (3 → 10%), Trafiggente (3 → 10%), Velocità d'attacco (2 → 8%), Velocità di movimento (2 → 8%), Resistenze elementali (5 → 20%), Blocco (3 → 10%), Schivata frecce (3 → 10%), Rigenerazione HP (5 → 20%), Assorbimento MP (2 → 8%).

### 4.4 Pietre Spirituali (incastonamento)
- Fino a **3 slot** nelle armi e armature (sbloccati con "Trapano" dal T4).
- Gradi +0 → +4; raffinazione con chance; tipi: Colpo Mortale (crit), Ripetizione (vel. att.), Riduzione Magia, Difesa, Vitalità, Elusione, ecc.
- Rimozione: Pinza del Gioielliere (le pietre possono rompersi, chance 50%; con Pinza Superiore 0%).

### 4.5 Pietre Draconiche (endgame, dal livello 90)
- Pannello con **6 alloggiamenti elementali** (Diamante, Rubino, Giada, Zaffiro, Granato, Onice).
- Gradi Grezzo → Levigato → Raro → Antico → Leggendario → Mitico; purezza 0–4.
- Alchimia: combinare 2 pietre dello stesso grado per tentare il grado superiore (chance 60 → 20%).
- Bonus completo di set (6 pietre dello stesso grado) = un effetto unico.
- **Cap chiaro:** al massimo grado le Pietre danno ~15% della potenza totale del personaggio (progressione lunga ma non infinita).

### 4.6 Fascia del Retaggio
- Accessorio endgame che **assorbe una percentuale (1–25%) dei bonus** di un'arma o armatura sacrificata.
- Gradi: Bronzo (1–5%), Argento (6–10%), Oro (11–19%), Leggendaria (20–25%).
- Sink enorme di oggetti e Yang; i costumi della fascia sono una categoria estetica dello shop.

---

## 5. Crafting e Mestieri

| Mestiere | Raccolta / Produzione | Prodotti chiave | Collegamento |
|---|---|---|---|
| **Minatore** | Vene nelle zone (respawn 5 min, istanza personale) | Ferro, Argento, Ossidiana, Cristalli | Materiali upgrade, gioielli |
| **Pescatore** | Mini-gioco di tempismo (3 fasi) in 40 punti d'acqua | Pesci (cibo), **Perle** (rare), scrigni sommersi | Perle per l'upgrade +6/+9 (come met1n2) |
| **Erborista** | Erbe per bioma | Ingredienti di pozioni | Alchimia |
| **Alchimista** | Laboratorio in città | Pozioni (HP/MP/buff), elisir, solventi | Consumabili di grind |
| **Cuoco** | Fuoco da campo | Cibo con buff 30 min (+XP 5%, +HP, ecc.) | Supporto al grind e ai raid |
| **Raffinatore** | Fabbro di città | Lingotti, Perle raffinate, Trapani | Upgrade e incastonamento |

- Livello mestiere 1–50; nessun vincolo di classe; tutti i mestieri sullo stesso personaggio (account-wide la conoscenza delle ricette).
- **Lavoro in coda:** l'alchimista/raffinatore può produrre in serie mentre il giocatore è online (max 50 oggetti in coda) — QoL.

---

## 6. Zone di farming per fascia (sintesi)

| Fascia | Zone (cap. 04) | Mob tipici | Drop focus |
|---|---|---|---|
| 1–10 | Villaggio 1 e campi | Cani selvatici, lupi, cinghiali | Pozioni, T1–T2, Yang base |
| 10–25 | Villaggio 2, Boschi di confine | Lupi grigi, orsi, banditi | T3, Frammenti di Ferro, primi libri |
| 25–35 | Valle dei Serpenti | Uomini-serpente, ragni | T4, Pellicce +, Perle Bianche (rare) |
| 32–45 | Deserto di Sabbiarossa | Scorpioni, mummie, banditi delle dune | T5, Pietre Spirituali, libri M |
| 40–52 | Monte Hakuren | Yeti, guerrieri di ghiaccio | T5–T6, Perle Blu |
| 45–58 | Foresta Cremisi | Spiriti degli alberi, non-morti | T6, Papiri, libri M |
| 52–62 | Terre Ardenti di Kaldra | Demoni di fuoco | T6–T7, Scaglie di Drago |
| 55–95 | Sottomondo (5 zone) | Insettoidi, cristallini, nani corrotti | T7–T10, Cristalli, Pergamene dello Spirito |
| 90–125 | Arcipelago di Brace (5 zone) | Pirati alchimisti, elementali | T11–T12, Pietre Draconiche |
| 120–150 | Regno dell'Eclissi (5 zone) | Ombre, cavalieri dell'Eclissi | T13–T15, Essenze, materiali mitici |

---

## 7. Sistema di drop

### 7.1 Struttura delle tabelle di loot (data-driven)

```json
{
  "id": "loot_desert_scorpion",
  "yang": { "min": 180, "max": 320 },
  "guaranteed": [],
  "groups": [
    { "rolls": 1, "chance": 0.35, "entries": [
      { "item": "potion_red_m", "weight": 60, "qty": [1, 2] },
      { "item": "mat_scorpion_chitin", "weight": 40, "qty": [1, 1] }
    ]},
    { "rolls": 1, "chance": 0.04, "entries": [
      { "item": "gear_t5_random", "weight": 80 },
      { "item": "spirit_stone_random_0", "weight": 20 }
    ]}
  ],
  "rare": [
    { "item": "book_skill_random_m", "chance": 0.006, "pityKey": "skillbook_mob", "pityStep": 0.0015 }
  ]
}
```

### 7.2 Linee guida dei tassi

| Categoria | Mob normale | Élite | Monolito | Boss dungeon | World boss / Raid |
|---|---|---|---|---|---|
| Consumabili | 20–40% | 60% | 100% | 100% | 100% |
| Materiali comuni | 15–30% | 50% | 100% (x3–5) | 100% | 100% |
| Materiali upgrade (Perle ecc.) | 0,5–2% | 4–6% | 8–15% | 20–35% | garantiti |
| Equip del tier | 2–4% | 10% | 15% | 1–2 pezzi | 2–4 pezzi |
| Libri abilità | 0,3–1,0% | 2% | 0,8–3% | 5–10% | 15% |
| Oggetto raro firmato (es. arma unica) | — | 0,1% | 0,3% | 1–3% (con pity) | 2–5% (con pity) |
| Cavalcatura rara | — | — | 0,05% (Re dei Monoliti) | 0,5–1% (con pity) | 1% (con pity) |

### 7.3 Protezione dalla sfortuna (pity)
- Ogni oggetto raro ha una **chiave di pity** per personaggio: ogni tentativo fallito aumenta la chance di `pityStep`; al drop si azzera.
- **Garanzia dura** sulle cavalcature dei boss: drop garantito al 100° kill personale (se non già ottenuta).

### 7.4 Proprietà del loot
- **Open world:** il loot appartiene per **15 s** a chi ha fatto più danno (o al suo party), poi è libero (già implementato nel server prototipo).
- **Dungeon/raid:** **loot personale** (ogni giocatore riceve i propri drop) + "Scrigno del Clan" opzionale con distribuzione manuale per i raid organizzati.
- **World boss:** ricompensa per contributo (soglia minima 1% di danno o cure o 3 meccaniche completate).

### 7.5 Anti-abuso del farming
- **Niente penalità al giocatore umano** per ore lunghe di grind (è il cuore del gioco).
- La lotta ai bot avviene con **telemetria comportamentale** (cap. 08 §8): varianza dei tempi, pattern di percorso, assenza di interazione sociale, segnalazioni → revisione GM.

---

## 8. Economia

### 8.1 Valute

| Valuta | Scambiabile | Fonti | Usi | Cap |
|---|---|---|---|---|
| **Yang** | Sì | Mob, quest, vendita a NPC, mercato | Upgrade, teleport, mercato, mestieri, riparazioni estetiche | 99,9 mld per personaggio |
| **Onore** | No | Fenditura, guerre, assedi | Equip Abisso, estetica di rango, consumabili PvP | 50.000 |
| **Sigilli del Raid** | No | Raid, world boss | Pezzi di set, token di upgrade | 1.000/settimana guadagnabili |
| **Marchi di Zona** | No (account) | Eventi dinamici, invasioni | Vendor di zona (ricette, estetica, cavalcature di zona) | — |
| **Gettoni del Clan** | No | Attività di clan | Edifici clan, buff, decorazioni | — |
| **Gettoni Stagionali** | No | Eventi stagionali | Negozio stagionale (estetica, scatole evento) | Scadono a fine evento → convertiti in Yang |
| **Frammenti di Stella** | Account (vedi 8.6) | Acquisto reale; piccole quantità in gioco (Battle Pass free, eventi) | Shop premium | — |

### 8.2 Fonti (faucet) e pozzi (sink) di Yang

**Yang/ora solo indicativi:** liv. 10: 5.000 · liv. 30: 40.000 · liv. 50: 120.000 · liv. 75: 450.000 · liv. 100: 1.200.000 · liv. 125: 2.500.000 · liv. 150: 4.000.000.

| Pozzi principali | Peso stimato |
|---|---|
| Upgrade +0..+9 e Risveglio | 35% |
| Ritiro bonus / incastonamento | 15% |
| Tassa del mercato (5% sulla vendita) + listing (0,5%) | 15% |
| Teleport (1.000–20.000 per salto, scala con distanza/livello) | 8% |
| Mestieri e ricette | 7% |
| Reset spec / statistiche (costo crescente) | 5% |
| Clan (fondazione 1M, edifici, manutenzione settimanale) | 7% |
| Asta del Mercante Senza Volto (estetica rara solo Yang) | 8% |

### 8.3 Anti-inflazione e KPI
- **Obiettivo:** i pozzi consumano **85–95%** degli Yang generati, misurato settimanalmente; inflazione del paniere < 3% al mese.
- **KPI tracciati (dashboard admin, cap. 08):** massa monetaria totale e per giocatore attivo; prezzo mediano di un **paniere di riferimento** (Pergamena del Mutamento, Papiro Consacrato, Perla Blu, Libro abilità comune, Pietra Spirituale +0); indice di Gini della ricchezza; volume scambi; Yang creati vs distrutti per fonte.
- **Leve correttive:** eventi reattivi (cap. 01 §C.11), variazione del costo teleport/upgrade ±10% per stagione, nuovi pozzi estetici.
- **Duplicazioni:** ogni oggetto ha un UUID, ogni transazione è atomica e loggata (cap. 08) → un dupe è tracciabile e reversibile.

### 8.4 Mercato e commercio
- **Mercato del Regno (casa d'aste):** ricerca per nome/tipo/bonus, storico dei prezzi (grafico 30 giorni), acquisto parziale di stack, ordini di acquisto (buy order). Listing 48 h.
- **Bancarelle (negozi offline):** in piazze dedicate delle capitali, max 1 per personaggio e 2 per account, durata 24 h (rinnovabile con Yang), 12 slot (24 con il Patto del Viandante o con quest dei mercanti).
- **Scambio diretto** tra giocatori con doppia conferma e anteprima dei bonus.
- **Commercio tra Regni:** solo nel **Porto di Nefer** (hub neutrale) — crea un luogo sociale e un'economia di "contrabbando" interessante.
- **Oggetti vincolati:** set di raid e ricompense di rango Abisso sono vincolati al personaggio; quasi tutto il resto è scambiabile (economia viva come in met1n2).

### 8.5 Monetizzazione — LINEE ROSSE

1. **Nessuna statistica in vendita.** Costumi, skin di armi e cavalcature sono puramente estetici (le cavalcature dello shop usano la **velocità del tier sbloccato in gioco** dal personaggio).
2. **Nessun materiale di progressione esclusivo dello shop.** Tutto ciò che lo shop vende di "funzionale" esiste anche in gioco, e lo shop ha **limiti settimanali**.
3. **Nessuna loot box con statistiche.** Se esistono scatole estetiche: probabilità pubblicate, pity garantito, e ogni oggetto anche acquistabile direttamente.
4. **Trasparenza:** nella UI dello shop ogni oggetto ha un'etichetta **"Estetico"** o **"Comodità (ottenibile in gioco)"**.
5. **Il Battle Pass** contiene solo estetica, Frammenti e consumabili di comodità con limiti.

### 8.6 Frammenti di Stella e mercato
Modello consigliato (ispirato ai sistemi "token" che riducono l'RMT): alcuni oggetti dello shop (**costumi, non cavalcature account-bound**) sono **scambiabili sul Mercato per Yang**. Così chi non paga può ottenere estetica premium giocando, e chi paga finanzia il gioco.
- Rischio: RMT → mitigazione con tassa di scambio 10% sugli oggetti premium, limite di 5 scambi premium/giorno, account con meno di 7 giorni esclusi.

### 8.7 Categorie dello shop (prezzi indicativi, 100 Frammenti ≈ 1 €)

| Categoria | Esempi | Prezzo |
|---|---|---|
| Costumi Comuni | Abiti da festa, kimono | 800–1.200 |
| Costumi Eroici | Armature scenografiche tematiche | 1.500–2.200 |
| Costumi Mitici | Effetti particellari, idle personalizzata | 2.500–3.500 |
| Costumi Leggendari (bundle) | Costume + arma + cavalcatura + animazione teletrasporto | 4.500–6.000 |
| Skin arma | Bagliori, trail | 600–1.500 |
| Skin cavalcatura | Bardature, mount tematiche | 1.200–3.000 |
| Pet estetici | Seguono il giocatore, raccolgono il loot (auto-loot base disponibile a tutti) | 500–1.200 |
| Acconciature, tinture, emote | — | 200–600 |
| Decorazioni casa del clan | — | 300–1.500 |
| Comodità | Slot bancarella extra, deposito extra, cambio nome, cambio aspetto | 300–1.500 |
| **Battle Pass Premium** | 50 livelli, 12 settimane | 1.000 |
| **Patto del Viandante** (mensile) | +1 coda di produzione mestieri, +12 slot bancarella, teleport −50%, XP riposata +50% | 1.200/mese |


---

# 04 — Level Design, Mondi, Dungeon, Raid e Guerra tra Regni (Abyss + Battlefield)

---

## 1. Struttura dell'universo

```mermaid
flowchart TD
    W1["Mondo 1 - Aetheria (1-60)"] -->|Portale Antico di Hakuren| W2["Mondo 2 - Sottomondo di Cristallo (55-95)"]
    W2 -->|Portale delle Radici| W3["Mondo 3 - Arcipelago di Brace (90-125)"]
    W3 -->|Portale Rovesciato| W4["Mondo 4 - Regno dell'Eclissi (120-150)"]
    W1 --> F["La Fenditura - PvPvE (50+)"]
    W2 --> F
    W3 --> F
    W4 --> F
    W1 --> N["Porto di Nefer - Hub neutrale"]
```

- I **Portali Antichi** (reference immagine 7: portale di pietra con energia verde) si sbloccano con la trama principale e poi diventano viaggio rapido permanente.
- **Nessun volo libero.** Gli spostamenti avvengono a piedi, a cavallo, tramite teleport di città, portali e **rotte taxi fisse** (draghi su binario, non controllabili, mai sopra zone PvP).
- **Canali:** ogni zona open world esiste in 2–6 canali (cap. 08); i giocatori possono cambiarlo (CD 60 s fuori combattimento).

---

## 2. Metriche di level design (standard per tutte le zone)

| Metrica | Valore |
|---|---|
| Dimensione villaggio | 300 × 300 m |
| Dimensione zona open world | 1,0–1,6 km² (es. 1.200 × 1.200 m) |
| Attraversamento zona a cavallo (tier 2) | 2–3 minuti |
| Distanza tra Punti di Interesse (POI) | 120–180 m (qualcosa di visibile ogni 20–30 s di galoppo) |
| Landmark verticale visibile | Almeno 1 ogni 400 m (torre, albero gigante, pagoda, statua) |
| Pack di mob | 4–8 mob, 20–35 m tra pack |
| Campi di grind dedicati | 3–5 per zona, 60–100 m di diametro, 6–10 pack |
| Spawn Monoliti | 8–14 punti per zona |
| Punti di teletrasporto (pietre di viaggio) | 3–5 per zona |
| Pendenza massima percorribile | 45° (la navmesh server usa lo stesso valore) |
| Altezza camera di riferimento | 7–9 m dietro, 28–35° di inclinazione (vista met1n2 classica) |

**Regole di leggibilità:**
- **Strade = sicurezza:** sulle strade principali solo mob passivi; i campi di grind sono **fuori strada**, visibili e delimitati da elementi naturali (rocce, recinti rotti).
- **Colore come linguaggio:** luci calde (lanterne, bracieri) = zona sicura/NPC; viola = Eclissi/Monoliti; turchese = Aether/portali; rosso = boss/pericolo.
- **Fasci di luce verticali** (ref. 6) per eventi dinamici attivi e Monoliti.
- **Metodo greybox → art:** ogni zona nasce in greybox con le metriche sopra, viene testata con bot di movimento e solo dopo riceve l'arte (Step 13).

---

## 3. Mondo 1 — Aetheria (livelli 1–60)

### 3.1 Mappa macro
Ricalca la struttura della reference 3: **tre territori di Regno** ai bordi e una **zona contesa centrale**.

| Zona | Livelli | Accesso | Bioma / reference | Contenuti chiave |
|---|---|---|---|---|
| Villaggio 1 di Regno (×3) | 1–10 | Inizio | Solaris: pagode e risaie · Kharun: steppa e tende · Lunaris: palafitte sul lago | Tutorial, prima classe, 3 campi di grind, primo Monolito (liv. 8) |
| Campi di Confine (×3) | 8–18 | Libero | Prati, boschi, fiume | Missioni di caccia, primo élite, mestieri |
| Villaggio 2 di Regno (×3) | 15–25 | Libero | Città fortificata | Scelta spec già avvenuta, Fabbro avanzato, dungeon 1 |
| **Valle dei Serpenti** | 25–35 | Condivisa (PvP opt-in) | Gola verde con templi in rovina | Dungeon "Tempio del Serpente", Monoliti varianti |
| **Deserto di Sabbiarossa** | 32–45 | Condivisa | Canyon rossi (ref. 15), oasi, rovine | World boss **Ignivar** (ref. 2), carovane, tempeste di sabbia |
| **Monte Hakuren** | 40–52 | Condivisa | Montagne innevate, fortezze, ponti di corda (ref. 12) | Dungeon "Fortezza di Ghiaccio", progetto stagionale "Mura di Hakuren" |
| **Foresta Cremisi** | 45–58 | Condivisa | Aceri rossi, nebbia, cimiteri | Non-morti notturni, **Pagoda dell'Eclissi** (ingresso) |
| **Terre Ardenti di Kaldra** | 52–62 | Condivisa | Lava, ossidiana | Raid 1 "Nido di Brace", portale verso il Mondo 2 |
| **Porto di Nefer** | — | Neutrale | Porto commerciale multiculturale | Commercio tra Regni, Arena, Mercante Senza Volto |

**PvP nelle zone condivise:** opt-in con "Stendardo di Guerra" (flag 10 min). Chi è flaggato può attaccare/essere attaccato da altri Regni flaggati; uccidere non-flaggati non è possibile. Questo preserva il grind tranquillo e permette rivalità spontanea.

### 3.2 Le capitali (hub)
Ogni Regno ha una capitale accessibile dal livello 15 tramite teleport:
- **Servizi:** Fabbro Maestro, Alchimista, Mercato del Regno, Bancarelle, Banca/Deposito, Sala del Clan, Gestore Cavalcature, Guardaroba, Istruttori di classe, Bacheca delle Taglie, Cronaca del Server, Portale per la Fenditura, Statue dei Primi.
- **Layout (ref. 10):** piazza centrale con un landmark verticale (Torre del Sole / Totem dei Grifoni / Albero di Giada), servizi raggruppati per funzione a raggiera, max 45 s a piedi tra due servizi qualsiasi, teleport interni.
- **Vita:** NPC con routine giorno/notte, mercato che cambia merci con le carovane, festa quando una zona del Regno è "Liberata".

---

## 4. Mondi successivi

### 4.1 Mondo 2 — Sottomondo di Cristallo (55–95) *(ref. 8)*
| Zona | Livelli | Note |
|---|---|---|
| Caverne di Seta | 55–65 | Ragni, ragnatele come ostacoli; dungeon "Nido di Seta" |
| Lago Luminescente | 62–72 | Funghi giganti bioluminescenti, pesca rara |
| Città Nanica Sommersa | 70–80 | Hub del mondo 2, rovine aetheriche, ascensori |
| Abisso Chitineo | 78–88 | Alveari, élite insettoidi; raid "Trono di Vel'Zhara" |
| Cuore di Cristallo | 86–95 | Correnti di Aether visibili, zone a ostacoli di energia |

### 4.2 Mondo 3 — Arcipelago di Brace (90–125)
Isole vulcaniche collegate da ponti e traghetti automatici: Isola delle Ceneri, Baia dei Pirati Alchimisti (hub), Foresta di Ossidiana, Cratere di Sylvanthe (veleno di giada), Torre degli Elementi (dungeon verticale a piani).

### 4.3 Mondo 4 — Regno dell'Eclissi (120–150)
Mondo "rovesciato": cielo nero, luce che danneggia, architetture capovolte. Zone: Piana delle Ombre, Cattedrale Capovolta, Mare Senza Luce (camminabile su cristalli), Cittadella di Xal-Morith, **Cuore del Vuoto** (raid finale Umbraxis).

---

## 5. Free roaming ed esplorazione

| Contenuto | Descrizione | Ricompensa |
|---|---|---|
| Eventi dinamici a catena | 6–10 per zona (cap. 01 §C.4) | Marchi di Zona, bauli |
| Grotte nascoste | 2–3 per zona, segnalate da indizi ambientali | Scrigno con bonus, lore |
| Mappe del tesoro | Drop raro; indicano un'area con scavo e un guardiano | Yang, gemme, estetica rara |
| Pagine del Faro | 120 pagine di lore nei 4 mondi | Titolo, cavalcatura "Lanterna Errante" a 120 |
| Panorami | Punti panoramici (sedersi 5 s) | Achievement, foto modalità |
| Rari erranti | Mob rari con percorsi (spawn 2–4 h) | Estetica, pet |
| Achievement di esplorazione | Scopri il 100% di una zona | Titoli, Marchi, tinture |

---

## 6. Dungeon

### 6.1 Principi
- Gruppo **1–5** (scalano: si possono fare in 2–3 con meno ricompense ma nessun blocco).
- Durata **15–35 min**. Ingresso con **chiave** (drop/quest) o cooldown giornaliero (2 ingressi gratuiti/giorno per dungeon).
- **Punteggio di fine dungeon** (ref. 11): tempo, morti, kill, meccaniche → grado **S/A/B/C**. S = +1 scrigno bonus e materiali extra.
- 3 difficoltà dal livello 75: Normale, Eroica (+20% livello oggetti, meccaniche extra), **Incubo** (stagionale, modificatori a rotazione stile "affissi", classifica).

### 6.2 Catalogo dungeon

| # | Dungeon | Liv. | Mondo | Boss finale | Meccanica distintiva |
|---|---|---|---|---|---|
| 1 | Grotta dei Lupi Ombra | 18–25 | 1 | Fenrok l'Alfa Nero | Branco che si raggruppa: pull/AoE |
| 2 | Tempio del Serpente | 28–35 | 1 | Naga-Rani | Veleno a terra, colonne da distruggere |
| 3 | Tomba del Faraone di Sabbia | 36–45 | 1 | Re Mummia Seth-Anuk | Trappole a pressione, sarcofagi che si aprono |
| 4 | Fortezza di Ghiaccio | 42–50 | 1 | Generale Frostgar | Freddo cumulativo, bracieri da accendere |
| 5 | **Pagoda dell'Eclissi** (9 piani) | 40–75 | 1 | Avatar di Xal-Morith | Piani con obiettivi diversi (vedi 6.3) |
| 6 | Nido di Seta | 56–65 | 2 | Madre Tessitrice | Ragnatele che immobilizzano, liberare alleati |
| 7 | Miniere Sommerse | 64–72 | 2 | Golem Ancestrale | Carrelli minerari, acqua che sale |
| 8 | Alveare Chitineo | 74–85 | 2 | Generale Ka'Thrax | Uova da distruggere prima della schiusa |
| 9 | Cuore di Cristallo | 86–95 | 2 | Il Prismatico | Colori: colpire con il "colore" giusto (buff da cristalli) |
| 10 | Galeone Fantasma | 92–102 | 3 | Capitano Morvane | Abbordaggio, cannoni utilizzabili |
| 11 | Torre degli Elementi (5 piani) | 100–115 | 3 | Tetrarca Elementale | Ogni piano un elemento |
| 12 | Giardino Avvelenato | 112–125 | 3 | Strega di Giada | Purificare aree per ridurre il danno |
| 13 | Cattedrale Capovolta | 122–135 | 4 | Vescovo Capovolto | Gravità invertita in sezioni (piattaforme) |
| 14 | Prigione delle Ombre | 135–150 | 4 | Il Carceriere | Luce/ombra: stare nella luce, poi nell'ombra |

### 6.3 Design approfondito — Pagoda dell'Eclissi *(ref. 4)*

Torre a 9 piani visibile da tutta la Foresta Cremisi (luce viola sulla cima). Accesso 40–75, gruppo 1–5, durata 25–35 min, ricompense scalate sul piano raggiunto.

| Piano | Obiettivo | Tempo limite |
|---|---|---|
| 1 | Elimina tutti i mostri (40 non-morti) | 5 min |
| 2 | I mostri lasciano cadere 1 "Chiave d'Ossa" su 20: trovala e apri il sigillo | 5 min |
| 3 | Distruggi il **Monolito dell'Eclissi** con 3 ondate | 5 min |
| 4 | 5 porte sigillate: chiavi casuali dai mob, solo una apre ciascuna porta | 6 min |
| 5 | Mini-boss: Gemelli Spettrali (vanno uccisi entro 10 s l'uno dall'altro) | 4 min |
| 6 | Sopravvivi 3 minuti a ondate crescenti | 3 min |
| 7 | Leve rituali: attiva 4 leve nell'ordine indicato dai bracieri | 4 min |
| 8 | Corridoio dei campioni: 6 élite in sequenza | 5 min |
| 9 | **Avatar di Xal-Morith** — Fasi: 100–60% evoca non-morti; 60–30% campi di Eclissi a terra; <30% "Rituale" da interrompere 3 volte (skill Interruzione) o wipe | — |

### 6.4 Template di boss da dungeon (per l'LLM)
Ogni boss si definisce in dati con: `phases[]` (soglie HP), `abilities[]` (telegrafo, forma, tempo di preavviso 1,0–2,0 s, danno), `adds[]`, `interruptible[]`, `enrage` (soft enrage a 6–8 min: +5% danno ogni 30 s), `staggerBar`, `loot`.

---

## 7. Raid

### 7.1 Principi
- Formato **10 giocatori** (raid "medi") e **20 giocatori** (raid "grandi"). Niente 40: troppo costosi da organizzare e da renderizzare.
- **Lockout settimanale** per boss (non per raid intero): si può ripetere per aiutare gli amici senza loot.
- Due difficoltà: **Normale** e **Mitica** (dal secondo mese di vita del raid, ricompense estetiche esclusive).
- **Meccaniche leggibili per tab-target:** telegrafi a terra, add da cambiare bersaglio, interruzioni, posizionamento, gestione della barra Stagger, ruoli (tank swap, dispel). Nessun "ballo" da 30 meccaniche simultanee.

### 7.2 Catalogo raid

| Raid | Liv. | Formato | Boss | Tema |
|---|---|---|---|---|
| **Nido di Brace** | 58–62 | 10 | 3 boss: Custode di Lava, Gemelle Salamandra, **Ignivar** (forma raid) | Fuoco, sputi, piattaforme che crollano |
| **Vetta di Glacirath** | 60 (eroico 75) | 10 | 4 boss → **Glacirath** | Ghiaccio, freddo cumulativo |
| **Trono di Vel'Zhara** | 85–90 | 20 | 5 boss → **Regina Chitinea** | Alveare, uova, tank swap |
| **Cratere di Sylvanthe** | 120–125 | 20 | 5 boss → **Sylvanthe** | Veleno, purificazione a zone |
| **Cittadella di Xal-Morith** | 135–140 | 20 | 6 boss → **Xal-Morith** | Non-morti, rituali |
| **Cuore del Vuoto** | 150 | 20 | 4 boss → **Umbraxis** | Luce/ombra, fasi su piattaforme |

### 7.3 Esempio: Ignivar, il Drago Cremisi *(ref. 2)*
- **Open world** (Deserto di Sabbiarossa, ogni 4 h, finestra 20 min) e **forma raid** (Nido di Brace, meccaniche complete).
- Dimensioni: 18 m di lunghezza, apertura alare 30 m. HP world boss = 2,5M × (giocatori presenti / 50) con minimo e massimo (scaling anti-zerg).
- **Abilità:** Soffio (cono 60°, 25 m, telegrafo 1,5 s) · Coda (dietro, knockback 8 m) · Pioggia di Meteore (8 cerchi casuali) · a 50% **decollo scenografico** di 10 s (non è un volo giocabile) con atterraggio che crea onde d'urto · <25% Enrage: soffio continuo rotante.
- **Loot:** Scaglie di Drago (garantite in base al contributo), chance di **cucciolo di drago** (pet) e cavalcatura **Drakeling Cremisi** (terrestre).

---

## 8. World Boss

| Boss | Zona | Frequenza | Formato |
|---|---|---|---|
| Ignivar (forma world) | Deserto di Sabbiarossa | Ogni 4 h | 30–200 giocatori |
| Re Yeti Hrogg | Monte Hakuren | Ogni 3 h | 20–150 |
| Albero Corrotto Antico | Foresta Cremisi (notte) | Ogni notte di gioco | 20–150 |
| Colosso di Cristallo | Mondo 2 | Ogni 6 h | 40–200 |
| Leviatano di Brace | Mondo 3 (dal mare) | Ogni 8 h | 40–200 |
| Araldo del Vuoto | Mondo 4 | Ogni 12 h | 50–200 |
| **Boss del Regno** | Fenditura (per chi controlla la Cittadella) | Settimanale | Solo il Regno dominante |

- Barra HP in alto al centro (ref. 2), indicatore del proprio contributo.
- **Anti-zerg:** HP scalati sui partecipanti; ricompense per contributo con soglie minime.

---

## 9. LA FENDITURA — Guerra tra Regni (Abyss + Battlefield, solo a terra)

### 9.1 Visione
Un'enorme zona centrale persistente (≈ 4 × 4 km, divisa in due strati) dove i tre Regni combattono **per territorio, artefatti e prestigio**, con mostri e boss PvE che si intromettono (PvPvE). Ispirazione: l'**Abyss di Aion** (fortezze, artefatti, ranghi) + **Battlefield** (Conquista a punti, Corsa a settori con ticket, armi d'assedio, punti di respawn). **Nessun volo**: la verticalità viene da colline, mura, torri, ponti e passaggi sotterranei.

### 9.2 Struttura

| Strato | Livelli | Contenuto |
|---|---|---|
| **Bassa Fenditura** | 50–89 | 6 avamposti, 1 fortezza, 3 artefatti, boss PvE |
| **Alta Fenditura** | 90–150 | 6 avamposti, 2 fortezze, 3 artefatti, la **Cittadella del Sigillo** al centro |

```mermaid
flowchart LR
    BS["Base Solaris (invulnerabile)"] --- A1["Avamposto Sud 1"]
    BS --- A2["Avamposto Sud 2"]
    BK["Base Kharun (invulnerabile)"] --- A3["Avamposto Ovest 1"]
    BK --- A4["Avamposto Ovest 2"]
    BL["Base Lunaris (invulnerabile)"] --- A5["Avamposto Est 1"]
    BL --- A6["Avamposto Est 2"]
    A1 --- F1["Fortezza di Kaldra"]
    A3 --- F1
    A4 --- F2["Fortezza di Vetro"]
    A5 --- F2
    A6 --- F3["Fortezza delle Nebbie"]
    A2 --- F3
    F1 --- C["Cittadella del Sigillo"]
    F2 --- C
    F3 --- C
```

### 9.3 Elementi

| Elemento | Funzione | Regole |
|---|---|---|
| **Basi di Regno** | Ingresso e respawn sicuro | Guardie invulnerabili, nessun PvP all'interno |
| **Avamposti** (12) | Controllo territoriale continuo | Cattura: stare nel cerchio (r 15 m) senza nemici, 90 s (più veloce con più giocatori, max 3×). Una volta catturati: punto di respawn, teletrasporto, vendor, buff locale. Contesi 24/7 |
| **Fortezze** (3) | Obiettivi d'assedio programmati | Assedi in finestre fisse (2 a settimana per fortezza, 60 min) in modalità **Corsa** (9.4) |
| **Cittadella del Sigillo** | Obiettivo supremo | Assedio mensile a 3 Regni in modalità **Conquista** (9.5); chi la tiene ottiene Benedizione III e il Boss del Regno |
| **Artefatti** (6) | Abilità di Regno attivabili | Catturabili come avamposti; attivabili con "Gemme di Aether" raccolte in Fenditura |
| **Boss PvE della Fenditura** | Caos e ricompense | Spawn ogni 2 h in punti neutrali; chi lo uccide ottiene Essenza Abissale e un buff di Regno |
| **Carovane d'Abisso** | Logistica | Rifornimenti tra base e avamposti; se arrivano danno "Pietre di Rinforzo" che riparano le mura delle fortezze |

**Esempi di Artefatti:**
| Artefatto | Effetto (CD 30 min) |
|---|---|
| Faro del Sole | +15% danno per 5 min ai membri del Regno nella Fenditura |
| Corno della Steppa | Teletrasporta fino a 30 alleati a un avamposto controllato |
| Specchio di Giada | Rivela i nemici nascosti e riduce il loro movimento del 20% in un'area per 3 min |
| Pioggia di Meteore | Bombarda un'area d'assedio nemica (danneggia strutture e giocatori) |
| Muro di Ossidiana | Barriera temporanea che blocca un passaggio per 2 min |
| Benedizione dei Caduti | −50% tempo di respawn per il Regno per 5 min |

### 9.4 Modalità CORSA (Battlefield "Rush") — Assedio di Fortezza

**Attaccanti:** il Regno che possiede più avamposti adiacenti alla fortezza al momento dell'apertura (gli altri due Regni possono partecipare come terza forza che attacca entrambi). **Difensori:** il proprietario attuale (o NPC del Culto se neutrale).

| Settore | Obiettivo degli attaccanti | Strumenti |
|---|---|---|
| **A — Mura Esterne** | Distruggere 2 **Cristalli del Sigillo** (300k HP) o sfondare il cancello con l'Ariete | Ariete, Baliste, scale |
| **B — Cortile** | Catturare 2 bandiere (cattura 60 s) | Catapulte nel cortile (utilizzabili da entrambi) |
| **C — Mastio** | Distruggere il **Cuore della Fortezza** (1,2M HP, si rigenera se nessun attaccante nella stanza) entro 12 minuti | Spawn avanzato tramite Stendardo di Raduno |

- **Ticket attaccanti:** 400. Ogni morte di un attaccante −1. La conquista di un settore **+150 ticket** e sposta in avanti i respawn degli attaccanti e indietro quelli dei difensori.
- **Vittoria attaccanti:** Cuore distrutto. **Vittoria difensori:** ticket a 0 o tempo scaduto (60 min).
- **Respawn a ondate:** ogni 15 s (attaccanti), 20 s (difensori).
- **Stendardo di Raduno:** il leader di un clan può piazzare uno spawn mobile (1 per clan, CD 3 min, distruttibile).
- **Armi d'assedio:** ariete (5 giocatori per spingerlo, danno alle porte), balista (anti-giocatore e anti-ariete), catapulta (AoE su strutture). Tutte autoritative lato server.
- **Ricompense:** Onore a tutti (scalato sul contributo), Essenza Abissale, la fortezza per il Regno vincitore (vendor esclusivi, buff, tasse sui commerci della Fenditura).

### 9.5 Modalità CONQUISTA (Battlefield "Conquest")
Usata per la **Cittadella** (a 3 Regni) e per la **Guerra di Clan** istanziata.

- 5 bandiere (A–E); ogni Regno/squadra parte con **1.000 ticket** (Cittadella) o **500** (Guerra di Clan).
- I ticket calano: −1 per ogni morte; **bleed** di −1 ogni 5 s per ogni bandiera in meno rispetto alla squadra con più bandiere.
- La bandiera centrale (C) vale doppio nel bleed.
- Durata massima: 45 min (Cittadella), 25 min (Guerra di Clan).

### 9.6 Altre modalità

| Modalità | Formato | Descrizione |
|---|---|---|
| **Guerra dei Regni** (evento, ref. 1) | Massa, 3 Regni | Domenica sera 60 min in Bassa Fenditura: classifica kill + bandiere; ricompense a tutti i partecipanti del Regno vincitore. Il caos "met1n2 classico" |
| **Guerra di Clan** | 20 vs 20 istanziata | Sfida tra clan con matchmaking per rating (ELO del clan), modalità Conquista |
| **Corsa delle Reliquie** | 10 vs 10 | Variante cattura-la-bandiera con reliquie pesanti (rallentano il portatore, niente cavalcatura) |
| **Arena** | 1v1, 3v3 | Stagionale con classifiche, statistiche normalizzate |
| **Torneo dei Regni** | Mensile | Squadre 5v5 dei migliori di ogni Regno, trasmesso in-game (spettatori nella capitale) |

### 9.7 Bilanciamento della popolazione e anti-zerg
- **Cap di popolazione** per Regno per strato (es. 300) con coda; i Regni in inferiorità entrano senza coda.
- **Benedizione degli Sfavoriti:** se un Regno ha meno del 70% dei giocatori del Regno più numeroso nella zona: fino a +30% HP e +15% danno, e cattura degli avamposti più veloce del 25%.
- **Guardiani NPC** delle fortezze scalano sul rapporto di popolazione.
- **Diminishing returns sull'Onore** per uccisioni ripetute dello stesso giocatore: 100% → 50% → 0% entro 30 min (evita il farming di kill).
- **Niente premi per i "campeggi" sulle basi:** le basi hanno torrette NPC letali.

### 9.8 Cavalcature in guerra (niente volo)
- Le cavalcature sono **ammesse** e centrali (ref. 1: combattimento a cavallo).
- **Smonta forzato** se si subiscono 3 colpi in 3 s o un knockdown.
- **Skill di cavalcatura** (dal livello 55): Carica a Cavallo (dash + knockback), Calpestio (AoE piccola), Tiro a Cavallo (per arcieri). Danno ridotto rispetto alle skill a piedi (−30%).
- Velocità delle cavalcature uniformata nella Fenditura al **tier massimo del giocatore**, cap al tier 3 (evita che le mount rare dominino).

### 9.9 Ranghi dell'Abisso

| Rango | Requisito | Ricompense |
|---|---|---|
| Soldato 9° → 1° grado | Punti Abisso cumulativi (1.000 → 120.000) | Titoli, accesso a vendor Abisso |
| Ufficiale ★1 → ★5 | Top 30% del Regno + soglia | Mantello di rango, aura, skin d'arma di rango |
| Generale | Top 50 del Regno | Armatura estetica di rango, cavalcatura da guerra speciale |
| Gran Generale | Top 10 del Regno | Abilità "Grido di Guerra" (buff di gruppo in Fenditura) |
| Comandante | Top 3 del Regno | Può attivare 1 artefatto senza costo a settimana |
| **Governatore** | N°1 del Regno | Titolo unico, statua nella capitale, comanda la difesa delle fortezze (può piazzare marcatori sulla mappa per tutto il Regno) |

- **Punti Abisso:** uccisioni (con DR), catture, difese, uccisioni di boss della Fenditura, carovane.
- **Decadimento settimanale** del 3% per i ranghi Ufficiale+ (mantiene attiva la competizione); i ranghi Soldato non decadono.
- Le ricompense di rango estetiche si **mantengono come collezione** anche se si perde il rango (solo l'aura attiva è legata al rango attuale).

### 9.10 Calendario settimanale della guerra (esempio, ora del server)

| Giorno | 20:00–21:00 | 21:30–22:30 |
|---|---|---|
| Lunedì | Assedio Fortezza di Kaldra (Corsa) | Guerre di Clan (coda aperta) |
| Martedì | Assedio Fortezza di Vetro | Arena 3v3 |
| Mercoledì | Assedio Fortezza delle Nebbie | Guerre di Clan |
| Giovedì | Assedio Fortezza di Kaldra | Corsa delle Reliquie |
| Venerdì | Assedio Fortezza di Vetro | World boss doppio |
| Sabato | Assedio Fortezza delle Nebbie | Torneo / Arena |
| Domenica | **Guerra dei Regni** (massa) | **Cittadella** (1ª domenica del mese) |


---

# 05 — Direzione Artistica, Grafica e Modelli 3D

---

## 1. Stile: "Stilizzato-painterly eroico"

### 1.1 Definizione
Uno stile **3D stilizzato con texture dipinte a mano e PBR semplificato**, che unisce:
- **met1n2 (ref. 1, 2, 4):** calore orientale, pagode, armature con spuntoni e gemme, palette tramonto, silhouette leggibili dall'alto.
- **Warcraft (ref. 5, 6, 8):** proporzioni esagerate (spallacci e armi grandi), saturazione controllata, fogliame dipinto, biomi con identità cromatica forte.
- **Concept moderni (ref. 12, 15):** illuminazione drammatica, meteo, atmosfera volumetrica, materiali bagnati.

### 1.2 Perché questo stile (scelta consigliata)
1. **Leggibilità tab-target dall'alto:** silhouette chiare a 20–30 m di distanza, fondamentali con 100+ giocatori (ref. 1).
2. **Longevità:** lo stilizzato invecchia molto meglio del realistico.
3. **Performance in Godot:** meno dipendenza da texture ad alta risoluzione e PBR complesso; si scala bene su PC modesti (pubblico met1n2).
4. **Produzione:** variazioni di armature/skin più rapide (palette swap, decal, pezzi modulari).

### 1.3 Regole d'oro
| Regola | Applicazione |
|---|---|
| **Silhouette prima del dettaglio** | Ogni tier di armatura deve essere riconoscibile in nero pieno |
| **Grandi forme, medie forme, piccole forme (70/20/10)** | Il dettaglio fine sta solo nel 10% della superficie (pettorale, cintura, armi) |
| **Valori prima dei colori** | Personaggi più chiari/contrastati dello sfondo; l'ambiente ha valori medi |
| **Saturazione gerarchica** | Massima su VFX e oggetti interattivi, media su personaggi, bassa su ambienti lontani |
| **Contorno luce (rim light)** | Shader dei personaggi con rim light leggera per staccarli dal fondo |
| **Niente rumore** | Texture con pennellate larghe, niente microdettaglio fotografico |

---

## 2. Palette

### 2.1 Palette di Regno

| Regno | Primario | Secondario | Accento | Metallo |
|---|---|---|---|---|
| Solaris | Cremisi `#A3201E` | Avorio `#EADBC0` | Oro sole `#E8B73A` | Bronzo dorato |
| Kharun | Ocra `#B8862F` | Marrone feltro `#5E3B22` | Rosso brace `#C2452A` | Bronzo scuro |
| Lunaris | Giada `#2E8B7A` | Blu notte `#1E3550` | Argento lunare `#C9D6E2` | Argento |

### 2.2 Palette di bioma

| Bioma | Dominante | Luce | Atmosfera |
|---|---|---|---|
| Villaggi e prati | Verdi caldi, legno rosso | Golden hour | Polline, petali |
| Deserto di Sabbiarossa (ref. 15) | Arancio/rosso canyon `#C4643A` | Bianca dura, cielo azzurro | Sabbia sospesa |
| Monte Hakuren (ref. 12) | Grigi-blu, neve | Fredda con squarci dorati | Nebbia, pioggia/neve |
| Foresta Cremisi | Rossi aceri, nebbia viola | Bassa, filtrata | Lucciole, spiriti |
| Sottomondo (ref. 8) | Blu/viola profondi | Bioluminescenza turchese | Spore luminose |
| Arcipelago di Brace | Nero ossidiana, arancio lava | Calda dal basso | Ceneri |
| Regno dell'Eclissi | Nero, viola, bianco "negativo" | Luce nera, rim bianchi | Particelle inverse (cadono verso l'alto) |

### 2.3 Colori funzionali (non negoziabili)
- **Viola/magenta** = Eclissi, Monoliti, nemici corrotti.
- **Turchese** = Aether, portali, cure, interattivo "buono".
- **Rosso a terra** = telegrafo di danno nemico; **arancione** = telegrafo in arrivo (preavviso); **blu** = area alleata.
- **Oro** = ricompensa, rarità leggendaria, +9.
- Rarità oggetti: Comune (bianco) · Non comune (verde) · Raro (blu) · Epico (viola) · Leggendario (arancio/oro) · Mitico (rosso cremisi animato).

---

## 3. Proporzioni dei personaggi

| Parametro | Valore |
|---|---|
| Altezza | 7,5 teste (eroico); Elfi 7,8; Draconidi 7,7 |
| Mani e piedi | +15% rispetto al realistico (leggibilità dei gesti e delle armi) |
| Spalle (maschio) | 2,4 larghezze di testa (+ spallacci fino a 3,5) |
| Armi | Lunghezza +20–40% rispetto al realistico; spadoni fino a 1,6 m |
| Spallacci high-tier | Fino a 1,5× la larghezza della spalla (ref. 4, 5) |
| Volto | Leggermente stilizzato (occhi +10%), espressivo per le cutscene, leggibile a distanza |

---

## 4. Pipeline 3D (Blender → Godot)

### 4.1 Strumenti consigliati
- **Blender 4.x** (modellazione, rig, animazione) — gratuito, ottimo export glTF.
- **Texturing:** dipinto a mano in Blender/Krita o **ArmorPaint** (economico) per base color + roughness semplice; normal map da bake high→low solo per armature/boss.
- **Godot 4.x import:** glTF 2.0 (`.glb`), script di import automatico (`EditorScenePostImport`) che assegna materiali, LOD, collisioni e nomi standard.
- **Uso dell'AI per concept/texture:** consentito per esplorazione e texture di supporto (come le texture PBR già generate nel prototipo), **sempre ritoccato a mano** e verificato per l'IP. Nessun asset di giochi esistenti.

### 4.2 Scheletro e animazioni
- **Uno scheletro umanoide unico** compatibile con `SkeletonProfileHumanoid` per tutte le razze e generi → retarget automatico delle animazioni.
- Ossa aggiuntive opzionali: `tail_01..04` (Draconidi/Volpidi), `cape_01..06` (mantelli, simulati con spring bone), `weapon_r`, `weapon_l`, `back_weapon`, `mount_seat`.
- **Animazioni per classe/arma (lista minima):**

| Categoria | Animazioni |
|---|---|
| Locomozione | idle, idle_combat, walk, run, sprint, strafe L/R, backpedal, jump (start/loop/land), turn |
| Combattimento | 4 colpi combo, 6 skill + ultimate per spec (14 per classe), hit_front, hit_back, stagger, knockdown (fall/loop/getup), stun loop, death, revive |
| Cavalcatura | mount, dismount, ride idle/run/sprint, 3 skill a cavallo |
| Sociali | 20 emote base (saluto, inchino, ballo di Regno, sedersi, applauso...), pesca, minare, raccogliere |

- **Timing** (cap. 02 §3.8): anticipazione leggibile, frame d'impatto netto, recupero annullabile.
- **Frame rate di authoring:** 30 fps, interpolazione in Godot; **blend tree** in `AnimationTree` con state machine (Locomotion / Combat / Mounted / Dead).

### 4.3 Budget poligonali e texture

| Asset | Tris LOD0 | LOD1 / LOD2 | Texture | Note |
|---|---|---|---|---|
| Personaggio giocatore (corpo + armatura) | 18.000–25.000 | 9k / 3k | 2048² atlas (albedo, normal, ORM) | Modulare per slot |
| Arma | 1.500–4.000 | 50% / 20% | 1024² | +7/+8/+9 tramite shader, non mesh |
| Mob normale | 4.000–8.000 | 50% / 20% | 1024² | Tante istanze: riuso di scheletri |
| Élite / mini-boss | 10.000–20.000 | — | 2048² | Variante di mob con pezzi extra |
| Boss dungeon | 25.000–50.000 | 50% | 2× 2048² | |
| World boss / raid boss (drago) | 50.000–90.000 | 50% / 25% | 2–4× 2048² | Visibile da 200 m: LOD aggressivi |
| Cavalcatura | 10.000–18.000 | 50% / 20% | 2048² | |
| Edificio hub | 5.000–30.000 | 50% / impostor | Atlas di kit | Kit modulari per cultura |
| Props | 200–3.000 | 50% | Atlas condivisi | |

**Budget scena (target PC medio, GTX 1060/RX 580, 1080p, 60 fps):** ≤ 1,5M tris visibili, ≤ 2.500 draw call (con MultiMesh per fogliame), 150 personaggi visibili con LOD e animazioni a frequenza ridotta oltre 40 m.

---

## 5. Armature

### 5.1 Sistema modulare
Slot visibili: **Elmo, Corpo (busto+gambe), Guanti, Stivali, Spallacci (parte del corpo nei tier bassi), Mantello, Arma principale, Arma secondaria/Scudo** + **Costume** (sovrapposizione estetica completa) + **Acconciatura**.

- Ogni pezzo esiste in **6 fit** (3 razze × 2 generi) generati da un fit base + shape key di adattamento + correzioni manuali.
- **Opzione "nascondi elmo/mantello"** per ogni personaggio.
- **Tinture:** 3 canali (primario, secondario, metallo) via maschera RGB nella texture; tinture sbloccabili.

### 5.2 Linguaggio visivo dei tier (da T1 a T15)

| Fascia | Materiali | Forme | Effetti |
|---|---|---|---|
| T1–T3 (1–20) | Stoffa, cuoio, corda | Semplici, aderenti | Nessuno |
| T4–T6 (30–50) | Lamellare, bronzo, tabarri dei colori del Regno | Spallacci medi, primi elmi caratteristici | T6: prime gemme (turchese, ref. 4) |
| T7–T10 (55–90) | Cristalli, chitina, acciaio brunito | Spallacci grandi, mantelli lunghi | Gemme che brillano leggermente (emissive) |
| T11–T13 (95–130) | Ossidiana, oro, ossa di drago | Silhouette spettacolari, corna, ali decorative | Particelle leggere, rune emissive |
| T14–T15 (135–150) | Materiali "impossibili" (luce solida, vuoto) | Scenografiche | Rune animate (UV scroll), aura ai piedi |

### 5.3 Armi e upgrade visibile
Già implementato nello shader `weapon_upgrade_aura.gdshader` del prototipo:
- +0–+3 acciaio; +4–+6 riflesso freddo sul bordo; **+7** bagliore azzurro; **+8** rune viola scorrevoli; **+9** aura oro-fuoco con scintille.
- Dal Risveglio ★: trail colorata durante gli attacchi.

---

## 6. Skin premium (shop) — specifiche di produzione

Le skin devono essere **"ancora più scenografiche"** delle armature di gioco, ma **diverse**, non "migliori": le armature di gioco raccontano progressione e potere, le skin raccontano **temi e fantasie** (stagioni, culture, mitologie). Le armature mitiche di raid restano **esclusive** e non replicabili nello shop (preserva il prestigio).

| Tier skin | Contenuto | Specifiche tecniche |
|---|---|---|
| **Comune** | Costume tematico (abiti da festa, kimono, uniformi) | Mesh nuova, 1 variante colore |
| **Eroica** | Armatura tematica completa con elmo e mantello | Mesh complessa, 3 varianti colore, mantello fisico |
| **Mitica** | Come Eroica + emissive animate + **idle personalizzata** + suono di passi | Shader dedicato, animazione extra |
| **Leggendaria (bundle)** | Costume + skin arma + skin cavalcatura + **animazione di teletrasporto e di level-up** + effetto ai piedi | Pacchetto coordinato con VFX dedicati |

**Linee tematiche esempio:** "Imperatore Fenice" (Solaris), "Khan dei Grifoni" (Kharun), "Spirito del Lago" (Lunaris), "Cavaliere dell'Eclissi" (stagionale dark), "Festa delle Lanterne", "Samurai di Ciliegio", "Pirata di Brace", "Guardiano di Cristallo".

**Regola di leggibilità PvP:** in Fenditura e Arena la silhouette del costume deve **mantenere la classe riconoscibile** (arma sempre visibile, colore di Regno sul nameplate e su un elemento obbligatorio del costume, es. fascia o stendardo).

---

## 7. Cavalcature

### 7.1 Scheletri condivisi
Per contenere i costi, le cavalcature usano **5 scheletri base**:
| Scheletro | Cavalcature |
|---|---|
| Equino | Cavalli, unicorni, cervi, destrieri scheletrici |
| Felino grande | Tigri, leoni celesti (ref. 5), pantere |
| Orso/bestia pesante | Orsi corazzati (ref. 5), cinghiali giganti |
| Canide | Lupi, volpi spirituali |
| Rettile/drago terrestre | Drakeling, lucertole corazzate, draghi terrestri (ref. 9 riadattato senza volo) |

Ogni scheletro ha un set di animazioni condiviso (idle, walk, run, sprint, jump, salto ostacoli, morte/smonta, emote) → nuove cavalcature = nuova mesh + texture + VFX.

### 7.2 Draghi senza volo
I draghi (ref. 9) sono cavalcature **terrestri di prestigio**: corrono con le ali semichiuse, saltano più in alto (+1,5 m), e hanno una **planata non controllabile di 2 s** dopo un salto da un'altura (solo estetica/traversata breve, disattivata in Fenditura). Le ali aperte si vedono nelle animazioni di idle e di arrivo.

---

## 8. Mostri e Boss

### 8.1 Famiglie di mob (riuso scheletri)
Quadrupedi (lupi, cani, orsi, cinghiali), insettoidi (ragni, scorpioni, chitinei — ref. 8), umanoidi (banditi, non-morti, orchi, culto — ref. 4), elementali, costrutti (golem), draghi. Ogni famiglia: 1 scheletro + 4–8 varianti (mesh/texture/scala/colore).

### 8.2 Principi per i boss
- **Scala:** boss di dungeon 2–4× il giocatore; world boss/raid 8–20× (ref. 2).
- **Silhouette iconica** riconoscibile in miniatura (icona sulla mappa) e da lontano.
- **Telegrafi chiari:** decal a terra con riempimento progressivo (shader), animazioni di anticipazione di 1,0–2,0 s con "pose" esagerate.
- **Punti deboli visivi** (cristalli che si illuminano quando il boss è vulnerabile, coerenti con la barra Stagger).
- **Cambio di fase visibile:** la mesh si rompe/si trasforma, cambia la palette, cambia la musica.

---

## 9. Ambienti

- **Kit modulari per cultura:** Solaris (pagode, tetti curvi — già prototipati con `OrientalArchitectureBuilder`), Kharun (fortezze ocra, tende, totem), Lunaris (palafitte, ponti, lanterne), Culto (obelischi, catene, cristalli viola), Nanico (pietra e rame), Eclissi (architettura capovolta).
- **Terreno:** heightmap + splatmap a 4–8 layer con anti-tiling (già nello shader `terrain_pbr_splat.gdshader`), triplanar sulle pendici.
- **Fogliame:** MultiMesh con shader di vento (già `grass_wind.gdshader`), LOD e fade a distanza; densità scalabile nelle opzioni.
- **Acqua:** shader stilizzato con foam ai bordi (già `water_stream.gdshader`).
- **Cielo:** sky procedurale con ciclo giorno/notte, nuvole stilizzate, eventi (cielo viola nelle zone Corrotte).
- **Illuminazione:** DirectionalLight con ombre a 4 cascate, SDFGI **solo su preset Alto/Ultra**, VoxelGI/LightmapGI per interni e dungeon, nebbia volumetrica su preset Medio+.

---

## 10. VFX

| Categoria | Linee guida |
|---|---|
| Skill | Colore per grado (Novizio bianco → Maestro azzurro → Gran Maestro oro → Leggendario viola); forma coerente con l'area reale dell'effetto (ciò che vedi è ciò che colpisce) |
| Fendenti | Mesh ad arco con shader additivo (già `slash_ribbon.gdshader`, ref. 11) |
| Telegrafi | Decal con bordo pulsante e riempimento temporale |
| Ambientali | Fasci di luce per eventi (ref. 6), polvere, petali, spore |
| Leggibilità di massa | Gli effetti di altri giocatori al 40% di opacità e particelle ridotte del 60% (opzione); i propri al 100% |
| Performance | GPUParticles3D con limiti per emitter, pool di VFX riutilizzati, LOD dei VFX oltre 40 m |

---

## 11. UI Art
- Cornici in **bronzo antico e ossidiana** con rifiniture oro (già impostate in `MetinUITheme.gd`), ma più pulite e piatte per la leggibilità (stile "moderno con dettagli orientali").
- **Icone dipinte** 128–192 px con sfondo trasparente e glow per rarità (pipeline già attiva con `tools/build_aaa_assets.py`).
- Font: un serif decorativo per i titoli + un sans-serif leggibile per i numeri e i testi lunghi.

---

## 12. Ottimizzazione specifica per Godot 4

| Tecnica | Uso |
|---|---|
| **Renderer** | Forward+ (PC); preset "Basso" con Mobile renderer per PC vecchi |
| **LOD automatici** | Import con mesh LOD di Godot + HLOD manuale per edifici |
| **Visibility ranges** | `visibility_range_end` su props e fogliame |
| **Occlusion culling** | `OccluderInstance3D` nelle città e nei dungeon |
| **MultiMesh** | Fogliame, rocce, folle di NPC distanti |
| **Animazioni** | Frequenza di aggiornamento ridotta per personaggi lontani (`AnimationTree` a 15 Hz oltre 40 m), nessuna animazione oltre 80 m (posa statica) |
| **Nameplate** | Pool di `Label3D`/billboard con LOD e cap (30 visibili); in massa solo nomi dei bersagli e del proprio gruppo |
| **Shader** | Pre-compilazione degli shader al caricamento della zona (evita stutter); varianti limitate |
| **Streaming** | Caricamento a celle della zona in background (`ResourceLoader.load_threaded_request`) |
| **Texture** | Compressione VRAM (BPTC/S3TC), mipmap, atlas |


---

# 06 — Itemization, Boss, Cavalcature, Quest Secondarie ed Eventi

---

## 1. Itemization

### 1.1 Categorie di oggetti

| Categoria | Slot / Uso | Ingombro inventario (5×9) |
|---|---|---|
| Armi | Arma principale (secondaria per alcune classi) | 1×2 – 1×3 |
| Armature | Corpo | 1×2 – 1×3 |
| Elmo, Stivali, Scudo, Guanti | Slot dedicati | 1×1 – 1×2 |
| Gioielli | Collana, Bracciale, Orecchini | 1×1 |
| Fascia del Retaggio | Accessorio endgame | 1×1 |
| Costumi | Corpo, acconciatura, arma, cavalcatura | Guardaroba (non occupano inventario) |
| Consumabili | Pozioni, cibi, pergamene | 1×1 (stack 200) |
| Materiali | Upgrade, mestieri | **Borsa Materiali** dedicata (stack 9.999) |
| Libri e pergamene skill | Lettura | Borsa Libri dedicata |
| Oggetti missione | Quest | Borsa Missioni (non occupa spazio) |

### 1.2 Armi per classe

| Classe | Tipo A | Tipo B | Note |
|---|---|---|---|
| Guerriero | Spada a una mano + scudo (Corpo d'Acciaio) | Spadone a due mani (Mente Affilata) | Lo spadone ha velocità −10%, danno +25% |
| Ninja | Pugnali doppi | Arco | L'arco richiede frecce infinite (QoL: nessun consumo) |
| Sura | Spada runica | Catalizzatore (sfera/tomo) | — |
| Sciamano | Ventaglio | Campanella | — |
| Lanciere | Lancia | Alabarda | — |

### 1.3 Catalogo dei set di armatura (esempi per classe — nomi originali)

| Tier | Guerriero | Ninja | Sura | Sciamano |
|---|---|---|---|---|
| T2 (10) | Corazza del Recluta | Veste del Passo Felpato | Mantello del Novizio Oscuro | Abito del Pellegrino |
| T4 (30) | Lamellare del Fiume | Cuoio dell'Ombra Verde | Corazza Runica di Ferro | Veste del Vento Lieve |
| T6 (50) | **Armatura del Drago di Bronzo** | **Seta della Notte Turchese** | **Corazza del Patto Nero** | **Paramenti della Fenice** |
| T9 (75, raid) | Piastre di Brace di Ignivar | Squame del Deserto Rosso | Vesti dell'Eclissi Minore | Manto della Fiamma Sacra |
| T12 (110–115) | Bastione d'Ossidiana | Ali del Corvo di Brace | Sudario del Vuoto | Mantello della Marea di Giada |
| T15 (150, Mitico) | **Egida del Sigillo Eterno** | **Ombra del Faro Spento** | **Corona dell'Araldo Velato** | **Grazia di Aether Primeva** |

**Bonus di set (dal T9):**
- 2 pezzi: statistica principale +5%.
- 4 pezzi: effetto di classe (es. Guerriero: Vortice della Spada lascia una scia di fuoco per 3 s).
- 6 pezzi (solo T14–T15, include elmo/stivali/guanti/arma): effetto visivo unico + potenziamento della Ultimate.

### 1.4 Oggetti unici "firmati"
Armi e gioielli con nome e un effetto speciale (proc), drop rari da boss specifici:
- **Zanna di Fenrok** (arma, liv. 25): 5% di chance di evocare un lupo ombra per 10 s.
- **Occhio di Naga-Rani** (collana, liv. 35): +10% danno contro avvelenati.
- **Lama del Re delle Dune** (spadone, liv. 45): i critici creano un piccolo tornado di sabbia.
- **Cuore di Glacirath** (bracciale, liv. 75): la prima abilità dopo una schivata congela.
- …un oggetto firmato per ogni boss di dungeon e raid (template in dati).

---

## 2. Catalogo Boss

| # | Boss | Luogo | Liv. | Tipo | Meccaniche chiave | Drop firmato |
|---|---|---|---|---|---|---|
| 1 | Fenrok l'Alfa Nero | Grotta dei Lupi Ombra | 25 | Dungeon | Ululato che chiama il branco; fase "ombra" invisibile | Zanna di Fenrok |
| 2 | Re dei Banditi Garron | Campi di Confine | 18 | Boss di zona | Bombe a terra, fuga a 30% | Cappello del Re Bandito (estetico) |
| 3 | Naga-Rani | Tempio del Serpente | 35 | Dungeon | Pozze di veleno, colonne da rompere per interrompere | Occhio di Naga-Rani |
| 4 | Il Re delle Dune | Deserto (evento) | 42 | Evento | Tornado mobili, sabbie mobili | Lama del Re delle Dune |
| 5 | Seth-Anuk | Tomba del Faraone | 45 | Dungeon | Maledizione: passarsela tra giocatori | Scettro di Seth |
| 6 | **Ignivar il Drago Cremisi** | Deserto / Nido di Brace | 45 / 60 | World boss / Raid | Soffio a cono, coda, meteore, decollo scenografico | Drakeling Cremisi (mount), Scaglie |
| 7 | Generale Frostgar | Fortezza di Ghiaccio | 50 | Dungeon | Freddo cumulativo, bracieri | Ascia del Gelo Eterno |
| 8 | Re Yeti Hrogg | Monte Hakuren | 48 | World boss | Valanghe da schivare, lancio di massi | Mantello di Pelliccia Bianca |
| 9 | Gemelli Spettrali | Pagoda (piano 5) | 60 | Mini-boss | Uccidere entrambi entro 10 s | — |
| 10 | **Avatar di Xal-Morith** | Pagoda (piano 9) | 75 | Dungeon finale | Non-morti, campi d'Eclissi, rituale da interrompere | Tomo del Velo |
| 11 | Albero Corrotto Antico | Foresta Cremisi (notte) | 55 | World boss | Radici che afferrano, spore | Pet "Germoglio Errante" |
| 12 | **Glacirath la Zanna Bianca** | Vetta di Glacirath | 60/75 | Raid 10 | Fasi su ghiaccio che si rompe, soffio gelido, tank swap | Lupo di Ghiaccio (mount) |
| 13 | Madre Tessitrice | Nido di Seta | 65 | Dungeon | Ragnatele che immobilizzano, uova | Arco di Seta Nera |
| 14 | Golem Ancestrale | Miniere Sommerse | 72 | Dungeon | Acqua che sale, carrelli | Martello del Golem |
| 15 | Colosso di Cristallo | Mondo 2 | 80 | World boss | Prismi che riflettono i laser | Cristallo Vivente (pet) |
| 16 | Generale Ka'Thrax | Alveare Chitineo | 85 | Dungeon | Uova da distruggere, fase scavata | Lama Chitinea |
| 17 | **Regina Chitinea Vel'Zhara** | Trono di Vel'Zhara | 90 | Raid 20 | Alveare, sciame, tank swap, fase sotterranea | Ragno Corazzato (mount) |
| 18 | Il Prismatico | Cuore di Cristallo | 95 | Dungeon | Buff colore per colpire | Prisma Eterno |
| 19 | Capitano Morvane | Galeone Fantasma | 100 | Dungeon | Abbordaggio, cannoni | Tricorno Spettrale |
| 20 | Leviatano di Brace | Mondo 3 (mare) | 105 | World boss | Emerge dal mare, onde di lava | Pinna del Leviatano (estetico) |
| 21 | Tetrarca Elementale | Torre degli Elementi | 115 | Dungeon | Cambio elemento ogni 25% | Anello dei Quattro |
| 22 | Strega di Giada | Giardino Avvelenato | 125 | Dungeon | Purificazione a zone | Ventaglio di Giada Nera |
| 23 | **Sylvanthe la Giada Avvelenata** | Cratere di Sylvanthe | 125 | Raid 20 | Veleno ambientale, purificatori, fasi in volo scenografico | Drago di Giada terrestre (mount) |
| 24 | Vescovo Capovolto | Cattedrale Capovolta | 135 | Dungeon | Gravità invertita a sezioni | Pastorale Capovolto |
| 25 | Il Carceriere | Prigione delle Ombre | 145 | Dungeon | Luce/ombra alternate | Catene del Carceriere |
| 26 | Araldo del Vuoto | Mondo 4 | 140 | World boss | Zone di luce sicure che si spostano | Ali d'Ombra (estetico) |
| 27 | **Xal-Morith l'Araldo Velato** | Cittadella di Xal-Morith | 140 | Raid 20 | Rituali, eserciti di non-morti (ref. 4), fasi multiple | Corona dell'Araldo (estetico) |
| 28 | **Umbraxis il Vuoto che Divora** | Cuore del Vuoto | 150 | Raid finale | Piattaforme, luce/ombra, fase finale a tempo | Umbraxis Minore (mount mitica) |
| 29 | Guardiani della Fenditura (×3) | Fenditura | 60/100/140 | PvPvE | Contesi tra Regni | Essenza Abissale |
| 30 | Boss del Regno (×3) | Fenditura | 150 | Settimanale | Solo per il Regno dominante | Estetica di Regno |

---

## 3. Cavalcature

### 3.1 Progressione funzionale (sbloccata solo in gioco)

| Tier velocità | Livello | Ottenimento | Velocità |
|---|---|---|---|
| Tier 1 | 25 | Quest "Licenza da Cavaliere" + Cavallo del Novizio | +60% |
| Tier 2 | 40 | Quest "Cavaliere Esperto" | +90% (sbloccate le prime skill montate base) |
| Tier 3 | 55 | Quest "Destriero da Guerra" | +110% + 3 skill montate |
| Tier 4 | 90 | Achievement "Signore delle Strade" | +120% (non in Fenditura: cap Tier 3) |

> **Regola chiave:** qualsiasi cavalcatura (anche dello shop o rara) usa la **velocità del tier sbloccato dal personaggio**. La rarità è prestigio estetico, non vantaggio.

**Stamina:** lo sprint a cavallo consuma stamina (10 s, ricarica 20 s). **Evocazione istantanea** fuori combattimento (QoL).

### 3.2 Catalogo cavalcature (esempi)

| Cavalcatura | Scheletro | Fonte |
|---|---|---|
| Cavallo del Novizio / Corazzato / da Guerra (colori di Regno) | Equino | Progressione |
| Lupo di Ghiaccio | Canide | Raid Glacirath (pity 100 kill) |
| Orso Corazzato (ref. 5) | Orso | Achievement Mondo 2 |
| Leone Celeste (ref. 5) | Felino | Rango Abisso Generale |
| Tigre Bianca di Solaris | Felino | Reputazione Regno Solaris |
| Grifone Terrestre di Kharun | Felino/rettile | Reputazione Kharun |
| Cervo di Giada di Lunaris | Equino | Reputazione Lunaris |
| Drakeling Cremisi | Rettile | Ignivar (raro) |
| Ragno Corazzato | Insettoide (speciale) | Raid Vel'Zhara |
| Lanterna Errante (spirito) | Equino spettrale | Collezione Pagine del Faro |
| Cinghiale da Guerra | Orso/bestia | Missioni di caccia |
| Volpe a Nove Code | Canide | Evento stagionale autunnale |
| Destriero Scheletrico | Equino | Evento "Notte delle Lanterne" |
| Drago di Giada (terrestre) | Rettile | Raid Sylvanthe |
| Umbraxis Minore | Rettile | Raid finale (molto raro) |
| Drago Viola della Stagione (ref. 9, terrestre) | Rettile | Battle Pass premium |
| Leone Fenice (shop Leggendario) | Felino | Shop |

### 3.3 Collezione e personalizzazione
- **Stalla account-wide:** tutte le cavalcature sbloccate sono disponibili per tutti i personaggi dell'account (tranne quelle di rango legate al personaggio).
- **Bardature:** pezzi estetici (sella, armatura, briglie) intercambiabili tra cavalcature dello stesso scheletro.
- **Achievement di collezione:** 10/25/50/100 cavalcature → titoli e una cavalcatura esclusiva.

---

## 4. Pet
- **Pet compagni** (estetici): seguono il giocatore; tutti possono raccogliere il loot automaticamente nel raggio del giocatore (**l'auto-loot base è gratuito per tutti**, cap. 07).
- **Fonti:** boss (cucciolo di drago, germoglio errante), eventi, collezioni, shop.
- **Nessuna statistica di combattimento** (scelta consigliata: evita il power creep tipico dei pet di met1n2 privati).

---

## 5. Quest

### 5.1 Struttura
- **Trama principale (Atti I–IV):** ~220 missioni, sempre tracciate, con ricompense di equip garantite fino al 50.
- **Missioni di zona:** 15–30 per zona, raggruppate in "hub di missione" (3–5 NPC vicini) per evitare avanti e indietro.
- **Missioni giornaliere/settimanali:** dalla Bacheca delle Taglie della capitale.

### 5.2 Tipi di quest secondarie (template per l'LLM)

| # | Tipo | Descrizione | Esempio |
|---|---|---|---|
| 1 | **Caccia** | Uccidi N mob di un tipo | "Sfoltisci i lupi grigi (30)" |
| 2 | **Raccolta con drop** | Raccogli N oggetti dai mob | "Pelli di scorpione (10)" |
| 3 | **Ricercatore** (iconica) | Consegna 1 oggetto raro alla volta con chance di accettazione (60–80%), CD 1 h tra consegne; al completamento: **bonus permanente** al personaggio (es. +5% velocità d'attacco, +60 HP) | "Il Ricercatore di Hwaseong" catena da 10 tappe 30–150 |
| 4 | **Scorta** | Proteggi NPC/carovana | "La carovana del sale" |
| 5 | **Esplorazione** | Raggiungi luoghi | "Le tre torri di guardia" |
| 6 | **Investigazione** | Indizi ambientali, dialoghi | "Chi ha avvelenato il pozzo?" |
| 7 | **Difesa** | Ondate su un punto | "Difendi il mulino" |
| 8 | **Mestiere** | Produci o raccogli | "Pesca 5 carpe dorate" |
| 9 | **Monolito** | Distruggi Monoliti di un tipo | "Spezza 3 Monoliti di Gelo" |
| 10 | **Élite / Taglia** | Uccidi un mob nominato | "Taglia: Garron il Bandito" |
| 11 | **Dungeon** | Completa con grado minimo | "Pagoda con grado A" |
| 12 | **Catena narrativa secondaria** | 5–10 missioni con storia propria e cutscene breve | "Il fantasma del lago di Yeolin" |
| 13 | **Sociale** | Party/clan | "Completa un dungeon con un nuovo giocatore" (bonus a entrambi) |
| 14 | **Regno** | Contribuisci alla Fenditura | "Cattura 2 avamposti" |

**Regole di scrittura:** obiettivo chiaro in una riga, testo ≤ 300 caratteri, marcatore sulla mappa e sulla bussola, consegna automatica per le missioni di zona semplici (QoL).

### 5.3 Missioni di caccia (stile "biologo")
Catena dal livello 30 al 150 che chiede materiali specifici dei mob di fascia, con ricompense permanenti cumulative. È uno dei principali **motori del grind mirato** nel midgame.

### 5.4 Reputazione
- Reputazioni di Regno, città, fazioni neutrali (Mercanti di Nefer, Pirati di Brace, Nani del Sottomondo).
- 6 livelli (Neutrale → Esaltato) che sbloccano estetica, cavalcature, ricette, tinture.

---

## 6. Eventi

### 6.1 Calendario

| Frequenza | Evento | Descrizione | Ricompense |
|---|---|---|---|
| **Ogni 20–40 min** | Pioggia di Monoliti | Per zona (cap. 01) | Libri, materiali |
| **Ogni ora** | Carovane | Scorta/assalto | Marchi, sconti |
| **Ogni 2 h** | Boss della Fenditura | PvPvE | Essenza Abissale |
| **Ogni 3–12 h** | World boss | Rotazione | Loot boss, mount (rara) |
| **Giornaliero 18:00** | **Ora del Tesoro** | 1 h: +50% drop in una zona casuale annunciata | — |
| **Giornaliero 21:00** | Invasione programmata | Una zona per fascia viene invasa | Bauli invasione |
| **Giornaliero** | Missioni della Bacheca | 3 giornaliere + 1 bonus | Yang, Sigilli, XP |
| **Settimanale** | Assedi, Guerra dei Regni, Cittadella (mensile) | Cap. 04 | Onore |
| **Settimanale** | Reset raid e dungeon Incubo | — | — |
| **Settimanale (sabato)** | **Quiz dell'Oracolo** (stile OX) | 30 domande vero/falso di lore: chi sbaglia esce dall'area | Scrigni, titoli |
| **Settimanale** | Torneo di Pesca | 1 h, classifica del pesce più grande | Perle, estetica |
| **Mensile** | Torneo dei Regni | 5v5 | Titoli, estetica di torneo |
| **Mensile** | Festa del Raccolto | +100% XP mestieri per un weekend | — |
| **Stagionale** | Vedi 6.2 | 2–3 settimane | Estetica a tema, cavalcature evento |

### 6.2 Eventi stagionali

| Evento | Periodo | Contenuto |
|---|---|---|
| **Capodanno Lunare** | Gennaio/febbraio | Danza del drago in capitale, lanterne volanti, mini-gioco dei petardi, costumi tradizionali |
| **Festa dei Ciliegi** | Aprile | Sakura in tutte le zone, quest "Poesie sotto i ciliegi", pet petalo |
| **Festa delle Onde** | Luglio/agosto | Porto di Nefer: regate (mini-gioco a ostacoli), spiaggia, costumi estivi |
| **Notte delle Lanterne** | Ottobre/novembre | Halloween orientale: non-morti ovunque, zucche-lanterna, Destriero Scheletrico |
| **Solstizio di Ghiaccio** | Dicembre | Neve ovunque, Re Yeti festivo, regali, Volpe delle nevi |
| **Anniversario** | Data lancio | Torta, recap personale (statistiche di gioco), cavalcatura anniversario |

### 6.3 Regole degli eventi
- Ogni evento ha **gettoni propri** con negozio dedicato e **conversione in Yang** a fine evento (nessuna perdita).
- Gli oggetti estetici degli eventi **ritornano** negli anni successivi (riducono la FOMO), ma con varianti di colore nuove per i veterani.
- Gli eventi sono **dati** (`shared/data/events/*.json`): date, zone, spawn, negozio, ricompense → il servizio Scheduler li attiva senza deploy.


---

# 07 — Quality of Life (QoL) e UX/UI

---

## 1. Filosofia

> **Il grind è il gioco. La frustrazione no.**

Una QoL è buona se **toglie attrito senza togliere decisioni**. Esempio: la raccolta automatica del loot toglie attrito (cliccare 200 volte), mentre un "auto-hunt" che combatte da solo toglie il gioco stesso → **escluso**.

Priorità: **P0** = al lancio dell'alpha · **P1** = al lancio · **P2** = post-lancio.

---

## 2. Layout dell'HUD

Basato sulle reference (1, 10, 11, 13, 14) e sul prototipo già esistente (`MetinHUD.gd`).

```
┌──────────────────────────────────────────────────────────────────────────┐
│ [Ritratto+HP/MP]  [Buff/Debuff]      [TARGET FRAME + ToT]     [Minimappa]│
│ [Party frames 1-8]                   [Barra boss raid]        [Zona/Ora] │
│                                                               [Tracker   │
│                                                                missioni] │
│                                                                (max 5)   │
│                                                                          │
│ [Notifiche: max 3]                [Contatore MASSACRO]                   │
│ [Chat (tab: Generale/Regno/Clan/Party/Sistema/Bottino)]                  │
│          [Sfera HP] [Skill 1-8] [F1-F4] [Cavalcatura] [Sfera MP]  [Menu] │
│          [=========== Barra EXP a 4 sfere / % ===========]  [Yang]       │
└──────────────────────────────────────────────────────────────────────────┘
```

- **Tutti gli elementi spostabili e scalabili** (modalità modifica HUD, P1).
- **Preset:** "Classico" (stile met1n2, barra in basso compatta) e "Moderno" (ritratto in alto a sinistra, hotbar a 2 righe).
- **Minimappa in alto a destra** (ref. 1, 6, 10, 14) con zoom, filtri (mob, Monoliti, NPC, risorse, compagni), pulsante mappa del mondo `[M]`.
- **Tracker missioni a destra** con distanza e freccia direzionale; massimo 5 voci visibili, collassabile.

---

## 3. Finestre principali

| Tasto | Finestra | Contenuto |
|---|---|---|
| `C` | Personaggio | Statistiche, punti, paperdoll, confronto, preset equip |
| `I` | Inventario | 5×9 per pagina (fino a 4 pagine), Borsa Materiali, Borsa Libri, Borsa Missioni |
| `K` | Abilità | Albero spec, gradi, libri letti, pity, preset skill |
| `L` | Diario | Missioni, catene, missioni di caccia |
| `M` | Mappa | Mondo, zone, stato delle zone (Corruzione), eventi attivi, Fenditura |
| `G` | Clan | Membri, edifici, guerre, calendario |
| `P` | Party / Cerca gruppo | LFG con ruoli e attività |
| `H` | Collezioni | Cavalcature, costumi, pet, titoli, achievement, Pagine del Faro |
| `B` | Guardaroba | Transmog, tinture, preset estetici |
| `J` | Agenda dell'Avventuriero | Riepilogo giornaliero/settimanale: cosa ho fatto, cosa resta, eventi in arrivo |
| `Y` | Mercato | Casa d'aste (solo nelle città o con Patto/oggetto) |
| `O` | Opzioni | Grafica, audio, comandi, accessibilità, interfaccia |
| `Esc` | Menu | Tutto il resto |

---

## 4. Catalogo QoL

### 4.1 Loot e inventario

| Feature | Descrizione | Priorità |
|---|---|---|
| **Auto-loot ad area** | Raccoglie automaticamente il loot proprio entro 6 m (gratuito per tutti) | P0 |
| **Filtri del loot** | Regole configurabili: ignora oggetti bianchi sotto il tier X, ignora pozioni piccole, prendi sempre libri/perle | P0 |
| **Borsa Materiali illimitata** | Materiali con stack 9.999 in una borsa separata | P0 |
| **Ordina inventario** | Un click; regole personalizzabili | P0 |
| **Unisci stack** | Automatico | P0 |
| **Vendita rapida della spazzatura** | "Vendi tutti i grigi/bianchi" dal vendor con conferma | P0 |
| **Blocco oggetto** | Lucchetto: oggetto non vendibile/distruttibile per errore | P0 |
| **Confronto nel tooltip** | Confronto con l'equip attuale (verde/rosso) | P0 |
| **Notifica di miglioramento** | "Questo oggetto è migliore: equipaggia?" (fino al 50) | P1 |
| **Deposito condiviso dell'account** | 2 pagine gratuite, espandibili | P1 |
| **Smantellamento** | Scomponi equip in materiali | P1 |
| **Ricerca nell'inventario** | Barra di ricerca e filtri per tipo | P1 |

### 4.2 Movimento e viaggio

| Feature | Descrizione | Priorità |
|---|---|---|
| **Evocazione cavalcatura istantanea** | Fuori combattimento, 0 s | P0 |
| **Auto-run e click-to-move** | Con priorità WASD (già implementata) | P0 |
| **Pietre di viaggio** | 3–5 per zona, si sbloccano una volta e restano | P0 |
| **Pergamena del Ritorno** | Teletrasporto alla città (CD 15 min, gratuito) | P0 |
| **Anello del Teletrasporto** | Menu teletrasporto a tutte le pietre sbloccate da ovunque (fuori combattimento), costo in Yang | P1 |
| **Percorso guidato** | Click su una missione → linea di percorso a terra fino all'obiettivo (disattivabile) | P1 |
| **Taxi su rotte fisse** | Draghi su binario tra capitali e hub (non controllabili, niente volo libero) | P1 |
| **Teletrasporto ai compagni di party** | Una volta ogni 30 min verso il leader | P2 |

### 4.3 Missioni e progressione

| Feature | Descrizione | Priorità |
|---|---|---|
| **Tracker con distanza/direzione** | Ref. 10, 14 | P0 |
| **Consegna automatica** | Missioni di zona semplici si consegnano da remoto | P1 |
| **Accetta tutte** | Negli hub di missione, un click accetta tutte le missioni disponibili | P1 |
| **Agenda dell'Avventuriero** | Lista di giornaliere/settimanali con stato e ricompense, cooldown dungeon e raid | P1 |
| **Preset equip e skill** | Fino a 4 configurazioni (PvE solo / PvE gruppo / PvP / mestieri) | P1 |
| **Simulatore di statistiche** | Anteprima dei punti prima di confermarli | P1 |
| **Lettura libri in coda** | Il gioco ricorda quale libro leggere quando il CD finisce (richiede click di conferma) | P2 |

### 4.4 Sociale ed economia

| Feature | Descrizione | Priorità |
|---|---|---|
| **Cerca gruppo (LFG)** | Per attività, ruolo, livello; cross-canale | P1 |
| **Cambio canale rapido** | Con indicatore di popolazione e stato zona | P0 |
| **Posta** | Invio oggetti/Yang tra personaggi (con CD anti-RMT per nuovi account) | P1 |
| **Mercato con storico prezzi** | Grafico 30 giorni, ordini d'acquisto, ricerca per bonus | P1 |
| **Bancarelle offline** | Cap. 03 | P1 |
| **Notifica vendite** | "Hai venduto X per Y Yang" anche offline (alla riconnessione) | P1 |
| **Ricompense "insegnante"** | Bonus a chi aiuta i nuovi nei dungeon | P2 |
| **Calendario del clan** | Assedi, raid, eventi con RSVP | P2 |

### 4.5 Combattimento e informazioni

| Feature | Descrizione | Priorità |
|---|---|---|
| **Frame del bersaglio con ToT** | Bersaglio del bersaglio | P0 |
| **Nameplate configurabili** | Mostra solo nemici / alleati / party; cap visibili | P0 |
| **Timer dei buff con avviso** | Avviso 10 s prima della scadenza di un buff importante | P1 |
| **Riepilogo di fine dungeon** | Danni, cure, grado, tempo | P1 |
| **Registro di combattimento** | Per chi vuole ottimizzare | P2 |
| **Allarme Monolito** | Notifica quando un Monolito cade entro 300 m | P0 |
| **Stato zona sulla mappa** | Corruzione, eventi, boss | P1 |

### 4.6 Account e comodità generali

| Feature | Descrizione | Priorità |
|---|---|---|
| **Collezioni account-wide** | Cavalcature, costumi, pet, tinture, titoli | P1 |
| **Riconnessione rapida** | Se la connessione cade, il personaggio resta 30 s nel mondo e si riconnette nello stesso punto | P0 |
| **Salvataggio impostazioni sul server** | UI, tasti, filtri loot seguono l'account | P1 |
| **Copia impostazioni tra personaggi** | — | P1 |
| **Modalità foto** | Camera libera, nascondi UI, filtri | P2 |

---

## 5. Accessibilità

| Feature | Priorità |
|---|---|
| Scala UI 75–150%, dimensione testo indipendente | P0 |
| Modalità daltonismo (protanopia, deuteranopia, tritanopia) per telegrafi e rarità | P1 |
| Riduzione di shake, flash e hitstop | P0 |
| Rimappatura completa dei tasti, supporto controller (Steam Deck) | P1 / P2 |
| Sottotitoli per tutte le linee parlate | P1 |
| Opacità VFX altrui | P0 |
| Testo-a-voce per la chat (opzionale) | P2 |

---

## 6. Onboarding (primi 60 minuti)

| Minuto | Esperienza |
|---|---|
| 0–2 | Creazione personaggio (razza, genere, aspetto, Regno, classe) con anteprima delle armature T6 e T15 ("ecco chi diventerai") |
| 2–8 | Cutscene breve: un Monolito cade sul villaggio; tutorial di movimento e attacco base sul campo |
| 8–15 | Primo Tab-target, prime 3 skill, prima pozione; livello 5 |
| 15–25 | Primo "pull" guidato di 6 mob con AoE (il momento "vov" del grind) |
| 25–35 | Primo Monolito guidato (ondate) → libro abilità garantito |
| 35–45 | Fabbro: primo upgrade sicuro +0 → +3 |
| 45–60 | Scelta specializzazione al 10, primo dungeon guidato (Grotta dei Lupi in versione tutorial) |

- **Suggerimenti contestuali** (una volta sola, disattivabili), mai popup bloccanti a schermo intero.
- **"Codex" del nuovo giocatore:** 15 pagine illustrate consultabili.

---

## 7. Regole UI per il LLM che implementa
1. Ogni finestra interattiva usa `MOUSE_FILTER_STOP` e appartiene al gruppo `ui_panels`; le finestre modali al gruppo `blocking_modals` (già in uso nel prototipo).
2. Nessun click sulla UI deve passare al mondo 3D (`_is_pointer_over_ui()` del `PlayerController3D`).
3. Tutti gli stili passano da `MetinUITheme.gd` (nessun pulsante grigio di default).
4. Ogni testo visibile passa da chiavi di localizzazione (`tr("ui.inventory.title")`), file `locale/it.csv` e `locale/en.csv`.
5. Ogni nuova finestra ha un test statico che ne verifica l'esistenza e il filtro del mouse.


---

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


---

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
