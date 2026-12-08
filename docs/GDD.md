# Master Game Design Document (GDD) - "Echi di Aetheria"
**Versione:** 3.0.0 (Master Production Document)  
**Genere:** Action MMORPG Orientale Dark Medieval Fantasy  
**Ispirazione:** met1n2 (Gameplay viscerale, Tab-Targeting, Mob Cleaving, Assedio ai Monoliti, Forgia +0..+9, PvP tra 3 Regni)  
**Sviluppo:** Autonomous Multi-Agent Development Studio  

---

## 1. Visione del Mondo & I Tre Regni di Aetheria

Nel continente di Aetheria, l'impatto dei **Monoliti della Calamità** ha infranto i sigilli cosmici, scatenando piogge di meteoriti oscuri e mutando le creature selvagge in fiere assetate di sangue.
L'umanità si è rifugiata in tre imperi rivali:

1. **Regno di Solaris (Impero Cremisi):**  
   - Dominio orientale delle steppe e delle gole infuocate. Grandi mercanti, maestri della spada pesante e della forgia del bronzo.
2. **Regno di Lunaris (Impero Zaffiro):**  
   - Fortezza delle nevi eterne e dei picchi montuosi. Guerrieri d'acciaio temprato, rigida disciplina militare e guardie imperali.
3. **Regno di Gaia (Impero Dorato):**  
   - Valli lussureggianti e antichi templi dello spirito. Cultori dell'armonia naturale, alchimisti e maestri del ki interiore.

---

## 2. Le 4 Classi e le 8 Dottrine di Specializzazione

Ispirate alla profondità tattica di met1n2, ogni classe possiede due dottrine distinte selezionabili al Livello 5:

### 2.1 Guerriero (Blade Warrior) - Melee Cleave & Tank
- **Dottrina Corporale (DPS Offensivo Melee):**
  - *Aura della Spada:* Aumenta l'Attacco grezzo di una percentuale scalare con la Forza (STR).
  - *Estasi da Combattimento:* Aumenta Velocità d'Attacco e Velocità di Movimento, aumentando la vulnerabilità al danno.
  - *Taglio a Tre Vie:* Combo rapidissima di 3 fendenti su bersaglio singolo.
  - *Vortice della Spada:* Roteazione letale a 360° che spazza via tutti i mob intorno.
  - *Sibilare:* Scatto fulmineo verso il bersaglio con stun garantito per 2 secondi.
- **Dottrina Mentale (Juggernaut Difensivo & AOE Pesante):**
  - *Corpo Forte:* Armatura indistruttibile che conferisce altissima Difesa e totale immunità al knockback (non cade mai a terra).
  - *Penetrazione:* Fendente frontale che trafigge la difesa dei nemici in linea retta.
  - *Colpo di Spada:* Attacco d'onda sismica a distanza con stun.
  - *Pestone:* Impatto col terreno che danneggia e stordisce tutti i mostri nel raggio di 5 metri.
  - *Colpo Furente:* Attacco circolare pesante ad alto danno fisico.

### 2.2 Ninja (Shadow Assassin) - Daghe Melee Rapide & Tiro con l'Arco
- **Dottrina Corpo a Corpo (Daghe e Veleno):**
  - *Tranello:* Attacco alle spalle con moltiplicatore critico 3x se eseguito in invisibilità.
  - *Attacco Veloce:* Teletrasporto istantaneo alle spalle del nemico con pugnalata.
  - *Vortice del Pugnale:* Triplo fendente rotante che avvelena i nemici circostanti.
  - *Camuffamento:* Rende il ninja invisibile ai mostri e agli altri giocatori per 15 secondi.
- **Dottrina Tiro con l'Arco (Ranged DPS & Kiting):**
  - *Tiro Rapido:* Frecce a raffica a lungo raggio.
  - *Pioggia di Frecce:* Scarica a pioggia ad area su gruppi di mob.
  - *Freccia Avvelenata:* Freccia perforante ad alto tasso di avvelenamento continuo.
  - *Passo di Piuma:* Notevole incremento della velocità di movimento per sfuggire al mobbing.

### 2.3 Sura (Ruin Mystic) - Spadaccino Arcano & Magia Demoniaca
- **Dottrina Armi Magiche (Ibrido Melee/Magico & Succhiasangue):**
  - *Lama Magica:* La spada si accende di fiamme demoniache, conferendo danno aggiuntivo e assorbimento HP (lifesteal) a ogni fendente.
  - *Armatura Stregata:* Aumenta la difesa e riflette una percentuale del danno subito agli aggressori.
  - *Paura:* Riduce la percentuale di danno subito da mostri e boss e ne abbassa l'aggro.
  - *Schiocco di Dita:* Colpo istantaneo con altissimo tasso trafiggente.
- **Dottrina Magia Nera (Caster PvP & Maledizioni):**
  - *Spirito della Fiamma:* Globo infuocato orbitante che attacca automaticamente i nemici vicini ogni 2 secondi.
  - *Protezione Oscura:* Converte parte del danno subito in consumo di MP.
  - *Pietra Oscura:* Dardo magico colossale con il danno a bersaglio singolo più devastante del gioco.

### 2.4 Shamano (Spiritual Shaman) - Supporto, Benedizioni & Fulmini
- **Dottrina del Drago (Buff di Gruppo & Fuoco Sacro):**
  - *Benedizione:* Conferisce uno scudo magico che riduce i danni fisici subiti a se stessi e al gruppo.
  - *Aiuto del Drago:* Incrementa notevolmente la percentuale di Colpi Critici dell'alleato bersaglio.
  - *Ruggito del Drago:* Esplosione a raggiera di fuoco spirituale con raggio di 8 metri.
- **Dottrina della Guarigione (Cure, Rimozione Debuff & Tempesta di Fulmini):**
  - *Curare:* Ripristina istantaneamente una grande quantità di HP all'alleato e rimuove veleno/fuoco.
  - *Velocità:* Incrementa la velocità di movimento e riduce i tempi di ricarica delle abilità (Cool-down reduction).
  - *Evocare Lampi / Lancio di Lampi:* Dardi elettrici concatenati che rimbalzano tra più mostri.

---

## 3. Il Ciclo di Assedio ai Monoliti della Calamità (Tier 1 -> 90)

I Monoliti sono l'asse portante dell'economia e del farming:

| Tier | Nome Monolito | Livello | Mappa / Zona | Difensori a Ondate | Drop Iconici Principali |
|---|---|---|---|---|---|
| 1 | Monolito del Dolore | 5 | Villaggio 1 (Solaris/Lunaris) | Cani Selvaggi, Lupi | Yang, Pozioni Rosse, Spada +0 |
| 2 | Monolito della Battaglia | 15 | Villaggio 1 | Orsi Bruni, Tigri | Pietre Spirituali +0..+2, Forziere Battaglia |
| 3 | Monolito della Fede | 25 | Confine dei Tre Regni | Soldati Bianchi, Comandanti | **Lama Mezzaluna d'Argento**, Armature Lv. 26 |
| 4 | Monolito della Gelosia | 35 | Valle degli Orchi | Orchi Neri, Guerrieri Esoterici | Libri Abilità, Forzieri Misteriosi, Pietre +3 |
| 5 | Monolito dell'Ombra | 45 | Deserto delle Tempeste | Serpenti Spadaccini, Scorpioni | Papiri Consacrati (Up Fabbro), Scarpe del Vento |
| 6 | Monolito della Durezza | 55 | Covo dei Ragni | Ragni Velenosi Giganti | Scudi Lv. 61, Orecchini d'Ebano |
| 7 | Monolito della Morte | 70 | Torre dei Demoni (Piano 4) | Spiriti Demoniaci, Guerrieri Non-Morti | Armi Lv. 65, Perle Bianche, Forziere Morte |
| 8 | Monolito dell'Assassino | 80 | Foresta Fantasma | Alberi Posseduti, Driadi | Pietre Spirituali +4, Armature d'Acciaio Nero |
| 9 | Monolito della Rovina | 90 | Bosco Rosso / Scogliera | Demoni Celesti | Armi Lv. 75 (Lame Veleno), Forzieri Supremi |

---

## 4. Sistemi di Progressione & Economia

