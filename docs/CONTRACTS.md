# Aetheria — Contratti di integrazione

**Revisione S1.0.1 · Sprint 1: tre campi di caccia di Solaris.** Questo è l'unico riferimento normativo per le interfacce condivise tra Qwen3 e Antigravity: dati, wire protocol, API Godot, nodi e risorse. Il [Master GDD](master_gdd/09_Roadmap_Step_LLM.md#s13--villaggi-di-partenza-3) guida il design; [ROADMAP_SPRINT.md](ROADMAP_SPRINT.md) assegna il lavoro e le verifiche. `NETWORK_SPEC.json`, `ASSET_MANIFEST.json` e `VISUAL_CONTRACTS_GATE_SHADOW.md` sono riferimenti al lavoro preesistente, senza valore normativo per questo handoff. I file JSON di `server/packages/shared/data/` continuano a fornire i dati al runtime. Se un'implementazione diverge dal contratto, riportare il percorso, il valore atteso e quello osservato; una variazione d'interfaccia richiede prima una revisione di questo file.

## S1.1 — Zona e spawn

- ID runtime Solaris: `village_solaris_1`, identico per creazione personaggio, ticket, configurazione della Zone, dati e scena. È il default di `ZONE_ID`. Il valore storico `village1_solaris`, se presente in configurazione, viene normalizzato in ingresso a `village_solaris_1`; gli altri override restano invariati. Un personaggio Solaris nuovo parte da `safeSpawn` `(0, 0, 0)`.
- Fonte runtime: `server/packages/shared/data/zone_spawns.json`; riferimenti a `zones.json` e `mobs.json` della stessa cartella. Il server filtra per `zoneId`, poi espande i pack con `buildInitialMobsForZone` prima di avviare la simulazione. All'avvio il primo mob è al centro del pack, gli altri sono entro `spreadMeters` dal centro e la disposizione è deterministica. Conteggi e raggio riguardano lo spawn iniziale; posizione e HP evolvono nel `WorldSim`.
- Unità: metri, `+Y` in alto. Per spawn e movimento autoritativi si usa il piano `X/Z`; il client ricava la quota visiva da `ProceduralTerrain.get_height_at(x, z)`.

| Campo | `id` pack | `mobDefId` | `x` | `z` | `count` | `spreadMeters` | Nodo sotto `SolarisHuntCamps` |
|---|---|---|---:|---:|---:|---:|---|
| Cinghiali del Nord | `sp_sol_north_boars` | `thorn_boar` | -20 | -45 | 5 | 6 | `NorthBoars` |
| Banditi dell'Est | `sp_sol_east_bandits` | `bandit_recruit` | 45 | -8 | 4 | 5 | `EastBandits` |
| Lupi del Sud | `sp_sol_south_wolves` | `hungry_wolf` | -15 | 50 | 3 | 7 | `SouthWolves` |

Ogni riga ha `zoneId: "village_solaris_1"`. Gli altri spawn esistenti restano in tabella e vengono caricati normalmente; i tre campi identificati qui sono le consegne dello sprint.

Esempio JSON del file con una sola riga:

```json
{
  "version": 1,
  "spawns": [
    {"id":"sp_sol_north_boars","zoneId":"village_solaris_1","mobDefId":"thorn_boar","x":-20,"z":-45,"count":5,"spreadMeters":6}
  ]
}
```

Schema esistente in `server/packages/shared/src/schemas/zone-spawns.schema.ts`:

```ts
const ZoneSpawnEntrySchema = z.object({
  id: z.string().min(1),
  zoneId: z.string().min(1),
  mobDefId: z.string().min(1),
  x: z.number(),
  z: z.number(),
  count: z.number().int().min(1).max(50).default(1),
  spreadMeters: z.number().min(0).max(30).default(3),
});
const ZoneSpawnsFileSchema = z.object({
  version: z.number().int().min(1),
  spawns: z.array(ZoneSpawnEntrySchema).min(1),
});
```

## S1.2 — Rete: protocollo v1 già in uso

Zone Server TypeScript autoritativo a **20 Hz** (tick da 50 ms). Trasporto WebSocket, un oggetto JSON per messaggio, envelope `v: 1, t: "<TIPO>"`. Il client invia intenti; movimento, danni, HP e presenza dei mob online si verificano dai messaggi del server. Il `zoneTicket` è ottenuto dal normale flusso Gateway/Login; `HELLO` è il primo messaggio della sessione Zone. `Tab` seleziona nel client: l'ID di rete del nemico viene inviato in `ATTACK.targetId`, senza pacchetto di selezione separato. Lo sprint non aggiunge eventi né cambia la versione del protocollo.

