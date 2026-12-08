# Architecture — Vertical Slice Action-MMORPG (Godot 4.x)

Questo documento definisce la struttura modulare, il pattern **Data-Driven** (JSON), i **4 Singleton/Autoload** e i contratti a segnali (*Signal-driven decoupling*) che garantiscono scalabilità dalla Vertical Slice single-player fino al multiplayer autoritativo.

---

## 1. Albero Completo delle Directory (`res://` = `game_client/`)

```text
res://
├── project.godot                      # Configurazione Godot 4, InputMap e Autoloads
├── PROGRESS.md                        # Tracker Milestone (Fasi 1–4)
├── docs/
│   ├── GDD_Core.md                    # Design, classi, formule matematiche e core loop
│   ├── Art_Bible.md                   # Palette, shader, specifiche 3D e layout UI
│   ├── Architecture.md                # Questo documento
│   └── art_bible/
│       └── asset_prompts.md           # Prompt dettagliati per asset esterni 2D/3D
├── data/                              # Database JSON Data-Driven (Fase 2)
│   ├── items.json                     # Armi, Armature, Pozioni, Libri, Pietre (con grid_w/grid_h)
│   ├── mobs.json                      # Bestiario, stats, aggro_range, loot_table
│   ├── skills.json                    # 4 skill attive per classe (MP, CD, multiplier, VFX)
│   └── upgrade_table.json             # Probabilità successo/rottura, costi Yang e materiali +0..+9
├── src/
│   ├── autoload/                      # Singleton globali (Fase 2)
│   │   ├── DataManager.gd             # Loader/cache JSON + helper query & validazione schema
│   │   ├── GameManager.gd             # Stato globale sessione, player stats, EXP/level-up, Yang
│   │   ├── InventoryManager.gd        # Griglia 5×9 multi-cella (1x1/1x2/1x3), equip, Fabbro +0..+9
│   │   └── CombatManager.gd           # Formule danno fisico/magico, crit/pierce, knockback, skill
│   ├── player/                        # Controller Player 3D (Fase 3)
│   │   ├── PlayerController3D.gd      # WASD + Click-to-Move, Camera orbitale, Combo 4-hit, Skill
│   │   └── PlayerAvatarBuilder.gd     # Mesh procedurale guerriero + slot arma con ShaderMaterial
│   ├── combat/                        # Nemici, IA & Rocce Metin (Fase 3)
│   │   ├── EnemyAI.gd                 # FSM (IDLE, PATROL, CHASE, ATTACK, KNOCKBACK, RETURN, DEAD)
│   │   ├── MetinStone.gd              # Roccia Metin con soglie 75/50/25% HP e spawn ondate
│   │   ├── LootDrop.gd                # Drop fisico a terra raccoglibile (Z / Click) con Label3D
│   │   └── FloatingDamageText.gd      # Numeri danno 3D animati (Normale / CRIT / TRAF)
│   ├── inventory/                     # Logica UI Griglia & Fabbro (Fase 2 & 4)
│   │   ├── InventoryGridData.gd       # Modello puro matrice 5×9 (placement, collision, move, stack)
│   │   └── UpgradeSystem.gd           # Motore probabilistico Fabbro (+0..+9) + Papiro Consacrato
│   ├── world/                         # Generazione Mappa & Atmosfera (Fase 4)
│   │   ├── VillagePrototypeWorld.gd   # Scena Villaggio 1 + Campo Caccia + Terreno + Spawn punti
│   │   └── ProceduralTerrain.gd       # Terreno & materiali PBR procedurali + illuminazione
│   └── ui/                            # HUD Stile met1n2 & Pannelli (Fase 4)
│       ├── MetinHUD.gd                # Orchestratore HUD (HP/MP, 4 Sfere EXP, Quickbar 1-4 / F1-F4)
│       ├── InventoryPanelUI.gd        # Griglia 5×9 interattiva con drag & drop multi-cella
│       ├── BlacksmithModalUI.gd       # Finestra Fabbro con anteprima chance, Yang e materiali
│       └── TargetFrameUI.gd           # Barra bersaglio superiore (Mob / Roccia Metin)
└── assets/
    ├── shaders/                       # ShaderMaterial Godot 4 (weapon_upgrade_aura, metin_magma)
    ├── textures/                      # Texture procedurali e mappe
    ├── models/                        # Modelli 3D (.glb)
    ├── ui/                            # Mappa mondo illustrata e icone
    └── audio/                         # SFX fendenti, critici, up riuscito/rotto
```

---

## 2. Design dei 4 Autoload (Singleton)

Ordine di inizializzazione in `project.godot`: **`DataManager` → `GameManager` → `InventoryManager` → `CombatManager`**.

### 2.1 `DataManager` (`res://src/autoload/DataManager.gd`)
- **Responsabilità:** Carica all'avvio i file JSON in `res://data/` (`items.json`, `mobs.json`, `skills.json`, `upgrade_table.json`), li indicizza in `Dictionary` tipizzati per `id` e ne verifica l'integrità (warning espliciti se mancano campi obbligatori).
- **API Principali:**
  - `get_item(item_id: String) -> Dictionary`
  - `get_mob(mob_id: String) -> Dictionary`
  - `get_skill(skill_id: String) -> Dictionary`
  - `get_skills_for_class(class_id: String) -> Array[Dictionary]`
  - `get_upgrade_rule(current_level: int) -> Dictionary`

