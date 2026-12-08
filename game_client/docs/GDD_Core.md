# GDD Core — Action-MMORPG 3D Orientale (Vertical Slice Godot 4.x)

**Progetto:** *Echi di Aetheria — Vertical Slice met1n2-Style*  
**Engine:** Godot 4.x (GDScript, Forward+ / Compatibility)  
**Genere:** Action-Hybrid MMORPG 3D Dark-Fantasy Orientale  
**Versione Documento:** 1.0 (Milestone 1)

---

## 1. Visione & Core Gameplay Loop

Il gioco riproduce il ritmo ipnotico e ad alto impatto tattile di **met1n2**: grandi gruppi di nemici falciati con combo melee ad arco (*mobbing*), progressione basata sul rischio/ricompensa della Forgia (+0 → +9) e assedi dinamici alle **Rocce Metin** cadute dal cielo.

```text
┌─────────────────────────────────────────────────────────────────────────┐
│                             CORE LOOP                                   │
├─────────────────────────────────────────────────────────────────────────┤
│  1. Esplorazione & Farm Mob (Villaggio -> Prateria -> Terre Corrotte)   │
│         │                                                               │
│         ▼                                                               │
│  2. Bottino Fisico a Terra (Yang, Pozioni, Libri Abilità, Pietre, Gear) │
│         │                                                               │
│         ▼                                                               │
│  3. Ritorno al Villaggio -> Inventario a Griglia + Fabbro (+0 .. +9)    │
│     (Scelta rischio/ricompensa: successo = power spike + aura VFX,      │
│      fallimento = rottura o perdita materiale)                          │
│         │                                                               │
│         ▼                                                               │
│  4. Assedio Rocce Metin (Soglie HP 75% / 50% / 25% -> Ondate Guardiani) │
│     -> Drop Rari (Libri Abilità, Pietre Spirituali, Armi rare)          │
│         │                                                               │
│         └──────────────► Progressione Livello & Zone Superiori ─────────┘
└─────────────────────────────────────────────────────────────────────────┘
```

### Pilastri del Gameplay
1. **Sensazione di Impatto (Game Feel):** Ogni 4° colpo della combo base lancia i nemici indietro (*knockback*) interrompendo brevemente la loro offensiva — tecnica fondamentale per gestire 6–10 mob contemporaneamente (*mob-train*).
2. **Economia Circolare & Rischio:** Ogni mob droppa **Yang** (valuta) e item vendibili o materiali di upgrade. Il Fabbro è un sink naturale di Yang e oggetti che rende memorabile ogni `+7 / +8 / +9`.
3. **Assedio alle Rocce Metin:** Obiettivi open-world con barre HP elevate che evocano ondate progressive; richiedono gestione di pozioni HP/MP, posizionamento e uso oculato dei cooldown.

---

## 2. Classi Giocabili & Statistiche Base

Il sistema usa **4 statistiche primarie** distribuibili ad ogni aumento di livello (**+3 punti status per livello**, cap base `90` per statistica):

- **VIT (Vitalità):** Aumenta HP massimi, Difesa fisica e Rigenerazione HP.
- **INT (Intelligenza):** Aumenta MP massimi, Potenza Magica, Difesa Magica e efficacia skill arcane.
- **STR (Forza):** Aumenta Attacco Fisico base e danno delle abilità corpo a corpo.
- **DEX (Destrezza):** Aumenta Evasione, Velocità d'Attacco secondaria, probabilità Critico e danno abilità agili/a distanza.

### 2.1 Archetipi e Valori Base (Livello 1)

| Classe | Ruolo / Stile | VIT | INT | STR | DEX | HP Base | MP Base | Armi Principali |
|---|---|---:|---:|---:|---:|---:|---:|---|
| **Guerriero** | Bruiser / Mobber frontale (Spada / Spadone) | 4 | 3 | 6 | 3 | 760 | 220 | Spada (1×2), Spadone (1×3) |
| **Sura** | Lama Magica / Magia Oscura (ibrido STR+INT) | 3 | 5 | 5 | 3 | 690 | 310 | Spada Runica (1×2) |
| **Ninja** | Assassino agile / Arco (alto critico e velocità) | 3 | 3 | 4 | 6 | 660 | 240 | Pugnali (1×1), Arco (1×2) |
| **Shamano** | Incantatore & Supporto (Buff / AoE elementale) | 4 | 6 | 3 | 3 | 680 | 360 | Ventaglio (1×1), Campana (1×2) |

---

## 3. Formule Matematiche Esatte

