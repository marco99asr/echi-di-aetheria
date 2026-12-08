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
