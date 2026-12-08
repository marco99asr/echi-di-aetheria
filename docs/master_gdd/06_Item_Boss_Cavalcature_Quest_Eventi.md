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
