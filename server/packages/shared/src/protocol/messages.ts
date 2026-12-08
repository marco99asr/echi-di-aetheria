import { z } from "zod";

export const PROTOCOL_VERSION = 1 as const;

export const EntitySnapshotSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  kind: z.enum(["player", "mob", "monolith"]).optional(),
  x: z.number().finite(),
  y: z.number().finite(),
  z: z.number().finite(),
  yaw: z.number().finite(),
  hp: z.number().int().min(0).optional(),
  maxHp: z.number().int().min(1).optional(),
  mp: z.number().int().min(0).optional(),
  maxMp: z.number().int().min(0).optional(),
  level: z.number().int().min(1).optional(),
  isDead: z.boolean().optional(),
});

export type EntitySnapshot = z.infer<typeof EntitySnapshotSchema>;

// === Client -> Server Messages ===
export const C2SHelloSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("HELLO"),
  ticket: z.string().min(16),
});

export const C2SMoveInputSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("MOVE_INPUT"),
  seq: z.number().int().min(0),
  targetX: z.number().finite(),
  targetZ: z.number().finite(),
  yaw: z.number().finite().default(0),
});

export const C2SPingSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("PING"),
  clientTimeMs: z.number().finite(),
});

export const C2SAttackSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("ATTACK"),
  targetId: z.string().min(1).optional(),
});

export const C2SCastSkillSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("CAST_SKILL"),
  slot: z.number().int().min(1).max(8),
  targetId: z.string().min(1).optional(),
});

export const C2SAllocateStatSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("ALLOCATE_STAT"),
  stat: z.enum(["vit", "intel", "str", "dex"]),
  points: z.number().int().min(1).max(10).default(1),
});

export const C2SPickupLootSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("PICKUP_LOOT"),
  dropId: z.string().min(1),
});

export const C2SUpgradeItemSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("UPGRADE_ITEM"),
  itemInstanceId: z.string().min(1),
  useBlessedScroll: z.boolean().default(false),
});

export const C2SSellItemSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("SELL_ITEM"),
  itemInstanceId: z.string().min(1),
  qty: z.number().int().min(1).default(1),
});

export const ChatChannelSchema = z.enum(["ZONE", "KINGDOM", "PARTY", "WHISPER"]);
export type ChatChannel = z.infer<typeof ChatChannelSchema>;

export const C2SChatSendSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("CHAT_SEND"),
  channel: ChatChannelSchema,
  text: z.string().min(1).max(500),
  targetName: z.string().min(1).max(32).optional(),
});

export const C2SPartyActionSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("PARTY_ACTION"),
  action: z.enum(["CREATE", "INVITE", "ACCEPT", "LEAVE", "KICK"]),
  targetEntityId: z.string().min(1).optional(),
  partyId: z.string().min(1).optional(),
});

export const C2STeleportTravelStoneSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("TELEPORT_TRAVEL_STONE"),
  travelStoneId: z.string().min(1),
});

export const C2SAutoLootSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("AUTO_LOOT"),
});

export const C2SUseItemSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("USE_ITEM"),
  itemInstanceId: z.string().min(1),
});

export const C2SRespawnSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("RESPAWN"),
});

export const AdventureActionSchema = z.enum([
  "STATUS",
  "QUEST_ACCEPT",
  "QUEST_TURN_IN",
  "MOUNT_SUMMON",
  "MOUNT_DISMOUNT",
  "PET_SUMMON",
  "DUNGEON_CREATE",
  "DUNGEON_KILL",
  "DUNGEON_CLAIM",
  "RAID_CREATE",
  "RAID_DEFEAT",
  // alone leveling systems
  "SHADOW_LIST",
  "SHADOW_TOGGLE",
  "GATE_LIST",
  "GATE_ENTER",
  "GATE_CLAIM",
  "DAILY_LIST",
  "DAILY_CLAIM",
]);

export const C2SAdventureActionSchema = z.object({
  v: z.literal(PROTOCOL_VERSION),
  t: z.literal("ADVENTURE_ACTION"),
  action: AdventureActionSchema,
  questId: z.string().min(1).optional(),
  mountId: z.string().min(1).optional(),
  petId: z.string().min(1).optional(),
  targetId: z.string().min(1).optional(),
  bossId: z.string().min(1).optional(),
  // alone leveling (opzionali)
  shadowId: z.string().min(1).optional(),
  gateId: z.string().min(1).optional(),
  orderId: z.string().min(1).optional(),
});

