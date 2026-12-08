# CHRONICLES OF AETHERIA: SHATTERED CROWNS
## Master Game Design, Art Direction, Technical Architecture & LLM Production Roadmap
**Stack:** Godot Engine 4.7+ (Forward Plus / GDScript) + Node.js Autoritativo (WebSocket / Sharded Zone Workers)  
**Target:** Action/Tab-Target MMORPG 3D accessibile, appagante nel grinding, con Mondo Dinamico e Guerra Fazioni Territoriale (Lv. 1–150)  
**Stato Repository Attuale:** Vertical Slice giocabile (`res://scenes/VerticalSlice.tscn`) + Server Node.js autoritativo (`game_server/server.js`) con 38 opcode e persistenza atomica.

---

> [!NOTE]
> **Come usare questo documento:** Questo Master Document è progettato sia come **bibbia di produzione** unica per Design, Arte e Ingegneria, sia come **playbook esecutivo a step incrementali** da seguire passo dopo passo insieme a un LLM sull'attuale codebase `TeamAgent` (`game_client/` + `game_server/`).

---

## 0. Analisi delle 15 Reference Visive & Sintesi Estetica ("met1n2 Remastered")

L'analisi delle 15 immagini fornite definisce un'identità coesa che fonde l'anima **arcade-grinding di met1n2** con la **chiarezza moderna dei migliori MMORPG stilizzati e dark-fantasy**:

| Gruppo Immagini | Cosa Cattura & Perché Funziona | Traduzione Diretta nel Nostro Gioco |
|---|---|---|
| **met1n2 Gameplay & Drago Rosso** (`#1`, `#2`) | Masse di giocatori a cavallo e a piedi, **aura circolare sotto/attorno all'eroe**, lame luminose cyan/oro (`+7/+9`), **World Boss Drago Rosso** colossale nel deserto con barra boss top-center e nomi gilda/livello leggibili. | Auto-attack tab-target ad arco ampio (*cleave*), combattimento fluido da sella, shader progressivi su armi/armature, World Boss colossali open-world con telemetria chiara. |
| **Mappa Tre Regni** (`#3`) | Tre grandi imperi colorati (Oro, Cremisi, Giada/Blu) separati da un **continente centrale scuro e conteso**. | Struttura strategica a 3 Fazioni (*Dinastia Aurelia*, *Legione Cremisi*, *Patto di Giada*) che convergono verso il **Cratere dell'Abisso**, teatro delle guerre stile Abyss/Battlefield. |
| **Key Art Dark-Fantasy Orientale & Catacombe** (`#4`, `#7`, `#8`) | Ponte di legno, pagoda illuminata al tramonto, guerrieri orientali con lame giganti incantate contro orde di lupi/non-morti; **portali dimensionali verdi/eterei** tra deserti e rovine; combattimenti tattici in caverne volumetriche. | Contrasto cromatico netto tra **Villaggi sicuri caldi** (legno, lanterne, sakura) e **Terre Corrotte / Portali / Dungeon**; armi iconiche over-sized leggibili anche in mischia. |
| **Silhouette Heroiche & Mount Stylized PBR** (`#5`, `#9`) | Proporzioni robuste (*Warcraft Reforged* / *Tarisland*): spallacci ampi e netti, orsi corazzati, lupi/felini da guerra, **drachi corazzati** dai colori saturi su vette alpine al tramonto. | Texture hand-painted PBR (non fotorealismo costoso ma **materiali scolpiti ad alta leggibilità**), **cavalcature draconiche/ferine rigorosamente terrestri** (corsa, carica e salto con scia — **zero volo libero**). |
| **Villaggi, Dungeon & UI Moderne** (`#6`, `#10`, `#11`, `#12`, `#13`, `#14`, `#15`) | Piazze assolate con bracieri e statue (*#10*), fortezze alpine su ponti sospesi tra nebbie (*#12*), scie fendenti pulite e contatore combo in dungeon (*#11*), praterie smeraldo con rovine e torre di guardia (*#6*), canyon desertici epici (*#15*), HUD compatta con **minimappa circolare**, **quest tracker trasparente a destra**, barra HP/MP pulita e slot essenziali in basso (*#10, #13, #14*). | UI moderna zero-attrito: Taskbar bronzo-ossidiana unificata, **Sfere Vetrose HP/MP + 4 Sfere EXP**, Minimappa circolare con bussola, Quest Tracker con freccia/distanza, scie fendenti additivi senza rumorosità visiva eccessiva. |

---

## 1. Visione, Tone & Identità (met1n2 Modernizzato)

### 1.1 I 4 Pilastri del Progetto
1. **Semplicità Immediata, Soddisfazione Tattile ("Pick-up & Grind"):** Nessun albero da 40 pulsanti ingestibili. **Tab-target fluido + Cleave multi-nemico**: attacchi un gruppo (*pull* / *mob-train*) di 6–12 mostri, vedi fendenti luminosi ad arco, scintille metalliche, numeri `CRIT! x2` e `TRAF!`, e al 4° colpo della sequenza spingi indietro il branco mantenendo il controllo fisico della mischia.
2. **Progressione a Due Marce (1–50 Sprint, 51–150 Maratona):**
   - **Livelli 1–50 ("La Forgia dell'Eroe"):** Puro divertimento veloce (12–18 ore per un giocatore medio). Sblocchi subito le 2 specializzazioni di classe, la prima cavalcatura (Lv. 15), la cavalcatura da combattimento (Lv. 30), i primi 3 mondi, i dungeon introduttivi e la Forgia fino a `+6/+7`.
   - **Livelli 51–150 ("Ascesa degli Imperi"):** Rallentamento progressivo sensato e gratificante. Ogni fascia (+10 livelli) apre un nuovo bioma, nuovi Set Armatura visivamente stravolti, **World Boss**, **Raid da 8–16 giocatori**, **Trasmutazioni**, **Incantamenti** e l'ingresso nell'**Abisso delle Tre Corone** per il dominio dei clan.
3. **Mondo Vivo che Reagisce ai Giocatori:** Niente mappe congelate nel tempo. Le zone cambiano illuminazione, spawn, NPC e controllo territoriale in base alle **Rocce del Cataclisma (Metin)** non distrutte, ai **Boss sconfitti**, ai **Rifornimenti dei Clan** e agli **Avamposti conquistati**.
4. **Grind Solitario, Divertente in Gruppo, Epico di Massa:**
   - *Solo:* Quest di zona, farm Metin/mostri con auto-loot filtrato e musica rilassante da villaggio.
   - *Gruppo (4–8):* Dungeon a piani e caccia ai Mini-Boss con bonus EXP di Party (`+10%` a membro vicino, ruolo Tank/DPS/Buffer valorizzato).
   - *Massa (20–150+):* Assedio ai Draghi Mondiali e **Guerra d'Abisso stile Battlefield**.

---

## 2. Storia, Lore, Fazioni & Mondo Dinamico

### 2.1 Premessa Narrativa: "La Caduta della Corona d'Aether"
Secoli prima dell'inizio del gioco, il continente unito di **Aetheria** era protetto dai **Cinque Sigilli Solari**, obelischi che incanalavano l'energia del nucleo planetario. Un cataclisma ignoto — la **Pioggia dei Frammenti Scarlatti** — squarciò il cielo, spaccando il cuore geografico del mondo nel **Cratere dell'Abisso** e facendo precipitare dal firmamento le **Pietre del Cataclisma (Rocce Metin)**.

Le Pietre corrompono la fauna (trasformando lupi e cinghiali in belve fameliche), risvegliano antichi orchi e signori demoniaci nei templi sepolti, e avvelenano la terra. Dalla crisi dell'Impero unico nacquero **tre Nazioni rivali**, convinte ciascuna di avere l'unico metodo legittimo per riforgiare il continente:

1. **Impero di Solis (Stendardo Cremisi — Sud):** Marziale, disciplinato, guidato dai Maestri della Lama e dai Forgiatori del Fuoco. Credono che le Pietre vadano *frantumate con la forza* e riforgiate nell'acciaio. Hub: *Città Fortificata di Pyros / Villaggio di Solaris*.
2. **Sovranità di Aurelia (Stendardo Oro — Nord-Ovest):** Mercantile, mistica, radicata nelle steppe dorate e nei templi d'ambra. Vogliono *purificare ed estrarre l'essenza economica e spirituale* dell'Aether. Hub: *Bazar delle Mille Lanterne*.
3. **Alleanza di Celadon (Stendardo Giada/Zaffiro — Nord-Est):** Custodi delle vette alpine e dei ghiacci runici. Credono nell'*equilibrio e nel sigillamento* delle fessure attraverso la magia antica. Hub: *Bastione di Vento-Ferro*.

### 2.2 Meccaniche Concrete del "Mondo Dinamico"
Il mondo cambia realmente davanti ai giocatori su **4 assi persistenti** gestiti dal backend Node.js (`WorldStateService`):

| Meccanica Dinamica | Trigger / Causa | Effetto Visibile nel Client Godot + Server | Durata / Reset |
|---|---|---|---|
| **1. Indice di Corruzione di Regione (`0% – 100%`)** | Ogni **Pietra Metin** lasciata viva in una zona incrementa la Corruzione di `+2%/min`; distruggerla la riduce di `-12%`. | **0–30% (Pura):** Luce calda tramonto/giorno, drop extra erbe/minerali. **31–70% (Instabile):** Cielo più scuro, nebbia viola leggera, +15% spawn mob d'élite. **71–100% (Crisi):** Pioggia scarlatta, cielo tempesta, **spawn automatico del Boss Invasore della Zona** e chiusura temporanea di 1 avamposto fino all'uccisione del Boss. | Continuo in tempo reale; reset parziale a uccisione Boss. |
| **2. Controllo Avamposti di Frontiera** | Nelle mappe neutrali e nell'Abisso esistono avamposti conquistabili dai Clan / Fazioni. | Lo stendardo 3D, l'armatura delle guardie NPC e il **Teleport/Bazar locale** appartengono al Clan/Fazione dominante. La fazione proprietaria ottiene **+10% EXP / +10% Drop** in tutta la regione adiacente e tassa simbolica del 3% sugli scambi lì effettuati. | Conteso in finestre orarie + vulnerabile ai raid serali. |
| **3. Stagioni di Campagna & Eventi Narrativi (Cicli 14 Giorni)** | Avanzamento globale dei punti guerra delle 3 Fazioni + uccisioni di Raid Boss mondiali. | La piazza centrale di ogni capitale sblocca statue monumentali dei primi Clan classificati, nuovi mercanti temporanei di ricette rare e modifiche ambientali (es. *Fioritura Sakura Imperiale*, *Eclissi Cremisi*, *Invasione Invernale*). | Ogni 14 giorni con cerimonia ricompense fazione. |
| **4. Carovane & Rotte Commerciali Dinamiche** | Attivate dai leader di Clan o ogni 2 ore nei crocevia tra Villo 1 e Città di Frontiera. | Un convoglio scortato da NPC attraversa la mappa sulla strada sterrata. I membri della fazione difendono per Yang + Onore; i nemici possono intercettare e saccheggiare parte del carico PvP. | Evento da 12 minuti, respawn ogni 2 ore. |

---

## 3. Razze, Classi & Combat System Tab-Target

### 3.1 Scelta Progettuale: Razze & Classi Chiare e Iconiche
Per massimizzare il numero di **armature e skin scenografiche** senza moltiplicare x12 il rigging 3D in Godot, adottiamo una struttura intelligente a **4 Razze/Archetipi base**, ciascuno con **2 Specializzazioni ("Dottrine" sbloccabili a Lv. 15 con quest veloce)** -> **8 Stili di Gioco completi**:

> [!TIP]
> **Variante consigliata vs alternativa:**
> - *Alternativa scartata:* 5 razze scollegate × 4 classi (= 20 scheletri/set armatura diversi) — esplosione insostenibile di costi 3D per un team piccolo/LLM.
> - *Soluzione consigliata:* **4 Archetipi base con personalizzazione estetica (Umano Marziale, Discendente Sura/Corrotto, Elfo/Ombra d'Oriente, Mistico Celeste)** + possibilità di **skin trasmutabili inter-archetipo** per lo shop cosmetico. Ogni archetipo ha genere selezionabile M/F o corpo proporzionato sullo stesso skeleton humanoid retargettato Godot (`Skeleton3D`).

| Archetipo / Razza | Specializzazione 1 ("Via Fisica / Offensiva") | Specializzazione 2 ("Via Tattica / Arcana") | Risorsa | Armi Esclusive | Ruolo in Gruppo / Guerra |
|---|---|---|---|---|---|
| **1. Guerriero (*Umano Imperiale*)** | **Maestro della Spada (Aura):** DPS mobber veloce, *Aura della Spada* (`+PhysATK`), *Vortice* 360°, *Taglio a Tre Vie*. | **Colosso (Corpo Forte):** Bruiser/Tank inamovibile, immunità knockback, *Penetrazione* lineare, *Pestone Sismico* AoE stun. | **MP** + *Furia Combo* | Spada (1×2), Spadone (1×3) | Frontline assoluta, *mob-train*, sfondamento porte nell'Abisso. |
| **2. Cavaliere Runico / Sura (*Stirpe del Sigillo*)** | **Lama Incantata:** Ibrido sostenuto migliore per grind in solitario; rubavita da lama (*Lama Magica*), paura nemici, armatura spettrale. | **Arconte dell'Abisso:** Blaster PvP & Boss-killer a media distanza, sfere oscure teleguidate, scudo assorbimento MP, DoT maledetti. | **MP** + *Rune* | Spada Runica (1×2) | Re del farming solo avanzato (Lama) e duellante/assedio PvP (Magia). |
| **3. Ombra / Ninja (*Stirpe Cremisi/Silvana*)** | **Assassino dei Pugnali:** Velocità d'attacco massima, burst critico schiena (*Tranello*), nube velenosa AoE, scatto invisibile. | **Tiratore dell'Eco (Arco):** Ranged Tab-Target mobile! *Freccia Infuocata* AoE, *Pioggia di Dardi*, trappole rallentanti su ponte/bandiere. | **MP** + *Punti Critico* | Pugnali Gemelli (1×1), Arco Lungo (1×2) | Cattura lampo nodi in Battlefield, burst su guaritori nemici, pull rapido mob. |
| **4. Oracolo / Shamano (*Stirpe Celeste*)** | **Furia del Drago:** Mago AoE infuocato + buffer critico essenziale per ogni party (*Aiuto del Drago* `+% Crit`, *Benedizione* `-% Danni`). | **Invocatore della Tempesta:** Guaritore di massa & pulitore debuff (*Curare*, *Attacco+*, fulmini a catena con stun). | **MP** | Campana (1×2), Ventaglio (1×1) | Indispensabile in Raid, Dungeon e guerre di Clan per buff e cure. |

### 3.2 Meccanica & Feel del Combat System Tab-Target (Godot 4)
Manteniamo ed evolviamo esattamente l'approccio che ha reso irresistibile il prototipo attuale in [`PlayerController3D.gd`](file:///./game_client/src/player/PlayerController3D.gd) e [`CombatManager.gd`](file:///./game_client/src/autoload/CombatManager.gd):

1. **Targeting Ibrido Zero-Stress:**
   - **Click Sinistro** su nemico -> aggancia e inizia l'inseguimento fino a distanza arma; **Tab** cicla tra i nemici più vicini nel cono visivo ordinati per distanza e minaccia.
   - **Auto-Swing con Cono Fisico ("met1n2 Cleave"):** Anche in tab-target, l'auto-attacco di armi melee colpisce sia il bersaglio principale sia fino a **6–8 mob nel cono frontale** (archi/incantatori colpiscono il target + piccolo splash se specificato dalla skill). Questo regala l'ebbrezza di tagliare interi branchi in gruppo!
   - **Combo a 4 Colpi con Finisher:**
     - Hit 1 (`1.00×`), Hit 2 (`1.05×`), Hit 3 (`1.15×`), **Hit 4 (`1.45×` + Knockback `3.4m` + Mini-Stagger `0.35s`)**.
     - *Da Sella (Cavalcatura Lv. 30+):* Combo circolare ampia a 360° per falciare mob in corsa mentre ci si sposta da un branco all'altro.
2. **Barra Abilità Compatta (6 Skill Attive + 2 Utilità):**
   - `1–4`: 4 Skill principali di classe/specializzazione (già cablate nell'HUD attuale).
   - `5–6`: 1 Skill Ultimate sbloccabile a Lv. 55 + 1 Skill di Mobilità / Ritirata (`Dash` o `Balzo`).
   - `F1–F4`: Pozioni HP/MP istantanee, Mantello del Coraggio (attira tutti i mob nel raggio di `28m` per farming rapido!), Evocazione Cavalcatura (`Ctrl+G` / `F4`).
3. **Feedback Visivo/Sonoro di Livello Moderno ("Juice"):**
   - **Slash Ribbon 3D** (`CombatVFXBuilder` / `slash_ribbon.gdshader`) orientato dinamicamente ad ogni colpo della combo (`Image #11` style).
   - **Hit-Stop selettivo** (`30ms` su Critico o Finisher — solo visivo locale, non blocca il movimento di rete).
   - **Telegraph chiari sui Boss:** Cerchi/coni rossi al suolo (`Decal` / mesh shader) con riempimento temporale prima del colpo pesante, così anche un tab-target semplice premia chi si sposta al momento giusto (`Image #2` / `Image #14`).

### 3.3 Formule Matematiche Complete (Scaling Lv. 1 → 150)
Le formule attuali di `CombatManager.gd` vengono estese senza rotture per sostenere la scalata 1–150 con **4 Stats primarie (`VIT`, `INT`, `STR`, `DEX`)**:
- **Punti Status per livello:**
  - Lv. `1–50`: **+3 punti status/livello** (stat cap naturale base alzato progressivamente: `90` fino a Lv. 60, `120` fino a Lv. 110, `150` a Lv. 150 tramite quest ascensione!).
  - Lv. `51–150`: **+2 punti status/livello** + sblocco *Pietre Runiche / Mastery* ogni 10 livelli.
- **Vitals (1–150):**

$$\text{MaxHP}(L) = \text{BaseHP}_{\text{archetipo}} + (L - 1)\times 42 + \text{VIT}\times 45 + \text{BonusHP}_{\text{equip}}$$

$$\text{MaxMP}(L) = \text{BaseMP}_{\text{archetipo}} + (L - 1)\times 20 + \text{INT}\times 22 + \text{BonusMP}_{\text{equip}}$$

  *(A Lv. 150 con buon equip: un Guerriero ha ~18.000–28.000 HP; un Boss Raid Lv. 145 ha 4M–18M HP).*
- **Danno Fisico & Mitigazione Percentuale Ibrida:**
  Per evitare che a Lv. 150 la difesa sottrattiva azzeri i danni o esploda in one-shot:

$$\text{PhysATK} = 2.4 \cdot L + 2.2 \cdot \text{STR} + 0.6 \cdot \text{DEX} + \text{WeaponATK}(u, \text{Tier}) + \text{BuffATK}$$

$$\text{WeaponATK}(u) = \text{BaseATK}_{\text{Tier}} \times (1 + 0.12 u + 0.015 u^2) \quad (u \in [0..9])$$

$$\text{MitigatedDmg} = \max\left(1,\; \text{RawDmg} \times \frac{100}{100 + \max(0, \text{DEF}_{\text{eff}} - \text{FlatPen})} \right)$$

  *(La formula a rapporto $\frac{100}{100 + \text{DEF}_{\text{eff}}}$ garantisce curva pulita senza muri invalicabili da Lv. 1 fino a Lv. 150, mantenendo i **Colpi Trafiggenti** capaci di ignorare il 70% della DEF avversaria e i **Critici** a $\times 1.85$ in PvE / $\times 1.50$ in PvP).*

---

## 4. Progressione (1–50 vs 51–150), Farming, Drop, Economia & Shop Equilibrato

### 4.1 Curva XP a Due Regimi (1–50 Rapida vs 51–150 Profonda)
La curva di esperienza usa una **funzione a tratti** continua ma con pendenza netta dopo il livello 50:

$$\text{ExpRequired}(L) = \begin{cases} \lfloor 280 \times L^{1.55} \rfloor & \text{se } 1 \le L \le 50 \\[6pt] \lfloor \text{ExpRequired}(50) \times 1.078^{\,(L - 50)} \times \left(\frac{L}{50}\right)^{0.65} \rfloor & \text{se } 51 \le L \le 150 \end{cases}$$

| Fascia Livello | Ruolo nell'Esperienza | Tempo Stimato/Fascia | Attività Principali & Fonti XP |
|---|---|---|---|
| **Lv. 1–20** | Onboarding Villaggio 1 & Primi Colpi | 1.5 – 2.5 ore | Quest introduttive, Caccia Lupi/Orchi, Prime Rocce Metin, sblocco Cavalcatura Base (Lv. 15). |
| **Lv. 21–50** | **Sprint Rapido** — Esplorazione & Build | 10 – 14 ore | Deserto degli Antichi, Valle dei Sauri, Caccia alle Metin Lv. 25–45, Torre dei Demoni (Piani 1–5), Missioni Biologo `Lv. 30–50`, Cavalcatura da Battaglia (`Lv. 30`). |
| **Lv. 51–80** | **Transizione Midgame** — Primi Upgrade `+7..+9` & Gruppi | 25 – 35 ore | Bosco Cremisi & Fortezza Alpina, World Boss *Drago Rosso* (`Lv. 75`), Raid da 8 giocatori, Missioni Clan nell'Abisso Tier 1, Libri Abilità M1→G1→P. |
| **Lv. 81–115** | **Endgame Medio** — Crafting & Conquista Territori | 50 – 75 ore | Caverne dell'Abisso, Santuario Smeraldo, Guerra d'Abisso per Buff XP +25%, Pietre Spirituali `+4`, Set Epici Lv. 90/105 trasformabili. |
| **Lv. 116–150** | **Endgame Leggendario** — Prestige, Raid Mitici & Classifiche | 100 – 180 ore | Terreno delle Ceneri & Vette del Vuoto, Boss Mitici settimanali, Armature Astrali `+9` con trasmutazione, Corsa d'Abisso di Lega Clan. |

### 4.2 Sistema Upgrade, Crafting & "Pity / Sicurezza" Anti-Frustrazione
Manteniamo il fascino adrenalinico del Fabbro di met1n2 (`+0 → +9`), eliminando però il rischio che un giocatore perda mesi di gioco per un singolo click sfortunato nell'endgame:
- **`+0 → +3`:** Sicuro al 100% (solo pochi Yang e materiali comuni).
- **`+4 → +6`:** Rischio moderato (`75% → 55%`). Dal livello equip `Lv. 50+`, **il Papiro della Benedizione (droppabile da Metin e Boss!)** protegge sempre dalla rottura (`-1` livello se fallisce, MAI distruzione dell'oggetto!).
- **`+7 → +9`:** Richiede Perle (Bianca, Blu, Rossa) o Essenze Boss. Ogni fallimento aumenta del **`+5%` cumulativo la "Carica della Forgia" (Pity nascosto visibile sulla barra dell'incudine!)** su quell'oggetto fino a successo garantito, oppure usa **Metallo Magico** (raro da Raid) che tenta il salto senza scendere mai di livello!
- **Trasmutazione di Tier:** Un'armatura finale di fascia `+9` (es. *Corazza d'Acciaio Nero +9* Lv. 70) può essere **evoluta dal Fabbro Leggendario** nella fascia superiore (*Corazza dell'Aura Epica +0* Lv. 90) preservando i bonus incastonati (*Sistema Evolutivo met1n2 / BDO*). Ciò significa che il lavoro fatto su un pezzo buono non va mai sprecato!

### 4.3 Economia, Valute, Sink & Politica Shop (Zero Pay-to-Win Tossico)
- **Valute in-game:**
  - **Yang / Monete d'Oro** (valuta base drop/quest, cap stack morbido -> convertibile in **Lingotti d'Argento / Won** da `100.000.000 Yang` per evitare overflow inflazionistici nei commerci high-end).
  - **Sigilli di Guerra (Onore Clan):** Guadagnati esclusivamente in Guerra d'Abisso/Battlefield -> acquistano Stendardi, Cavalcature di Fazione, Pozioni da Assedio, Skin Araldiche (non comprabili con soldi veri!).
  - **Essenze del Cataclisma:** Droppate da Boss & Dungeon -> usate per crafting deterministico e *Gira-Bonus* (*Incanta Oggetto* guadagnabile giocando!).
- **Yang Sink Strutturali (Anti-Inflazione):**
  1. Tassa di transazione Mercato Offline (`5%`, ridotta al `3%` per membri del clan proprietario dell'avamposto).
  2. Costi crescenti della Forgia `+0..+9` e Raffinazione Pietre/Minerali.
  3. Tassa di manutenzione Fortezze/Bande di Clan (se un Clan controlla un avamposto nell'Abisso, versa Yang dalla Banca di Clan per attivare torrette difensive e npc speciali).
  4. Riparazione consumabili / pozioni superiori / Teleport instantanei fuori villaggio.
- **Shop Premium (Monetizzazione Sana & Profittevole):**
  - **Skin Costumi Armatura & Armi Premium + Effetti Aura Estetici** (puramente cosmetici tramite slot *Wardrobe/Costume* separato dalle statistiche reali, così il giocatore tiene gli equip forti ma appare con armature angeliche/draconiche pazzesche).
  - **Skin Cavalcature & Pet Raccolta Estetici:** L'auto-loot filtrato base è **gratis per tutti** (o con piccolo buff QoL base), nello shop ci sono pet adorabili con effetto visivo scia o animazioni uniche + leggero raggio raccolta comodità o slot magazzino aggiuntivi non impattanti sul DPS PvP.
  - **Espansioni Inventario / Magazzino Account & Cambia Nome/Aspetto.**
  - **REGOLA D'ORO:** *Nessuna arma +9, nessun bonus PvP esclusivo, nessun XP +300% a pagamento.* Tutta la potenza reale si suda sui mob, sulle Metin, nei Dungeon e in Guerra!

---

## 5. Level Design, Mondi, Dungeon, Raid & Guerra tra Clan ("Abisso + Battlefield Corsa")

### 5.1 Mappa Globale: 6 Regioni Connesse + Hub + Abisso Centrale

```mermaid
flowchart TB
    V1["1. Terre Imperiali / Villo 1 e 2 (Lv. 1-30)\nVillaggio Solaris, Ponte di Pietra, Valle Verde"] --> D1["2. Deserto delle Lame Rosse (Lv. 31-55)\nOasi, Rovine Sabbiose, Drago Rosso World Boss"]
    V1 --> M1["3. Bosco d'Acero & Monti Nevo-Ferro (Lv. 56-85)\nPonti Sospesi, Fortezze Alpine, Cascate"]
    D1 --> P1["4. Portale del Cataclisma / Terre Corrotte (Lv. 86-115)\nMausoleo Demoni, Boschi Viola"]
    M1 --> P1
    P1 --> C1["5. Abisso Caverne & Vette Astrali (Lv. 116-150)\nCaverne Luminescenti, Cittadella del Vuoto"]
    V1 -.->|"Portale Fazioni Lv. 35+"| ABYSS["6. L'ABISSO DELLE TRE CORONE (PvP/PvE Scala Dinamica)\nModalita Aion Abyss + Battlefield Corsa (ZERO VOLO)"]
    D1 -.-> ABYSS
    P1 -.-> ABYSS
```

### 5.2 Regole di Level Design per ogni Mappa Open-World
Seguendo esattamente le immagini di riferimento (`#1`, `#6`, `#10`, `#12`, `#14`, `#15`):
- **Hub Centrale Sicuro ("Città / Piazza" ~`30×30m`):** Lastricato in pietra calda, Statua del Drago al centro con bracieri, Fabbro con incudine e fumo reale, Bottegaia con mensole di pozioni, Guardiano delle Quest, Mercato/Banca, Portale Trasferimento. Zero PvP, lag ridotto grazie a culling NPC/player.
- **Anelli di Densità Mob (*Grind Pockets*):** Attorno alle strade cardinali e ponti, spiazzi naturali ampi da `18–25m` di diametro popolati da **6–10 mob raggruppabili con facilità** (niente ostacoli micro-pietre che incastrano il player mentre fa mob-train!).
- **Verticalità Drammatica senza Fastidio (`Image #12`):** Torri d'avvistamento, ponti sospesi tra canyon, archi di pietra su fiumi con scivoli dolci navigabili e rampe a gradoni ampie (`floor_max_angle = 52°`), così il panorama lascia a bocca aperta senza rompere il pathing del tab-target!
- **Anchor Points Metin:** 8–12 punti di caduta meteorica per mappa, sempre distanti almeno `25m` dalle porte del villaggio e con spazio piatto da `8m` attorno per gestire le ondate.

### 5.3 Dungeon & Raid Istanzati (Node.js `instanceManager`)
1. **Dungeon Solitario / Piccolo Gruppo (1–4 giocatori) — *Torre dei Demoni* (Lv. 40–75, già iniziata in `game_server/src/dungeon.js`) & *Cripta Smeraldo* (Lv. 80–110):**
   - Struttura a **sale rapide a obiettivi** (es. *Stanza 1: Distruggi la Metin Pura -> Stanza 2: Sopravvivi 90s e uccidi i Generali -> Stanza 3: Fabbro Speciale gratuito se completi entro X min -> Boss Finale Re Demone*). Score combo alla *Dragon Nest* (`Image #11`) con cassa bonus finale `S/A/B`!
2. **Raid d'Élite (8–16 giocatori) — *Fauci del Drago Rosso* (`Lv. 75`), *Abisso di Vetro* (`Lv. 115`), *Santuario del Sovrano Astrale* (`Lv. 145`):**
   - 3 fasi di Boss con meccaniche visive leggibili: soffio a cono telegrafato (`3.0s`), caduta di Metin curanti da spaccare entro 25 secondi (altrimenti il Boss rigenera), fase di furia al `20% HP`. Loot con sistema **Asta/Roll Rapido Party + Cassa Garantita individuale di Essenze**, così tutti ottengono progresso reale ad ogni raid!

### 5.4 Guerra tra Clan / Fazioni: "L'Abisso delle Tre Corone" (Aion Abyss + Battlefield Corsa)
> **Regola Ferrea:** **NIENTE VOLO LIBERO.** L'intera mappa d'Abisso è progettata per combattimento terrestre, corse furiose in sella a cavalcature corazzate, cariche su ponti sospesi, imboscate nei canyon e controllo obiettivi in tempo reale.

#### Struttura dell'Abisso (`Mappa 1200×1200m` a Tre Raggi + Cuore Centrale)
- **3 Basi Imperiali Fortificate** ai vertici (Solis Sud, Aurelia Nord-Ovest, Celadon Nord-Est) collegate da **3 Corsie Principali di Guerra** (strade larghe per carovane e cariche a cavallo) e **6 Sentieri Laterali / Ponti Sospesi**.
- **5 Avamposti / Punti Strategici Catturabili:**
  - *3 Torri di Frontiera* (una tra ciascuna coppia di fazioni)
  - *1 Miniera di Cristalli Aether* (genera risorse assedio per tutte le squadre controllanti)
  - *1 Cittadella Centrale del Trono* (valore doppio punti + ospita il Guardiano Conteso dell'Abisso!).

#### Modalità di Gioco: **Corsa all'Obiettivo & Frontline Dinamica (Cicli da 45 Minuti)**
Ogni 2 ore parte una **Battaglia dell'Abisso (Battlefield 45 minuti)** con match globale (e scala stats automatica minima per permettere anche ai Lv. 50+ di contribuire alle catture e alle macchine d'assedio!):
1. **Fase 1 (0–15 min) — La Corsa d'Apertura (*Rush*):** Tutte e 3 le fazioni scattano in sella verso gli avamposti centrali ancora neutrali. Catturare per primi una Torre attiva subito un **Carrello Rifornimenti** che parte dalla capitale: scortarlo a destinazione conferisce `+500 Punti Guerra` e **Arieti/Catapulte d'Assedio**.
2. **Fase 2 (15–35 min) — Controllo Frontiere & Punti Dinamici:**
   - Ogni avamposto posseduto genera `+10 Punti/10s`; la *Cittadella Centrale* genera `+25 Punti/10s`.
   - Se una fazione resta indietro nei punti, compare una **Missione di Svolta Dinamica** ("*Distruggi la Carovana Aurelia*" o "*Evoca il Campione Elementale al Ponte Ovest*") per consentire ribaltoni epici fino all'ultimo minuto!
3. **Fase 3 (35–45 min) — Caduta del Guardiano dell'Abisso:** Al minuto 35 spawna nella Cittadella il **Colosso Aetheriano**: il Clan che sferra la maggior quota di danno + l'ultimo colpo controlla la Cittadella e guadagna `+1.500 Punti` + **Buff Imperiale per 2 ore su tutto il server della Fazione vincente** (`+15% EXP`, `+10% Drop`, accesso a un **Dungeon Bonus esclusivo dei Vincitori** pieno di boss & metin!).
4. **Guerre Private tra Clan (GvG 10v10 / 20v20):** Sfide istanziate su una versione compatta dell'Arena dell'Abisso per punti classifica ELO di Clan.

---

## 6. Direzione Artistica, Grafica PBR Stilizzata, Modelli 3D & Ottimizzazione Godot 4

### 6.1 Identità Visiva ("Stylized High-Fantasy Dark-Oriental PBR")
Seguendo la sintesi delle immagini `#4, #5, #6, #10, #12`:
- **Forme Chunky e Leggibili:** Proporzioni leggermente eroiche (spallacci prominenti, impugnature e lame larghe `1.3×` rispetto al reale, mantelli dinamici lunghi) perché la camera è in terza persona a `7–12m` di distanza (`PlayerController3D.gd`).
- **Materiali Dipinti + Normal Map Nitide:** Evitare superfici piatte in plastica o rumore fotografico eccessivo. Usare texture diffuse *painterly* (`albedo` hand-painted / AI-rifinita con colori ricchi) abbinate a `normal_map` tangent-space + `roughness` differenziata (acciaio lucido `0.18–0.28`, pietra porosa `0.78–0.90`, stoffa opaca `0.85`), esattamente come abbiamo già impostato in `game_client/assets/textures/` + `terrain_pbr_splat.gdshader`.
- **Illuminazione & Atmosfera Forward Plus:**
  - Luce direzionale calda golden-hour con `SHADOW_PARALLEL_4_SPLITS` nei villaggi/praterie (`Image #10`, `#12`); luci volumetriche fredde/viola nei dungeon e terre corrotte (`Image #7`, `#8`).
  - **Bloom Selettivo (`glow_hdr_threshold >= 1.15`)**: brillano SOLO le lame `+7/+8/+9`, gli incantesimi, gli occhi dei mostri, i fuochi e le crepe delle Rocce Metin.

### 6.2 Pipeline 3D & Standard Modelli per Godot 4 (`1 unità = 1m`)
| Categoria Asset | Budget Triangoli (LOD0) | Texture Atlante | Rigging & Modularità |
|---|---|---|---|
| **Personaggio Giocatore** | `8.500 – 14.000` tris (con equip) | `1024×1024` PBR (Corpo/Armatura) + `512×512` (Arma) | **Skeleton3D unificato umanoide** (mixamo/custom 52 ossa): `MeshInstance3D` intercambiabili su `BoneAttachment3D` per **Testa/Elmo**, **Corazza (Torso/Spallacci/Stivali)**, **Arma DX/SX**, **Mantello**, **Coda/Aura**. Così una nuova Skin richiede SOLO 1 mesh o 1 set texture senza rifare animazioni! |
| **Armature & Skin Premium** | `3.000 – 6.000` tris aggiuntivi | `1024×1024` + **Mask Rim/Glow** | Supportano `upgrade_level` shader su spallacci/lame + particelle `GPUParticles3D` su mantelli mitici. |
| **Cavalcature Terrestri** | `5.000 – 9.000` tris | `1024×1024` PBR (Sella rimovibile via submesh!) | Socket `MountSeat` su schiena con **animazioni dedicate cavaliere in sella** (`Mount_Idle`, `Mount_Gallop`, `Mount_Slash`). |
| **Mob Standard** | `2.000 – 4.500` tris | `512×512` PBR condiviso per famiglia | 3–4 variazioni cromatiche (*Shader Tint + Scale*) per ogni scheletro (*Lupo*, *Cinghiale*, *Orco*, *Non-Morto*, *Golem*). |
| **Boss & World Boss** | `14.000 – 26.000` tris | `2048×2048` PBR + Emissive Mask | Rig dedicati con ossa coda/ali (per ruggiti & spazzate terrestri) e collisioni multi-capsula. |
| **Architettura & Natura** | `1.500 – 6.000` tris | Trim-sheet condivisi `1024×1024` | Pagode modulari (zoccolo + muro + tetto curvo riutilizzabile), alberi via `MultiMeshInstance3D` + billboarding su distanza > `90m`. |

### 6.3 Ottimizzazione Prestazioni in Godot 4.7 (Target: 60+ FPS anche con 80 player a schermo)
1. **`MultiMeshInstance3D` aggressivo:** Erba (`6.000+` ciuffi con frustum cull automatico), rocce minori, recinzioni, alberi lontani.
2. **LOD Gerarchici (`visibility_range_begin/end` nativo Godot 4):**
   - Player/Mob lontani `> 38m`: disabilitano ombre proprie, mantelli physics/oscillanti e riducono update animazione a `15 Hz`.
   - Player oltre `75m`: culling tramite **Area of Interest (AoI)** dal backend Node.js (il client non riceve nemmeno pacchetti di entità fuori raggio visuale!).
3. **Pooling di VFX e Numeri Danno:** In assedi di massa con 40 giocatori, pre-istanziare un **Pool di 60 `FloatingDamageText`** e **40 `SlashRibbon` / `HitSparks`** invece di chiamare `new()` + `queue_free()` centinaia di volte al secondo.

---

## 7. Itemization, Boss, Cavalcature, Quest Secondarie & Eventi

### 7.1 Catalogo Progressivo Armature & Armi (Lv. 1 → 150)
Ogni fascia cambia drasticamente silhouette e palette visiva:
1. **Tier 1 (Lv. 1–29) — *Acciaio del Recluta / Monaco / Ferro*:** Tessuti grezzi cremisi/indigo, piastre leggere in ferro battuto (già presenti in `items.json`: *Corazza del Monaco*, *Spada Larga*, *Spadone Mezzaluna*).
2. **Tier 2 (Lv. 30–54) — *Lega del Deserto / Drago Mortale*:** Cuoio borchiato caldo, lamelle bronzee, ornamenti d'oro ed elmi piumati (`Image #4`).
3. **Tier 3 (Lv. 55–89) — *Acciaio Nero / Corazza Demoniaca*:** Iconiche piastre ossidiana con **spallacci a testa di drago dorata**, lame runiche luminescenti (`Image #1`, `#8`, e `item_armor_black_steel.png`).
4. **Tier 4 (Lv. 90–119) — *Set del Custode Smeraldo / Alba Glaciale*:** Cristalli azzurro-giada incastonati nelle spalline, mantelli bordati d'argento (`Image #6`).
5. **Tier 5 (Lv. 120–150) — *Set dell'Imperatore Astrale / Eclissi Scarlatta*:** Armatura scolpita con fenditure laviche o celesti integrate nella corazza che pulsano al ritmo di `+7/+8/+9`, corona cerimoniale o elmo draconico cornuto.

### 7.2 Skin Shop Premium ("Massimo Spettacolo, Zero Squilibrio Stats")
Sistema *Costume Overlay* (slot separati per Arma, Corazza, Elmo/Capelli, Mantello/Aura):
- **Collezione *Samurai Infernale*:** Kabuto fiammeggiante, armatura laccata cremisi-ossidiana con katana/nodachi di brace animata.
- **Collezione *Valkiria & Paladino Astrale* (`Image #5`, `#9` vibe):** Piastre bianco-oro luminose con ali decorative **statiche ornamentali sul dorso** (estetiche!) e scia di piume dorate quando corri.
- **Collezione *Signore dell'Ombra / Neon Runico*:** Mantello sfilacciato etereo viola con rune fluttuanti attorno alle spalle.
- **Collezione *Festa di Solis / Abiti Imperatori Antichi*:** Seta ricamata oro e giada con lanterne portate al fianco.

### 7.3 Cavalcature Terrestri Iconiche (ZERO VOLO)
Tutte le cavalcature migliorano **Velocità di Movimento** e **Stamina/Sprint**, e dai livelli medi in su consentono di **attaccare e usare skill da sella**:
- **Lv. 15 — *Destriero Imperiale* (Velocità `+35%`):** Veloce spostamento tra quest e villaggi (`Image #1`).
- **Lv. 30 — *Destriero da Guerra Corazzato* (`+45%` vel., attacco da sella attivo):** Barda in acciaio/oro con carica frontale che spinge i mob.
- **Lv. 55 — *Tigre Bianca / Lupo Invernale Corazzato* (`+55%`, `+8% Critico PvE`):** Agilità alta, animazione balzo rapido (`Shift` scatto terrestre).
- **Lv. 65 — *Orso Corazzato della Frontiera* (`Image #5`) (`+50%`, `+800 HP, +80 DEF PvE`):** Enorme orso con sella militare e scudi sui fianchi, perfetto per Tank/Mobber.
- **Lv. 85 — *Cinghiale Infernale d'Assedio*:** Lascia scie di brace sul terreno; ideale per sfondamenti in Battlefield.
- **Lv. 110+ — *Draco Terrestre Corazzato (Blue/Crimson Drake Strider)* (`Image #9` riadattato a terra):** Maestoso drago quadrupede dalle ali raccolte a mantello ai fianchi! Corre sul suolo con passo potente e **può eseguire un "Balzo Planato" rasoterra** (salto lungo da `12m` per scavalcare trincee o ponti interrotti, **mai volo libero nel cielo**!).
- **Skin Cavalcatura Premium:** Versioni Mecha-Runiche, Fenice Terrestre Infuocata, Cervo di Cristallo.

### 7.4 Bestiario Boss Memorabili (Open World & Dungeon)
1. **Capo Orco (*Lv. 35 — Valle Verde*):** Spazzata a cono larga 180°, evoca 3 Sciamani Orchi che curano finché vivi (`kill adds first`).
2. **Regina Ragno Sotto-Sabbia (*Lv. 55 — Covo Deserto*):** Avvelena in area, crea bozzoli che intrappolano un alleato (da liberare con cleave).
3. **Drago Rosso del Deserto (*Lv. 75 — World Boss, Image #2*):** Colossale drago rosso; al `60%` e `25%` scaglia meteore telegrafate su 6 giocatori casuali e un ruggito che spinge tutti indietro (`Corpo Forte` resiste!). Drop ambitissimi (Forziere Drago, Perle, Skin Uovo Pet Drago).
4. **Signore delle Torri / Morte Falciante (*Lv. 80 — Torre Demoni Piano 9*):** Alterna scudo immunità rotto solo dall'esplosione delle Pietre Metin interne alla sala.
5. **Colosso Meccanico di Vento-Ferro (*Lv. 105 — Fortezza Alpina, Image #12*):** Laser rotante da evitare muovendosi circolarmente sul ponte di pietra.
6. **Imperatore Aetheriano Corrotto (*Lv. 135 — Santuario Caverne, Image #8*):** Fasi duali Luce/Vuoto dove i giocatori devono posizionarsi nei cerchi purificanti opposti al proprio marchio.
7. **Divoratore delle Tre Corone (*Lv. 150 — Raid Mitico / Abisso*):** Boss supremo con 4 parti distruttibili e meccanica coordinata per Party da 8–16.

### 7.5 Quest Secondarie: 6 Archetipi Non Ripetitivi
Oltre alla Main Story della Corona d'Aether:
1. **Ricerche del Biologo & Alchimista (`Lv. 20, 30, 40, ..., 140`):** Consegna trofei rari droppati dai mob (es. *Denti d'Orco*, *Pietre Maledette*, *Pezzi di Ghiaccio*) con timer giornaliero/boostable -> ricompensano **statistiche permanenti sul personaggio** (`+10% Vel. Movimento`, `+50 ATK permanente`, `+1000 HP`)!
2. **Contratti di Caccia ("Bounty Board") (`Image #14`):** 3 incarichi a scelta in bacheca (*"Spacca 3 Rocce Metin"*, *"Elimina 60 Lupi Alfa"*, *"Difendi il Ponte Sud"*), completabili velocemente in free-roam mentre farmi.
3. **Missioni Esplorazione & Monumenti:** Trovare 5 Stele Antiche nascoste su vette alpine (`Image #12`) o cascate -> sblocca punti Teleport gratuiti.
4. **Catene Artigiane del Fabbro:** Raccogliere minerali dai giacimenti (*Piccone*) e pesci (*Canna da Pesca*) per sbloccare ricette speciali e borse pozioni migliorate.
5. **Incarichi Dinamici d'Abisso:** Compaiono automaticamente appena entri nella zona di guerra (*"Cattura Torre Est"*, *"Scorta Carovana"*, *"Ottieni 5 Assist PvP"*).
6. **Caccia ai Tesori (Mappe del Tesoro):** Drop raro dai mob; cliccandola in inventario compare un indizio sulla Mappa `[M]`, scavando nel punto spawna un Mini-Boss con cassa d'oro.

### 7.6 Calendario Eventi
- **Giornalieri:** *Ora della Caduta Metin* (doppia caduta Metin nei campi Lv. 20–90 ogni 4 ore), *Corsa Carovana Imperiale*.
- **Settimanali:** *Torneo Gilda 10v10 (Sabato)*, *Grande Assedio del Drago Rosso / Mitico (Domenica sera)*, *Bonus +25% Drop/EXP Fazione Vincitrice Abisso*.
- **Stagionali (4 settimane):** *Festival dei Ciliegi di Solaris*, *Notte delle Ombre Cremisi*, *Solstizio dei Ghiacci di Celadon* (arredi piazza dinamici + boss evento speciale + skin stagionale sbloccabile con valuta evento giocando!).

---

## 8. Quality of Life (QoL) & UX/UI Moderna

I giocatori amano il grind di met1n2 **ma odiano le scomodità anni 2005**. Il nostro client (partendo dalla UI appena ridisegnata in [`MetinHUD.gd`](file:///./game_client/src/ui/MetinHUD.gd), [`InventoryPanelUI.gd`](file:///./game_client/src/ui/InventoryPanelUI.gd) e [`MinimapWidgetUI.gd`](file:///./game_client/src/ui/MinimapWidgetUI.gd)) integra QoL di serie:

1. **Auto-Loot Intelligente & Filtro Drop Gratuito:**
   - Premendo `Z` o attivando **Pet/Raccolta Automatica configurabile**: scegli con checkbox *Raccogli tutto*, *Solo Yang + Equip rari + Materiali/Libri/Pietre* (evita di riempire gli zaini con ciarpame bianco!).
   - Loot a terra con fascia di proprietà 15s + **raggio laser morbido per drop Epici/Leggendari**.
2. **Gestione Inventario Senza Stress:**
   - Più pagine zaino `5×9` (`Tab 1..4`) + **Bottone "Ordina & Impila"** automatico che riallinea `1×3`, `1×2`, `1×1` e unisce pozioni/materiali con 1 click!
   - **Anteprima Tooltip Comparativa (`Shift` + hover):** Confronta automaticamente statistiche equipaggiate vs oggetto nell'inventario con `+ATK / -DEF` in verde/rosso.
3. **Anello del Teletrasporto & Ritorno Istantaneo:**
   - Sblocca i waypoint delle mappe visitate scoprendole fisicamente (stile vov/GW2): poi puoi viaggiare istantaneamente tra villaggi e ingressi dungeon spendendo pochi Yang.
4. **Mercato Offline (Casa d'Aste / Bancarella Asincrona):**
   - Niente PC acceso 24h a tenere aperto il negozio in piazza! Metti in vendita fino a 20 oggetti dal **Banditore del Mercato** (max 48 ore), gli altri cercano per nome/statistica/prezzo/upgrade e quando vendi ritiri gli Yang anche da qualsiasi mappa!
5. **Quest Tracker Compatto & Navigazione (`Image #10`, `#14`):**
   - Pannello a destra semi-trasparente (sotto la Minimappa circolare) con max 3 quest pinnate, barra progresso `4/5`, distanza in metri e pulsante **"[Vai]"** che mette il segnaposto brillante sulla minimappa e una leggera bussola a terra.
6. **Preset Equipaggiamento & Skin Instant ("Armadio / Wardrobe"):**
   - Switch rapido PvE vs PvP (con cooldown fuori combattimento 10s) e anteprima 3D live prima di forgiare/comprare skin.
7. **Party Finder & Annunci Clickabili:**
   - Bacheca gruppi per Boss/Dungeon (*"Torre Demoni +1 Cura"* -> click per chiedere invito instantaneo senza spammare chat globale).

---

## 9. Architettura Tecnica Integrata: Godot 4 + Node.js

### 9.1 Ponte con l'Esistente (`TeamAgent` Codebase)
Oggi nel progetto convivono due anime già funzionanti e testate:
- **Client Vertical Slice (`game_client/src/`):** Estetica remastered con `ProceduralTerrain`, `OrientalArchitectureBuilder`, `PlayerController3D`, `EnemyAI`, `MetinStone`, `MetinHUD`, `InventoryPanelUI` (`5×9`), `BlacksmithModalUI`, `DataManager` (JSON in `res://data/`).
- **Backend Autoritativo Node.js (`game_server/server.js`):** WebSocket nativo (`NativeWebSocketServer` porta `8080` + `/health`), `CombatSystem`, `WorldSpawner`, `BlacksmithEngine`, `Dungeon`, `GameDatabase` (`game_state.json`), 38 Opcode (`C2S_LOGIN` .. `S2C_SELL_RESULT`) collegati a `game_client/scripts/NetworkManager.gd`.

Per scalare all'MMORPG completo **Lv. 1–150 con Mondi Multipli, Abisso e Mondo Dinamico**, non buttiamo via nulla: **unifichiamo i contratti** trasformando gli Autoload di `game_client/src/autoload/` in client locali che delegano allo stesso `NetworkAdapter` quando online, mentre il server Node.js evolve da singolo processo in-memory a **Cluster Modulare a Zone**.

### 9.2 Topologia Architetturale Target (Mermaid)

```mermaid
flowchart LR
    subgraph GodotClient["Godot 4.7 Client (res://src/)"]
        PC["PlayerController3D & Camera"] -->|"Intents (Move/Tab/Attack/Skill)"| NET["NetworkSession (WebSocket)"]
        UI["MetinHUD / Inventory5x9 / Market / AbyssUI"] <-->|"Signals"| AUTOLOADS["Autoload State (Game/Inv/Combat/WorldState)"]
        NET <--> AUTOLOADS
        TERRAIN["Zone Scene / Terrain / VFX Pools"] <-->|"Snapshots & AoI Entities"| NET
    end

    subgraph NodeGateway["Node.js Gateway & Auth (Port 8080)"]
        AUTH["Auth / JWT / Session Lock"]
        BROKER["Cluster Router (Region & Instance Switching)"]
    end

    subgraph ZoneWorkers["Node.js Zone Workers (20 Hz Tick)"]
        Z1["Zone: Villo 1 & Solaris"]
        Z2["Zone: Deserto & Bosco"]
        Z3["Zone: Abisso Tre Corone (Battlefield 45m)"]
        ZI["Instance Workers (Torri / Raid Boss)"]
    end

    subgraph Persistence["Dati & Stato Mondo Dinamico"]
        PG[("PostgreSQL (o SQLite in Dev)\nAccount, PG, Inventari 5x9, Mercato, Clan")]
        REDIS[("Redis Pub/Sub & Cache\nChat Regno, Aste, Corruption Index, Buff Fazione")]
    end

    NET <-->|"WSS / JSON o MessagePack"| AUTH
    AUTH <--> BROKER
    BROKER <--> Z1 & Z2 & Z3 & ZI
    Z1 & Z2 & Z3 & ZI <--> REDIS
    Z1 & Z2 & Z3 & ZI <--> PG
```

### 9.3 Divisione Autoritativa & Sicurezza (Server-Authoritative Rules)
| Dominio | Cosa Calcola il Client (Godot) | Cosa Valida e Decide il Server (Node.js) |
|---|---|---|
| **Movimento & Mount** | Input WASD/Click-to-Move fluido + predizione locale + collisione `CharacterBody3D` su terrain/ponti. | Bucket anti-teleport & speed ceiling (`7.5 m/s` piedi, `11–12.5 m/s` mount, già presente in `constants.js`), bounds/safe-zone e posizione AoI broadcastata a 20 Hz. |
| **Combattimento & Skill** | Animazione immediata fendente/VFX + target lock grafico + proiezione barra cooldown. | **Esclusiva sul Server:** raggio reale, cooldown timestamp, consumo MP, calcolo `RawDmg/Crit/Pierce`, knockback, death, EXP e aggro mob. Client riceve solo l'esito (`S2C_COMBAT_ACTION`). |
| **Loot, Inventario & Fabbro** | Render griglia `5×9` con icone, drag/move locale reattivo, preview incudine. | Convalida ownership drop 15s (`LOOT_OWNER_MS`), matrice occupazione `5×9`, RNG crittografico del Fabbro +0..+9, salvataggio transazionale DB (**mai fidarsi del client su HP, Yang o RNG upgrade**). |
| **Mondo Dinamico & Abisso** | Cambio nebbia/luce shader locale al variare di `corruption_pct`, rendering stendardi fazione sugli avamposti. | Calcolo `corruption_pct` per zona ogni 5s, cattura nodi Battlefield, spawning Carovane/Boss invasori e sync via `S2C_WORLD_STATE`. |

### 9.4 Evoluzione Database & Rete
1. **Fase Sviluppo / Prototipo (Oggi -> Step 6):** SQLite (`better-sqlite3` — nota: in `game_server/` esiste già un primo `metin_game.db`, mentre `database.js` usa JSON atomico) per zero dipendenze esterne con transazioni ACID su mercato, scambi e fabbro!
2. **Fase Produzione / Scalata (Step 7+):** Migrazione dello stesso Repository Layer a **PostgreSQL** (`accounts`, `characters`, `inventory_items`, `equipment`, `clans`, `clan_members`, `market_listings`, `world_state_regions`, `abyss_seasons`) + **Redis** per chat cross-zona, lock sessione unica e stato live dell'Abisso.
3. **Area of Interest (AoI) Grid (`25×25m` Spatial Hash):** Invece di fare broadcast di tutti gli 80 mob e 100 player a tutti i socket (O(N²)), ogni `ZoneWorker` divide la mappa in celle `25×25m` e invia aggiornamenti `S2C_ENTITY_MOVE` solo ai giocatori nelle `3×3` celle attorno a sé -> regge centinaia di player in Abisso mantenendo la banda minima!

---

## 10. Roadmap Operativa a Step per Lavorare con un LLM

Questa roadmap parte **esattamente dallo stato verificato attuale del progetto** (`VerticalSlice.tscn` AAA + `game_server/server.js`) e guida passo passo l'evoluzione fino all'MMORPG completo.

---

### STEP 1 — Unificazione Dati Master & Curva 1–150 Condivisa (`Shared Data Contract`)
- **Obiettivo:** Avere un'unica fonte di verità JSON/schema condivisa tra `game_client/data/` e `game_server/data/` con supporto alla doppia curva XP `1–50` / `51–150`, tutte e 4 le classi (+ 8 specializzazioni) e stat/item tier completi.
- **Cosa implementare:**
  - Estendere `game_client/data/{items,mobs,skills,upgrade_table}.json` + creare `game_client/data/progression_150.json` e `races_classes.json`.
  - Creare un symlink/sync o loader diretto in `game_server/src/shared_data.js` che legga gli stessi JSON, aggiornando `CombatSystem` (mitigazione $\frac{100}{100+\text{DEF}}$) e curva XP `1..150`.
- **Definition of Done (DoD):** `pytest` + `test_backend.js` verdi con nuovi test unitari su XP Lv. 1, 50, 51, 100, 150, Pity Fabbro e calcolo danno a entrambi i tier.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 1 di `game_client/docs/MASTER_GDD_ARCHITECTURE_ROADMAP.md`: implementa la curva XP 1–150 e la formula di mitigazione percentuale in `CombatManager.gd` e `game_server/src/combat.js`, crea `shared/progression_150.json` e `classes.json` condivisi tra client e server, e aggiungi i test di regressione automatici in `tests/` e `game_server/test_backend.js`."*

---

### STEP 2 — Sostituzione Persistenza JSON con SQLite ACID & Account Auth (`/login`, Multi-PG)
- **Obiettivo:** Passare da `game_state.json` a un database relazionale transazionale (`SQLite`) con registrazione/login sicuri e selezione personaggio (fino a 4 PG per account + scelta Fazione/Impero).
- **Cosa implementare:**
  - Nuovo `game_server/src/db_sqlite.js` con tabelle `accounts`, `characters`, `inventory_items` (`grid_x/y/w/h`, `upgrade_level`, `sockets`, `bonuses_json`), `equipment`.
  - Password hashing (`scrypt` nativo Node `crypto`), session token, **Schermata Login & Creazione Personaggio** in Godot (`res://scenes/LoginScreen.tscn`) con selezione Razza/Fazione (Solis / Aurelia / Celadon).
- **Definition of Done (DoD):** Riavviando `server.js`, due client possono registrarsi, creare PG di fazioni diverse, riloggarsi e ritrovare intatti posizione, XP, Yang e inventario `5×9` con transazioni atomiche verificate da test automatici.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 2 della Roadmap: crea lo layer SQLite transazionale in `game_server/src/db_sqlite.js` per account, personaggi (fazione, classe) e inventario multi-cella `5x9`; implementa `C2S_AUTH` e la scena Godot `LoginCharacterSelect.tscn` rispettando tutte le regole di `tests/test_gdscript_static.py`."*

---

### STEP 3 — Unificazione Client Vertical Slice AAA con Backend WebSocket (`OnlineModeAdapter`)
- **Obiettivo:** Collegare l'eccellente UI/3D/World della nostra `VerticalSlice.tscn` (`PlayerController3D`, `MetinHUD`, `InventoryPanelUI`, `BlacksmithModalUI`, `MinimapWidgetUI`) al server Node.js tramite un `NetworkSession` pulito, mantenendo opzione offline di test.
- **Cosa implementare:**
  - Autoload/bridge `OnlineSyncBridge.gd` in `game_client/src/autoload/` che sincronizza `S2C_LOGIN_RESPONSE`, `S2C_ENTITY_SPAWN/DESPAWN/MOVE`, `S2C_COMBAT_ACTION`, `S2C_INVENTORY_UPDATE`, `S2C_UPGRADE_RESULT` verso `GameManager`, `InventoryManager` e `CombatManager`.
  - Rendering remoto di **altri giocatori in 3D** con `PlayerAvatarBuilder`, armatura/arma aggiornata live, shader `+7..+9` e animazione di attacco/corsa interpolata.
- **Definition of Done (DoD):** Avviando `node game_server/server.js` e due istanze di `VerticalSlice.tscn` (o 1 Godot + `mock_client.js`), entrambi si vedono muovere, attaccano i mob e vedono la barra HP del target e i drop sincronizzati dal server.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 3 della Roadmap: crea `NetworkSession.gd` e `RemotePlayerEntity.gd` in `game_client/src/` collegando `PlayerController3D.gd`, `InventoryManager.gd` e `MetinHUD.gd` agli opcode WebSocket di `game_server/server.js`, senza rompere la compatibilità dei test esistenti."*

---

### STEP 4 — Spatial Grid AoI (Area of Interest) & Pooling VFX / UI di Massa
- **Obiettivo:** Preparare server e client a decine/centinaia di entità simultanee a 60 FPS e banda di rete minima.
- **Cosa implementare:**
  - Server: `SpatialGrid.js` (`celle 25×25m`) per inviare spawn/despawn/move e pacchetti combat SOLO ai giocatori vicini.
  - Client: Object pooling per `FloatingDamageText`, `CombatVFXBuilder` (`SlashRibbon` / `HitSparks`) e `RemotePlayer` LOD (riduzione shadows/animazioni oltre i `38m`).
- **Definition of Done (DoD):** Stress test Node.js con `50 bot` + `100 mob` mantiene tick server `< 15ms` (su `50ms` budget a 20 Hz) e riduce di `>70%` i pacchetti inviati rispetto al broadcast globale.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 4 della Roadmap: implementa `game_server/src/spatial_grid.js` (AoI 25x25m) su tutti i broadcast movimento/combattimento in `server.js` e crea `VFXPool.gd` in `game_client/src/combat/` con test di benchmark automatizzato."*

---

### STEP 5 — Architettura Multi-Zona, Portali di Mondo & Cavalcature Terrestri
- **Obiettivo:** Espandere il singolo campo `200×200m` in **Mondi multipli istanziati** sul server (`ZoneWorker` / `ZoneManager`) con Portali dimensionali in 3D (`Image #7`) + Sistema completo di **Cavalcature Terrestri & Combattimento da Sella** (senza volo).
- **Cosa implementare:**
  - Server: `ZoneManager.js` che gestisce almeno 3 zone distinte (`villo_solaris`, `deserto_lame`, `bosco_ferro`), trasferimento portali (`C2S_USE_PORTAL`), flag `mount_id` su `PlayerEntity` con velocità e buff autoritativi.
  - Client: Portali animati 3D in `VillagePrototypeWorld`, modelli/rig cavalcature (`Cavallo`, `Orso Corazzato`, `Draco Terrestre Strider`) e posa in sella + animazione cleave 360° da cavallo.
- **Definition of Done (DoD):** Un giocatore attraversa il Portale Sud/Est, cambia zona caricando il bioma *Deserto delle Lame* con nuovi mob Lv. 31–55, evoca la cavalcatura con `F4`/`Ctrl+G` e combatte da sella aumentando correttamente raggio cleave e velocità.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 5 della Roadmap: implementa `ZoneManager.js` multi-mappa sul server Node.js, la generazione scena del bioma Deserto (`Lv. 31-55`) con Portale in Godot, e il sistema Mount Terrestre con velocità e attacco da sella."*

---

### STEP 6 — Classi & Specializzazioni Complete (Guerriero, Sura, Ninja, Shamano)
- **Obiettivo:** Rendere giocabili tutte e **4 le razze/archetipi** con 8 specializzazioni sbloccabili a Lv. 15, animazioni distinte e risorse/skill dedicate (`Arco ranged`, `Pugnali veloci`, `Campana/Ventaglio AoE+Cure`, `Lama Magica`).
- **Cosa implementare:**
  - Server: Validazione target ranged (proiettili tab-target con tempo di volo logico + line-of-sight semplice), skill cure su alleati del party, buff condivisi (*Aiuto del Drago*, *Benedizione*).
  - Client: Proiettili VFX (`Freccia Infuocata`, `Pietra Oscura`), kit visivi armi/armature differenziati in `PlayerAvatarBuilder.gd`, Quest/Finestra scelta Specializzazione al Livello 15.
- **Definition of Done (DoD):** Test backend e UI confermano creazione e casting di tutte le classi (Melee fisico, Assassino critico, Arciere ranged, Sura lifesteal, Shamano curatore/buffer) con effetti distinti.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 6 della Roadmap: implementa le meccaniche ranged/magic/heal su `game_server/src/skills.js`, i proiettili VFX in Godot (`ProjectileVFX.gd`) e la scelta Specializzazione Lv. 15 su `MetinHUD.gd`."*

---

### STEP 7 — Sistema Quality of Life (QoL): Filtro Auto-Loot, Ordina Zaino, Teleport & Mercato Offline
- **Obiettivo:** Implementare gli strumenti QoL chiave che rendono il grind fluido e moderno.
- **Cosa implementare:**
  - `InventoryPanelUI`: bottone **Ordina & Impila** (`C2S_SORT_INVENTORY`), tooltip comparativo con item equipaggiato (`Shift`), 2 pagine zaino.
  - **Filtro Auto-Loot** client/server (`auto_loot_filter`: Yang, Rarità >= Uncommon, Materiali/Libri).
  - **Banditore del Mercato Asincrono (`MarketEngine.js`):** Compra/Vendi tra giocatori offline con ricerca, filtro categoria/livello e tassa 5% salvata su DB.
- **Definition of Done (DoD):** Un giocatore mette un item in vendita, disconnette; un secondo giocatore lo cerca nel Mercato e lo acquista; al rientro del primo giocatore gli Yang accreditati sono disponibili su DB (tutto verificato da test integrazione Node).
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 7 della Roadmap: crea `game_server/src/market.js` (mercato offline persistente con ricerca e tasse), l'ordinamento inventario autoritativo + filtro Auto-Loot e la relativa finestra UI in stile met1n2 Remastered in `game_client/src/ui/MarketModalUI.gd`."*

---

### STEP 8 — Quest Principali, Quest Secondarie (Biologo & Bacheca) + Tracker HUD
- **Obiettivo:** Dare direzione chiara alla scalata Lv. 1–150 con quest narrative, Bacheca Contratti e Missioni Permanenti del Biologo.
- **Cosa implementare:**
  - `quests.json` + `QuestEngine.js` autoritativo (stati: `available`, `active`, `ready_to_turn_in`, `completed`, timer giornalieri Biologo e reward permanenti su personaggio).
  - `QuestTrackerUI.gd` compatto sotto la minimappa (`Image #10`, `#14`) con contatori live (`4/10 Lupi`), distanza in metri e pin automatico sulla `MinimapWidgetUI`.
- **Definition of Done (DoD):** Ciclo completo accetta quest -> uccidi mob/spacca Metin -> tracker aggiorna in tempo reale -> consegna -> statistica permanente Biologo aggiunta al profilo PG su DB.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 8 della Roadmap: implementa `quests.json`, `game_server/src/quests.js` (quest storia, contratti bounty e missioni Biologo con bonus permanenti) e `QuestTrackerUI.gd` ancorato sotto la minimappa."*

---

### STEP 9 — Mondo Dinamico: Indice Corruzione, Boss Invasori & Carovane
- **Obiettivo:** Far sì che il mondo reagisca attivamente ai giocatori in tempo reale.
- **Cosa implementare:**
  - `WorldStateEngine.js`: calcolo continuo `corruption_pct (0..100%)` per zona in base alle Metin attive; al 75%+ spawna automaticamente il Boss Invasore e trasmette evento `S2C_WORLD_STATE`.
  - Godot `ProceduralTerrain` / `WorldEnvironment`: interpola gradualmente tinta del cielo, densità fog e intensità particelle ambientali della regione in base al pacchetto `corruption_pct`.
  - Evento automatico **Carovana Commerciale** con scorta NPC lungo la strada principale.
- **Definition of Done (DoD):** Test server simula accumulo Metin -> verifica passaggio regione a `Crisi` + spawn Boss Invasore -> distruzione Boss resetta corruzione -> client aggiorna atmosfera visiva senza scatti.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 9 della Roadmap: crea `game_server/src/world_state.js` con Indice di Corruzione dinamico per zona, spawn automatico Boss Invasore ed evento Carovana, e collega i cambiamenti atmosferici live in `ProceduralTerrain.gd`."*

---

### STEP 10 — Dungeon a Piani, World Boss Drago Rosso & Raid con Telegraph 3D
- **Obiettivo:** Introdurre l'endgame PvE spettacolare (`Image #2`, `#8`, `#11`).
- **Cosa implementare:**
  - Boss AI avanzata (`BossMechanicController.js` + Telegraph Decal 3D in Godot): coni di fuoco, cerchi meteora, spawn adds curanti, fasi enrage.
  - Espansione `DemonTowerInstance` a 6 sale cronometrate con classifica velocità & loot garantito di squadra.
  - World Boss **Drago Rosso (`Lv. 75`)** nel *Deserto delle Lame* e **Sovrano Astrale (`Lv. 145`)**.
- **Definition of Done (DoD):** I telegraph boss mostrano correttamente l'area rossa a terra per `2.8s`, chi esce dal cerchio evita il colpo critico sul server, e l'uccisione distribuisce il loot per soglia partecipazione + cassa individuale.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 10 della Roadmap: implementa meccaniche Boss telegrafate lato server (`TelegraphAttack`), decal/mesh d'avviso al suolo in Godot (`BossTelegraphVFX.gd`), il World Boss Drago Rosso Lv. 75 e la Torre a 6 piani con punteggio finale."*

---

### STEP 11 — Sistema Clan, Guerra D'Abisso ("Aion Abyss + Battlefield Corsa") & Economia Territoriale
- **Obiettivo:** Implementare il cuore competitivo endgame (3 Fazioni, Clan, Guerra a Corsa/Cattura Obiettivi — **zero volo libero**).
- **Cosa implementare:**
  - DB + `ClanEngine.js`: creazione Clan, ranghi, banca Clan Yang, log guerre, alleanze.
  - Mappa speciale **L'Abisso delle Tre Corone (`AbyssBattlefieldManager.js`)**: ciclo 45 minuti a 3 fasi (Corsa ai 5 nodi + Carovane + Colosso Centrale), punteggi fazione live su HUD superiore, Arieti/Torrette terrestri, buff server 2 ore + accesso al **Dungeon dei Vincitori**.
- **Definition of Done (DoD):** Simulazione end-to-end Node.js con 3 fazioni verifica cattura nodi, tick punteggio Battlefield, spawn Colosso finale, vittoria fazione e attivazione effettiva buff `+15% EXP / +10% Drop` sulle altre zone.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 11 della Roadmap: costruisci `game_server/src/clan.js` e `game_server/src/abyss_battlefield.js` per la guerra tra le 3 fazioni con cattura torri, carovane e punteggio Battlefield senza volo, più la mappa dedicata e l'HUD di punteggio guerra in Godot."*

---

### STEP 12 — Wardrobe Estetica, Skin Shop Premium & Pipeline Asset `.glb` Esterni
- **Obiettivo:** Abilitare la personalizzazione visiva massiccia (armature spettacolari, trasmutazioni, skin costumi, skin cavalcature) e importazione snella dei modelli 3D definitivi realizzati in Blender.
- **Cosa implementare:**
  - Sistema `Wardrobe / Costume Slot` separato dalle statistiche reali su DB e client (`AvatarEquipmentController.gd`) così lo shop vende **skin ed effetti aura scenografici** senza rompere il bilanciamento.
  - Pipeline importazione `.glb` standardizzata (`AnimationLibrary` condivisa su `Skeleton3D` umanoide + `AttachmentSocket` per armi e spallacci).
  - Finestra Shop + Dressing Room 3D interattiva (`SubViewport` rotabile per provare le skin sull'eroe).
- **Definition of Done (DoD):** Equipaggiare una Skin Premium sostituisce visivamente il modello/materiale dell'armatura/arma mantenendo inalterati i bonus difensivi/offensivi reali del pezzo sottostante.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 12 della Roadmap: implementa gli slot cosmetici Wardrobe separati in `InventoryManager`/`db_sqlite.js`, `SubViewport` Dressing Room per anteprima 3D delle skin in Godot, e la guida di rigging `Skeleton3D` per sostituire i mesh procedurali con modelli `.glb` di Blender."*

---

### STEP 13 — Hardening Produzione: Migrazione PostgreSQL + Redis, Audio Foley, Profiling & Release Beta
- **Obiettivo:** Consolidare infrastruttura multiplayer reale, feedback sonoro e prestazioni.
- **Cosa implementare:**
  - Repository adapter PostgreSQL + Redis Pub/Sub per multi-process `ZoneWorker` horizontal scaling + Docker Compose pronto all'uso (`game_server/docker-compose.yml` già abbozzato!).
  - Audio manager dinamico in Godot: fendenti metallici, fragore rocce Metin, ruggito Boss, musica orchestrale orientale adattiva Villaggio vs Campo vs Abisso.
  - Profiling 100+ client simulati + pulizia build Windows/Linux.
- **Definition of Done (DoD):** `docker compose up` avvia Auth, 3 Zone Workers, Redis e PostgreSQL con zero perdita dati sotto carico di 100 client simulati e client Godot exportabile a `>= 60 FPS` medi.
- **Prompt consigliato per il prossimo step:**
  > *"Esegui lo STEP 13 della Roadmap: aggiungi il layer PostgreSQL + Redis Pub/Sub per multi-process Zone Workers in `game_server/`, aggiorna `docker-compose.yml`, implementa `AudioManager.gd` per combattimento/ambientazione ed esegui lo stress-test da 100 bot."*

---

## Riepilogo Stato Attuale (Verificato su questo Workspace)
- ✅ Client Vertical Slice AAA funzionante (`res://scenes/VerticalSlice.tscn` impostato come scena principale in `game_client/project.godot`), con terreno PBR scolpito, acqua, erba animata al vento, Villaggio Hanok, 32 icone RPG dipinte, Paperdoll, Minimappa circolare, Sfere Vetrose HP/MP e Fabbro `+0..+9`.
- ✅ Backend Node.js autoritativo funzionante (`game_server/server.js`) con tutti i test di integrazione (`node game_server/test_backend.js`) e suite Python `pytest` (`35/35 passed`) verdi.
- ➡️ **Prossima Azione Consigliata:** Avviare direttamente lo **STEP 1** (Unificazione Dati `1–150` tra Godot e Node.js) oppure indicare eventuali modifiche di lore, classi o numeri prima di iniziare il codice!