### Client → server: esempi JSON e Zod

```json
[
  {"v":1,"t":"HELLO","ticket":"example-zone-ticket"},
  {"v":1,"t":"MOVE_INPUT","seq":1,"targetX":-20,"targetZ":-45,"yaw":0},
  {"v":1,"t":"ATTACK","targetId":"m_1"}
]
```

Gli oggetti sono messaggi separati; ticket ed entity ID nell'esempio sono illustrativi. I tre schemi sotto fanno parte di `C2SMessageSchema`, discriminata da `t` in `server/packages/shared/src/protocol/messages.ts`:

```ts
const C2SHelloSchema = z.object({
  v: z.literal(1), t: z.literal("HELLO"), ticket: z.string().min(16),
});
const C2SMoveInputSchema = z.object({
  v: z.literal(1), t: z.literal("MOVE_INPUT"), seq: z.number().int().min(0),
  targetX: z.number().finite(), targetZ: z.number().finite(),
  yaw: z.number().finite().default(0),
});
const C2SAttackSchema = z.object({
  v: z.literal(1), t: z.literal("ATTACK"), targetId: z.string().min(1).optional(),
});
```

`seq` cresce nella sessione; `yaw` è in radianti. Il test di combattimento tab-target manda esplicitamente `targetId`, preso da un'entità resa visibile via AOI.

### Server → client e segnali GDScript

Tutti i tipi nella tabella includono `v` e `t`. Campi obbligatori salvo `?`. `EntitySnapshot` ha `id`, `name` (stringhe), `x`, `y`, `z`, `yaw` (numeri finiti), `kind?` (`player | mob | monolith`), `hp?`, `maxHp?`, `mp?`, `maxMp?`, `level?` (interi) e `isDead?` (booleano). Per riconoscere i mob nella prova usare `kind: "mob"` e il `name` dal catalogo dati; per indirizzarli usare `id`. Lo snapshot non espone `mobDefId`.

| `t` | Payload oltre a `v`, `t` | Segnale di `NetClient` |
|---|---|---|
| `WELCOME` | Stringhe: `entityId`, `charId`, `charName`, `zoneId`, `classId`. Numeri: `channel`, `tickHz` (= 20), `yaw`, `level`, `xp`, `xpRequired`, `statPoints`, `vit`, `intel`, `str`, `dex`, `hp`, `maxHp`, `mp`, `maxMp`, `yang`, `physAtk`, `magAtk`, `physDef`, `magDef`, `critChance`, `pierceChance`. `pos` è `{x, y, z}` numerico. | `connected_welcome(payload: Dictionary)` |
| `AOI_ENTER` | `entities: EntitySnapshot[]` | `aoi_entered(entities: Array)` |
| `AOI_LEAVE` | `entityIds: string[]` | `aoi_left(entity_ids: Array)` |
| `SNAPSHOT` | `tick: number`, `ackSeq: number`, `self: EntitySnapshot`, `nearby: EntitySnapshot[]` | `snapshot_received(tick: int, ack_seq: int, self_state: Dictionary, nearby: Array)` |
| `COMBAT_EVENT` | Stringhe: `attackerId`, `targetId`, `skillId?`. Numeri: `damage`, `comboStep?`, `targetHp`, `targetMaxHp`. Booleani: `isCrit`, `isPierce`, `knockbackApplied`. | `combat_event_received(event_payload: Dictionary)` |

Esempio: esito autoritativo di un attacco al bersaglio selezionato.

```json
{"v":1,"t":"COMBAT_EVENT","attackerId":"p_1","targetId":"m_1","damage":30,"isCrit":false,"isPierce":false,"comboStep":1,"knockbackApplied":false,"targetHp":310,"targetMaxHp":340}
```

API riusata in `res://src/net/NetClient.gd`:

```gdscript
func connect_to_zone(ws_url: String, zone_ticket: String) -> Error
func send_move_input(target_x: float, target_z: float, yaw: float = 0.0) -> int
func send_attack(target_id: String = "") -> void
```