export const C2SMessageSchema = z.discriminatedUnion("t", [
  C2SHelloSchema,
  C2SMoveInputSchema,
  C2SPingSchema,
  C2SAttackSchema,
  C2SCastSkillSchema,
  C2SAllocateStatSchema,
  C2SPickupLootSchema,
  C2SUpgradeItemSchema,
  C2SSellItemSchema,
  C2SChatSendSchema,
  C2SPartyActionSchema,
  C2STeleportTravelStoneSchema,
  C2SAutoLootSchema,
  C2SUseItemSchema,
  C2SRespawnSchema,
  C2SAdventureActionSchema,
]);

export type C2SMessage = z.infer<typeof C2SMessageSchema>;
export type C2SHello = z.infer<typeof C2SHelloSchema>;
export type C2SMoveInput = z.infer<typeof C2SMoveInputSchema>;
export type C2SPing = z.infer<typeof C2SPingSchema>;
export type C2SAttack = z.infer<typeof C2SAttackSchema>;
export type C2SCastSkill = z.infer<typeof C2SCastSkillSchema>;
export type C2SAllocateStat = z.infer<typeof C2SAllocateStatSchema>;
export type C2SPickupLoot = z.infer<typeof C2SPickupLootSchema>;
export type C2SUpgradeItem = z.infer<typeof C2SUpgradeItemSchema>;
export type C2SSellItem = z.infer<typeof C2SSellItemSchema>;
export type C2SChatSend = z.infer<typeof C2SChatSendSchema>;
export type C2SPartyAction = z.infer<typeof C2SPartyActionSchema>;
export type C2STeleportTravelStone = z.infer<typeof C2STeleportTravelStoneSchema>;
export type C2SAutoLoot = z.infer<typeof C2SAutoLootSchema>;
export type C2SUseItem = z.infer<typeof C2SUseItemSchema>;
export type C2SRespawn = z.infer<typeof C2SRespawnSchema>;
export type AdventureAction = z.infer<typeof AdventureActionSchema>;
export type C2SAdventureAction = z.infer<typeof C2SAdventureActionSchema>;

// === Server -> Client Messages ===
export interface S2CWelcome {
  v: typeof PROTOCOL_VERSION;
  t: "WELCOME";
  entityId: string;
  charId: string;
  charName: string;
  zoneId: string;
  channel: number;
  tickHz: number;
  pos: { x: number; y: number; z: number };
  yaw: number;
  classId: string;
  level: number;
  xp: number;
  xpRequired: number;
  statPoints: number;
  vit: number;
  intel: number;
  str: number;
  dex: number;
  hp: number;
  maxHp: number;
  mp: number;
  maxMp: number;
  yang: number;
  physAtk: number;
  magAtk: number;
  physDef: number;
  magDef: number;
  critChance: number;
  pierceChance: number;
}

export interface S2CError {
  v: typeof PROTOCOL_VERSION;
  t: "ERROR";
  code: string;
  message: string;
}

export interface S2CPong {
  v: typeof PROTOCOL_VERSION;
  t: "PONG";
  clientTimeMs: number;
  serverTimeMs: number;
}

export interface S2CAoiEnter {
  v: typeof PROTOCOL_VERSION;
  t: "AOI_ENTER";
  entities: EntitySnapshot[];
}

export interface S2CAoiLeave {
  v: typeof PROTOCOL_VERSION;
  t: "AOI_LEAVE";
  entityIds: string[];
}

export interface S2CSnapshot {
  v: typeof PROTOCOL_VERSION;
  t: "SNAPSHOT";
  tick: number;
  ackSeq: number;
  self: EntitySnapshot;
  nearby: EntitySnapshot[];
}

export interface S2CCombatEvent {
  v: typeof PROTOCOL_VERSION;
  t: "COMBAT_EVENT";
  attackerId: string;
  targetId: string;
  damage: number;
  isCrit: boolean;
  isPierce: boolean;
  skillId?: string;
  comboStep?: number;
  knockbackApplied: boolean;
  targetHp: number;
  targetMaxHp: number;
}