### 2.2 `GameManager` (`res://src/autoload/GameManager.gd`)
- **Responsabilità:** Detiene lo stato autorevole del personaggio attivo nella Vertical Slice: classe (`warrior`/`sura`/`ninja`/`shaman`), livello, EXP, punti status (`VIT`, `INT`, `STR`, `DEX`), HP/MP correnti, Yang, buff attivi e statistiche derivate ricalcolate su ogni cambio equip/buff/livello.
- **Segnali Esposti:**
  - `stats_changed(stats: Dictionary)`
  - `vitals_changed(hp: int, max_hp: int, mp: int, max_mp: int)`
  - `exp_changed(exp: int, exp_required: int, level: int)`
  - `leveled_up(new_level: int, stat_points_gained: int)`
  - `yang_changed(new_yang: int)`
  - `buff_updated(buff_id: String, remaining_sec: float, bonus_data: Dictionary)`
  - `system_message(text: String, severity: String)`

### 2.3 `InventoryManager` (`res://src/autoload/InventoryManager.gd`)
- **Responsabilità:** Gestisce la **griglia 5×9 stile met1n2** (`InventoryGridData`), gli slot di equipaggiamento (`weapon`, `armor`, `helmet`, `shield`, `boots`, `necklace`, `bracelet`, `earrings`), la barra rapida `F1–F4` e l'esecuzione degli upgrade del Fabbro (`UpgradeSystem`).
- **Modello Multi-Cella (`1×1`, `1×2`, `1×3`):**
  - Ogni item nel DB definisce `grid_w: int` (sempre `1`) e `grid_h: int` (`1`, `2` o `3`).
  - Ogni istanza in inventario ha `uid: String`, `item_id: String`, `upgrade_level: int (0..9)`, `count: int`, `grid_x: int`, `grid_y: int`, `sockets: Array`.
  - La griglia `cells[y][x]` punta al `uid` dell'oggetto occupante → controllo collisioni `O(w * h)` istantaneo (`can_place_at(x, y, w, h, ignore_uid)`).
- **Segnali Esposti:**
  - `inventory_changed()`
  - `equipment_changed(slot_name: String, item_instance: Dictionary)`
  - `upgrade_resolved(success: bool, destroyed: bool, item_instance: Dictionary, message: String)`

### 2.4 `CombatManager` (`res://src/autoload/CombatManager.gd`)
- **Responsabilità:** Implementa in modo puro e centralizzato tutte le formule del `GDD_Core.md` (danno fisico, magico, critico `×2`, trafiggente, knockback sulla 4ª hit, cooldown e consumo MP delle skill).
- **API Principali:**
  - `calculate_physical_damage(attacker_stats: Dictionary, defender_stats: Dictionary, multiplier: float) -> Dictionary` → restituisce `{ damage, is_crit, is_pierce }`
  - `calculate_magical_damage(attacker_stats: Dictionary, defender_stats: Dictionary, multiplier: float) -> Dictionary`
  - `calculate_attack_interval(base_sec: float, attack_speed: float) -> float`
  - `try_cast_skill(caster_node: Node3D, skill_id: String, targets: Array) -> Dictionary`
- **Segnali Esposti:**
  - `damage_dealt(attacker: Node3D, target: Node3D, result: Dictionary)`
  - `skill_executed(skill_id: String, cooldown_sec: float)`
  - `entity_killed(killer: Node3D, victim: Node3D, loot_rolls: Array)`

---

## 3. Contratti Dati JSON (Schema Fase 2)

```jsonc
// res://data/items.json (esempio voce)
{
  "id": "sword_broad",
  "name": "Spada Larga",
  "type": "weapon",            // weapon | armor | consumable | material | skill_book | spirit_stone
  "equip_slot": "weapon",
  "grid_w": 1,
  "grid_h": 2,                 // 1x1 | 1x2 | 1x3
  "stackable": false,
  "max_stack": 1,
  "base_atk_min": 24,
  "base_atk_max": 32,
  "attack_speed_mod": 10,
  "sell_value": 350,
  "icon_style": "sword_steel"
}
```

```jsonc
// res://data/mobs.json (esempio voce)
{
  "id": "wild_dog",
  "name": "Cane Selvaggio",
  "archetype": "mob",          // mob | boss | metin_stone
  "level": 1,
  "max_hp": 180,
  "phys_atk": 16,
  "phys_def": 4,
  "move_speed": 4.2,
  "aggro_range": 8.5,
  "attack_range": 2.1,
  "exp_reward": 45,
  "yang_min": 18,
  "yang_max": 42,
  "respawn_sec": 18.0,
  "loot_table": [
    { "item_id": "potion_red_s", "chance": 0.35, "min_qty": 1, "max_qty": 2 },
    { "item_id": "mat_iron_shard", "chance": 0.20, "min_qty": 1, "max_qty": 1 }
  ]
}
```

---

## 4. Principi di Disaccoppiamento & Qualità (Godot 4)
1. **Zero riferimenti circolari:** I nodi 3D (`PlayerController3D`, `EnemyAI`, `MetinStone`) emettono richieste verso gli Autoload e ascoltano i segnali; la UI (`MetinHUD`) **non legge mai** lo stato interno dei nodi 3D, ma reagisce solo ai segnali di `GameManager`, `InventoryManager` e `CombatManager`.
2. **GDScript 4 Strict Safety:** Tipizzazione esplicita (`:=`, tipi di ritorno), nessun `Object.get(prop, default)` a 2 argomenti (solo su `Dictionary`), cast espliciti `as Node3D` / `as Control` su `get_node_or_null()`.
3. **Coesistenza pulita:** Tutti i nuovi moduli vivono sotto `res://src/` e `res://data/`, preservando intatta l'infrastruttura multiplayer già presente in `res://scripts/` e `game_server/`.
