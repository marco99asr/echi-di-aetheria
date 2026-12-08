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
