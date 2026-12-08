# Art Bible — Estetica Dark-Fantasy Orientale (Godot 4.x)

**Riferimento Stilistico:** Estetica classica Korean Action-MMORPG anni 2005–2010 (*met1n2*, *Silkroad*, *Lineage II*) aggiornata al rendering PBR pulito di **Godot 4.x** (Tonemapping ACES, SSAO, Glow selettivo, nebbia atmosferica calda).

---

## 1. Direzione Artistica & Palette Colori

Il contrasto emotivo del mondo nasce dalla contrapposizione tra il **calore imperiale dei Villaggi** (legno di cedro, lanterne rosse, tetti a pagoda, luce dorata del tardo pomeriggio) e la **corruzione vulcanica/eterea** irradiata dalle Rocce Metin.

### 1.1 Palette Villaggio 1 (Calda, Accogliente, Imperiale)
| Ruolo | Nome | Hex | RGB (0–1) | Utilizzo |
|---|---|---|---|---|
| Primario Terreno | Erba Oliva Dorata | `#5B6B3A` | `(0.36, 0.42, 0.23)` | Prati e campi di caccia Lv.1–10 |
| Sentieri | Terra Battuta Ocra | `#7F684A` | `(0.50, 0.41, 0.29)` | Strade cardinali e piazza sterrata |
| Lastricato | Pietra Imperiale | `#8F8068` | `(0.56, 0.50, 0.41)` | Piazza ottagonale e ponti ad arco |
| Architettura | Intonaco Hanok | `#D6C7A8` | `(0.84, 0.78, 0.66)` | Pareti pagode con griglie lignee |
| Accento Imperiale | Lacca Cremisi | `#9E211C` | `(0.62, 0.13, 0.11)` | Pilastri, Torii, lanterne, mantello |
| Tetti | Tegola Ardesia | `#2E3847` | `(0.18, 0.22, 0.28)` | Tetti curvi a pagoda |
| Accento Oro | Bronzo Anticato | `#D9AD3D` | `(0.85, 0.68, 0.24)` | Rifiniture armature, UI, fregi |

### 1.2 Palette Terre Corrotte & Rocce Metin (Oscura, Incandescente, Ostile)
| Ruolo | Nome | Hex | RGB (0–1) | Utilizzo |
|---|---|---|---|---|
| Basalto Metin | Ossidiana Bruciata | `#1C171A` | `(0.11, 0.09, 0.10)` | Corpo roccia Metin e crateri |
| Magma Attivo | Brace Lavica | `#FF4714` | `(1.00, 0.28, 0.08)` | Vene pulsanti delle Rocce Metin |
| Corruzione Nord | Aether Viola | `#8C2EE0` | `(0.55, 0.18, 0.88)` | Fenditure, obelischi e terre Lv.36+ |
| Bosco Autunnale | Acero Cremisi | `#B83821` | `(0.72, 0.22, 0.13)` | Bioma Est (Bosco delle Fiere) |
| Nebbia Orizzonte | Foschia Tramonto | `#C7AD8F` | `(0.78, 0.68, 0.56)` | Fog esponenziale per profondità |

---

## 2. Specifiche Tecniche 3D & Animazioni

### 2.1 Budget Poligonale & Scala (`1 unità Godot = 1 metro`)
- **Personaggi Giocabili:** Altezza `1.85m`, budget `4.000 – 8.000` triangoli (vertical slice procedurale/low-poly pulito), 1 materiale principale PBR + 1 materiale emissivo per lama/aura.
- **Mob Standard (Lupi, Cinghiali, Orchi):** `1.500 – 3.500` triangoli, silhouette leggibile dall'alto (angolo telecamera `30°–45°`).
- **Rocce Metin:** Diametro `2.8m`, altezza `3.4m`, cratere d'impatto separato con anello lavico fessurato.
- **Edifici (Pagode / Fabbro / Torii):** `2.000 – 5.000` triangoli, texture tileabili PBR (`albedo`, `roughness`, `normal`).

### 2.2 Set Minimo Animazioni (Vertical Slice)
- **Player:** `Idle`, `Run` (ciclo fluido sincronizzato alla velocità reale), `Attack_1`, `Attack_2`, `Attack_3`, `Attack_4_Finisher`, `Skill_Spin`, `Skill_Buff`, `HitReact`, `Death`.
- **Mob:** `Idle`, `Chase`, `Attack`, `HitFlash`, `KnockbackSlide`, `DeathDissolve`.

---

## 3. Specifiche Shader & VFX Tecnici (Godot 4 `ShaderMaterial`)

