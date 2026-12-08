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