export interface S2CEntityDied {
  v: typeof PROTOCOL_VERSION;
  t: "ENTITY_DIED";
  entityId: string;
  killerId: string;
  xpReward: number;
  yangReward: number;
  // alone leveling (opzionali): estrazione ombra riuscita su questa morte
  shadowExtracted?: boolean;
  shadowRank?: string;
  pos?: { x: number; y: number; z: number };
}

/** Dungeon Break: il Red Gate è crollato (contratto VISUAL_CONTRACTS §2). */
export interface S2CZoneBreachStarted {
  v: typeof PROTOCOL_VERSION;
  t: "ZONE_BREACH_STARTED";
  gateId: string;
  variant: string;
  origin: [number, number, number];
  radius: number;
  durationSec: number;
}

export interface S2CMonolithWave {
  v: typeof PROTOCOL_VERSION;
  t: "MONOLITH_WAVE";
  monolithId: string;
  monolithName: string;
  threshold: number;
  spawnedIds: string[];
}

export interface S2CBuffApplied {
  v: typeof PROTOCOL_VERSION;
  t: "BUFF_APPLIED";
  entityId: string;
  skillId: string;
  durationSec: number;
}

export interface S2CLevelUp {
  v: typeof PROTOCOL_VERSION;
  t: "LEVEL_UP";
  entityId: string;
  newLevel: number;
  xp: number;
  xpRequired: number;
  statPointsAvailable: number;
  maxHp: number;
  maxMp: number;
}

export interface S2CStatsUpdated {
  v: typeof PROTOCOL_VERSION;
  t: "STATS_UPDATED";
  entityId: string;
  vit: number;
  intel: number;
  str: number;
  dex: number;
  statPointsAvailable: number;
  maxHp: number;
  maxMp: number;
  physAtk: number;
  magAtk: number;
  physDef: number;
  magDef: number;
}

export interface S2CLootSpawned {
  v: typeof PROTOCOL_VERSION;
  t: "LOOT_SPAWNED";
  dropId: string;
  x: number;
  z: number;
  ownerEntityId: string | null;
  itemDefId?: string;
  qty?: number;
  yangAmount?: number;
}

export interface S2CLootDespawned {
  v: typeof PROTOCOL_VERSION;
  t: "LOOT_DESPAWNED";
  dropId: string;
  pickedByEntityId?: string;
}

export interface S2CUpgradeResult {
  v: typeof PROTOCOL_VERSION;
  t: "UPGRADE_RESULT";
  itemInstanceId: string;
  itemDefId: string;
  outcome: "SUCCESS" | "DOWNGRADE" | "DESTROYED" | "SAFE_FAIL";
  fromLevel: number;
  toLevel: number;
  yangSpent: number;
  remainingYang: number;
}

export interface S2CVendorSold {
  v: typeof PROTOCOL_VERSION;
  t: "VENDOR_SOLD";
  itemInstanceId: string;
  itemDefId: string;
  qtySold: number;
  yangGained: number;
  remainingYang: number;
}

export interface S2CChatMessage {
  v: typeof PROTOCOL_VERSION;
  t: "CHAT_MESSAGE";
  channel: ChatChannel | "SYSTEM";
  senderId: string;
  senderName: string;
  text: string;
  timestampMs: number;
}

export interface PartyMemberSummary {
  entityId: string;
  name: string;
  level: number;
  hp: number;
  maxHp: number;
}

export interface S2CPartyUpdate {
  v: typeof PROTOCOL_VERSION;
  t: "PARTY_UPDATE";
  partyId: string | null;
  leaderId: string | null;
  members: PartyMemberSummary[];
}

export interface S2CTeleported {
  v: typeof PROTOCOL_VERSION;
  t: "TELEPORTED";
  entityId: string;
  travelStoneId: string;
  x: number;
  y: number;
  z: number;
}

export interface InventoryItemSnapshot {
  instanceId: string;
  itemDefId: string;
  qty: number;
  upgradeLevel: number;
}

export interface EquippedItemSnapshot {
  slot: string;
  instanceId: string;
}

export interface S2CInventorySync {
  v: typeof PROTOCOL_VERSION;
  t: "INVENTORY_SYNC";
  entityId: string;
  items: InventoryItemSnapshot[];
  equipped: EquippedItemSnapshot[];
  yang: number;
}