### 4.1 Il Mastro Forgiatore (Upgrade +0 a +9)
Ogni pezzo di equipaggiamento (armi, armature, elmi, scudi, collane, orecchini, bracciali, scarpe) può essere potenziato dal Mastro Forgiatore:
- Livelli +0 -> +3: 100% successo, costo solo in Yang.
- Livelli +4 -> +6: Successo 80% -> 60%, richiede materiali specifici (es. Zampa d'Orso, Pezzo di Pietra preziosa).
- Livelli +7 -> +9: Successo 45% -> 30% -> 15%, richiede Perle (Bianca, Blu, Rossa).
- **Rischio Reale:** Se l'upgrade fallisce dal Fabbro del Villaggio, l'oggetto viene **completamente distrutto**! L'uso del *Papiro Consacrato* previene la distruzione riducendo l'oggetto di 1 livello (es. da +7 a +6).

### 4.2 Incastonamento delle Pietre Spirituali
- Le armi e corazze hanno fino a 3 slot per Pietre Spirituali (Pietra del Colpo Mortale per i Critici, Pietra della Perforazione per i Trafiggenti, Pietra della Frettolosità per la Velocità di Movimento).
- Rischio di rottura all'inserimento: lascia una scheggia che richiede un *Papiro Pietra Spettrale* per essere ripulita.

### 4.3 Sistema di Cavalcature & Combattimento a Cavallo
- **Cavallo Principiante (Livello 1):** Solo trasporto terrestre (+30% velocità).
- **Cavallo Medio / Corazzato (Livello 11):** Permette di combattere a cavallo con fendenti melee devastanti e mobbing rapido.
- **Cavallo Esperto / Militare (Livello 21):** Sblocca abilità speciali da cavallo (*Taglio a Cavallo*, *Tempesta di Frecce da Cavallo*).

### 4.4 La Torre dei Demoni (Dungeon Scalabile a 9 Piani)
Accessibile dal Livello 40:
- Piano 1: Distruzione del Monolito della Morte.
- Piano 2: Eliminazione di tutti i non-morti nella sala.
- Piano 3: Sconfitta del Re Demone.
- Piano 4: Caccia al Monolito corretto tra 5 monoliti illusori.
- Piano 5: Apertura dei 5 sigilli con le chiavi cadute dai mob entro 20 minuti.
- Piano 6: Morte del Re Demone d'Elite e apparizione del **Fabbro della Torre** (non richiede materiali di upgrade!).
- Piani 7-9: Mappa delle Metin dell'Assassino, forzieri sconosciuti e duello finale contro il **Triste Mietitore (Morte)**.

### 4.5 Morte, Respawn e Continuità del Mondo
Il server autoritativo non lascia mai il mondo in uno stato "morto":
- **Morte del giocatore:** a 0 HP l'avatar viene congelato, perde il bersaglio e non può muoversi, attaccare, usare abilità o raccogliere loot. Dopo 5 secondi risorge nella **Piazza di Solaris** con il 50% degli HP e MP pieni.
- **Morte dei mostri:** i mostri comuni tornano al proprio campo dopo 20-90 secondi (in base al livello); i difensori evocati dai Monoliti sono ondate one-shot.
- **Leash:** se un mostro viene trascinato troppo lontano dal campo o il bersaglio entra nella zona sicura, perde l'aggro e torna a casa.
- **Ownership del loot:** il bottino resta riservato all'attaccante per 15 secondi, poi diventa libero per tutti.
- **Movimento validato:** il server corregge ogni pacchetto che superi il budget di movimento (14 m/s + burst), impedendo i teleport.

### 4.6 Consumabili, Recupero e Sessione
- **Elisir:** l'**Elisir di Vitalità (P)** cura 300 HP e l'**Elisir di Spirito (P)** ripristina 150 MP; il server valida tipo e stack, consuma un'unità e applica il clamp ai massimi. Si usano con `R`/`T` oppure cliccando lo slot in inventario.
- **Recupero fuori combattimento:** dopo 6 secondi senza subire danni, HP e MP rigenerano gradualmente (6 HP/s e 4 MP/s) e il client riceve aggiornamenti al massimo una volta al secondo.
- **Autosave:** i personaggi online vengono persistiti ogni 30 secondi, oltre che su morte, level-up e disconnessione.
- **Sessione unica:** un nuovo login con lo stesso personaggio chiude la sessione precedente dopo aver salvato i progressi, evitando duplicati nel mondo.
- **Inventario:** la UI riconcilia gli stack per `item_id` (niente slot duplicati), rimuove gli stack esauriti e blocca la raccolta a inventario pieno senza perdere il drop.

### 4.7 Mercante ed Economia Circolare
- **Mercante di Solaris:** banco nella piazza (`x 5.4, z -1.8`, raggio 6.5 m). Il client apre la modalità vendita con `V`; un click sullo slot invia `C2S_SELL_ITEM`.
- **Prezzi data-driven:** il server legge `sell_value` dal catalogo `docs/items.json`, quindi ogni nuovo loot è vendibile senza toccare il codice.
- **Regole di vendita:** materiali, consumabili e pietre vendono l'intero stack (o la quantità richiesta), l'equipaggiamento un'unità; la valuta non è vendibile e la vendita è rifiutata fuori portata o a morte avvenuta.
- **Feedback:** `S2C_SELL_RESULT` riporta esito, prezzo unitario, Yang guadagnato e totale; il client aggiorna inventario, statistiche e chat.
- **Oggetti da vendere interamente:** il risultato include `remaining` così il client può rimuovere lo slot esaurito senza attendere il prossimo aggiornamento inventario.

---

## 5. Sistemi Sociali, Fazioni & PvP
- **Guerre tra Gilde:** Sfide di gilda con mappa ad arena e punteggio a uccisioni.
- **Mercatini Privati:** I giocatori possono aprire un banchetto nel villaggio trasformandosi in un negozio statico per vendere oggetti in cambio di Yang anche mentre sono assenti.
- **Modalità Libera & Sistema Karma/Onore:** È possibile attivare la modalità PvP aperta in qualsiasi mappa neutrale, con allineamenti che vanno da *Cavaliere* a *Crudele* (i crudeli rischiano di droppare il proprio equipaggiamento alla morte!).


### Specifica Tecnica GDD [7.1] - Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)
- **Epica di Riferimento:** Epic 7: Sistema di Cavalcature & Combattimento a Cavallo
- **Oggetto Introdotto:** `Reliquia Astrale (7.1)` (ID: `505`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano Astrale (7.1)` (ID: `106`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
## 7.1 Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)

Questa feature introduce tre nuove evocazioni di cavalli: Principiante, Medio e Militare, ciascuna con un bonus di velocità di movimento diverso.

**Regole di Evocazione:**

* **Livello di Evocazione:** L'evocazione di un cavallo è legata al livello del giocatore. Il livello minimo richiesto per evocare un cavallo Principiante è 15, Medio 30 e Militare 45.
* **Reliquia Astrale:** Per evocare un cavallo, il giocatore deve utilizzare una Reliquia Astrale (ID: 505). Una Reliquia Astrale può essere ottenuta completando missioni specifiche o tramite il commercio.
* **Durata dell'Evocazione:** L'evocazione dura 30 minuti. Dopo la scadenza, il cavallo scompare e il giocatore può evocare un nuovo cavallo utilizzando un'altra Reliquia Astrale.

**Bonus di Velocità di Movimento:**

* **Cavallo Principiante:** +10% velocità di movimento.
* **Cavallo Medio:** +20% velocità di movimento.
* **Cavallo Militare:** +30% velocità di movimento.

**Note:**

* La velocità di movimento del cavallo si somma alla velocità di movimento base del giocatore.
* La velocità di movimento del cavallo non influenza la velocità di attacco o di movimento durante le animazioni di combattimento.

## Guardiano Astrale (ID: 106)

I Guardiani Astrali sono creature che proteggono i luoghi di evocazione dei cavalli. Possono essere affrontati dai giocatori per ottenere ricompense rare.

**Statistiche:**

* **Livello:** 25
* **Max HP:** 3200
* **Attacco:** 115
* **Difesa:** 35
* **Velocità:** 4.0
* **Raggio di Attacco:** 2.5
* **Raggio di Aggro:** 8.0

**Abilità:**

* **Fulmine Astrale:** Il Guardiano Astrale lancia un fulmine che colpisce un bersaglio a distanza, infliggendo danni magici.

**Note:**

* I Guardiani Astrali sono creature rare e possono essere difficili da sconfiggere.
* Sconfiggere un Guardiano Astrale può ricompensare il giocatore con Reliquie Astrali e altri oggetti rari.



### Specifica Tecnica GDD [7.1] - Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)
- **Epica di Riferimento:** Epic 7: Sistema di Cavalcature & Combattimento a Cavallo
- **Oggetto Introdotto:** `Reliquia Astrale (7.1)` (ID: `506`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano Astrale (7.1)` (ID: `107`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
## 7.1 Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)

Questa feature introduce tre tipi di cavalcature evocabili: Principiante, Medio e Militare. Ogni tipo offre un bonus di velocità di movimento in base al livello dell'evocazione.

**Regole di Gameplay:**

* **Evocazione:** I giocatori possono evocare un cavallo tramite un'abilità specifica, utilizzando un'oggetto speciale (Reliquia Astrale). L'evocazione dura 30 minuti.
* **Livelli di Evocazione:**
    * **Principiante:** Velocità di movimento +10%. Richiesta di livello 10.
    * **Medio:** Velocità di movimento +20%. Richiesta di livello 25.
    * **Militare:** Velocità di movimento +30%. Richiesta di livello 40.
* **Equipaggiamento:** I cavalieri possono equipaggiare armature e armi sul cavallo, che influenzeranno le sue statistiche di attacco e difesa.
* **Combattimento a Cavallo:**  Il combattimento a cavallo è più dinamico, con nuove mosse e combo disponibili.

**Formula Matematica:**

* Velocità di movimento del cavallo = Velocità di movimento del giocatore * (1 + Bonus di velocità)

**Bonus di velocità:**

* Principiante: 0.1 (10%)
* Medio: 0.2 (20%)
* Militare: 0.3 (30%)




### Specifica Tecnica GDD [7.1] - Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)
- **Epica di Riferimento:** Epic 7: Sistema di Cavalcature & Combattimento a Cavallo
- **Oggetto Introdotto:** `Manufatto di Aetheria (7.1)` (ID: `507`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (7.1)` (ID: `108`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
##  Echi di Aetheria - GDD Update: 7.1 Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)

###  gdd_section_title: 7.1 Evocazione Cavallo Principiante, Medio e Militare (+Velocità Movimento)

### formula_and_rules:

**Evocazione Cavallo:**

* **Livello di Evocazione:**  
    * Principiante: Livello 1-15
    * Medio: Livello 16-30
    * Militare: Livello 31+
* **Durata:** 30 minuti (riutilizzabile dopo 1 ora di cooldown)
* **Velocità di Movimento:**
    * Principiante: +10%
    * Medio: +20%
    * Militare: +30%
* **Effetti:**
    * **Principiante:** +5% Resistenza Magica,


### Specifica Tecnica GDD [7.2] - Combattimento e Cleave da Sella con Portata Aumentata
- **Epica di Riferimento:** Epic 7: Sistema di Cavalcature & Combattimento a Cavallo
- **Oggetto Introdotto:** `Rete del Drago Celeste` (ID: `508`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Vuoto` (ID: `109`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
**Regole di Gameplay:**

* **Attivazione:**  Il combattimento a cavallo con portata aumentata può essere attivato equipaggiando l'oggetto **[Nome Oggetto Epico]** e montando una cavalcatura. 
* **Portata Aumentata:** La portata di attacco aumenta del 50% rispetto al normale attacco a piedi.
* **Cleave da Sella:** Ogni attacco con portata aumentata ha una probabilità del 15% di colpire tutti gli nemici in un raggio di 1.5 metri attorno al bersaglio principale. 
* **Cleave Danni:** Il danno del Cleave è calcolato come 75% del danno dell'attacco principale.

**Formula Matematica:**

* **Danno Attacco:** (ATK del giocatore - DEF del nemico) * 1.25 (bonus per portata aumentata)
* **Danno Cleave:** (Danno Attacco) * 0.75

**Note:**
* L'abilità Cleave da Sella ha un cooldown di 10 secondi.
* Il danno del Cleave è ridotto del 20% contro nemici con un livello superiore al giocatore di 5 o più.




### Specifica Tecnica GDD [9.1] - Sistema Party con Condivisione Esperienza e Barre Vita Alleati
- **Epica di Riferimento:** Epic 9: Gruppi & Guerre tra Gilde
- **Oggetto Introdotto:** `Manufatto di Aetheria (9.1)` (ID: `509`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (9.1)` (ID: `110`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "9.1 Sistema Party con Condivisione Esperienza e Barre Vita Alleati",
  "formula_and_rules": "##  Sistema Party con Condivisione Esperienza e Barre Vita Alleati

  **Partecipazione al Party:** I giocatori possono formare party di massimo 5 membri tramite l'interfaccia di gruppo.

  **Condivisione Esperienza:**

  *  Al termine di un combattimento, l'esperienza guadagnata viene divisa equamente tra tutti i membri del party.
  *  La formula di calcolo dell'esperienza condivisa è: **Esperienza Totale / Numero di Membri del Party**.

  **Condivisione Barre Vita All


### Specifica Tecnica GDD [9.2] - Fondazione Gilde e Battaglie ad Arena
- **Epica di Riferimento:** Epic 9: Gruppi & Guerre tra Gilde
- **Oggetto Introdotto:** `Manufatto di Aetheria (9.2)` (ID: `510`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (9.2)` (ID: `111`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "9.2 Fondazione Gilde e Battaglie ad Arena",
  "formula_and_rules": "##  Fondazione Gilde e Battaglie ad Arena

  **Fondazione Gilde:**

  * Ogni giocatore può fondare una gilda una volta raggiunto il livello 30.
  * La fondazione richiede un pagamento di 100.000 di moneta del gioco e un oggetto raro, l'Amuleto di Unione (ottenibile completando una missione speciale).
  * La gilda avrà un'area di base personalizzabile con oggetti decorativi e funzionalità specifiche.

  **Battaglie ad Arena:**

  * Le battaglie ad arena sono combattimenti PvP in squadre di 5 gi


### Specifica Tecnica GDD [10.1] - Negozio Privato a Banchetto (Fagotto) con Prezzi in Yang
- **Epica di Riferimento:** Epic 10: Mercatini Privati & Commercio
- **Oggetto Introdotto:** `Fagotto del Banchetto` (ID: `511`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Mercante del Banchetto` (ID: `112`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
**Funzionamento:** Ogni giocatore può acquistare una volta al giorno un 'Fagotto del Banchetto' (ID: 511) dal Negozio Privato a Banchetto (Fagotto) (ID: 112). Il Fagotto contiene un set casuale di 5 oggetti di livello appropriato al livello del giocatore. I prezzi degli oggetti nel Fagotto sono espressi in Yang e sono fissi.  <br> **Prezzo:** Il prezzo del Fagotto del Banchetto è di 10000 Yang. <br> **Oggetti nel Fagotto:** Gli oggetti nel Fagotto del Banchetto includono una varietà di oggetti utili come pozioni di salute, pozioni di mana, materiali di crafting e armi di basso livello. <br> **Rarità:**  La rarità degli oggetti nel Fagotto del Banchetto è determinata dal livello del giocatore. I giocatori di livello più alto hanno maggiori probabilità di ottenere oggetti di rarità più alta. <br> **Limiti:** Ogni giocatore può acquistare un massimo di 1 Fagotto del Banchetto al giorno. <br> **Negozio Privato a Banchetto (Fagotto):** Il Negozio Privato a Banchetto (Fagotto) è un NPC speciale che si trova in ogni città principale.  <br> **Note:** Il sistema del Negozio Privato a Banchetto (Fagotto) è progettato per fornire ai giocatori un modo conveniente per ottenere oggetti utili e materiali di crafting. Il sistema è anche pensato per incoraggiare il commercio tra i giocatori, poiché i giocatori possono vendere gli oggetti che ottengono dal Fagotto del Banchetto ad altri giocatori.


### Specifica Tecnica GDD [10.2] - Scambio Diretto 1v1 tra Giocatori con Conferma a Due Fasi
- **Epica di Riferimento:** Epic 10: Mercatini Privati & Commercio
- **Oggetto Introdotto:** `Sigillo del Duellante` (ID: `512`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Spectro del Mercatino` (ID: `113`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
**Regole di Gameplay:**

1. I giocatori possono sfidare altri giocatori in un duello 1v1 tramite un'interfaccia dedicata nel Mercatino Privato.
2. Entrambe le parti devono confermare la sfida tramite un'azione di conferma a due fasi (es. cliccare su un pulsante e poi inserire un codice di sicurezza inviato tramite email).
3. La sfida avrà luogo in un'arena dedicata, accessibile solo ai due sfidanti.
4. Durante il duello, i giocatori non possono utilizzare oggetti o incantesimi.
5. Il primo giocatore ad eliminare l'avversario vince la sfida.
6. Il vincitore riceve un bonus di esperienza e reputazione.
7. I giocatori possono sfidare gli altri giocatori con un intervallo di tempo minimo (es. 1 ora) tra le sfide.

**Formula Matematica:**

Il danno inflitto in un duello 1v1 è calcolato come segue:

* **Danno = (ATK del giocatore - DEF dell'avversario) * 1.2**

* **Colpo Critico:** Un colpo critico infligge il doppio del danno.

* **Trafiggente:** Un attacco trafiggente ignora completamente la difesa dell'avversario.




---

## Espansione Epic 11: Alchimia delle Pietre del Drago & Ruota Alchemica
L'Epic 11 introduce il sistema di Alchimia delle Pietre del Drago, consentendo ai giocatori di raffinare pietre preziose (Rubino, Giada, Zaffiro, Granato, Onice e Diamante) per ottenere bonus elementali passivi. La Ruota Alchemica, un nuovo oggetto, facilita questo processo. Le formule di danno vengono aggiornate per includere l'effetto delle Pietre del Drago, mentre i Monoliti della Calamità riceveranno nuove ondate difensive.


### Specifica Tecnica GDD [11.1] - Implementazione del Sistema di Alchimia delle Pietre del Drago
- **Epica di Riferimento:** Epic 11: Alchimia delle Pietre del Drago & Ruota Alchemica
- **Oggetto Introdotto:** `Rosetta Alchemica del Drago` (ID: `513`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Custode del Drago Alchemico` (ID: `114`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Il Sistema di Alchimia delle Pietre del Drago permette ai giocatori di combinare Pietre del Drago di diversi tipi per creare nuove Pietre con proprietà uniche.  

**Combinazioni:**
* **Pietra del Drago Rosso + Pietra del Drago Blu = Pietra del Drago Viola:** Aumenta l'Attacco Magico del personaggio del 5%. 
* **Pietra del Drago Verde + Pietra del Drago Arancione = Pietra del Drago Dorata:** Aumenta la Difesa del personaggio del 10%. 
* **Pietra del Drago Viola + Pietra del Drago Dorata = Pietra del Drago Nero:** Aumenta sia l'Attacco Magico che la Difesa del personaggio del 3%. 

**Ruota Alchemica:**
La Ruota Alchemica è un oggetto leggendario che permette di combinare le Pietre del Drago in modo casuale. Ogni rotazione della Ruota Alchemica ha una probabilità del 50% di creare una Pietra del Drago di livello superiore e del 50% di creare una Pietra del Drago di livello inferiore. 

**Pietre del Drago:**
Le Pietre del Drago sono oggetti consumibili che possono essere ottenute completando missioni, sconfiggendo mostri o acquistandole da NPC. Ogni Pietra del Drago ha un livello e un'abilità unica. 

**Livello:**
* **Livello 1:** +1% di statistica (Attacco, Difesa, Magia) 
* **Livello 2:** +2% di statistica (Attacco, Difesa, Magia) 
* **Livello 3:** +3% di statistica (Attacco, Difesa, Magia) 

**Ruolo nel Gameplay:**
Il Sistema di Alchimia delle Pietre del Drago aggiunge un nuovo livello di personalizzazione ai personaggi, permettendo loro di aumentare le proprie statistiche e ottenere nuove abilità.


### Specifica Tecnica GDD [11.2] - Aggiunta della Ruota Alchemica e delle sue funzionalità
- **Epica di Riferimento:** Epic 11: Alchimia delle Pietre del Drago & Ruota Alchemica
- **Oggetto Introdotto:** `Ruota Alchimica del Drago` (ID: `514`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Fuoco Alchemico` (ID: `115`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
La Ruota Alchemica è un oggetto di crafting che permette di combinare 3 materiali rari per ottenere un'alchimia di Pietra del Drago. Ogni alchimia fornisce un bonus statistico specifico (ATK, DEF, SPD) per un periodo di tempo limitato. La formula di calcolo del bonus statistico è la seguente:

**Bonus = (Valore Materiale 1 + Valore Materiale 2 + Valore Materiale 3) / 3**

Dove il Valore Materiale è un valore numerico associato a ciascun materiale. I materiali possono avere valori diversi a seconda del loro livello di rarità. La Ruota Alchemica può essere utilizzata una sola volta e scompare dopo l'alchimia. 


### Specifica Tecnica GDD [11.3] - Aggiornamento delle Formule di Danno per includere l'effetto delle Pietre del Drago
- **Epica di Riferimento:** Epic 11: Alchimia delle Pietre del Drago & Ruota Alchemica
- **Oggetto Introdotto:** `Cristallo di Alchimia Drago` (ID: `515`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano Alchemico del Drago` (ID: `116`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Le Pietre del Drago sono pietre magiche che possono essere incastonate negli equipaggiamenti per aumentare il danno inflitto. Il danno aggiuntivo fornito da una Pietra del Drago è calcolato come segue:

 **Danno aggiuntivo = (Livello Pietra del Drago * 10) + (Attacco del personaggio * 0.05)**


Le Pietre del Drago hanno diversi livelli, che determinano il bonus di danno aggiuntivo fornito. Ad esempio, una Pietra del Drago di livello 5 fornirebbe un bonus di danno pari a (5 * 10) + (Attacco del personaggio * 0.05).

Inoltre, il tipo di Pietra del Drago influenza il tipo di danno aggiuntivo inflitto. Esistono Pietre del Drago di fuoco, ghiaccio, terra e vento, ognuna con un effetto diverso.

* **Pietra del Drago di Fuoco:** Aumenta il danno fisico.
* **Pietra del Drago di Ghiaccio:** Aumenta il danno magico.
* **Pietra del Drago di Terra:** Aumenta la resistenza fisica.
* **Pietra del Drago di Vento:** Aumenta la resistenza magica.

Le Pietre del Drago possono essere ottenute completando missioni speciali, sconfiggendo mostri rari o scambiando oggetti con altri giocatori.


---

## Espansione Epic 12: Missioni del Biologo Chaegirab & Ricerca Botanica
L'Epic 12 introduce nuove missioni di raccolta campioni botanici dai mostri. Il Biologo Chaegirab richiede ai giocatori di raccogliere specifici campioni per la sua ricerca, offrendo ricompense permanenti alle statistiche base in base al tipo di campione raccolto.  Le formule di danno vengono aggiornate per un bilanciamento più equilibrato e le ondate difensive dei Monoliti della Calamità sono state riviste per aumentare la sfida.


### Specifica Tecnica GDD [12.1] - La Chiamata del Biologo: Incontra il Biologo Chaegirab nel villaggio di Atheria e inizia la tua ricerca botanica.
- **Epica di Riferimento:** Epic 12: Missioni del Biologo Chaegirab & Ricerca Botanica
- **Oggetto Introdotto:** `Forbici di Argento` (ID: `516`, Valore: `1500 Yang`)
- **Entità Bestiario Introdotta:** `Fior di Atheria` (ID: `117`, Lv. `25`, HP: `1800`)
- **Regole & Bilanciamento:**
**Ricerca Botanica:** <br>  - I giocatori ricevono la missione 'La Chiamata del Biologo' dal Biologo Chaegirab nel villaggio di Atheria. <br> - La missione richiede di raccogliere 10 diverse specie di piante rare trovate nelle zone circostanti. <br> - Ogni specie di pianta ha un tasso di spawn variabile e una probabilità di apparire in determinati biomi. <br> - Le piante possono essere raccolte usando un attrezzo specifico (es. Forbici di Argento) con un tasso di successo basato sul livello del giocatore e la rarità della pianta. <br> - Una volta raccolte, le piante possono essere consegnate a Chaegirab per completare la missione e ricevere una ricompensa. <br> **Regole di Gameplay:** <br> - Il tasso di successo del raccolto è calcolato con la seguente formula: <br> **Tasso di Successo = (Livello Giocatore * 0.1) + (Livello Oggetto * 0.05) - Rarità Pianta** <br> - Se il tasso di successo è maggiore o uguale a 100%, il giocatore raccoglie la pianta. <br> - Se il tasso di successo è inferiore a 100%, il giocatore potrebbe fallire nel raccogliere la pianta, oppure potrebbe ottenere una parte della pianta (es. una radice, un fiore) che può essere utilizzata per altre ricette o missioni. <br> - Le piante rare possono avere effetti speciali quando raccolte, come aumentare temporaneamente le statistiche del giocatore o fornire un buff.


### Specifica Tecnica GDD [12.2] - Raccolta di Campioni:  Elimina i mostri indicati da Chaegirab per raccogliere i campioni botanici necessari (es. Fiore di Luna Oscura, Radice di Ghiaccio, Foglia di Fuoco). Ogni campione ha un tasso di drop specifico.
- **Epica di Riferimento:** Epic 12: Missioni del Biologo Chaegirab & Ricerca Botanica
- **Oggetto Introdotto:** `Cofanetto di Erbe Sacre` (ID: `517`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Spettro di Ghiaccio` (ID: `118`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Per ogni mostro eliminato, esiste un tasso di drop specifico per ogni campione botanico. Il tasso di drop è un valore percentuale che determina la probabilità di ottenere un campione dopo l'eliminazione del mostro. 

**Esempio:**

* Il mostro **Spettro di Ghiaccio** ha un tasso di drop del 20% per la **Radice di Ghiaccio**. Ciò significa che c'è una probabilità del 20% che, eliminando un Spettro di Ghiaccio, otterrai una Radice di Ghiaccio.

Il tasso di drop può variare a seconda del livello del mostro, della rarità del campione e di altri fattori.

Chaegirab fornirà una lista dettagliata dei mostri da eliminare e dei campioni botanici da raccogliere per ogni missione.


### Specifica Tecnica GDD [12.3] - La Ricerca Completata: Presenta i campioni raccolti al Biologo Chaegirab per ricevere ricompense permanenti alle statistiche base (Forza, Destrezza, Intelligenza, Vigore) in base al tipo di campione fornito.
- **Epica di Riferimento:** Epic 12: Missioni del Biologo Chaegirab & Ricerca Botanica
- **Oggetto Introdotto:** `Elixir di Chaegirab` (ID: `518`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardia del Giardino Botanico` (ID: `119`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Per completare la ricerca, i giocatori devono presentare al Biologo Chaegirab un set completo di campioni botanici raccolti durante le missioni di Epic 12. Ogni campione fornisce un bonus statistico permanente a una specifica statistica base: 

* **Radice di Aethelwood**: +2 Forza
* **Fiore di Lunaris**: +2 Destrezza
* **Frutto di Solara**: +2 Intelligenza
* **Corteccia di Umbrawood**: +2 Vigore

Il Biologo Chaegirab elaborerà i campioni e assegnerà al giocatore un bonus permanente alle statistiche base in base al tipo di campione fornito.  Ogni giocatore può ricevere un bonus statistico massimo di +8 per ogni statistica base (2 per ogni tipo di campione).


---

## Espansione Epic 13: Catacombe dell'Aether Oscuro & Boss Azrael
L'Epic 13 introduce le Catacombe dell'Aether Oscuro, un dungeon a 7 livelli con labirinti intricati, Totem della Tortura e come climax, lo scontro con Azrael, il Signore della Morte. Questa espansione introduce nuove meccaniche di gioco, come l'Aether Oscuro che influenza i combattimenti, e nuovi equipaggiamenti leggendari.


### Specifica Tecnica GDD [13.1] - Progettazione delle Catacombe dell'Aether Oscuro
- **Epica di Riferimento:** Epic 13: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Runa dell'Aether Oscuro` (ID: `519`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardia dell'Aether Oscuro` (ID: `120`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Le Catacombe dell'Aether Oscuro sono un dungeon a difficoltà elevata accessibile ai giocatori di livello 25+. All'interno, i giocatori affronteranno creature corrotte dall'Aether Oscuro e dovranno superare trappole e enigmi per raggiungere il boss finale, Azrael. 

**Regole di Gameplay:**

* **Aether Oscuro:**  Le creature all'interno delle catacombe sono influenzate dall'Aether Oscuro, che aumenta il loro attacco e resistenza.  
* **Trappole:** Le catacombe sono punteggiate da trappole letali che infliggono danni elevati. I giocatori possono identificare le trappole con un'abilità di percezione o con un'arma speciale. 
* **Enigmi:** I giocatori dovranno risolvere enigmi per progredire nel dungeon. Gli enigmi possono richiedere l'utilizzo di oggetti, l'interazione con l'ambiente o la collaborazione tra i giocatori.

**Formula di Danno:**

* Danno = (ATK del giocatore - DEF della creatura) * 1.2 (moltiplicatore per l'Aether Oscuro)

**Colpi Critici:**

* Colpi critici infliggono il doppio del danno.

**Colpi Trafiggenti:**

* Colpi trafiggenti ignorano completamente la difesa della creatura.

**Curve EXP:**

* Le creature nelle Catacombe dell'Aether Oscuro offrono un'esperienza significativamente maggiore rispetto alle creature di livello simile.

**Ondate Difensive dei Monoliti della Calamità:**

* 75% HP: I Monoliti rilasciano un'aura di energia oscura che riduce l'attacco dei giocatori del 20%.
* 50% HP: I Monoliti lanciano un attacco di area che infligge danni elevati.
* 25% HP: I Monoliti diventano immuni ai danni per 10 secondi.



### Specifica Tecnica GDD [13.2] - Sviluppo del Boss Azrael e delle sue abilità
- **Epica di Riferimento:** Epic 13: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Manufatto di Aetheria (13.2)` (ID: `520`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (13.2)` (ID: `121`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "13.2 Sviluppo del Boss Azrael e delle sue abilità",
  "formula_and_rules": "## Sviluppo del Boss Azrael e delle sue abilità

  **Azrael**, il Signore Oscuro delle Catacombe dell'Aether Oscuro, si evolve durante la battaglia, acquisendo nuove abilità e aumentando la sua potenza.

  **Fasi di Evoluzione:**

  * **Fase 1 (100% HP):** Azrael utilizza abilità elementali e attacchi fisici di base.
  * **Fase 2 (75% HP):** Azrael acquisisce la capacità di **Sussurro dell'Ombra**, un attacco che infligge danni aggiuntivi e riduce la velocità di movimento degli avversa


### Specifica Tecnica GDD [13.3] - Integrazione del Totem della Tortura e meccaniche di Aether Oscuro
- **Epica di Riferimento:** Epic 13: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Corazza dell'Anima Eterna` (ID: `521`, Valore: `15000 Yang`)
- **Entità Bestiario Introdotta:** `Guardia dell'Aether Oscuro` (ID: `122`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
**Meccaniche di Aether Oscuro:**

Entrando nelle Catacombe dell'Aether Oscuro, i giocatori saranno esposti a un'aura di Aether Oscuro che infligge un danno costante (10% del danno base dell'attacco) ogni secondo. Questo danno può essere ridotto indossando l'oggetto **Corazza dell'Anima Eterna** (ID: 521).

**Totem della Tortura:**

Il Totem della Tortura è un oggetto di equipaggiamento che può essere utilizzato per aumentare il danno inflitto ai nemici affetti dall'Aether Oscuro.  Il Totem aumenta il danno del 20% per ogni livello di Aether Oscuro accumulato dal nemico.  

**Aether Oscuro Accumulo:**

Ogni colpo inflitto a un nemico affetto dall'Aether Oscuro aumenta il livello di Aether Oscuro accumulato.  Il livello massimo di Aether Oscuro è 5.

**Boss Azrael:**

Azrael, il boss finale delle Catacombe dell'Aether Oscuro, è immune all'Aether Oscuro.  Tuttavia, può essere colpito dal Totem della Tortura se il giocatore riesce a infliggere un colpo critico.  

**Colpi Critici:**

Un colpo critico infligge il doppio del danno normale.  La probabilità di un colpo critico è determinata dalla statistica di **Precisione** del giocatore.

**Trafiggenti:**

Alcuni attacchi possono ignorare completamente la difesa del nemico.  Questi attacchi sono indicati come "Trafiggenti" e infliggono il 100% del danno base.

**Curve EXP:**

Le curve EXP sono state ribilanciate per fornire un'esperienza di gioco più fluida.  I giocatori ora guadagnano EXP più rapidamente nei primi livelli e la velocità di guadagno diminuisce gradualmente man mano che salgono di livello.

**Ondate Difensive dei Monoliti della Calamità:**

I Monoliti della Calamità ora hanno tre livelli di ondate difensive: 75%, 50% e 25% HP.

Ogni livello di ondate difensive aumenta la resistenza del Monolito al danno.




---

## Espansione Epic 14: Sistema Pesca, Giacimenti Minerari & Raffinazione
Questa Epic introduce un nuovo sistema di pesca e estrazione mineraria, arricchendo il gameplay con attività economiche e artigianali.  I giocatori potranno pescare in diversi biomi, estrarre minerali da giacimenti terrestri e raffinare risorse per ottenere materiali preziosi.


### Specifica Tecnica GDD [14.1] - Implementazione del Sistema di Pesca
- **Epica di Riferimento:** Epic 14: Sistema Pesca, Giacimenti Minerari & Raffinazione
- **Oggetto Introdotto:** `Linea del Drago Celeste` (ID: `522`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano delle Acque Profonde` (ID: `123`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Il sistema di pesca prevede l'utilizzo di un'amo speciale (ID: 522) lanciata in punti d'acqua specifici. La difficoltà di pesca varia in base al tipo di pesce e alla posizione.  <br> **Formula di Successo:** <br>  Probabilità di Cattura = (Livello del Pescatore * 0.1) + (Livello del Luogo di Pesca * 0.05) - (Livello del Pesce * 0.02) <br>  <br> **Note:** <br>  * La probabilità di cattura è un valore tra 0 e 1. <br>  * Un valore maggiore di 0.5 indica una probabilità di successo. <br>  * Il livello del luogo di pesca può variare da 1 a 10, con luoghi più difficili che offrono pesci più rari. <br>  * La formula può essere modificata in futuro per includere altri fattori come il tempo, le condizioni meteorologiche e l'abilità del pescatore. <br>  <br> **Tipi di Pesci:** <br>  * **Pesci Comuni:** Facile da catturare, utilizzati per la preparazione di cibi semplici. <br>  * **Pesci Rari:** Più difficili da catturare, utilizzati per la preparazione di cibi più pregiati. <br>  * **Pesci Leggendari:** Molto difficili da catturare, utilizzati per la creazione di oggetti magici o per compiti speciali. <br>  <br> **Punti di Pesca:** <br>  * **Fiumi:** Offrono una varietà di pesci, adatti ai principianti. <br>  * **Laghi:** Offrono pesci più rari, adatti a pescatori esperti. <br>  * **Mare:** Offre pesci leggendari, adatti ai pescatori più abili. <br>  <br> **Utilizzo dei Pesci:** <br>  * **Preparazione di Cibi:** I pesci possono essere utilizzati per preparare piatti che forniscono bonus di salute, mana o resistenza. <br>  * **Creazione di Oggetti:** Alcuni pesci possono essere utilizzati per creare oggetti magici o equipaggiamento speciale. <br>  * **Completamento di Missioni:** Alcuni pesci possono essere richiesti per completare missioni specifiche.


### Specifica Tecnica GDD [14.2] - Creazione di Giacimenti Minerari e Modalità di Estrazione
- **Epica di Riferimento:** Epic 14: Sistema Pesca, Giacimenti Minerari & Raffinazione
- **Oggetto Introdotto:** `Cristallo di Geomanzia` (ID: `523`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano della Terra` (ID: `124`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
## 14.2 Creazione di Giacimenti Minerari e Modalità di Estrazione

**Obiettivo:**  Questa feature introduce la possibilità di creare nuovi giacimenti minerari nel mondo di Aetheria, offrendo ai giocatori un'opportunità per ottenere risorse rare e preziose.

**Regole di Gameplay:**

1. **Creazione di Giacimenti:** I giocatori possono utilizzare l'oggetto **'Cristallo di Geomanzia'** (ID: 523) per creare un nuovo giacimento minerario in un'area specifica del mondo. La creazione di un giacimento richiede un'azione di crafting con un tempo di preparazione di 30 minuti.

2. **Modalità di Estrazione:** Una volta creato, il giacimento minerario può essere estratto utilizzando attrezzi specifici come **'Ascia di Pietra'** (ID: 125) o **'Martello di Ferro'** (ID: 126). Il tasso di estrazione dipende dal livello dell'attrezzo utilizzato e dalla qualità del giacimento.

3. **Livelli di Giacimento:** I giacimenti minerari hanno diversi livelli di rarità, che influenzano la qualità delle risorse estratte. I livelli di giacimento sono:

* **Comune:**  Risorse comuni di bassa qualità.
* **Raro:** Risorse rare di qualità media.
* **Epico:** Risorse estremamente rare di alta qualità.

4. **Difesa del Giacimento:** I giacimenti minerari possono essere difesi da creature specifiche chiamate **'Guardiani della Terra'** (ID: 124). Questi guardiani sono creature potenti che proteggono i giacimenti dalle intrusioni.

5. **Risorse Estratte:** I giocatori possono estrarre una varietà di risorse dai giacimenti minerari, tra cui:

* **Metalli Preziosi:** Oro, Argento, Platino.
* **Gemme Rare:** Rubini, Smeraldi, Zaffiri.
* **Materiali Magici:** Cristalli di Energia, Ossa di Drago.

6. **Utilizzo delle Risorse:** Le risorse estratte possono essere utilizzate per crafting, vendita o per potenziare l'equipaggiamento.

**Formula Matematica:**

* **Tasso di Estrazione:**  Tasso di estrazione = (Livello Attrezzo / Livello Giacimento) * 100

* **Qualità Risorsa:** Qualità Risorsa = (Livello Giacimento * 2) + (Livello Attrezzo / 2)




### Specifica Tecnica GDD [14.3] - Sviluppo del Sistema di Raffinazione e Materiali Rari
- **Epica di Riferimento:** Epic 14: Sistema Pesca, Giacimenti Minerari & Raffinazione
- **Oggetto Introdotto:** `Manufatto di Aetheria (14.3)` (ID: `524`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (14.3)` (ID: `125`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "14.3 Sviluppo del Sistema di Raffinazione e Materiali Rari",
  "formula_and_rules": "## Sviluppo del Sistema di Raffinazione e Materiali Rari

  **Obiettivo:** Introduzione di un nuovo sistema di crafting basato sulla raffinazione di materiali rari ottenuti tramite pesca e miniera.

  **Materiali Rari:**

  * **Pesca:**  Nuovi tipi di pesci con diverse rarità (comune, raro, epico) contenenti materiali di raffinazione unici.
  * **Miniera:**  Nuovi giacimenti minerari con materiali di raffinazione di diverse qualità (comune, raro, epico).

  **Raffinazione:**


---

## Espansione Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
L'Epic 15 introduce un nuovo sistema di compagni evolutivi e cavalcature eroiche. I cuccioli di boss, ottenibili tramite eventi speciali, cresceranno di livello insieme al giocatore, fornendo bonus di HP, Difesa e abilità passive uniche.  Inoltre, vengono introdotte nuove cavalcature eroiche con statistiche elevate e abilità speciali, ottenibili tramite sfide e ricompense di alto livello.


### Specifica Tecnica GDD [15.1] - Sviluppo del sistema di evoluzione dei pet
- **Epica di Riferimento:** Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Coda di Drago Eterico` (ID: `525`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Segreto Antico` (ID: `126`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Il sistema di evoluzione dei pet si basa su tre livelli di evoluzione: **Base**, **Eroe** e **Leggendario**.  Ogni livello richiede un oggetto specifico e un determinato numero di punti esperienza.  

**Punti Esperienza:** I pet guadagnano punti esperienza combattendo mostri e completando missioni.  La quantità di esperienza guadagnata dipende dal livello del pet e dalla difficoltà del mostro sconfitto.

**Livelli di Evoluzione:**

* **Base:**  Il pet raggiunge questo livello automaticamente al raggiungimento del livello 10.  
* **Eroe:**  Richiede un oggetto **Coda di Drago Eterico** (ID: 525) e 5000 punti esperienza.  Aumenta le statistiche del pet del 20%.  
* **Leggendario:** Richiede un oggetto **Pietra di Anima Antica** (ID: 526) e 10000 punti esperienza.  Aumenta le statistiche del pet del 30% e concede un'abilità speciale unica.

**Abilità Speciali:** Ogni pet leggendario riceve un'abilità speciale unica basata sul suo tipo.  Queste abilità possono variare da attacchi elementali a buff di gruppo.

**Note:**  
* I punti esperienza non si resettano al raggiungimento di un nuovo livello di evoluzione.
* I pet possono essere rievoluzionati a un livello precedente se necessario.



### Specifica Tecnica GDD [15.2] - Definizione delle statistiche, abilità e design dei cuccioli di boss
- **Epica di Riferimento:** Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Cristallo di Essenza Eterica` (ID: `526`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Cucciolo di Dragone Oscuro` (ID: `127`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
I cuccioli di boss sono creature speciali ottenibili sconfiggendo i boss epici. Possono essere addestrati come compagni di battaglia, offrendo bonus statistici e abilità uniche. 

**Statistiche:**
* **Attacco (ATK):** Determina il danno inflitto in combattimento.
* **Difesa (DEF):** Riduce il danno ricevuto in combattimento.
* **Vitalità (VIT):** Determina la quantità di HP del cucciolo.
* **Magia (MAG):** Determina la potenza delle abilità magiche del cucciolo.
* **Resistenza (RES):** Riduce il danno da magie.

**Abilità:** Ogni cucciolo di boss possiede un'abilità unica che può essere potenziata tramite l'addestramento. Le abilità possono variare da attacchi elementali a buff di gruppo.

**Design:** I cuccioli di boss saranno caratterizzati da un design unico e ispirato al boss da cui provengono.  Possono assumere forme diverse a seconda del livello di addestramento.

**Evoluzione:** I cuccioli di boss possono evolvere in creature più potenti tramite l'utilizzo di oggetti speciali e l'accumulo di esperienza.

**Formula di danno:**
* **Danno = (ATK del cucciolo - DEF del bersaglio) * 1.5**

**Colpi critici:** Un colpo critico infligge il doppio danno.

**Trafiggenti:** Un attacco trafiggente ignora completamente la DEF del bersaglio.



### Specifica Tecnica GDD [15.3] - Integrazione dei cuccioli di boss nel sistema di combattimento e gestione del personaggio
- **Epica di Riferimento:** Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Cristallo di Anima Eterica` (ID: `527`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Cucciolo di Ignisdrago` (ID: `128`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
I cuccioli di boss sono creature speciali ottenibili sconfiggendo i boss epici. Possono essere addestrati e integrati nel sistema di combattimento del giocatore come compagni di battaglia.  

**Statistiche del Cucciolo di Boss:**

* **Attacco (ATK):** Calcolato come 0.5 * ATK del giocatore + 50.
* **Difesa (DEF):** Calcolato come 0.3 * DEF del giocatore + 30.
* **Vita (HP):** Calcolato come 0.7 * HP del giocatore + 100.
* **Livello:** Il livello del cucciolo di boss corrisponde al livello del giocatore.

**Combattimento con Cucciolo di Boss:**

* Il cucciolo di boss attacca automaticamente il nemico con un attacco basato sulle sue statistiche ATK.
* Il cucciolo di boss riceve un bonus del 20% di danno da attacchi critici inflitti al giocatore.
* Il cucciolo di boss ha un'abilità speciale unica, che può essere potenziata tramite l'addestramento.

**Addestramento del Cucciolo di Boss:**

* I giocatori possono addestrarlo usando oggetti speciali come "Cristalli di Anima" (ID: 527).
* Ogni addestramento aumenta le statistiche del cucciolo di boss e potenzia la sua abilità speciale.

**Evoluzione del Cucciolo di Boss:**

* I cuccioli di boss possono evolvere in creature più potenti quando raggiungono un determinato livello di esperienza o completano determinate missioni.

**Integrazione con Cavalcature Eroiche:**

* I giocatori possono montare sui cuccioli di boss evoluti per ottenere bonus di velocità, difesa e attacco.

**Note:**

* Le statistiche e le abilità dei cuccioli di boss variano a seconda del boss da cui sono ottenuti.
* I giocatori possono avere al massimo un cucciolo di boss attivo alla volta.



### Specifica Tecnica GDD [15.4] - Sviluppo delle cavalcature eroiche e delle loro abilità speciali
- **Epica di Riferimento:** Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Cristallo di Anima Eterna` (ID: `528`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Vuoto` (ID: `129`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Le cavalcature eroiche possono essere sviluppate tramite l'utilizzo di **Cristalli di Anima Eterna** (ID: 528) ottenibili tramite la caccia ai **Guardiani del Vuoto** (ID: 129) e completando missioni specifiche. Ogni cristallo aumenta il livello della cavalcatura, aprendo nuove abilità speciali.  <br> <br> **Livello Cavalcatura:** <br> - Livello 1-5: Aumento statistiche base (ATK, DEF, Velocità) <br> - Livello 6-10: Abilità passiva di supporto (es. rigenerazione energia, aumento difesa) <br> - Livello 11-15: Abilità attiva offensiva (es. attacco a raggio, stun) <br> <br> **Formula di sviluppo:** <br> - Livello Cavalcatura = (Livello Cavalcatura attuale + 1) * (1 + (Livello Guardiano del Vuoto / 10)) <br> - La formula considera il livello del Guardiano del Vuoto sconfitto per aumentare il livello della cavalcatura. <br> <br> **Note:** <br> - Ogni cavalcatura ha un limite di livello massimo (es. 15). <br> - I cristalli di anima eterna possono essere utilizzati solo su una specifica cavalcatura. <br> - Le abilità speciali sono specifiche per ogni tipo di cavalcatura.


### Specifica Tecnica GDD [15.5] - Implementazione di eventi e sfide per ottenere cuccioli di boss e cavalcature eroiche
- **Epica di Riferimento:** Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Cristallo di Evocazione` (ID: `529`, Valore: `15000 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano della Sfida` (ID: `130`, Lv. `30`, HP: `4500`)
- **Regole & Bilanciamento:**
**Eventi e Sfide:**

- **Boss Event:**  Ogni settimana, un boss leggendario apparirà in un'area specifica del mondo. I giocatori che partecipano all'evento e contribuiscono alla sconfitta del boss avranno la possibilità di ottenere un Cucciolo di Boss. La probabilità di ottenere un cucciolo dipende dal contributo individuale al combattimento (danno inflitto, numero di nemici sconfitti, ecc.).

- **Sfida della Cavalcatura Eroica:** Una sfida giornaliera che richiede ai giocatori di completare una serie di obiettivi specifici, come sconfiggere un certo numero di nemici di un tipo specifico o raccogliere un numero determinato di risorse rare. Al termine della sfida, i giocatori avranno la possibilità di ottenere un'Onda di Energia Eroica.  

- **Fusione:** I Cuccioli di Boss e le Onde di Energia Eroica possono essere fusi insieme utilizzando un oggetto speciale chiamato **Cristallo di Evocazione**. La fusione determinerà il tipo di Cavalcatura Eroica ottenuta.  

**Probabilità di Ottenimento:**

- **Cuccioli di Boss:** Probabilità variabile in base al contributo individuale al boss event.
- **Onde di Energia Eroica:** Probabilità fissa al completamento della Sfida della Cavalcatura Eroica.
- **Cavalcature Eroiche:** Probabilità di ottenimento variabile in base al tipo di Cucciolo di Boss e all'Onda di Energia Eroica fusi insieme.

**Note:**

- Le Cavalcature Eroiche offriranno ai giocatori bonus statistici e abilità speciali.
- I Cuccioli di Boss possono essere addestrati per ottenere nuove abilità e aumentare le loro statistiche.




### Specifica Tecnica GDD [15.6] - Bilanciamento dei cuccioli di boss e cavalcature eroiche per garantire un gameplay equilibrato
- **Epica di Riferimento:** Epic 15: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Manufatto di Aetheria (15.6)` (ID: `530`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (15.6)` (ID: `131`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "15.6 Bilanciamento dei cuccioli di boss e cavalcature eroiche per garantire un gameplay equilibrato",
  "formula_and_rules": "## Formula di Bilanciamento dei Cuccioli di Boss e Cavalcature Eroiche

Per garantire un gameplay equilibrato, i cuccioli di boss e le cavalcature eroiche saranno bilanciati in base al livello del giocatore e al loro equipaggiamento. 

**Statistiche dei Cuccioli di Boss:**

* **Attacco (ATK):**  ATK del cucciolo * (Livello del Giocatore / 10) * (Equipaggiamento del Giocatore / 100)
* **Difesa (DEF):** DEF del cucciolo * (Livello del Gio


---

## Espansione Epic 16: Guerra dei Tre Regni & Assedio al Castello Imperiale
Questa espansione introduce un evento PvP massivo tra i giocatori di Solaris, Lunaris e Gaia. I giocatori si uniranno ai loro regni per conquistare i Santuari di Confine e ottenere bonus regno. L'evento culmina con l'Assedio al Castello Imperiale, una battaglia epica per il controllo del castello.


### Specifica Tecnica GDD [16.1] - Implementazione dei Santuari di Confine
- **Epica di Riferimento:** Epic 16: Guerra dei Tre Regni & Assedio al Castello Imperiale
- **Oggetto Introdotto:** `Sigillo del Santuario Oscuro` (ID: `531`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del confine` (ID: `132`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
I Santuari di Confine sono zone temporanee che si attivano durante l'Assedio al Castello Imperiale. Offrono bonus di esperienza e drop alle creature all'interno, ma sono anche più ostili, con ondate difensive che aumentano la difficoltà. 

**Bonus Esperienza:**  +25%  

**Bonus Drop:** +10% 

**Onde Difensive:** Ogni 15 minuti, i Monoliti della Calamità all'interno del Santuario di Confine attivano un'onda difensiva. 

* **Fase 1 (75% HP Monolito):**  +15% attacco e difesa per tutte le creature. 
* **Fase 2 (50% HP Monolito):**  +25% attacco e difesa per tutte le creature. 
* **Fase 3 (25% HP Monolito):**  +35% attacco e difesa per tutte le creature.  

**Note:**  
* I Santuari di Confine sono accessibili solo durante l'Assedio al Castello Imperiale. 
* I Monoliti della Calamità hanno una salute totale di 10000 HP. 
* Le ondate difensive sono indicate da un'animazione visiva e un messaggio in chat. 
* I giocatori possono collaborare per sconfiggere i Monoliti della Calamità e ridurre l'intensità delle ondate difensive.


### Specifica Tecnica GDD [16.2] - Sviluppo del sistema di bonus regno
- **Epica di Riferimento:** Epic 16: Guerra dei Tre Regni & Assedio al Castello Imperiale
- **Oggetto Introdotto:** `Manufatto di Aetheria (16.2)` (ID: `532`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (16.2)` (ID: `133`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "16.2 Sviluppo del sistema di bonus regno",
  "formula_and_rules": "## Sviluppo del sistema di bonus regno

  **Obiettivo:** Questo aggiornamento rafforza il legame tra i giocatori e i loro regni, introducendo un sistema di bonus regno progressivi che si attivano in base al livello di controllo del regno da parte dei giocatori.

  **Meccanismo:**

  * **Livello di controllo del regno:**  Il livello di controllo di un regno viene determinato dalla percentuale di territori controllati dal regno stesso. 
  * **Bonus regno:**  A ogni livello di controllo del regno


### Specifica Tecnica GDD [16.3] - Creazione del meccanismo dell'Assedio al Castello Imperiale
- **Epica di Riferimento:** Epic 16: Guerra dei Tre Regni & Assedio al Castello Imperiale
- **Oggetto Introdotto:** `Runestone di Assedio Imperiale` (ID: `533`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano dell'Impero` (ID: `134`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
**Fase di Preparazione (1 settimana):**

*  Le fazioni in guerra (Regno del Sole, Regno della Luna, Regno delle Ombre) possono raccogliere risorse per costruire i tre **Torri di Assedio** (ogni torre ha un costo di 10.000 risorse di guerra). 
*  Le Torri di Assedio possono essere posizionate in tre punti strategici attorno al Castello Imperiale.

**Fase di Assedio (3 giorni):**

*  Dopo la fase di preparazione, le fazioni possono inviare truppe per assediare il Castello Imperiale.
*  Le truppe attaccanti subiscono un danno del 25% per ogni Torre di Assedio distrutta.
*  Il Castello Imperiale ha un **Scudo di Protezione** che si rigenera ogni 30 minuti (Scudo = 1000 HP). Le truppe attaccanti possono infliggere danni al Scudo di Protezione.
*  Ogni ora, il Castello Imperiale rilascia un **Guardiano dell'Impero** (ID: 134) che attacca le truppe attaccanti.

**Fase Finale (1 giorno):**

*  Se il Scudo di Protezione del Castello Imperiale viene distrutto, le truppe attaccanti possono iniziare a combattere le difese interne del Castello.
*  La fazione che conquista il Castello Imperiale riceve un bonus di EXP del 50% per i prossimi 7 giorni.

**Formula di Danno:**

*  Danno = (ATK - DEF) * 1.5

*  Colpi Critici: 2x Danno

*  Colpi Trafiggenti: Ignora DEF

**Curve EXP:**

*  Le curve EXP saranno modificate per riflettere la maggiore difficoltà delle missioni durante l'Assedio al Castello Imperiale.

**Ondate Difensive dei Monoliti della Calamità:**

*  75% HP: 10 Monoliti della Calamità (ID: 134) appaiono
*  50% HP: 15 Monoliti della Calamità (ID: 134) appaiono
*  25% HP: 20 Monoliti della Calamità (ID: 134) appaiono



---

## Espansione Epic 17: Sistema Stole del Maestro, Talismani Elementali & Costumi
Introduzione del Sistema Stole del Maestro, che permette di assorbire statistiche di armi e armature nelle Stole. Aggiunta di Talismani Elementali con resistenze elementali (Fuoco, Ghiaccio, Lampo, Oscurità) e nuovi Costumi con bonus statistici e estetici.


### Specifica Tecnica GDD [17.1] - Implementazione Sistema Stole del Maestro
- **Epica di Riferimento:** Epic 17: Sistema Stole del Maestro, Talismani Elementali & Costumi
- **Oggetto Introdotto:** `Talismano dell'Anima Incandescente` (ID: `534`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Fuoco Eterno` (ID: `135`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Il Sistema Stole del Maestro permette ai giocatori di rubare abilità specifiche da mostri sconfitti.  

**Come funziona:**

1. **Sconfiggere un mostro:** Dopo aver sconfitto un mostro con un livello uguale o superiore al tuo, hai una possibilità (calcolata in base al livello del mostro e al tuo livello) di ottenere un **Talismano Elementale**. 
2. **Talismano Elementale:** I Talismani Elementali sono oggetti consumibili che contengono l'essenza di un'abilità del mostro sconfitto. Ogni Talismano Elementale è legato a un elemento specifico (Fuoco, Acqua, Terra, Aria). 
3. **Stole del Maestro:** Utilizzando un Talismano Elementale, puoi accedere alla funzione "Stole del Maestro" nel menu di abilità. Seleziona l'abilità che desideri rubare e completa un breve processo di apprendimento (es. un minigioco o un test di abilità). 
4. **Abilità Rubata:** Una volta completato il processo di apprendimento, l'abilità del mostro sarà aggiunta al tuo elenco di abilità. L'abilità rubata avrà un livello iniziale inferiore al livello originale del mostro, ma potrà essere potenziata con l'esperienza. 

**Note:**

* Il numero di abilità rubabili è limitato dal livello del giocatore. 
* Le abilità rubate hanno un cooldown più lungo rispetto alle abilità originali. 
* Alcune abilità possono essere rubate solo da mostri specifici o con un livello elevato. 


### Specifica Tecnica GDD [17.2] - Creazione Talismani Elementali
- **Epica di Riferimento:** Epic 17: Sistema Stole del Maestro, Talismani Elementali & Costumi
- **Oggetto Introdotto:** `Talismano di Fuoco Ardente` (ID: `535`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Runo Elementale` (ID: `136`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Per creare un Talismano Elementare, i giocatori dovranno combinare un **Frammento di Essenza Elementale** (ottenibile da Monoliti della Calamità) con un **Cristallo Runico** (artigianato) e una **Pietra Preziose** (drop da mostri di livello elevato). La formula di creazione richiede un livello di Artigianato minimo di 150.  <br> <br> **Tabella di Combinazione Talismani Elementali:** <br> | Elemento | Frammento di Essenza | Cristallo Runico | Pietra Preziose | <br> |---|---|---|---| <br> | Fuoco | Rosso | Argento | Rubino | <br> | Acqua | Blu | Oro | Smeraldo | <br> | Terra | Verde | Bronzo | Ametista | <br> | Aria | Viola | Platino | Zaffiro | <br> <br> **Effetti Talismani Elementali:** <br> Ogni Talismano Elementare fornisce un bonus statistico specifico in base all'elemento. <br> * **Fuoco:** +10% Attacco <br> * **Acqua:** +10% Difesa <br> * **Terra:** +10% Resistenza Magica <br> * **Aria:** +10% Velocità <br> <br> **Note:** <br> * I Talismani Elementali possono essere potenziati tramite l'utilizzo di **Cristalli Runici Potenziati** (artigianato). <br> * I Talismani Elementali possono essere combinati con altri oggetti per creare equipaggiamento più potente.


### Specifica Tecnica GDD [17.3] - Aggiunta Costumi con Bonus Statistici e Estetici
- **Epica di Riferimento:** Epic 17: Sistema Stole del Maestro, Talismani Elementali & Costumi
- **Oggetto Introdotto:** `Robe del Maestro Stola` (ID: `536`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Talismano` (ID: `137`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
I nuovi costumi offrono bonus statistici permanenti al giocatore. Il bonus statistico è calcolato moltiplicando il valore base del costume per il livello del giocatore.  

**Formula:**
Bonus Statistico = (Valore Base Costume) * (Livello Giocatore)

Esempio: Un costume con un valore base di attacco di 50, indossato da un giocatore di livello 50, conferirà un bonus di attacco di 2500 (50 * 50 = 2500).

I costumi possono anche fornire bonus estetici, come cambiamenti nell'aspetto del personaggio, effetti speciali o animazioni uniche.

**Note:**
* I bonus statistici dei costumi sono additivi a quelli ottenuti da equipaggiamento e abilità.
* Ogni costume può avere un massimo di 3 bonus statistici.
* I bonus statistici dei costumi non possono essere trasferiti ad altri giocatori.



---

## Espansione Epic 18: Risveglio delle 8 Dottrine & Abilità Sesto Senso (Lv. 90-120)
Questa espansione introduce un nuovo sistema di abilità basato su 8 Dottrine, sbloccabili tramite la ricerca di reliquie e la completamento di missioni. Ogni Dottrina conferisce un bonus unico e permette di apprendere nuove abilità. Inoltre, viene introdotta l'abilità Sesto Senso, accessibile a livello 110, che potenzia le abilità esistenti e permette di utilizzare nuove tecniche di combattimento.


### Specifica Tecnica GDD [18.1] - Implementazione del Sistema delle 8 Dottrine
- **Epica di Riferimento:** Epic 18: Risveglio delle 8 Dottrine & Abilità Sesto Senso (Lv. 90-120)
- **Oggetto Introdotto:** `Manufatto di Aetheria (18.1)` (ID: `537`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (18.1)` (ID: `138`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "18.1 Implementazione del Sistema delle 8 Dottrine",
  "formula_and_rules": "## Sistema delle 8 Dottrine

  Ogni giocatore può scegliere di dedicarsi a una delle 8 Dottrine, ognuna con un set di abilità uniche e un bonus statistico specifico. 

  **Scelta della Dottrina:**

  * I giocatori possono scegliere la propria Dottrina al raggiungimento del livello 90.
  * La scelta è definitiva e non può essere cambiata.

  **Bonus Statistici:**

  * Ogni Dottrina conferisce un bonus statistico specifico:
    * **Dottrina del Fuoco:** +15% ATK
    * **Dottrina dell'Acq


### Specifica Tecnica GDD [18.2] - Sviluppo delle Abilità Sesto Senso
- **Epica di Riferimento:** Epic 18: Risveglio delle 8 Dottrine & Abilità Sesto Senso (Lv. 90-120)
- **Oggetto Introdotto:** `Manufatto di Aetheria (18.2)` (ID: `538`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (18.2)` (ID: `139`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "18.2 Sviluppo delle Abilità Sesto Senso",
  "formula_and_rules": "## Sviluppo delle Abilità Sesto Senso

  A partire dal livello 90, i giocatori possono iniziare a sviluppare le loro Abilità Sesto Senso. Questo processo richiede tempo, esperienza e un nuovo tipo di oggetto: **Cristalli di Inconscio**.

  **Come funziona:**

  1. **Cristalli di Inconscio:** Questi oggetti possono essere ottenuti completando missioni epiche, sconfiggendo boss specifici o scambiando risorse rare con altri giocatori.
  2. **Utilizzo:** I Cristalli di Inconscio possono essere utili


### Specifica Tecnica GDD [18.3] - Aggiornamento del Sistema di Livelli (90-120)
- **Epica di Riferimento:** Epic 18: Risveglio delle 8 Dottrine & Abilità Sesto Senso (Lv. 90-120)
- **Oggetto Introdotto:** `Cristallo di Risveglio Dottrinale` (ID: `539`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano dell'Ottava Dottrina` (ID: `140`, Lv. `110`, HP: `8000`)
- **Regole & Bilanciamento:**
## Aggiornamento del Sistema di Livelli (90-120)

**Livelli:** 90-120

* **Esperienza:** La curva di esperienza per i livelli 90-120 sarà più ripida rispetto ai livelli precedenti. I giocatori avranno bisogno di affrontare creature più potenti e completare missioni più impegnative per guadagnare esperienza. 
* **Statistiche:** A ogni livello, i giocatori otterranno un aumento alle statistiche base (ATK, DEF, HP, MP).  L'aumento di statistiche sarà più elevato nei livelli 90-100 rispetto a quelli successivi.
* **Abilità Sesto Senso:**  A partire dal livello 90, i giocatori potranno apprendere le abilità del Sesto Senso, poteri unici che amplificano le loro abilità esistenti o introducono nuove meccaniche di combattimento.
* **Dottrine:**  Le 8 Dottrine rappresentano diverse scuole di pensiero e combattimento. I giocatori possono scegliere di specializzarsi in una Dottrina o combinare diverse per creare un'esperienza di gioco unica. Ogni Dottrina offre abilità uniche e bonus statistici.

**Formula di Danno:**

* **Danno = (ATK - DEF) * 1.2 + (Critico * 2) + (Trafittente * 1.5)

**Critico:**
* **Probabilità Critico:** 5% + (1% per ogni 5 livelli)
* **Danno Critico:** 2x il danno normale

**Trafittente:**
* **Probabilità Trafittente:** 1% + (0.5% per ogni 5 livelli)
* **Effetto Trafittente:** Ignora completamente la difesa del bersaglio

**Onde Difensive dei Monoliti della Calamità:**
* **75% HP:**  I Monoliti della Calamità rilasciano un'onda di energia che riduce l'attacco del 20% per 5 secondi.
* **50% HP:**  I Monoliti della Calamità rilasciano un'onda di energia che riduce la difesa del 25% per 5 secondi.
* **25% HP:**  I Monoliti della Calamità rilasciano un'onda di energia che riduce la salute del 10% per 5 secondi.



---

## Espansione Epic 19: Alchimia delle Pietre del Drago & Ruota Alchemica
L'Epic 19 introduce il sistema di Alchimia delle Pietre del Drago, permettendo ai giocatori di raffinare pietre preziose (Rubino, Giada, Zaffiro, Granato, Onice e Diamante) per ottenere bonus elementali passivi.  Vengono introdotte nuove meccaniche di crafting e la Ruota Alchemica, un'invenzione magica che aumenta le probabilità di successo nell'alchimia.


### Specifica Tecnica GDD [19.1] - Sviluppo del sistema di Alchimia delle Pietre del Drago
- **Epica di Riferimento:** Epic 19: Alchimia delle Pietre del Drago & Ruota Alchemica
- **Oggetto Introdotto:** `Manufatto di Aetheria (19.1)` (ID: `540`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (19.1)` (ID: `141`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "19.1 Sviluppo del sistema di Alchimia delle Pietre del Drago",
  "formula_and_rules": "## Sviluppo del sistema di Alchimia delle Pietre del Drago

  **Obiettivo:**  Il nuovo sistema di Alchimia delle Pietre del Drago permette ai giocatori di combinare Pietre del Drago di diversi tipi per creare Pietre del Drago più potenti, con effetti speciali unici.

  **Materiali:**

  * **Pietre del Drago elementali:** (Fuoco, Acqua, Terra, Aria) - Ottenibili tramite la caccia a mostri specifici o da eventi speciali.
  * **Cristalli di Alchimia:** Ottenibili tramite la rac


### Specifica Tecnica GDD [19.2] - Implementazione della Ruota Alchemica e delle sue meccaniche
- **Epica di Riferimento:** Epic 19: Alchimia delle Pietre del Drago & Ruota Alchemica
- **Oggetto Introdotto:** `Ruota Alchemica del Drago` (ID: `541`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Custode della Ruota Alchemica` (ID: `142`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
La Ruota Alchemica è un'oggetto leggendario (ID: 541) che permette di combinare 3 materiali rari per creare un'alchimia potente. La formula di successo dipende dal livello dell'alchimista e dalla qualità dei materiali. <br> **Formula di Successo:** <br> * Successo = (Livello Alchimista * Qualità Materiale 1 + Livello Alchimista * Qualità Materiale 2 + Livello Alchimista * Qualità Materiale 3) / 100 * <br> * Qualità Materiale: 1-10 (1 = comune, 10 = leggendario) <br> * Se il risultato è maggiore o uguale a 100, l'alchimia ha successo.<br> **Esempi di Alchimie:**<br> * **Pozione di Forza Drago:** (Successo >= 80) Aumenta ATK del giocatore del 20% per 30 minuti.<br> * **Pietra di Resistenza Drago:** (Successo >= 60) Aumenta DEF del giocatore del 15% per 1 ora.<br> * **Scudo di Pietra Drago:** (Successo >= 40) Crea uno scudo che assorbe il 25% del danno per 1 minuto.<br> **Note:**<br> * La Ruota Alchemica può essere utilizzata solo una volta al giorno.<br> * I materiali per l'alchimia possono essere ottenuti da Monoliti della Calamità, boss e quest speciali.<br> * Ogni alchimia ha un tempo di preparazione di 30 secondi.<br> * L'alchimia può essere annullata se il giocatore viene colpito durante la preparazione.


### Specifica Tecnica GDD [19.3] - Bilanciamento e aggiustamento dei bonus elementali passivi
- **Epica di Riferimento:** Epic 19: Alchimia delle Pietre del Drago & Ruota Alchemica
- **Oggetto Introdotto:** `Manufatto di Aetheria (19.3)` (ID: `542`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (19.3)` (ID: `143`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "19.3 Bilanciamento e aggiustamento dei bonus elementali passivi",
  "formula_and_rules": "**Regole di Gameplay:**\n\nOgni giocatore può equipaggiare un oggetto specifico che fornisce un bonus elementare passivo. Questo bonus viene applicato al danno inflitto da attacchi elementali. Il bonus è calcolato come segue:\n\n* **Formula:**  Bonus Elementare = (Bonus Elementare Oggetto * Livello Giocatore) / 100\n\n* **Esempio:** Un giocatore di livello 50 equipaggia un oggetto con un bonus elementare del 10%. Il bonus elementare applicato sarà (10 * 50) / 100 = 5.\n\n


---

## Espansione Epic 20: Missioni del Biologo Chaegirab & Ricerca Botanica
L'Epic 20 introduce nuove missioni di raccolta campioni botanici da mostri unici.  Il completamento di queste missioni sblocca ricompense permanenti alle statistiche base del personaggio. Le formule di danno e le curve EXP vengono aggiornate per garantire un bilanciamento ottimale con il nuovo contenuto.


### Specifica Tecnica GDD [20.1] - Il Chiamata del Biologo
- **Epica di Riferimento:** Epic 20: Missioni del Biologo Chaegirab & Ricerca Botanica
- **Oggetto Introdotto:** `Manufatto di Aetheria (20.1)` (ID: `543`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (20.1)` (ID: `144`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "20.1 Il Chiamata del Biologo",
  "formula_and_rules": "**Regole di Gameplay:**\n\n1. **Attivazione:** Il giocatore utilizza l'oggetto 'Chiamata del Biologo' (ID: 543) per attivare la funzione. L'oggetto ha un cooldown di 30 minuti.\n2. **Effetto:** Dopo l'attivazione, il giocatore riceve un buff chiamato 'Presenza Botanica' che dura 10 minuti. Questo buff aumenta il tasso di raccolta di erbe rare del 50% e concede al giocatore una possibilità del 10% di evocare un 'Spirito di Aetheria' (ID: 144) vicino al giocatore.\n3. **Spirito di Aetheria:** Il 'Spirito di


### Specifica Tecnica GDD [20.2] - Campioni Rari
- **Epica di Riferimento:** Epic 20: Missioni del Biologo Chaegirab & Ricerca Botanica
- **Oggetto Introdotto:** `Frammento di Anima Eterica` (ID: `544`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Fiore Lunare` (ID: `145`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
I Campioni Rari sono creature leggendarie che appaiono in zone specifiche durante eventi temporanei. Possono essere sconfitte per ottenere materiali rari e oggetti unici.  <br> **Formula di danno:** <br> Danno = (ATK del giocatore - DEF del campione raro) * 1.2 <br> <br> **Colpi critici:**  <br> Un colpo critico infligge il doppio del danno. La probabilità di un colpo critico è del 5% per ogni punto di livello di abilità del giocatore. <br> <br> **Colpi trafiggenti:** <br> Alcuni attacchi possono ignorare completamente la difesa del campione raro. La probabilità di un colpo trafiggente è del 10% per ogni punto di livello di abilità del giocatore. <br> <br> **Curve EXP:** <br> I giocatori guadagnano un bonus EXP del 50% per la sconfitta di un campione raro. <br> <br> **Ondate difensive dei Monoliti della Calamità:** <br> I Monoliti della Calamità hanno tre ondate difensive: <br> - 75% HP:  Aumento della difesa del 20% <br> - 50% HP:  Aumento della difesa del 40% <br> - 25% HP:  Aumento della difesa del 60%  <br> <br> **Note:** <br> -  Questa sezione del GDD è soggetta a modifiche e bilanciamenti in futuro. 


### Specifica Tecnica GDD [20.3] - La Ricerca Completata
- **Epica di Riferimento:** Epic 20: Missioni del Biologo Chaegirab & Ricerca Botanica
- **Oggetto Introdotto:** `Vaso di Aetheria` (ID: `545`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Giardino Lunare` (ID: `146`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Completando la ricerca "La Ricerca Completata", il giocatore dovrà combinare 3 ingredienti rari raccolti durante le missioni del Biologo Chaegirab: **Foglia di Aethelis**, **Radice di Lunaris** e **Petalo di Stella Cadente**.  Questa combinazione, effettuata tramite un'alchimia speciale, darà vita al **Vaso di Aetheria**.  Il Vaso di Aetheria, una volta attivato, rilascerà un'aura di guarigione che rigenererà gradualmente la salute del giocatore e dei suoi compagni per 30 secondi.  L'aura avrà un raggio di 5 metri e una potenza di rigenerazione pari al 10% del valore di **Vitalità** del giocatore al secondo.  L'effetto dell'aura si accumulerà fino a un massimo del 50% della Vitalità del giocatore.


---

## Espansione Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
L'Epic 21 introduce le Catacombe dell'Aether Oscuro, un dungeon a 7 livelli con labirinti intricati, Totem della Tortura che infliggono effetti negativi ai giocatori e un boss finale, Azrael, il Signore della Morte.  Questa espansione introduce nuove meccaniche di combattimento, come l'evitamento dei Totem e la gestione di buff negativi, e nuove ricompense, tra cui l'equipaggiamento leggendario e la possibilità di ottenere il titolo di 'Cacciatore di Azrael'.


### Specifica Tecnica GDD [21.1] - Sviluppo del dungeon Catacombe dell'Aether Oscuro (7 livelli)
- **Epica di Riferimento:** Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Manufatto di Aetheria (21.1)` (ID: `546`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (21.1)` (ID: `147`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "21.1 Sviluppo del dungeon Catacombe dell'Aether Oscuro (7 livelli)",
  "formula_and_rules": "## Regole di Gameplay e Formule per Catacombe dell'Aether Oscuro (7 livelli):\n\n**Livelli:** 7 livelli con difficoltà crescente.\n\n**Nemici:**\n* **Tipo:**  Creature oscure, spettrali, e potenti guardie.\n* **Livello:**  Livello 25-30.\n* **Onate Difensive:** I Monoliti della Calamità (boss di ogni livello) possiedono ondate difensive che aumentano gradualmente:\n    * **75% HP:**  Resistenza al danno del 15%.\n    * **50% HP:**  Resistenza al danno del 25%.\n    * *


### Specifica Tecnica GDD [21.2] - Implementazione dei Totem della Tortura con effetti negativi diversi (es. riduzione ATK, Velocità, DEF)
- **Epica di Riferimento:** Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Cristallo di Tormento Aetherico` (ID: `547`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Silenzio` (ID: `148`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Ogni Totem della Tortura posizionato all'interno della Catacombe dell'Aether Oscuro infligge un effetto negativo diverso a tutti i giocatori e NPC presenti nella sua area di influenza (raggio di 5 metri).  

**Tipo di Totem** | **Effetto** | **Durata** | **Livello Minimo per Attivazione**
---|---|---|---
Totem della Follia | Riduzione ATK del 10% | 10 secondi | 20
Totem del Silenzio | Riduzione Velocità del 15% | 15 secondi | 25
Totem della Fragilità | Riduzione DEF del 20% | 20 secondi | 30

I Totem possono essere distrutti dagli attacchi dei giocatori. Ogni Totem distrutto rilascia un'anima di Aether Oscuro, un'entità volatile che può essere raccolta per potenziare le proprie abilità.

**Note:**
*  Gli effetti dei Totem si accumulano. Se un giocatore è colpito da più Totem, l'effetto complessivo sarà la somma di tutti gli effetti individuali.
*  Gli effetti dei Totem non si applicano ai boss.



### Specifica Tecnica GDD [21.3] - Definizione e implementazione del boss Azrael, Signore della Morte, con abilità uniche e fasi di combattimento
- **Epica di Riferimento:** Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Manufatto di Aetheria (21.3)` (ID: `548`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (21.3)` (ID: `149`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "21.3 Definizione e implementazione del boss Azrael, Signore della Morte, con abilità uniche e fasi di combattimento",
  "formula_and_rules": "##  Azrael, Signore della Morte - Regole di Combattimento e Formule

**Fasi di Combattimento:** Azrael ha tre fasi di combattimento, ognuna con abilità uniche e modificatori di statistiche.

* **Fase 1 (100% HP):** Azrael utilizza attacchi corpo a corpo potenti e incantesimi di oscuramento.
* **Fase 2 (50% HP):** Azrael acquisisce la capacità di evocare spiriti oscurati che attaccano i giocatori.
* **Fase 3 (25% HP):** A


### Specifica Tecnica GDD [21.4] - Aggiunta di nuove ricompense leggendarie all'Epic 21 (armi, armature, accessori)
- **Epica di Riferimento:** Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Bracciale dell'Anima Eterna` (ID: `549`, Valore: `5000 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano dell'Aether Oscuro` (ID: `150`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Le nuove ricompense leggendarie dell'Epic 21 avranno un tasso di drop del 1% per ogni boss sconfiggibile.  Le armi e armature leggendarie avranno statistiche superiori rispetto alle versioni epiche, con un aumento del 15% di attacco e difesa. Gli accessori leggendari offriranno bonus statistici unici, come ad esempio +5% di crit chance o +10% di resistenza magica.  L'Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael sarà il luogo principale per ottenere queste ricompense.


### Specifica Tecnica GDD [21.5] - Creazione del titolo 'Cacciatore di Azrael' per i giocatori che sconfiggono Azrael in una determinata quantità di tempo
- **Epica di Riferimento:** Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Aegis dell'Eroe Oscuro` (ID: `550`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano dell'Aether Oscuro` (ID: `151`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Per ottenere il titolo 'Cacciatore di Azrael', i giocatori devono sconfiggere Azrael nelle Catacombe dell'Aether Oscuro entro un tempo massimo di 15 minuti.  Il tempo inizia dal momento in cui il boss entra in combattimento.  Una volta completato, il titolo verrà assegnato automaticamente al giocatore.  Il titolo 'Cacciatore di Azrael' conferisce un bonus al danno del 5% contro i mostri del livello 25 e superiore.


### Specifica Tecnica GDD [21.5] - Creazione del titolo 'Cacciatore di Azrael' per i giocatori che sconfiggono Azrael in una determinata quantità di tempo
- **Epica di Riferimento:** Epic 21: Catacombe dell'Aether Oscuro & Boss Azrael
- **Oggetto Introdotto:** `Aegis di Azrael` (ID: `551`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Silenzio` (ID: `152`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Per ottenere il titolo 'Cacciatore di Azrael', i giocatori devono sconfiggere Azrael nelle Catacombe dell'Aether Oscuro entro un tempo massimo di 15 minuti. Il tempo inizia dal momento in cui il boss Azrael entra in combattimento.  Una volta completato il requisito, il titolo verrà assegnato automaticamente al giocatore. Il titolo 'Cacciatore di Azrael' conferisce un bonus al danno del 3% contro i boss.


---

## Espansione Epic 22: Sistema Pesca, Giacimenti Minerari & Raffinazione
Introduzione di un sistema di pesca e estrazione mineraria con la possibilità di raffinare i materiali ottenuti.  Il nuovo sistema introduce nuovi oggetti, ricette e attività per i giocatori.


### Specifica Tecnica GDD [22.1] - Implementazione del sistema di pesca
- **Epica di Riferimento:** Epic 22: Sistema Pesca, Giacimenti Minerari & Raffinazione
- **Oggetto Introdotto:** `Rete di Aetheria` (ID: `552`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano delle Correnti` (ID: `153`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Il sistema di pesca permette ai giocatori di catturare creature acquatiche rare e preziose. Per pescare, i giocatori devono equipaggiare un **Bastone da Pesca** (ID: 551) e lanciare la lenza in un punto d'acqua designato. La probabilità di catturare un pesce dipende dal livello del giocatore, dal livello del bastone da pesca e dalla rarità del pesce.  

**Formula di Probabilità di Cattura:**

Probability = (Player Level * Bastone da Pesca Level) / (Pesce Rarità * 100)

Dove:
* Player Level: Livello del giocatore
* Bastone da Pesca Level: Livello del bastone da pesca equipaggiato
* Pesce Rarità: Un valore numerico che rappresenta la rarità del pesce (1 = comune, 10 = leggendario)

**Tipi di Pesci:**
* **Comuni:** Facile da catturare, forniscono esperienza e risorse. 
* **Rari:** Più difficili da catturare, forniscono esperienza, risorse e materiali per l'artigianato.
* **Epici:** Molto difficili da catturare, forniscono esperienza, risorse, materiali per l'artigianato e oggetti unici.

**Note:**
* I giocatori possono utilizzare esche speciali per aumentare la probabilità di catturare pesci rari.
* Alcuni pesci possono essere venduti per profitto.
* I pesci possono essere utilizzati per preparare piatti speciali con effetti positivi.


### Specifica Tecnica GDD [22.2] - Implementazione del sistema di estrazione mineraria
- **Epica di Riferimento:** Epic 22: Sistema Pesca, Giacimenti Minerari & Raffinazione
- **Oggetto Introdotto:** `Manufatto di Aetheria (22.2)` (ID: `553`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (22.2)` (ID: `154`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "22.2 Implementazione del sistema di estrazione mineraria",
  "formula_and_rules": "## Estrazione Mineraria

  **Regole di Gameplay:**

  1. **Localizzazione:** I giacimenti minerari sono presenti in aree specifiche del mondo, indicate da un'icona di piccone sulla mappa.
  2. **Strumento:** Per estrarre minerali, i giocatori necessitano di un'ascia da mineraria (ID: 553).
  3. **Livello:** Il livello di un giocatore influenza la qualità dei minerali estratti. 
  4. **Successo:** L'estrazione è un processo basato su un sistema di fortuna.  
     * **Formula:**


### Specifica Tecnica GDD [22.3] - Implementazione del sistema di raffinamento
- **Epica di Riferimento:** Epic 22: Sistema Pesca, Giacimenti Minerari & Raffinazione
- **Oggetto Introdotto:** `Cristallo di Aetheria Incandescente` (ID: `554`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Spirito del Forgiatore` (ID: `155`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Il sistema di raffinamento permette di aumentare le statistiche di un oggetto equipaggiato.  Il processo richiede un oggetto base di un certo livello, un materiale di raffinamento specifico (ottenuto tramite pesca, giacimenti minerari o scambio) e una certa quantità di energia.  La formula di successo del raffinamento è:

**Successo = (ATK Raffinazione + 10 * Livello Oggetto) / (DEF Oggetto + 5 * Livello Raffinazione)**

* Se il risultato è maggiore di 1, il raffinamento ha successo e aumenta le statistiche dell'oggetto.  
* Se il risultato è minore o uguale a 1, il raffinamento fallisce e l'oggetto base viene distrutto.

* Ogni raffinamento aumenta il livello di raffinamento dell'oggetto, fino a un massimo di 5 livelli.  
* A ogni livello di raffinamento, le statistiche dell'oggetto aumentano in modo progressivo.

*  La quantità di energia richiesta per il raffinamento aumenta con ogni livello di raffinamento.

*  È possibile utilizzare un oggetto di 'Ristrutturazione' per ripristinare un oggetto raffinato al suo livello di raffinamento precedente, consumando una quantità di energia.



---

## Espansione Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
Introduzione di cuccioli di boss ottenibili tramite nuovi eventi e dungeon. I cuccioli crescono di livello insieme al giocatore, offrendo bonus di HP, Difesa e abilità passive.  Inoltre, vengono introdotte le Cavalcature Eroiche, ottenibili tramite la fusione di cuccioli di boss specifici, che forniscono bonus statistici e abilità speciali.


### Specifica Tecnica GDD [23.1] - Implementazione del sistema di crescita dei cuccioli di boss
- **Epica di Riferimento:** Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Manufatto di Aetheria (23.1)` (ID: `555`, Valore: `2500 Yang`)
- **Entità Bestiario Introdotta:** `Sentinella dell'Aether (23.1)` (ID: `156`, Lv. `20`, HP: `2800`)
- **Regole & Bilanciamento:**
```json
{
  "gdd_section_title": "23.1 Implementazione del sistema di crescita dei cuccioli di boss",
  "formula_and_rules": "## Sistema di Crescita dei Cuccioli di Boss

  Ogni boss sconfitto ha una probabilità del 5% di rilasciare un Cucciolo di Boss, un'entità docile che può essere addomesticata. 

  **Livello di Crescita:**

  I Cuccioli di Boss crescono di livello consumando **Gemma di Essenza** (ID: 555) e combattendo al fianco del giocatore.

  * **Livello 1-10:** Ogni Gemma di Essenza fornisce 100 EXP.
  * **Livello 11-20:** Ogni Gemma di Essenza fornisce 250 EXP.
  * **Livello 21-30:*


### Specifica Tecnica GDD [23.2] - Definizione delle abilità passive dei cuccioli di boss per ogni tipo di boss
- **Epica di Riferimento:** Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Osso di Evocazione Ancestrale` (ID: `556`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Guardiano del Cuore Oscuro` (ID: `157`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
Ogni cucciolo di boss, al raggiungimento di un determinato livello di esperienza, otterrà un'abilità passiva unica in base al tipo di boss da cui deriva.  

**Esempi:**

* **Cucciolo di Drago:** Aumenta il danno inflitto dai colpi critici del padrone del 15%. 
* **Cucciolo di Demone:** Riduce del 10% il danno subito dal padrone contro attacchi magici.
* **Cucciolo di Furia:** Aumenta la velocità di movimento del padrone del 5%. 

Le abilità passive saranno indicate chiaramente nell'inventario del cucciolo e saranno attive quando il cucciolo è equipaggiato dal padrone.  

**Nota:** Le specifiche delle abilità passive saranno definite in base al tipo di boss e al livello di esperienza del cucciolo. 


### Specifica Tecnica GDD [23.3] - Creazione di nuovi dungeon e eventi per ottenere cuccioli di boss
- **Epica di Riferimento:** Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Oggetto Introdotto:** `Soffitto di Ombra Eterica` (ID: `557`, Valore: `3500 Yang`)
- **Entità Bestiario Introdotta:** `Spirito del Drago Celeste` (ID: `158`, Lv. `25`, HP: `3200`)
- **Regole & Bilanciamento:**
**Dungeon e Eventi:**

- Saranno introdotti nuovi dungeon tematizzati attorno ai boss leggendari di Aetheria.
- Ogni dungeon conterrà diverse difficoltà (Facile, Normale, Difficile) con nemici e boss più potenti a livelli di difficoltà crescenti.
- Gli eventi saranno temporanei e offriranno sfide uniche per ottenere cuccioli di boss.

**Ottenimento Cuccioli di Boss:**

- Sconfiggendo i boss finali dei dungeon, i giocatori hanno una probabilità (variabile in base alla difficoltà) di ottenere un cucciolo di boss.
- Gli eventi offriranno premi speciali, tra cui cuccioli di boss rari o unici.

**Cura dei Cuccioli di Boss:**

- I cuccioli di boss sono creature speciali che possono essere addomesticate e cresciute.
- Richiede tempo, risorse e cura per farli evolvere.
- Le statistiche di un cucciolo di boss aumentano durante l'evoluzione.

**Evocazione di Cavalcature Eroiche:**

- Una volta evoluti, i cuccioli di boss possono essere evocati come cavalcature eroiche.
- Le cavalcature eroiche offrono bonus statistici significativi e abilità uniche.

**Note:**

- La probabilità di ottenere un cucciolo di boss e le statistiche dei cuccioli di boss variano in base al boss sconfitto.
- I cuccioli di boss possono essere scambiati con altri giocatori.


### Specifica Tecnica GDD [23.4] - Implementazione del sistema di fusione per ottenere le Cavalcature Eroiche
- **Epica di Riferimento:** Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Feature Kind:** `mob_pack`
- **Oggetto Introdotto:** `Frammento di sistema di fusione per ottenere le Cavalcature` (ID: `558`, Valore: `5340 Yang`)
- **Entita Bestiario Introdotta:** `Guardiano di sistema di fusione per ottenere le Cavalcature` (ID: `159`, Lv. `23`, HP: `2010`)
- **Regole & Bilanciamento:**
Feature 'Implementazione del sistema di fusione per ottenere le Cavalcature Eroiche' (mob_pack). Il server applica il bonus in modo autoritativo e verifica risorse/cooldown ad ogni richiesta. Bilanciamento tarato sul livello 23.


### Specifica Tecnica GDD [23.5] - Definizione delle abilità speciali delle Cavalcature Eroiche
- **Epica di Riferimento:** Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Feature Kind:** `mob_pack`
- **Oggetto Introdotto:** `Frammento di le abilità speciali delle Cavalcature Eroiche` (ID: `559`, Valore: `5520 Yang`)
- **Entita Bestiario Introdotta:** `Guardiano di le abilità speciali delle Cavalcature Eroiche` (ID: `160`, Lv. `24`, HP: `2080`)
- **Regole & Bilanciamento:**
Feature 'Definizione delle abilità speciali delle Cavalcature Eroiche' (mob_pack). Il server applica il bonus in modo autoritativo e verifica risorse/cooldown ad ogni richiesta. Bilanciamento tarato sul livello 24.


### Specifica Tecnica GDD [23.6] - Bilanciamento dei bonus statistici di cuccioli di boss e Cavalcature Eroiche
- **Epica di Riferimento:** Epic 23: Sistema Pet Evolutivi & Cavalcature Eroiche
- **Feature Kind:** `boss_encounter`
- **Oggetto Introdotto:** `Frammento di bonus statistici di cuccioli di boss e Cavalcat` (ID: `560`, Valore: `5700 Yang`)
- **Entita Bestiario Introdotta:** `Guardiano di bonus statistici di cuccioli di boss e Cavalcat` (ID: `161`, Lv. `25`, HP: `8600`)
- **Regole & Bilanciamento:**
Feature 'Bilanciamento dei bonus statistici di cuccioli di boss e Cavalcature Eroiche' (boss_encounter). Il server applica il bonus in modo autoritativo e verifica risorse/cooldown ad ogni richiesta. Bilanciamento tarato sul livello 25.
