# PROGRESS — Vertical Slice Action-MMORPG (Godot 4.x)

Tracker ufficiale delle milestone di produzione. Tutte le fasi originali e il **Rifacimento AAA "met1n2 Remastered"** sono completati e verificati.

---

## Milestone Status

| Fase | Titolo | Stato | Deliverables Principali |
|---|---|---|---|
| **FASE 1** | **Game Design Document (GDD), Art Bible & Architettura** | ✅ **COMPLETATA** | Struttura cartelle `res://`, `GDD_Core.md`, `Art_Bible.md`, `art_bible/asset_prompts.md`, `Architecture.md`, `PROGRESS.md` |
| **FASE 2** | **Core Systems & Database** | ✅ **COMPLETATA** | JSON (`items`, `upgrade_table`, `mobs`, `skills`), 4 Autoload (`DataManager`, `GameManager`, `InventoryManager`, `CombatManager`), Griglia `5×9` multi-cella (`1×1`/`1×2`/`1×3`), Fabbro `+0..+9`, registrazione in `project.godot` |
| **FASE 3** | **Player Controller, Combattimento & Nemici** | ✅ **COMPLETATA** | `PlayerController3D` (priorità WASD su Click-to-Move, Camera orbitale, Combo 4-hit con knockback `3.4m`/stagger `0.35s`, 4 Skill `1–4` + `F1–F4`), `PlayerAvatarBuilder`, FSM `EnemyAI`, `MetinStone` (ondate `75/50/25%`), `LootDrop`, `FloatingDamageText` |
| **FASE 4** | **Mappa Prototipo, Shader `+7/+8/+9`, UI/HUD & Polish VFX** | ✅ **COMPLETATA** | Shader `weapon_upgrade_aura.gdshader` (`+7/+8/+9` + scintille) & `metin_magma_rock.gdshader`, `ProceduralTerrain`, `VillagePrototypeWorld`, `scenes/VerticalSlice.tscn`, HUD met1n2 completa |
| **AAA REMASTER** | **Rifacimento Grafico PBR, Mondo 3D & UI/UX "met1n2 Remastered"** | ✅ **COMPLETATA** | 21 texture PBR (albedo/normal/roughness), 32 icone RPG dipinte + paperdoll, 8 shader custom (`terrain_pbr_splat`, `water_stream`, `grass_wind`, `foliage_wind`, `slash_ribbon`, `liquid_orb`), terreno scolpito `128×128` + torrente + 6.200 ciuffi d'erba, Villaggio 1 con pagode Hanok a tetti curvi e ponte ad arco (`OrientalArchitectureBuilder`), alberi organici e petali sakura (`OrientalFoliageBuilder`), mob scolpiti (`MobModelBuilder`), Rocce Metin scolpite con frammenti orbitanti, Taskbar unificata con Sfere Vetrose HP/MP + 4 Sfere EXP + Minimappa circolare + Mappa `[M]` + Status `[C]` + Paperdoll Inventario `[I]` + Fabbro `[B]` + Tooltip |

---

## Come Avviare Subito la Vertical Slice in Godot 4
1. Apri la cartella `game_client/` nell'editor **Godot Engine 4**.
2. Premi **F5** (*Run Project*) — `res://scenes/VerticalSlice.tscn` è ora la scena principale — oppure apri `res://scenes/VerticalSlice.tscn` e premi **F6**.
3. Comandi: `WASD`/Click SX (movimento e interazione con NPC Fabbro/Bottegaia), Click DX/Q/E (camera), Rotella (zoom), `Spazio` (combo 4-hit), `1–4` (4 skill), `F1–F4` (pozioni), `TAB` (target), `Z` (raccogli loot), `C` (Personaggio), `I` (Equip & Inventario `5×9`), `B` (Fabbro `+0..+9`), `M` (Atlante del Mondo).
