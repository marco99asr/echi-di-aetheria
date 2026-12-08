# Definition of Done - Vertical Slice "Echi di Aetheria"

Questo documento definisce quando il progetto puo essere considerato un
**Action MMORPG giocabile** e non solo una raccolta di documenti o moduli
generati. Il quality gate automatico (`orchestrator/quality_gates.py`) applica
esattamente questi criteri e produce un punteggio di **playability 0-100**.

```powershell
python run_orchestrator.py --audit
python run_orchestrator.py --audit --runtime
```

La soglia minima predefinita e `80/100` (configurabile con `--min-score`).
Uno sprint viene marcato `[VERIFIED]` solo se:

1. l'audit non ha errori;
2. il punteggio e almeno la soglia;
3. i test runtime Node.js + PyTest passano (`--runtime`);
4. tutti gli artefatti dello sprint sono realmente raggiungibili in gioco.

---

## 1. Capability di gameplay

| Capability | Peso | Verifica |
|---|---:|---|
| Autenticazione e sessione personaggio | 5 | opcode `C2S_LOGIN` |
| Movimento autoritativo a 20 Hz | 8 | opcode `C2S_MOVE` |
| Tab-targeting ostile | 7 | opcode `C2S_SELECT_TARGET` |
| Combattimento melee e Cleave ad area | 10 | opcode `C2S_ATTACK` |
| Critici x2 e colpi trafiggenti | 5 | `combat.js` espone `isCritical` / `isPierce` |
| Assedio Monoliti con ondate a soglia | 10 | `S2C_SPAWN_WAVE` + `triggeredWaves` |
| Loot fisico a terra e raccolta (Z) | 7 | `S2C_ITEM_DROP` + `C2S_PICKUP_ITEM` |
| Morte, respawn e continuita del mondo | 6 | `S2C_PLAYER_DEATH` + `S2C_PLAYER_RESPAWN`, respawn mob, leash |
| Consumabili curativi e recupero fuori combattimento | 5 | `C2S_USE_ITEM`, Elisir Vita/Mana, regen HP/MP |
| Mercante, vendita bottino ed economia circolare | 5 | `C2S_SELL_ITEM` + `S2C_SELL_RESULT`, prezzi da `sell_value` |
| Inventario persistente | 5 | `S2C_INVENTORY_UPDATE` |
| Abilita attive con MP e cooldown | 7 | `C2S_USE_SKILL` + `S2C_SKILL_CAST` |
| Buff e aura persistenti | 3 | `S2C_BUFF_UPDATE` |
| Forgia +0..+9 | 5 | `C2S_UPGRADE_ITEM` + `S2C_UPGRADE_RESULT` |
| Incastonamento pietre spirituali | 3 | `C2S_INSERT_STONE` |
| Equipaggiamento e ricalcolo statistiche | 5 | `C2S_EQUIP_ITEM` + `S2C_EQUIPMENT_UPDATE` |
| Dungeon a piani / boss | 4 | `C2S_ENTER_DUNGEON` |
| Chat globale di regno | 2 | `C2S_CHAT` |

Il punteggio di ogni capability e pieno solo se **tutti** gli opcode e i probe
richiesti esistono davvero nel server.

## 2. Contenuti e raggiungibilita (14 punti)

| Area | Peso | Verifica |
|---|---:|---|
| Asset 2D/3D completi | 6 | ogni item ha icona `.png` + modello `.glb`; ogni mob ha modello `.glb`; header glTF valido |
| Loot table data-driven | 4 | ogni mostro/boss ha una tabella in `docs/drops.json` con item esistenti |
| Integrazione client Godot 4 | 4 | `GameData.gd`, `FeatureRegistryClient.gd`, `PlayerController.gd`, `WorldBuilder.gd` presenti e coerenti |

## 3. Regole di raggiungibilita per ogni nuovo contenuto

Un nuovo contenuto introdotto da uno sprint e valido solo se:

- il mostro e assegnato a una zona in `docs/world_zones.json` e **non** alla
  zona sicura `SAFE_VILLAGE_SOLARIS`;
- il mostro ha una loot table in `docs/drops.json`;
- l'oggetto generato ha icona e modello 3D;
- la feature ha una coppia di opcode univoca in `docs/NETWORK_SPEC.json` e un
  record in `docs/FEATURES.json`;
- i moduli server/client generati esistono e passano `node --check` /
  controllo GDScript;
- il server Node.js e il client Godot restano avviabili.

Se una di queste condizioni fallisce, lo sprint viene **annullato** tramite
snapshot e i file tornano byte-per-byte allo stato precedente.

## 4. Ordine del backlog

Il motore non genera nuovo contenuto finche il progetto non e sano:

1. retry dei task `[BLOCKED]` / `[NEEDS_REVIEW]`;
2. **remediation** degli errori di audit;
3. chiusura dei **gap di Definition of Done**;
4. task curati di `docs/FEATURE_ROADMAP.md`;
5. solo alla fine una nuova espansione GDD.

## 5. Modalita offline

```powershell
python run_orchestrator.py --offline --once
```

Senza Ollama il motore usa template deterministici, ma **applica gli stessi
quality gate**: cio che viene prodotto offline deve restare valido e
raggiungibile esattamente come il contenuto generato dal modello.
