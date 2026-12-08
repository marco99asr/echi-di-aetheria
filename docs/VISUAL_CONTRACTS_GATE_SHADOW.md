# Visual & Data Contracts — Gate, Dungeon Break & Shadow/Arise (Qwen ↔ Antigravity)

Contratto condiviso tra **sistemi/server (Qwen)** e **grafica/VFX/3D (Antigravity)** per la Fase 2 senza debito tecnico.

## 1. `GateDefinition` (Server → Client → `GatePortalBuilder.gd`)
```json
{
  "id": "gate_solaris_e_01",
  "rank": "E",
  "variant": "RED_CHAOS",
  "seed": 1042188,
  "stabilityTimer": 1800,
  "biomeTag": "village_solaris_1",
  "position": [18.0, 0.0, 46.0]
}
```
- `rank`: `"E" | "D" | "C" | "B" | "A" | "S" | "S+"`
- `variant`: `"BLUE_NORMAL" | "RED_CHAOS" | "PURPLE_MONARCH"`
- Uso lato 3D: `GatePortalBuilder.build_gate_portal(parent_node, gate_def)` istanzia automaticamente arco 3D, shader vortice (`gate_portal_vortex.gdshader`), luce `OmniLight3D`, cristalli di rango e label 3D con countdown.

## 2. `ZONE_BREACH_STARTED` (Dungeon Break)
```json
{
  "event": "ZONE_BREACH_STARTED",
  "gateId": "gate_solaris_e_01",
  "variant": "RED_CHAOS",
  "origin": [18.0, 0.0, 46.0],
  "radius": 28.0,
  "durationSec": 600
}
```
- Uso lato 3D: `ZoneBreachAtmosphereFX.apply_breach_state(world_env, true, "RED_CHAOS")` transiziona nebbia, tinta cielo e luce ambientale verso l'atmosfera cremisi/viola del Dungeon Break; `apply_breach_state(world_env, false)` ripristina l'atmosfera base.

## 3. Shadow Extraction (`Arise`) & Ombre Evocate
- **VFX Estrazione sul Boss:** `CombatVFXBuilder.spawn_arise_extraction_vfx(scene_root, boss_world_pos)`
- **Visual Pet Ombra (1–3 max per player, vincolati al proprietario):** `CombatVFXBuilder.build_shadow_soldier_visual(parent_node, rank)`