Tutte le formule sono implementate in modo deterministico in `CombatManager` e condivise tra simulazione, UI e bilanciamento.

### 3.1 Risorse Derivate (HP / MP / EXP)
- **HP Massimi:**
  $$\text{MaxHP} = \text{BaseHP}_{\text{classe}} + (\text{Level} - 1) \times 38 + \text{VIT} \times 40 + \text{BonusHP}_{\text{equip}}$$
- **MP Massimi:**
  $$\text{MaxMP} = \text{BaseMP}_{\text{classe}} + (\text{Level} - 1) \times 18 + \text{INT} \times 20 + \text{BonusMP}_{\text{equip}}$$
- **EXP richiesta per il livello successivo:**
  $$\text{ExpRequired}(L) = \lfloor 300 \times L^{1.55} \rfloor$$

### 3.2 Attacco Fisico (`PhysATK`) & Danno Fisico
- **Potenza d'Attacco Fisica:**
  $$\text{PhysATK} = 2 \times \text{Level} + 2.0 \times \text{STR} + 0.6 \times \text{DEX} + \text{WeaponATK}_{\text{eff}} + \text{BuffATK}$$
  dove il valore effettivo dell'arma è campionato tra `[min_atk, max_atk]` scalato per il livello di upgrade $u \in [0..9]$:
  $$\text{WeaponATK}(u) = \text{BaseWeaponATK} \times (1 + 0.12 \cdot u + 0.015 \cdot u^2)$$
- **Difesa Fisica (`PhysDEF`):**
  $$\text{PhysDEF} = \text{Level} + 1.0 \times \text{VIT} + 0.35 \times \text{DEX} + \text{ArmorDEF}_{\text{eff}} + \text{BuffDEF}$$
- **Risoluzione Danno Fisico (Auto-Attack & Skill Fisiche):**
  $$\text{RawDmg} = \text{PhysATK} \times M_{\text{combo/skill}} \times U(0.95, 1.05)$$
  $$\text{Mitigated} = \max\left(1,\; \text{RawDmg} - \text{TargetDEF} \times (1 - P_{\text{pierce}})\right)$$
  - Se **Colpo Trafiggente** (`roll < PierceChance`): $P_{\text{pierce}} = 1.0$ (ignora il 100% della difesa fisica e aggiunge un bonus $+\lfloor 0.15 \cdot \text{TargetDEF} \rfloor$).
  - Se **Colpo Critico** (`roll < CritChance`): il danno mitigato viene **raddoppiato ($\times 2.0$)**.
  - **Probabilità Critico Base:** $\text{CritChance} = \min(0.65,\; 0.05 + 0.0025 \times \text{DEX} + \text{BonusCrit}_{\text{equip}})$.
  - **Probabilità Trafiggente Base:** $\text{PierceChance} = \min(0.50,\; 0.03 + \text{BonusPierce}_{\text{equip}})$.

### 3.3 Attacco Magico (`MagATK`) & Danno Magico
- **Potenza Magica:**
  $$\text{MagATK} = 2 \times \text{Level} + 2.4 \times \text{INT} + 0.4 \times \text{DEX} + \text{WeaponMagATK}(u) + \text{BuffMagATK}$$
- **Difesa Magica (`MagDEF`):**
  $$\text{MagDEF} = \text{Level} + 0.8 \times \text{INT} + 0.5 \times \text{VIT} + \text{BonusMagDEF}_{\text{equip}}$$
- **Danno Skill Magica:**
  $$\text{MagDmg} = \max\left(1,\; \text{MagATK} \times M_{\text{skill}} \times \frac{100}{100 + \text{TargetMagDEF}}\right) \times (\text{isCrit} \;?\; 2.0 : 1.0)$$

### 3.4 Velocità d'Attacco (`AttackSpeed`) & Durata Combo
- **Indice Velocità d'Attacco (base `100`, cap `180`):**
  $$\text{AttackSpeed} = \text{clamp}\left(100 + 0.35 \times \text{DEX} + \text{WeaponSpeedMod} + \text{BuffSpeed},\; 75,\; 180\right)$$
- **Intervallo effettivo tra colpi della combo:**
  $$t_{\text{hit}} = \frac{t_{\text{base}}}{\text{AttackSpeed} / 100.0}$$

---

## 4. Sistema di Combattimento Action-Hybrid

### 4.1 Auto-Attack a Combo da 4 Colpi (Cono Frontale Cleave)
Tenendo premuto `Spazio` (o click sinistro su bersaglio agganciato), il personaggio esegue una sequenza continua di **4 fendenti** che colpiscono tutti i nemici nel cono frontale (raggio `3.2m`, angolo `115°` Spada / `135°` Spadone):