export interface S2CVitalsUpdated {
  v: typeof PROTOCOL_VERSION;
  t: "VITALS_UPDATED";
  entityId: string;
  hp: number;
  maxHp: number;
  mp: number;
  maxMp: number;
  yang: number;
}

export interface S2CRespawned {
  v: typeof PROTOCOL_VERSION;
  t: "RESPAWNED";
  entityId: string;
  x: number;
  y: number;
  z: number;
  hp: number;
  maxHp: number;
  mp: number;
  maxMp: number;
}

export interface AdventureQuestSnapshot {
  questId: string;
  title: string;
  objectiveType: "KILL_MOB" | "DESTROY_MONOLITH" | "COLLECT_ITEM";
  targetId: string;
  progress: number;
  requiredCount: number;
  status: "AVAILABLE" | "ACTIVE" | "READY_TO_TURN_IN" | "COMPLETED";
  minLevel: number;
  rewardXp: number;
  rewardYang: number;
}

export interface AdventureMountSnapshot {
  id: string;
  name: string;
  speedBonusPct: number;
  active: boolean;
}

export interface AdventureDungeonFloorSnapshot {
  floorNumber: number;
  title: string;
  objectivesRemaining: number;
  cleared: boolean;
}

export interface AdventureDungeonSnapshot {
  instanceId: string;
  name: string;
  currentFloor: number;
  status: "ACTIVE" | "COMPLETED" | "FAILED_TIMEOUT";
  remainingSeconds: number;
  floors: AdventureDungeonFloorSnapshot[];
}

export interface AdventureRaidEncounterSnapshot {
  bossId: string;
  name: string;
  defeated: boolean;
  raidTokenReward: number;
}

export interface AdventureRaidSnapshot {
  raidId: string;
  name: string;
  weekKey: string;
  status: "ACTIVE" | "CLEARED";
  encounters: AdventureRaidEncounterSnapshot[];
}

// === alone leveling systems (additive, opzionali per non rompere i client) ===

export type HunterRank = "E" | "D" | "C" | "B" | "A" | "S";

export interface ShadowSoldierSnapshot {
  shadowId: string;
  name: string;
  rank: HunterRank;
  sourceMobId: string;
  active: boolean;
  physAtkBonus: number;
  physDefBonus: number;
}

export interface GateInstanceSnapshot {
  gateId: string;
  rank: HunterRank;
  name: string;
  status: "ACTIVE" | "COMPLETED" | "FAILED" | "REWARDED";
  killsRemaining: number;
  remainingSeconds: number;
}

export interface DailyOrderSnapshot {
  orderId: string;
  title: string;
  objectiveType: "KILL_MOB" | "DESTROY_MONOLITH" | "COLLECT_ITEM";
  targetId: string;
  progress: number;
  requiredCount: number;
  status: "ACTIVE" | "READY_TO_CLAIM" | "CLAIMED";
  rewardXp: number;
  rewardYang: number;
}

export interface S2CAdventureState {
  v: typeof PROTOCOL_VERSION;
  t: "ADVENTURE_STATE";
  quests: AdventureQuestSnapshot[];
  mounts: AdventureMountSnapshot[];
  activeMountId: string | null;
  activePetId: string | null;
  dungeon: AdventureDungeonSnapshot | null;
  raid: AdventureRaidSnapshot | null;
  message?: string;
  // alone leveling (opzionali)
  shadows?: ShadowSoldierSnapshot[];
  gate?: GateInstanceSnapshot | null;
  dailyOrders?: DailyOrderSnapshot[];
  dailyStreak?: number;
}

export type S2CMessage =
  | S2CWelcome
  | S2CError
  | S2CPong
  | S2CAoiEnter
  | S2CAoiLeave
  | S2CSnapshot
  | S2CCombatEvent
  | S2CEntityDied
  | S2CMonolithWave
  | S2CBuffApplied
  | S2CLevelUp
  | S2CStatsUpdated
  | S2CLootSpawned
  | S2CLootDespawned
  | S2CUpgradeResult
  | S2CVendorSold
  | S2CChatMessage
  | S2CPartyUpdate
  | S2CTeleported
  | S2CInventorySync
  | S2CVitalsUpdated
  | S2CRespawned
  | S2CZoneBreachStarted
  | S2CAdventureState;
