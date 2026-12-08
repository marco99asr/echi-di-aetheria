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