| Colpo | Animazione | Moltiplicatore $M$ | Effetto Speciale | Finestra Reset Combo |
|---|---|---:|---|---|
| **Hit 1** | Fendente diagonale DX→SX | `1.00×` | Hit-stop leggero (`35ms`) | `1.1s` |
| **Hit 2** | Rovescio orizzontale SX→DX | `1.05×` | Hit-stop leggero (`35ms`) | `1.1s` |
| **Hit 3** | Affondo / taglio ascendente | `1.15×` | Hit-stop medio (`45ms`) | `1.1s` |
| **Hit 4 (Finisher)** | Fendente rotante pesante | `1.45×` | **Knockback (`3.4m`) + Mini-Stagger (`0.35s`)** | Riparte da Hit 1 |

### 4.2 4 Skill Attive (Tasti `1–4` — Vertical Slice)

| Tasto | Skill | Tipo | Costo MP | Cooldown | Scaling & Effetto |
|---|---|---|---:|---:|---|
| **`1`** | **Taglio a Tre Vie** | Combo Frontale (3 colpi rapidi) | 40 MP | 10s | `3 × 0.70× PhysATK` in cono `3.6m`, alta resa critica |
| **`2`** | **Vortice della Spada** | AoE 360° | 60 MP | 14s | `2.35× PhysATK` raggio `4.8m` + Knockback radiale `2.5m` |
| **`3`** | **Aura della Spada** | Buff Personale | 80 MP | 45s | Durata `60s`: `+45 + 0.8×STR` a `PhysATK` + aura fiammeggiante su arma |
| **`4`** | **Corpo Forte / Estasi** | Buff Difensivo / Velocità | 75 MP | 45s | Durata `60s`: `+65 PhysDEF` e resistenza stagger (o `+20 AttackSpeed`) |

---

## 5. Sistema Fabbro (Upgrade +0 → +9)

Il potenziamento si effettua dal **Fabbro** nel Villaggio (o tramite **Papiro Consacrato**, che protegge dalla rottura degradando solo di `-1`):

| Livello | Successo | Costo Yang | Materiali Richiesti | Esito Fallimento (Fabbro) | Bonus Visivo (Shader) |
|---|---:|---:|---|---|---|
| `+0 → +1` | 95% | 200 | Nessuno | Nessuna rottura (sicuro fino a `+3`) | Nessuno |
| `+1 → +2` | 90% | 400 | Nessuno | Nessuna rottura | Nessuno |
| `+2 → +3` | 85% | 800 | Nessuno | Nessuna rottura | Nessuno |
| `+3 → +4` | 75% | 1.500 | 1× Frammento di Ferro | **Distruzione oggetto** (con Papiro: `-1`) | Riflesso metallico pulito |
| `+4 → +5` | 65% | 3.000 | 2× Frammento di Ferro | **Distruzione oggetto** | Riflesso potenziato |
| `+5 → +6` | 55% | 6.000 | 1× Pelliccia di Lupo + | **Distruzione oggetto** | Lieve bagliore caldo |
| `+6 → +7` | 45% | 12.000 | 1× Perla Bianca | **Distruzione oggetto** | **Aura Blu-Azzurra (`+7`)** |
| `+7 → +8` | 35% | 25.000 | 1× Perla Blu | **Distruzione oggetto** | **Aura Viola-Cremisi (`+8`)** |
| `+8 → +9` | 25% | 50.000 | 1× Perla Rossa | **Distruzione oggetto** | **Aura Oro-Fuoco + Scintille (`+9`)** |

---

## 6. Meccanica delle Rocce Metin

Le **Rocce Metin** sono meteore vulcaniche immobili ad alta vitalità (`6.000 – 25.000 HP`) che governano l'open world:
- **Soglie di Ondata:** Al raggiungimento di **`75%`**, **`50%`** e **`25%` HP**, la roccia emette un impulso sismico + bagliore lavico e spawna **3–5 mob guardiani** già in stato `AGGRO` sull'attaccante (max 1 attivazione per soglia).
- **Drop Garantiti alla Distruzione:** Explosion loot attorno al cratere: mucchi di **Yang**, **1× Libro Abilità**, **1× Pietra Spirituale (+0..+3)** e probabilità di **Equipaggiamento** o **Papiro Consacrato**.
- **Respawn Dinamico:** Dopo `45–90s` dalla distruzione, una nuova Roccia Metin precipita in uno degli anchor point del bioma con annuncio globale in chat.
