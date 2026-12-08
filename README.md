# Echi di Aetheria — 3D Action MMORPG

> **100% AI-Generated Project Notice**  
> Everything in this repository — **architecture, GDScript & TypeScript source code, custom GLSL/Godot shaders, procedural 3D worlds and character/weapon/NPC models, 2D concept art, level-design mockups, UI/UX systems, tests, and documentation** — has been **entirely generated and orchestrated by AI agents**. This project is an open experiment exploring end-to-end AI-driven game development.

**Echi di Aetheria** is a 3D Action MMORPG prototype built with **Godot Engine 4.7 (Forward+)** and a **Node.js / TypeScript** authoritative server stack. It features a vast continent divided into **10 interconnected 1.2 km × 1.2 km open-world regions**, real-time action combat, character progression, equipment forging, dimensional gates, and a complete client flow from authentication to world exploration.

---

## Key Features

- **Full Client Flow (`Login → Loading → 3D Open World`):**
  - Account login & registration against the Gateway server, character slot selection & creation, plus one-click **Offline Play** mode for local testing.
  - Threaded animated loading screen with widescreen concept artwork and gameplay tips.
- **10 Interconnected 1.2 km × 1.2 km Mega-Regions:**
  - **01 · Valle di Solaris** (Lv. 1–15 · Rank E) — Golden sakura valley, eastern timber capital, winding river, hunting camps, and central hub.
  - **02 · Steppa di Kharun** (Lv. 1–15 · Rank E) — Crimson iron canyon, fortified fortress citadel, flaming braziers, and military outposts.
  - **03 · Santuario di Lunaris** (Lv. 1–15 · Rank D) — Moonlit silver lake, multi-tier jade pagodas, cyan lanterns, and emerald bamboo groves.
  - **04 · Foresta delle Ombre Cremisi** (Lv. 15–30 · Rank C) — Ancient twilight pine forest and corrupted violet obsidian monoliths.
  - **05 · Deserto d'Aether e Rovine di Sabba** (Lv. 30–45 · Rank C) — Sculpted golden dunes, turquoise oasis, ruined colonnades, and glowing runic obelisks.
  - **06 · Picchi Ghiacciati del Drago Celeste** (Lv. 45–60 · Rank B) — Snow-capped alpine dragon-spine ridges, frozen jade citadel, and aurora skies.
  - **07 · Palude Maledetta di Sura** (Lv. 60–75 · Rank B) — Bioluminescent marshland, sunken stone mausoleums, and spirit wisps.
  - **08 · Isole Sospese di Aetherion** (Lv. 75–90 · Rank A) — 7 walkable floating sky islands above a cloud sea connected by luminous cyan energy bridges.
  - **09 · Caldera Ossidiana del Re Demone** (Lv. 90–115 · Rank S) — Volcanic magma lake, jagged basalt spires, giant chains, and a colossal crimson raid gate.
  - **10 · Fenditura del Monarca delle Ombre** (Lv. 115–150 · Rank S+) — Dimensional obsidian citadel, abyssal throne, and floating cosmic monoliths.
- **Seamless Exploration & World Atlas (`[M]`):**
  - Walk directly through **physical 3D Region Border Gates** placed at mountain passes to travel between neighboring regions, or open the interactive **Continental World Atlas (`[M]`)** to preview each region's 2D concept art and fast-travel live.
  - Every terrestrial mega-region includes outer **fortified outposts, ancient temple ruins, watchtowers, and a circular boss crater arena**.
- **Action Combat, Visual Gear & Complete HUD:**
  - Third-person movement (`WASD` / Arrows), camera orbit (`Q/E` or Middle/Right Mouse), skill hotbar (`1–4`), quick items/buffs (`F1–F4`), and dynamic 3D weapon/armor/helmet/shield visual tiers with `+7/+8/+9` upgrade aura effects.
  - Integrated HUD featuring liquid HP/MP orbs, Hunter Rank badge, kill-streak counter, circular minimap, Inventory (`[I]`), Character Status (`[C]`), Blacksmith Forging (`[B]`), Adventure Tracker (`[J]`), Party Panel (`[P]`), World Atlas (`[M]`), interactive Chat (`[Enter]`), and Respawn Overlay.
- **Pure Native Godot 4.7 Tech Stack:**
  - Zero external GDExtensions — 100% native GDScript and `.gdshader` (multi-biome PBR splatmap terrain with live tint/snow/magma fissures, wind-swaying foliage/grass, water stream, liquid UI orbs, portal vortexes, and weapon upgrade auras).

---

## Project Structure

```text
├── game_client/               # Godot 4.7 Forward+ 3D client
│   ├── assets/                # AI-generated 2D concept art, world map, mockups, textures, shaders
│   ├── data/                  # Shared JSON catalogs (races, classes, items, mobs, NPCs, zones, gates)
│   ├── scenes/                # Login, Loading, VerticalSlice, and 10 dedicated region .tscn scenes
│   └── src/                   # GDScript modules (world, player, combat, ui, autoload, network)
├── server/                    # Node.js / TypeScript authoritative backend (Gateway + Zone servers)
├── docs/                      # Architecture contracts and design documentation
└── tests/                     # Automated runtime and integration tests
```

---

## Getting Started (Godot 4.7)

1. Open **Godot 4.7+** and import `game_client/project.godot`.
2. Press **F5** to launch from the **Login Screen**.
3. Click **"Gioca Offline (Vertical Slice)"** for instant local play (or connect to a local Gateway server at `http://127.0.0.1:8080`).
4. Press **`M`** in-game to open the **10-Region World Atlas**, or walk toward any glowing **Border Gate** to cross into neighboring regions.

---

## Current Roadmap

### Completed (Milestone 1 — Playable Foundation & Continental World)
- [x] Authoritative Gateway & Zone server architecture (`server/`) + shared JSON data contracts
- [x] Full client boot loop: `Login.tscn` → `Loading.tscn` → `VerticalSlice.tscn`
- [x] Procedural 3D character, weapon, armor, helmet, shield, NPC, and mob visual builders
- [x] 10 interconnected 1.2 km × 1.2 km regions with dedicated `.tscn` scenes, biome shaders, sub-districts, and physical border gates
- [x] Interactive 10-region Continental World Atlas with 2D concept art & live travel
- [x] Integrated HUD suite (Rank Badge, Minimap, Inventory, Status, Blacksmith, Adventure, Party, Chat, Death Overlay)

### Next Up (Milestone 2 — Deep Gameplay & Visual Polish)
- [ ] Dedicated unique enemy rosters, mini-bosses, and world bosses per region (including the Boss Crater Arenas)
- [ ] Instanced Dimensional Gate dungeons with multi-wave clears, boss mechanics, and rank-scaled loot tables
- [ ] Expanded 3D architectural kits, custom PBR textures, and region-specific ambient particle systems (snowfall, embers, desert sand, spirit wisps)
- [ ] Full online multiplayer synchronization across all 10 regions (party combat, guild halls, player trading, and live chat)

### Future (Milestone 3 — Endgame & Live Operations)
- [ ] Open-world faction territory wars between the three kingdoms
- [ ] Raid encounters in Obsidian Caldera (Rank S) and Shadow Monarch Rift (Rank S+)
- [ ] Cosmetics/wardrobe system, mounts for fast mega-region traversal, and seasonal leaderboards

---

## Disclaimer

This entire repository is **100% AI-generated** (code, art, shaders, 3D procedural assets, UI, and documentation) for research, prototyping, and demonstration purposes. All names, lore, regions, and assets are original creations generated for **Echi di Aetheria**.