`send_move_input` restituisce la sequenza inviata (`-1` senza connessione). Il controllo del movimento confronta `SNAPSHOT.ackSeq` e `self.x`/`self.z`; la cadenza degli input client è indipendente dal tick della Zone.

## S1.3 — Handoff Godot e asset

**Percorsi di consegna** (relativi alla radice Git) e **percorsi runtime** (nella copia temporanea del progetto):

| Owner | File Git | Percorso Godot | Contratto |
|---|---|---|---|
| [QWEN3] | `client/scripts/sprint1/SolarisWorld.gd` | `res://scripts/sprint1/SolarisWorld.gd` | Script root della scena di ingresso, `extends "res://src/world/VillagePrototypeWorld.gd"`. |
| [ANTIGRAVITY] | `client/scenes/VerticalSlice.tscn` | `res://scenes/VerticalSlice.tscn` | Root `VerticalSliceWorld: Node3D`, script `res://scripts/sprint1/SolarisWorld.gd`. Stesso path già usato dal main scene e dal login/loading della baseline. |
| [ANTIGRAVITY] | `client/scenes/solaris/SolarisHuntCamps.tscn` | `res://scenes/solaris/SolarisHuntCamps.tscn` | `PackedScene` visuale con root `SolarisHuntCamps: Node3D`, trasformazione identità. |
| [ANTIGRAVITY] | `assets/solaris/hunt_camp.glb` | `res://assets/solaris/hunt_camp.glb` | Kit campo glTF 2.0 binario, texture incorporate (albedo lavorata in ComfyUI), scala metrica, pivot al suolo, budget massimo 3.500 triangoli sommati per istanza del kit. |

Ogni nodo campo in S1.1 è un `Marker3D` figlio diretto di `SolarisHuntCamps`; in scena è a `(x, 0, z)` come da tabella. Ogni marker ha un figlio diretto `CampVisual: Node3D`, che contiene un'istanza del kit GLB e un `Label3D` con il nome del campo della tabella. L'offset orizzontale di `CampVisual` è autoriale e pone il pivot almeno `spreadMeters + 2` metri dal centro del pack. I props sono decorativi, senza corpi/aree di collisione e senza istanze di mob o gameplay. La gerarchia visibile dopo il mount comincia da `VerticalSliceWorld/SolarisHuntCamps`.

Hook condiviso:

```gdscript
func _build_hunt_camps() -> void
```

`SolarisWorld.gd` usa `_active_zone_id() -> String` ereditato. Per Solaris (incluso l'avvio offline) monta una sola istanza di `res://scenes/solaris/SolarisHuntCamps.tscn` come figlio diretto del mondo; applica a ogni marker e al suo `CampVisual` la quota di `ProceduralTerrain.get_height_at(x: float, z: float) -> float` alla rispettiva posizione globale X/Z, preservando gli offset orizzontali. Per le altre zone delega a `super._build_hunt_camps()`. Il lifecycle ereditato continua a montare HUD, NPC e sessione online. I mob online sono creati dal gestore AOI esistente; la scena dei campi non introduce spawn locali.

### Assemblaggio temporaneo

Il progetto di partenza si trova in `game_client/`. Copiarlo in una cartella temporanea senza `.godot/`, poi sovrapporre `client/scripts/` → `scripts/`, `client/scenes/` → `scenes/`, `assets/` → `assets/` nella copia, conservando i `.uid` emessi da Godot. L'unica sovrascrittura prevista è `scenes/VerticalSlice.tscn` nella copia; altre collisioni sono errori di staging. Il progetto temporaneo avvia `res://scenes/VerticalSlice.tscn` offline e `res://scenes/Login.tscn` online. `game_client/` rimane la baseline Git; una migrazione del layout è fuori perimetro dello sprint.

## S1.4 — Avvio locale per la prova online

`npm run dev:all` da `server/` deve rendere disponibili Gateway HTTP, Zone WebSocket e Services sui port configurati, con il default della zona di S1.1. In modalità PGlite embedded Gateway e Zone condividono la stessa istanza del database e le migrazioni iniziali vengono eseguite una sola volta. Account e personaggi appena creati dal Gateway devono essere letti dalla Zone nella stessa esecuzione, inclusa la persistenza al rientro. Restano validi i comandi dei singoli servizi e la modalità con `DATABASE_URL` esterno. In presenza di errore di avvio o allo stop si chiudono listener e database avviati da quel launcher.