### 3.1 Shader Armi Potenziate (`res://assets/shaders/weapon_upgrade_aura.gdshader`)
Riproduce l'iconico bagliore progressivo di met1n2 sui livelli `+7`, `+8`, `+9`:
- **Uniformi:** `int upgrade_level` (`0..9`), `vec4 aura_color`, `float pulse_speed`, `float fresnel_power`, `float scroll_speed`.
- **Effetto per tier:**
  - `+0 .. +6`: solo specular/metallic pulito (`emission = 0`).
  - **`+7`**: Fresnel blu-azzurro morbido lungo il filo della lama (`#38B6FF`).
  - **`+8`**: Fresnel viola-magenta + scorrimento UV di energia (`#B84DFF`).
  - **`+9`**: Fresnel oro-fiamma pulsante (`#FFB82E`) + `GPUParticles3D` di scintille ascendenti lungo la lama.

### 3.2 Shader Roccia Metin (`res://assets/shaders/metin_magma_rock.gdshader`)
- **Uniformi:** `float hp_ratio` (`1.0 → 0.0`), `vec4 crack_color`, `float pulse_freq`.
- **Logica:** Noise 3D/UV che crea venature incandescenti nere/magma; al calare di `hp_ratio` aumenta la frequenza di pulsazione e l'intensità emissiva (segnale visivo immediato prima dell'ondata).

### 3.3 VFX Combattimento
- **Slash Trail / Arco Fendente:** Mesh ad arco semitrasparente con fade-out rapido (`0.20s`), colore oro sui colpi normali e arancio-fuoco sul 4° colpo con knockback.
- **Floating Combat Text 3D:** `Label3D` billboard senza depth-test: bianco/oro (`Normale`), rosso grande (`CRIT! x2`), ciano (`TRAF!`).

---

## 4. Specifiche UI / HUD Classica Stile met1n2

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ [Ping/Stato]            [ TARGET BAR: Lv.5 Roccia Metin ]   ╭─────────╮ │
│                                                             │ MINIMAP │ │
│                                                             │ (Radar) │ │
│                                                             ╰─────────╯ │
│                                                             [Pos|Mappa] │
│                                                                         │
│                                                           ┌───────────┐ │
│                                                           │INVENTARIO │ │
│                                                           │  Griglia  │ │
│                                                           │  5 x 9    │ │
│ ┌──────────────────────┐                                  │ (1x1/1x2/ │ │
│ │ Chat Globale / Log   │                                  │    1x3)   │ │
│ └──────────────────────┘                                  └───────────┘ │
│ ┌────────────────────┐ ┌─────────────────────────────────┐ ┌──────────┐ │
│ │[HP ████][MP ████]  │ │ [1][2][3][4] | [F1][F2][F3][F4] │ │ [I][M][C]│ │
│ │ ● ● ● ● (4 Sfere   │ │   Skill      |  Pozioni / Quick │ │  Yang    │ │
│ │          EXP 25%)  │ └─────────────────────────────────┘ └──────────┘ │
│ └────────────────────┘                                                  │
└─────────────────────────────────────────────────────────────────────────┘
```

### Dettagli Visivi UI (`StyleBoxFlat` + Cornici Bronzo)
- **Sfondo Pannelli:** Mogano-ossidiana semitrasparente `#17100AE8`, bordo doppio bronzo-oro `#C2943D` (spessore `2px`, angoli `4px`).
- **Angolo In Basso a Sinistra (Status Block):**
  - Barra **HP** rosso cremisi brillante (`#D61A1F`) e barra **MP** blu zaffiro (`#1F61EB`) con testo numerico `cur/max` al passaggio del mouse;
  - **4 Sfere EXP dorate** (`25%` ciascuna) con riempimento radiale dorato e riflesso speculare;
  - Badge Livello dorato (`Lv. X`).
- **Barra Centrale Inferiore (Quickbar met1n2):**
  - **Slot `1–4`:** 4 abilità attive con overlay cooldown e costo MP;
  - **Slot `F1–F4`:** Slot rapidi assegnabili (Pozione Rossa HP, Pozione Blu MP, Mantello / Buff, Cavallo / Utility).
- **Inventario a Griglia (`5 colonne × 9 righe` = 45 celle):**
  - Supporta oggetti multi-cella (`1×1` pozioni/pietre/gioielli, `1×2` spade/armature leggere, `1×3` spadoni/armature pesanti) con highlight verde/rosso durante il drag & drop e tooltip dettagliato (stats, livello upgrade `+X`, valore Yang).

---

## 5. Riferimento Prompt Asset Esterni
I prompt completi per generare/commissionare asset 3D, icone 2D e texture esterne sono raccolti in [`res://docs/art_bible/asset_prompts.md`](art_bible/asset_prompts.md).
