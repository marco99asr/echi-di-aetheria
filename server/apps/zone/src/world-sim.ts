import {
  applyXpGain,
  buildXpTable,
  computeDerivedCombatStats,
  loadAndValidateAllGameData,
  PROTOCOL_VERSION,
  type AdventureAction,
  type ClassDef,
  type EntitySnapshot,
  type EquippedItemSnapshot,
  type InventoryItemSnapshot,
  type MobDef,
  type S2CAdventureState,
  type S2CBuffApplied,
  type S2CCombatEvent,
  type S2CEntityDied,
  type S2CInventorySync,
  type S2CLevelUp,
  type S2CMonolithWave,
  type S2CRespawned,
  type S2CStatsUpdated,
  type S2CTeleported,
  type S2CVitalsUpdated,
  type S2CZoneBreachStarted,
  type SkillDef,
  type ValidatedGameData,
  type XpLevelRequirement,
} from "@aetheria/shared";
import { SpatialAoiGrid } from "./aoi-grid.js";
import { resolveHitDamage } from "./combat-math.js";
import { DungeonInstanceManager, PityLootRoller } from "./dungeon-sim.js";
import { EconomySim, type EconomyEvent, type SimInventoryItem } from "./economy-sim.js";
import { LAUNCH_MOUNTS, MountAndPetManager, QuestEngine } from "./mounts-quests-sim.js";
import { RaidInstanceManager } from "./raid-sim.js";
import { ShadowArmyManager } from "./shadow-army-sim.js";
import { GateManager } from "./gate-sim.js";
import { DailyOrderManager } from "./daily-orders-sim.js";
import { RedGateManager } from "./red-gate-sim.js";
import { SocialSim } from "./social-sim.js";

export interface ActiveBuff {
  skillId: string;
  remainingSec: number;
  physAtkFlat: number;
  physDefFlat: number;
  knockbackImmune: boolean;
}

export interface SimPlayer {
  entityId: string;
  accountId: string;
  charId: string;
  charName: string;
  classId: string;
  kingdom: string;
  level: number;
  xp: number;
  yang: number;
  vit: number;
  intel: number;
  str: number;
  dex: number;
  statPoints: number;
  hp: number;
  maxHp: number;
  mp: number;
  maxMp: number;
  basePhysAtk: number;
  baseMagAtk: number;
  basePhysDef: number;
  baseMagDef: number;
  critChance: number;
  pierceChance: number;
  x: number;
  y: number;
  z: number;
  yaw: number;
  targetX: number;
  targetZ: number;
  moveSpeed: number;
  lastSeq: number;
  isDead: boolean;
  comboIndex: number;
  comboResetTimer: number;
  attackCdTimer: number;
  inCombatTimer: number;
  teleportCdTimer: number;
  skillCooldowns: Map<string, number>;
  activeBuffs: Map<string, ActiveBuff>;
  inventory: Map<string, SimInventoryItem>;
  /** equip slot -> inventory instanceId (items stay in inventory so they can be upgraded/sold) */
  equipped: Map<string, string>;
  activeDungeonId: string | null;
  activeRaidId: string | null;
  knownNeighbors: Set<string>;
}

export type MobFsmState = "IDLE" | "CHASE" | "ATTACK" | "LEASH" | "DEAD";

export interface SimMob {
  entityId: string;
  mobDefId: string;
  name: string;
  isMonolith: boolean;
  level: number;
  hp: number;
  maxHp: number;
  physAtk: number;
  physDef: number;
  magDef: number;
  moveSpeed: number;
  aggroRange: number;
  attackRange: number;
  attackCooldownSec: number;
  expReward: number;
  yangMin: number;
  yangMax: number;
  respawnSec: number;
  spawnX: number;
  spawnY: number;
  spawnZ: number;
  x: number;
  y: number;
  z: number;
  yaw: number;
  state: MobFsmState;
  aggroTargetId: string | null;
  attackCdTimer: number;
  staggerTimer: number;
  respawnTimer: number;
  isTemporaryGuardian: boolean;
  waveThresholds: number[];
  waveMobs: string[];
  waveCount: number;
  triggeredWaves: Set<number>;
}

export type WorldCombatEvent =
  | S2CCombatEvent
  | S2CEntityDied
  | S2CMonolithWave
  | S2CBuffApplied
  | S2CLevelUp
  | S2CStatsUpdated
  | S2CTeleported
  | S2CVitalsUpdated
  | S2CRespawned
  | S2CZoneBreachStarted
  | EconomyEvent;

export interface PlayerTickDelta {
  entityId: string;
  ackSeq: number;
  self: EntitySnapshot;
  entered: EntitySnapshot[];
  left: string[];
  nearby: EntitySnapshot[];
}

export interface WorldSimOptions {
  zoneId?: string;
  zoneSizeMeters?: number;
  aoiCellSize?: number;
  moveSpeed?: number;
  gameData?: ValidatedGameData;
  rng?: () => number;
}

export class WorldSim {
  readonly players = new Map<string, SimPlayer>();
  readonly mobs = new Map<string, SimMob>();
  readonly aoi: SpatialAoiGrid;
  readonly economy: EconomySim;
  readonly social: SocialSim;
  readonly quests: QuestEngine;
  readonly companions: MountAndPetManager;
  readonly dungeons: DungeonInstanceManager;
  readonly raids: RaidInstanceManager;
  readonly shadows: ShadowArmyManager;
  readonly gates: GateManager;
  readonly dailyOrders: DailyOrderManager;
  readonly redGates: RedGateManager;
  readonly pity: PityLootRoller;
  readonly zoneId: string;
  readonly halfBound: number;
  readonly defaultMoveSpeed: number;
  readonly gameData: ValidatedGameData;
  private readonly mobDefs = new Map<string, MobDef>();
  private readonly classDefs = new Map<string, ClassDef>();
  private readonly skillsByClassSlot = new Map<string, SkillDef>();
  readonly xpTable: XpLevelRequirement[];
  private readonly rng: () => number;
  private nextMobSeq = 1;
  private pendingEvents: WorldCombatEvent[] = [];

  constructor(options: WorldSimOptions = {}) {
    this.zoneId = options.zoneId ?? "village_solaris_1";
    this.halfBound = (options.zoneSizeMeters ?? 512) / 2;
    this.aoi = new SpatialAoiGrid(options.aoiCellSize ?? 32, 1);
    this.defaultMoveSpeed = options.moveSpeed ?? 7.6;
    this.gameData = options.gameData ?? loadAndValidateAllGameData();
    this.xpTable = buildXpTable(this.gameData.xpTable);
    this.rng = options.rng ?? Math.random;
    this.economy = new EconomySim(this.gameData, this.rng);
    this.social = new SocialSim();
    this.quests = new QuestEngine(
      this.gameData.quests.quests.map((q) => ({
        id: q.id,
        title: q.title,
        minLevel: q.minLevel,
        objectiveType: q.objectiveType,
        targetId: q.targetId,
        requiredCount: q.requiredCount,
        rewardXp: q.rewardXp,
        rewardYang: q.rewardYang,
        rewardItemDefId: q.rewardItemDefId,
      }))
    );
    this.companions = new MountAndPetManager();
    this.dungeons = new DungeonInstanceManager();
    this.raids = new RaidInstanceManager();
    this.shadows = new ShadowArmyManager();
    this.gates = new GateManager();
    this.dailyOrders = new DailyOrderManager(this.gameData.mobs.mobs, this.gameData.items.items);
    this.redGates = new RedGateManager(this.gameData.gates.gates);
    this.pity = new PityLootRoller(this.gameData, this.rng);

    for (const m of this.gameData.mobs.mobs) {
      this.mobDefs.set(m.id, m);
    }
    for (const c of this.gameData.classes.classes) {
      this.classDefs.set(c.id, c);
    }
    for (const sk of this.gameData.skills.skills) {
      this.skillsByClassSlot.set(`${sk.class_id}:${sk.slot}`, sk);
    }
  }

  private clampCoord(v: number): number {
    return Math.max(-this.halfBound, Math.min(this.halfBound, v));
  }

  drainCombatEvents(): WorldCombatEvent[] {
    const out = this.pendingEvents;
    this.pendingEvents = [];
    return out;
  }

  toPlayerSnapshot(p: SimPlayer): EntitySnapshot {
    return {
      id: p.entityId,
      name: p.charName,
      kind: "player",
      x: Math.round(p.x * 1000) / 1000,
      y: Math.round(p.y * 1000) / 1000,
      z: Math.round(p.z * 1000) / 1000,
      yaw: Math.round(p.yaw * 1000) / 1000,
      hp: p.hp,
      maxHp: p.maxHp,
      mp: p.mp,
      maxMp: p.maxMp,
      level: p.level,
      isDead: p.isDead,
    };
  }

  toMobSnapshot(m: SimMob): EntitySnapshot {
    return {
      id: m.entityId,
      name: m.name,
      kind: m.isMonolith ? "monolith" : "mob",
      x: Math.round(m.x * 1000) / 1000,
      y: Math.round(m.y * 1000) / 1000,
      z: Math.round(m.z * 1000) / 1000,
      yaw: Math.round(m.yaw * 1000) / 1000,
      hp: m.hp,
      maxHp: m.maxHp,
      level: m.level,
      isDead: m.state === "DEAD",
    };
  }

  getEntitySnapshot(entityId: string): EntitySnapshot | null {
    const p = this.players.get(entityId);
    if (p) return this.toPlayerSnapshot(p);
    const m = this.mobs.get(entityId);
    if (m && m.state !== "DEAD") return this.toMobSnapshot(m);
    return null;
  }

  spawnMob(
    mobDefId: string,
    x: number,
    z: number,
    options: { isTemporaryGuardian?: boolean; aggroTargetId?: string | null } = {}
  ): SimMob | null {
    const def = this.mobDefs.get(mobDefId);
    if (!def) return null;

    const entityId = `m_${this.nextMobSeq++}`;
    const sx = this.clampCoord(x);
    const sz = this.clampCoord(z);
    const isMonolith = def.archetype === "metin_stone";

    const mob: SimMob = {
      entityId,
      mobDefId: def.id,
      name: def.name,
      isMonolith,
      level: def.level,
      hp: def.max_hp,
      maxHp: def.max_hp,
      physAtk: def.phys_atk,
      physDef: def.phys_def,
      magDef: def.mag_def,
      moveSpeed: def.move_speed,
      aggroRange: def.aggro_range,
      attackRange: def.attack_range,
      attackCooldownSec: def.attack_cooldown_sec,
      expReward: def.exp_reward,
      yangMin: def.yang_min,
      yangMax: def.yang_max,
      respawnSec: def.respawn_sec,
      spawnX: sx,
      spawnY: 0,
      spawnZ: sz,
      x: sx,
      y: 0,
      z: sz,
      yaw: 0,
      state: options.aggroTargetId && !isMonolith ? "CHASE" : "IDLE",
      aggroTargetId: options.aggroTargetId ?? null,
      attackCdTimer: 0,
      staggerTimer: 0,
      respawnTimer: 0,
      isTemporaryGuardian: options.isTemporaryGuardian ?? false,
      waveThresholds: def.wave_thresholds ?? [],
      waveMobs: def.wave_mobs ?? [],
      waveCount: def.wave_count ?? 4,
      triggeredWaves: new Set<number>(),
    };

    this.mobs.set(entityId, mob);
    this.aoi.upsert(entityId, mob.x, mob.z);
    return mob;
  }

  addPlayer(params: {
    entityId: string;
    accountId: string;
    charId: string;
    charName: string;
    classId?: string;
    kingdom?: string;
    level?: number;
    hp?: number;
    mp?: number;
    yang?: number;
    xp?: number;
    vit?: number;
    intel?: number;
    str?: number;
    dex?: number;
    statPoints?: number;
    x?: number;
    y?: number;
    z?: number;
  }): SimPlayer {
    const startX = this.clampCoord(params.x ?? 0);
    const startY = params.y ?? 0;
    const startZ = this.clampCoord(params.z ?? 0);
    const classId = params.classId ?? "warrior";
    const classDef = this.classDefs.get(classId) ?? this.gameData.classes.classes[0]!;
    const level = params.level ?? 1;
    const vit = params.vit ?? classDef.baseStats.vit;
    const intel = params.intel ?? classDef.baseStats.intel;
    const str = params.str ?? classDef.baseStats.str;
    const dex = params.dex ?? classDef.baseStats.dex;
    const derived = computeDerivedCombatStats(classDef, level, vit, intel, str, dex);
    const maxHp = derived.maxHp;
    const maxMp = derived.maxMp;
    const hp = params.hp !== undefined ? Math.max(1, Math.min(params.hp, maxHp)) : maxHp;
    const mp = params.mp !== undefined ? Math.max(0, Math.min(params.mp, maxMp)) : maxMp;

    const player: SimPlayer = {
      entityId: params.entityId,
      accountId: params.accountId,
      charId: params.charId,
      charName: params.charName,
      classId,
      kingdom: params.kingdom ?? "solaris",
      level,
      xp: params.xp ?? 0,
      yang: params.yang ?? 500,
      vit,
      intel,
      str,
      dex,
      statPoints: params.statPoints ?? 0,
      hp,
      maxHp,
      mp,
      maxMp,
      basePhysAtk: derived.physAtk,
      baseMagAtk: derived.magAtk,
      basePhysDef: derived.physDef,
      baseMagDef: derived.magDef,
      critChance: derived.critChance,
      pierceChance: derived.pierceChance,
      x: startX,
      y: startY,
      z: startZ,
      yaw: 0,
      targetX: startX,
      targetZ: startZ,
      moveSpeed: this.defaultMoveSpeed,
      lastSeq: 0,
      isDead: false,
      comboIndex: 0,
      comboResetTimer: 0,
      attackCdTimer: 0,
      inCombatTimer: 0,
      teleportCdTimer: 0,
      skillCooldowns: new Map<string, number>(),
      activeBuffs: new Map<string, ActiveBuff>(),
      inventory: new Map<string, SimInventoryItem>(),
      equipped: new Map<string, string>(),
      activeDungeonId: null,
      activeRaidId: null,
      knownNeighbors: new Set<string>(),
    };

    this.players.set(player.entityId, player);
    this.aoi.upsert(player.entityId, player.x, player.z);
    return player;
  }

  /** Starter gear mirrored from the Godot client so online mode is server-authoritative. */
  giveStarterLoadout(player: SimPlayer): void {
    if (player.inventory.size > 0) return;
    const loadout: Array<{
      itemDefId: string;
      qty: number;
      upgradeLevel?: number;
      equipSlot?: string;
    }> = [
        { itemDefId: "sword_recruit", qty: 1, equipSlot: "weapon" },
        { itemDefId: "armor_monk", qty: 1 },
        { itemDefId: "greatsword_crescent", qty: 1 },
        { itemDefId: "potion_red_s", qty: 20 },
        { itemDefId: "potion_blue_s", qty: 10 },
        { itemDefId: "mat_iron_shard", qty: 4 },
        { itemDefId: "scroll_blessed", qty: 1 },
      ];
    for (const entry of loadout) {
      const item = this.economy.giveItem(
        player,
        entry.itemDefId,
        entry.qty,
        entry.upgradeLevel ?? 0
      );
      if (item && entry.equipSlot) {
        player.equipped.set(entry.equipSlot, item.instanceId);
      }
    }
  }

  buildInventorySync(player: SimPlayer): S2CInventorySync {
    const items: InventoryItemSnapshot[] = [];
    for (const it of player.inventory.values()) {
      items.push({
        instanceId: it.instanceId,
        itemDefId: it.itemDefId,
        qty: it.qty,
        upgradeLevel: it.upgradeLevel,
      });
    }
    const equipped: EquippedItemSnapshot[] = [];
    for (const [slot, instanceId] of player.equipped.entries()) {
      equipped.push({ slot, instanceId });
    }
    return {
      v: PROTOCOL_VERSION,
      t: "INVENTORY_SYNC",
      entityId: player.entityId,
      items,
      equipped,
      yang: player.yang,
    };
  }

  buildVitals(player: SimPlayer): S2CVitalsUpdated {
    return {
      v: PROTOCOL_VERSION,
      t: "VITALS_UPDATED",
      entityId: player.entityId,
      hp: player.hp,
      maxHp: player.maxHp,
      mp: player.mp,
      maxMp: player.maxMp,
      yang: player.yang,
    };
  }

  buildRespawned(player: SimPlayer): S2CRespawned {
    return {
      v: PROTOCOL_VERSION,
      t: "RESPAWNED",
      entityId: player.entityId,
      x: player.x,
      y: player.y,
      z: player.z,
      hp: player.hp,
      maxHp: player.maxHp,
      mp: player.mp,
      maxMp: player.maxMp,
    };
  }

  /** Uses a consumable from the server-authoritative inventory. */
  useItem(entityId: string, itemInstanceId: string): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p || p.isDead) return { ok: false, reason: "PLAYER_UNAVAILABLE" };
    const item = p.inventory.get(itemInstanceId);
    if (!item) return { ok: false, reason: "ITEM_NOT_FOUND" };
    const def = this.economy.itemDefs.get(item.itemDefId);
    if (!def || def.type !== "consumable") return { ok: false, reason: "ITEM_NOT_CONSUMABLE" };
    if (def.heal_hp <= 0 && def.heal_mp <= 0) {
      return { ok: false, reason: "ITEM_HAS_NO_EFFECT" };
    }
    p.hp = Math.min(p.maxHp, p.hp + def.heal_hp);
    p.mp = Math.min(p.maxMp, p.mp + def.heal_mp);
    item.qty -= 1;
    if (item.qty <= 0) {
      p.inventory.delete(itemInstanceId);
    }
    this.pendingEvents.push(this.buildVitals(p));
    return { ok: true };
  }

  /** Respawns a dead player at the zone safe spawn with partial health. */
  respawnPlayer(entityId: string): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p) return { ok: false, reason: "PLAYER_NOT_FOUND" };
    if (!p.isDead) return { ok: false, reason: "PLAYER_NOT_DEAD" };

    const zoneDef = this.gameData.zones.zones.find((z) => z.id === this.zoneId);
    const spawn = zoneDef?.safeSpawn ?? { x: 0, y: 0, z: 0 };
    p.x = this.clampCoord(spawn.x);
    p.y = spawn.y;
    p.z = this.clampCoord(spawn.z);
    p.targetX = p.x;
    p.targetZ = p.z;
    p.hp = Math.max(1, Math.floor(p.maxHp * 0.55));
    p.mp = p.maxMp;
    p.isDead = false;
    p.inCombatTimer = 0;
    p.activeBuffs.clear();
    this.aoi.upsert(p.entityId, p.x, p.z);
    this.pendingEvents.push(this.buildRespawned(p));
    return { ok: true };
  }

  /** Snapshot ADVENTURE_STATE live: quest, cavalcature, pet, dungeon e raid del player. */
  buildAdventureState(p: SimPlayer, message?: string): S2CAdventureState {
    const progress = new Map(
      this.quests.getProgressForChar(p.charId).map((pr) => [pr.questId, pr])
    );
    const quests = this.quests.getDefinitions().map((def) => {
      const pr = progress.get(def.id);
      return {
        questId: def.id,
        title: def.title,
        objectiveType: def.objectiveType,
        targetId: def.targetId,
        progress: pr?.progress ?? 0,
        requiredCount: def.requiredCount,
        status: pr ? pr.status : ("AVAILABLE" as const),
        minLevel: def.minLevel,
        rewardXp: def.rewardXp,
        rewardYang: def.rewardYang,
      };
    });
    const comp = this.companions.getState(p.charId);
    const dungeonInst = p.activeDungeonId
      ? this.dungeons.instances.get(p.activeDungeonId)
      : undefined;
    const raidInst = p.activeRaidId ? this.raids.raids.get(p.activeRaidId) : undefined;
    return {
      v: PROTOCOL_VERSION,
      t: "ADVENTURE_STATE",
      quests,
      mounts: LAUNCH_MOUNTS.map((m) => ({
        id: m.id,
        name: m.name,
        speedBonusPct: m.speedBonusPct,
        active: comp.activeMountId === m.id,
      })),
      activeMountId: comp.activeMountId,
      activePetId: comp.activePetId,
      dungeon: dungeonInst
        ? {
          instanceId: dungeonInst.instanceId,
          name: dungeonInst.name,
          currentFloor: dungeonInst.currentFloor,
          status: dungeonInst.status,
          remainingSeconds: dungeonInst.remainingSeconds,
          floors: dungeonInst.floors.map((f) => ({
            floorNumber: f.floorNumber,
            title: f.title,
            objectivesRemaining: f.objectivesRemaining,
            cleared: f.cleared,
          })),
        }
        : null,
      raid: raidInst
        ? {
          raidId: raidInst.raidId,
          name: raidInst.name,
          weekKey: raidInst.weekKey,
          status: raidInst.status,
          encounters: raidInst.encounters.map((e) => ({
            bossId: e.bossId,
            name: e.name,
            defeated: e.defeated,
            raidTokenReward: e.raidTokenReward,
          })),
        }
        : null,
      message,
      // alone leveling systems
      shadows: this.shadows.listFor(p.charId),
      gate: this.gates.snapshotFor(p.charId),
      dailyOrders: this.dailyOrders.snapshotFor(p.charId),
      dailyStreak: this.dailyOrders.getStreak(p.charId),
    };
  }

  /** Handler autoritativo per le ADVENTURE_ACTION (quest, mount, pet, dungeon, raid, alone leveling). */
  handleAdventureAction(
    entityId: string,
    msg: {
      action: AdventureAction;
      questId?: string;
      mountId?: string;
      petId?: string;
      bossId?: string;
      shadowId?: string;
      gateId?: string;
      orderId?: string;
    }
  ): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p || p.isDead) return { ok: false, reason: "PLAYER_UNAVAILABLE" };

    switch (msg.action) {
      case "STATUS":
        return { ok: true };

      case "QUEST_ACCEPT": {
        if (!msg.questId) return { ok: false, reason: "QUEST_ID_REQUIRED" };
        const res = this.quests.acceptQuest(p.charId, msg.questId, p.level);
        return res.ok ? { ok: true } : { ok: false, reason: res.reason };
      }

      case "QUEST_TURN_IN": {
        if (!msg.questId) return { ok: false, reason: "QUEST_ID_REQUIRED" };
        const res = this.quests.turnInQuest(p.charId, msg.questId);
        if (!res.ok || !res.rewards) return { ok: false, reason: res.reason };
        p.yang += res.rewards.yang;
        if (res.rewards.itemDefId) {
          this.economy.giveItem(p, res.rewards.itemDefId, 1);
        }
        const xpRes = applyXpGain(
          p.level,
          p.xp,
          res.rewards.xp,
          this.xpTable,
          this.gameData.balance
        );
        p.level = xpRes.newLevel;
        p.xp = xpRes.newXp;
        if (xpRes.levelsGained > 0) {
          p.statPoints += xpRes.statPointsEarned;
          this.recomputePlayerStats(p, true);
          this.pendingEvents.push({
            v: PROTOCOL_VERSION,
            t: "LEVEL_UP",
            entityId: p.entityId,
            newLevel: p.level,
            xp: p.xp,
            xpRequired: xpRes.xpRequiredForNext,
            statPointsAvailable: p.statPoints,
            maxHp: p.maxHp,
            maxMp: p.maxMp,
          });
        }
        this.pendingEvents.push(this.buildVitals(p));
        return { ok: true };
      }

      case "MOUNT_SUMMON": {
        if (!msg.mountId) return { ok: false, reason: "MOUNT_ID_REQUIRED" };
        const res = this.companions.summonMount(p.charId, msg.mountId, p.inCombatTimer > 0);
        if (!res.ok) return { ok: false, reason: res.reason };
        p.moveSpeed = this.defaultMoveSpeed * (res.speedMultiplier ?? 1);
        return { ok: true };
      }

      case "MOUNT_DISMOUNT": {
        this.companions.dismount(p.charId);
        p.moveSpeed = this.defaultMoveSpeed;
        return { ok: true };
      }

      case "PET_SUMMON": {
        this.companions.summonLootPet(p.charId, msg.petId ?? "pet_default");
        return { ok: true };
      }

      case "DUNGEON_CREATE": {
        if (p.activeDungeonId) return { ok: false, reason: "DUNGEON_ALREADY_ACTIVE" };
        const inst = this.dungeons.createInstance({ memberCharIds: [p.charId] });
        p.activeDungeonId = inst.instanceId;
        return { ok: true };
      }

      case "DUNGEON_KILL": {
        if (!p.activeDungeonId) return { ok: false, reason: "NO_ACTIVE_DUNGEON" };
        const res = this.dungeons.recordObjectiveKill(p.activeDungeonId);
        return res.ok ? { ok: true } : { ok: false, reason: "OBJECTIVE_NOT_RECORDABLE" };
      }

      case "DUNGEON_CLAIM": {
        if (!p.activeDungeonId) return { ok: false, reason: "NO_ACTIVE_DUNGEON" };
        const res = this.dungeons.claimFinalChest(p.activeDungeonId, p.charId, this.pity);
        if (!res.ok || !res.loot) return { ok: false, reason: res.reason };
        p.yang += res.loot.yang;
        for (const it of res.loot.items) {
          this.economy.giveItem(p, it.itemDefId, it.qty);
        }
        this.pendingEvents.push(this.buildVitals(p));
        return { ok: true };
      }

      case "RAID_CREATE": {
        if (p.activeRaidId) return { ok: false, reason: "RAID_ALREADY_ACTIVE" };
        const res = this.raids.createRaid([p.charId]);
        if (!res.ok || !res.raid) return { ok: false, reason: res.reason };
        p.activeRaidId = res.raid.raidId;
        return { ok: true };
      }

      case "RAID_DEFEAT": {
        if (!p.activeRaidId) return { ok: false, reason: "NO_ACTIVE_RAID" };
        if (!msg.bossId) return { ok: false, reason: "BOSS_ID_REQUIRED" };
        const res = this.raids.defeatBoss(p.activeRaidId, msg.bossId);
        return res.ok ? { ok: true } : { ok: false, reason: res.reason };
      }

      // === alone leveling ===

      case "SHADOW_LIST":
        return { ok: true };

      case "SHADOW_TOGGLE": {
        if (!msg.shadowId) return { ok: false, reason: "SHADOW_ID_REQUIRED" };
        const res = this.shadows.toggleActive(p.charId, msg.shadowId);
        return res.ok ? { ok: true } : { ok: false, reason: res.reason };
      }

      case "GATE_LIST":
        return { ok: true };

      case "GATE_ENTER": {
        if (!msg.gateId) return { ok: false, reason: "GATE_ID_REQUIRED" };
        const res = this.gates.enterGate(p.charId, msg.gateId, p.level);
        return res.ok ? { ok: true } : { ok: false, reason: res.reason };
      }

      case "GATE_CLAIM": {
        const res = this.gates.claim(p.charId);
        if (!res.ok || !res.rewards) return { ok: false, reason: res.reason };
        p.yang += res.rewards.yang;
        const xpRes = applyXpGain(
          p.level,
          p.xp,
          res.rewards.xp,
          this.xpTable,
          this.gameData.balance
        );
        p.level = xpRes.newLevel;
        p.xp = xpRes.newXp;
        if (xpRes.levelsGained > 0) {
          p.statPoints += xpRes.statPointsEarned;
          this.recomputePlayerStats(p, true);
          this.pendingEvents.push({
            v: PROTOCOL_VERSION,
            t: "LEVEL_UP",
            entityId: p.entityId,
            newLevel: p.level,
            xp: p.xp,
            xpRequired: xpRes.xpRequiredForNext,
            statPointsAvailable: p.statPoints,
            maxHp: p.maxHp,
            maxMp: p.maxMp,
          });
        }
        this.pendingEvents.push(this.buildVitals(p));
        return { ok: true };
      }

      case "DAILY_LIST":
        return { ok: true };

      case "DAILY_CLAIM": {
        if (!msg.orderId) return { ok: false, reason: "ORDER_ID_REQUIRED" };
        const res = this.dailyOrders.claim(p.charId, msg.orderId);
        if (!res.ok || !res.rewards) return { ok: false, reason: res.reason };
        p.yang += res.rewards.yang;
        const xpRes = applyXpGain(
          p.level,
          p.xp,
          res.rewards.xp,
          this.xpTable,
          this.gameData.balance
        );
        p.level = xpRes.newLevel;
        p.xp = xpRes.newXp;
        if (xpRes.levelsGained > 0) {
          p.statPoints += xpRes.statPointsEarned;
          this.recomputePlayerStats(p, true);
          this.pendingEvents.push({
            v: PROTOCOL_VERSION,
            t: "LEVEL_UP",
            entityId: p.entityId,
            newLevel: p.level,
            xp: p.xp,
            xpRequired: xpRes.xpRequiredForNext,
            statPointsAvailable: p.statPoints,
            maxHp: p.maxHp,
            maxMp: p.maxMp,
          });
        }
        this.pendingEvents.push(this.buildVitals(p));
        return { ok: true };
      }
    }
  }

  removePlayer(entityId: string): string[] {
    const p = this.players.get(entityId);
    if (!p) {
      return [];
    }
    const notifiedNeighbors: string[] = [];
    for (const other of this.players.values()) {
      if (other.knownNeighbors.delete(entityId)) {
        notifiedNeighbors.push(other.entityId);
      }
    }
    for (const m of this.mobs.values()) {
      if (m.aggroTargetId === entityId) {
        m.aggroTargetId = null;
        if (m.state === "CHASE" || m.state === "ATTACK") {
          m.state = "LEASH";
        }
      }
    }
    this.aoi.remove(entityId);
    this.players.delete(entityId);
    return notifiedNeighbors;
  }

  queueMoveInput(entityId: string, seq: number, targetX: number, targetZ: number, yaw: number): void {
    const p = this.players.get(entityId);
    if (!p || p.isDead) return;
    if (seq < p.lastSeq) {
      return;
    }
    p.lastSeq = seq;
    p.targetX = this.clampCoord(targetX);
    p.targetZ = this.clampCoord(targetZ);
    if (Number.isFinite(yaw)) {
      p.yaw = yaw;
    }
  }

  private getEffectivePhysAtk(p: SimPlayer): number {
    let atk = p.basePhysAtk;
    for (const buff of p.activeBuffs.values()) {
      atk += buff.physAtkFlat;
    }
    atk += this.shadows.getCombatBonuses(p.charId).physAtkFlat;
    return atk;
  }

  private getEffectivePhysDef(p: SimPlayer): number {
    let def = p.basePhysDef;
    for (const buff of p.activeBuffs.values()) {
      def += buff.physDefFlat;
    }
    def += this.shadows.getCombatBonuses(p.charId).physDefFlat;
    return def;
  }

  /**
   * 4-hit Cleave basic attack (data-driven from balance.json).
   * 4th hit applies finisherKnockbackM (3.4m) + finisherStaggerSec (0.35s) to non-monolith mobs.
   */
  performBasicAttack(entityId: string, preferredTargetId?: string): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p || p.isDead) return { ok: false, reason: "PLAYER_UNAVAILABLE" };
    if (p.attackCdTimer > 0) return { ok: false, reason: "ATTACK_COOLDOWN" };

    const combatCfg = this.gameData.balance.combat;
    const comboStep = (p.comboIndex % 4) + 1; // 1..4
    const mult = combatCfg.comboMultipliers[comboStep - 1] ?? 1.0;
    const isFinisher = comboStep === 4;
    const cleaveRange = 3.8;

    const targets = this.findMobTargetsInRadius(p, cleaveRange, preferredTargetId);
    if (targets.length === 0) {
      return { ok: false, reason: "NO_TARGET_IN_RANGE" };
    }

    p.comboIndex = comboStep % 4;
    p.comboResetTimer = 1.6;
    p.attackCdTimer = 0.35;
    p.inCombatTimer = 5.0;

    const atkPower = this.getEffectivePhysAtk(p);
    for (const mob of targets) {
      const hit = resolveHitDamage({
        attackPower: atkPower,
        targetDefense: mob.physDef,
        multiplier: mult,
        critChance: p.critChance,
        pierceChance: p.pierceChance,
        rng: this.rng,
      });

      const kbApplied = isFinisher && !mob.isMonolith;
      if (kbApplied) {
        this.applyKnockbackToMob(mob, p.x, p.z, combatCfg.finisherKnockbackM, combatCfg.finisherStaggerSec);
      }
      this.applyDamageToMob(p, mob, hit.damage, hit.isCrit, hit.isPierce, kbApplied, undefined, comboStep);
    }

    return { ok: true };
  }

  /**
   * Active class skill cast (keys 1-4 / Q-W-E-R) driven by skills.json.
   */
  castSkillSlot(
    entityId: string,
    slot: number,
    preferredTargetId?: string
  ): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p || p.isDead) return { ok: false, reason: "PLAYER_UNAVAILABLE" };

    const skill = this.skillsByClassSlot.get(`${p.classId}:${slot}`);
    if (!skill) return { ok: false, reason: "SKILL_NOT_FOUND" };

    const cdRem = p.skillCooldowns.get(skill.id) ?? 0;
    if (cdRem > 0) return { ok: false, reason: "SKILL_ON_COOLDOWN" };
    if (p.mp < skill.mp_cost) return { ok: false, reason: "INSUFFICIENT_MP" };

    if (skill.type === "buff_self") {
      p.mp -= skill.mp_cost;
      p.skillCooldowns.set(skill.id, skill.cooldown_sec);
      const flatAtk = Number(skill.buff_bonuses["phys_atk_flat"] ?? 0);
      const flatDef = Number(skill.buff_bonuses["phys_def_flat"] ?? 0);
      const kbImmune = Boolean(skill.buff_bonuses["knockback_immune"] ?? false);
      p.activeBuffs.set(skill.id, {
        skillId: skill.id,
        remainingSec: skill.duration_sec,
        physAtkFlat: flatAtk,
        physDefFlat: flatDef,
        knockbackImmune: kbImmune,
      });
      this.pendingEvents.push({
        v: PROTOCOL_VERSION,
        t: "BUFF_APPLIED",
        entityId: p.entityId,
        skillId: skill.id,
        durationSec: skill.duration_sec,
      });
      return { ok: true };
    }

    const radius = Math.max(skill.range_m, skill.aoe_radius_m, 3.5);
    const targets = this.findMobTargetsInRadius(p, radius, preferredTargetId);
    if (targets.length === 0) {
      return { ok: false, reason: "NO_TARGET_IN_RANGE" };
    }

    p.mp -= skill.mp_cost;
    p.skillCooldowns.set(skill.id, skill.cooldown_sec);

    const isMag = skill.damage_school === "magical";
    const atkPower = isMag ? p.baseMagAtk : this.getEffectivePhysAtk(p);
    const hits = Math.max(1, skill.hit_count);

    for (const mob of targets) {
      for (let h = 0; h < hits; h++) {
        if (mob.state === "DEAD") break;
        const hit = resolveHitDamage({
          attackPower: atkPower,
          targetDefense: isMag ? mob.magDef : mob.physDef,
          multiplier: skill.multiplier,
          critChance: p.critChance,
          pierceChance: p.pierceChance,
          rng: this.rng,
        });
        const kbApplied = h === hits - 1 && skill.knockback_m > 0 && !mob.isMonolith;
        if (kbApplied) {
          this.applyKnockbackToMob(mob, p.x, p.z, skill.knockback_m, 0.35);
        }
        this.applyDamageToMob(p, mob, hit.damage, hit.isCrit, hit.isPierce, kbApplied, skill.id);
      }
    }

    return { ok: true };
  }

  private findMobTargetsInRadius(
    p: SimPlayer,
    radius: number,
    preferredTargetId?: string
  ): SimMob[] {
    const out: SimMob[] = [];
    if (preferredTargetId) {
      const pref = this.mobs.get(preferredTargetId);
      if (pref && pref.state !== "DEAD" && Math.hypot(pref.x - p.x, pref.z - p.z) <= radius + 1.0) {
        out.push(pref);
      }
    }
    for (const m of this.mobs.values()) {
      if (m.state === "DEAD" || m.entityId === preferredTargetId) continue;
      if (Math.hypot(m.x - p.x, m.z - p.z) <= radius) {
        out.push(m);
      }
    }
    return out;
  }

  private applyKnockbackToMob(
    mob: SimMob,
    fromX: number,
    fromZ: number,
    distance: number,
    staggerSec: number
  ): void {
    const dx = mob.x - fromX;
    const dz = mob.z - fromZ;
    const len = Math.hypot(dx, dz);
    const nx = len > 0.001 ? dx / len : 1;
    const nz = len > 0.001 ? dz / len : 0;
    mob.x = this.clampCoord(mob.x + nx * distance);
    mob.z = this.clampCoord(mob.z + nz * distance);
    mob.staggerTimer = Math.max(mob.staggerTimer, staggerSec);
    this.aoi.upsert(mob.entityId, mob.x, mob.z);
  }

  private applyDamageToMob(
    attacker: SimPlayer,
    mob: SimMob,
    damage: number,
    isCrit: boolean,
    isPierce: boolean,
    knockbackApplied: boolean,
    skillId?: string,
    comboStep?: number
  ): void {
    if (mob.state === "DEAD") return;
    mob.hp = Math.max(0, mob.hp - damage);
    if (attacker.activeRaidId) {
      this.raids.recordContribution(attacker.activeRaidId, attacker.charId, damage, 0);
    }

    if (!mob.isMonolith && mob.aggroTargetId === null) {
      mob.aggroTargetId = attacker.entityId;
      mob.state = "CHASE";
    }

    this.pendingEvents.push({
      v: PROTOCOL_VERSION,
      t: "COMBAT_EVENT",
      attackerId: attacker.entityId,
      targetId: mob.entityId,
      damage,
      isCrit,
      isPierce,
      skillId,
      comboStep,
      knockbackApplied,
      targetHp: mob.hp,
      targetMaxHp: mob.maxHp,
    });

    if (mob.hp <= 0) {
      this.killMob(attacker, mob);
      return;
    }

    if (mob.isMonolith) {
      this.checkMonolithWaves(attacker, mob);
    }
  }

  private checkMonolithWaves(attacker: SimPlayer, monolith: SimMob): void {
    const hpRatio = monolith.hp / Math.max(1, monolith.maxHp);
    for (const threshold of monolith.waveThresholds) {
      if (hpRatio <= threshold && !monolith.triggeredWaves.has(threshold)) {
        monolith.triggeredWaves.add(threshold);
        const spawnedIds: string[] = [];
        for (let i = 0; i < monolith.waveCount; i++) {
          const angle = (Math.PI * 2 * i) / Math.max(1, monolith.waveCount);
          const gx = monolith.x + Math.cos(angle) * 3.5;
          const gz = monolith.z + Math.sin(angle) * 3.5;
          const mobDefId = monolith.waveMobs[i % monolith.waveMobs.length];
          if (!mobDefId) continue;
          const guard = this.spawnMob(mobDefId, gx, gz, {
            isTemporaryGuardian: true,
            aggroTargetId: attacker.entityId,
          });
          if (guard) {
            spawnedIds.push(guard.entityId);
          }
        }
        this.pendingEvents.push({
          v: PROTOCOL_VERSION,
          t: "MONOLITH_WAVE",
          monolithId: monolith.entityId,
          monolithName: monolith.name,
          threshold,
          spawnedIds,
        });
      }
    }
  }

  private killMob(killer: SimPlayer, mob: SimMob): void {
    mob.state = "DEAD";
    mob.aggroTargetId = null;
    mob.respawnTimer = mob.respawnSec;
    this.aoi.remove(mob.entityId);

    const yangSpan = Math.max(0, mob.yangMax - mob.yangMin);
    const yangReward = mob.yangMin + Math.floor(this.rng() * (yangSpan + 1));
    killer.yang += yangReward;

    const diedEvent: S2CEntityDied = {
      v: PROTOCOL_VERSION,
      t: "ENTITY_DIED",
      entityId: mob.entityId,
      killerId: killer.entityId,
      xpReward: mob.expReward,
      yangReward,
    };
    this.pendingEvents.push(diedEvent);

    // Share XP with nearby party members (+15% group bonus per extra member, max +60%)
    const xpRecipients = this.social.getXpShareRecipients(killer, this.players, 40.0);
    const groupBonusMult = 1 + Math.min(0.6, (xpRecipients.length - 1) * 0.15);
    const xpPerMember = Math.max(1, Math.round((mob.expReward * groupBonusMult) / xpRecipients.length));

    for (const recipient of xpRecipients) {
      const simP = this.players.get(recipient.entityId);
      if (!simP) continue;
      const xpRes = applyXpGain(
        simP.level,
        simP.xp,
        xpPerMember,
        this.xpTable,
        this.gameData.balance
      );
      simP.level = xpRes.newLevel;
      simP.xp = xpRes.newXp;

      if (xpRes.levelsGained > 0) {
        simP.statPoints += xpRes.statPointsEarned;
        this.recomputePlayerStats(simP, true);
        this.pendingEvents.push({
          v: PROTOCOL_VERSION,
          t: "LEVEL_UP",
          entityId: simP.entityId,
          newLevel: simP.level,
          xp: simP.xp,
          xpRequired: xpRes.xpRequiredForNext,
          statPointsAvailable: simP.statPoints,
          maxHp: simP.maxHp,
          maxMp: simP.maxMp,
        });
      }
    }

    const mobDef = this.mobDefs.get(mob.mobDefId);
    if (mobDef) {
      const dropEvents = this.economy.spawnMobDrops(mobDef, mob.x, mob.z, killer.entityId);
      for (const ev of dropEvents) {
        this.pendingEvents.push(ev);
      }
    }

    // Quest + dungeon progression hooks for the killer
    const objectiveType = mob.isMonolith ? "DESTROY_MONOLITH" : "KILL_MOB";
    this.quests.recordEvent(killer.charId, objectiveType, mob.mobDefId, 1);
    this.dailyOrders.recordEvent(killer.charId, objectiveType, mob.mobDefId, 1);
    this.gates.recordKill(killer.charId);
    if (killer.activeDungeonId) {
      this.dungeons.recordObjectiveKill(killer.activeDungeonId);
    }

    // alone leveling: estrazione ombra da élite/boss/Monoliti ("Sorge!")
    if (mobDef) {
      const extract = this.shadows.tryExtract(
        killer.charId,
        mobDef.id,
        mobDef.name,
        mobDef.archetype,
        mobDef.level,
        this.rng
      );
      if (extract.ok && extract.shadow) {
        diedEvent.shadowExtracted = true;
        diedEvent.shadowRank = extract.shadow.rank;
        diedEvent.pos = { x: mob.x, y: mob.y, z: mob.z };
      }
    }

    // Red Gate: alla morte del boss è garantito il PRIMO Risveglio/Estrazione
    const gateDefeat = this.redGates.markBossDefeated(mob.entityId);
    if (gateDefeat?.firstDefeat && !diedEvent.shadowExtracted && mobDef) {
      const arisen = this.shadows.tryExtract(
        killer.charId,
        mobDef.id,
        mobDef.name,
        "boss",
        mobDef.level,
        () => 0 // prima estrazione garantita sul primo boss Red Gate sconfitto
      );
      if (arisen.ok && arisen.shadow) {
        diedEvent.shadowExtracted = true;
        diedEvent.shadowRank = arisen.shadow.rank;
        diedEvent.pos = { x: mob.x, y: mob.y, z: mob.z };
      }
    }

    if (mob.isTemporaryGuardian) {
      this.mobs.delete(mob.entityId);
    }
  }

  private recomputePlayerStats(p: SimPlayer, fullHeal: boolean = false): void {
    const classDef = this.classDefs.get(p.classId) ?? this.gameData.classes.classes[0]!;
    const derived = computeDerivedCombatStats(classDef, p.level, p.vit, p.intel, p.str, p.dex);
    p.maxHp = derived.maxHp;
    p.maxMp = derived.maxMp;
    p.basePhysAtk = derived.physAtk;
    p.baseMagAtk = derived.magAtk;
    p.basePhysDef = derived.physDef;
    p.baseMagDef = derived.magDef;
    p.critChance = derived.critChance;
    p.pierceChance = derived.pierceChance;
    if (fullHeal) {
      p.hp = p.maxHp;
      p.mp = p.maxMp;
    } else {
      p.hp = Math.min(p.hp, p.maxHp);
      p.mp = Math.min(p.mp, p.maxMp);
    }
  }

  allocateStat(
    entityId: string,
    stat: "vit" | "intel" | "str" | "dex",
    points: number = 1
  ): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p) return { ok: false, reason: "PLAYER_NOT_FOUND" };
    if (!Number.isInteger(points) || points <= 0) return { ok: false, reason: "INVALID_POINTS" };
    if (p.statPoints < points) return { ok: false, reason: "INSUFFICIENT_STAT_POINTS" };

    p[stat] += points;
    p.statPoints -= points;
    this.recomputePlayerStats(p, false);

    this.pendingEvents.push({
      v: PROTOCOL_VERSION,
      t: "STATS_UPDATED",
      entityId: p.entityId,
      vit: p.vit,
      intel: p.intel,
      str: p.str,
      dex: p.dex,
      statPointsAvailable: p.statPoints,
      maxHp: p.maxHp,
      maxMp: p.maxMp,
      physAtk: p.basePhysAtk,
      magAtk: p.baseMagAtk,
      physDef: p.basePhysDef,
      magDef: p.baseMagDef,
    });
    return { ok: true };
  }

  pickupLoot(entityId: string, dropId: string): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p) return { ok: false, reason: "PLAYER_NOT_FOUND" };
    const res = this.economy.pickupLoot(p, dropId);
    if (res.event) this.pendingEvents.push(res.event);
    if (res.ok && res.pickedItemId) {
      this.quests.recordEvent(p.charId, "COLLECT_ITEM", res.pickedItemId, Math.max(1, res.pickedQty ?? 1));
      this.dailyOrders.recordEvent(p.charId, "COLLECT_ITEM", res.pickedItemId, Math.max(1, res.pickedQty ?? 1));
    }
    return { ok: res.ok, reason: res.reason };
  }

  upgradeItem(
    entityId: string,
    itemInstanceId: string,
    useBlessedScroll: boolean
  ): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p) return { ok: false, reason: "PLAYER_NOT_FOUND" };
    const res = this.economy.attemptUpgrade(p, itemInstanceId, useBlessedScroll);
    if (res.event) this.pendingEvents.push(res.event);
    return { ok: res.ok, reason: res.reason };
  }

  sellItem(entityId: string, itemInstanceId: string, qty: number = 1): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p) return { ok: false, reason: "PLAYER_NOT_FOUND" };
    const res = this.economy.sellItemToMerchant(p, itemInstanceId, qty);
    if (res.event) this.pendingEvents.push(res.event);
    return { ok: res.ok, reason: res.reason };
  }

  autoLootNearby(entityId: string): { ok: boolean; pickedCount: number; reason?: string } {
    const p = this.players.get(entityId);
    if (!p || p.isDead) return { ok: false, pickedCount: 0, reason: "PLAYER_UNAVAILABLE" };

    let pickedCount = 0;
    const lootRadius = this.companions.getAutoLootRadiusM(p.charId);
    for (const drop of Array.from(this.economy.drops.values())) {
      const res = this.economy.pickupLoot(p, drop.dropId, lootRadius);
      if (res.ok) {
        pickedCount += 1;
        if (res.event) this.pendingEvents.push(res.event);
        if (res.pickedItemId) {
          this.quests.recordEvent(p.charId, "COLLECT_ITEM", res.pickedItemId, Math.max(1, res.pickedQty ?? 1));
        }
      }
    }
    return { ok: true, pickedCount };
  }

  teleportToTravelStone(
    entityId: string,
    travelStoneId: string
  ): { ok: boolean; reason?: string } {
    const p = this.players.get(entityId);
    if (!p || p.isDead) return { ok: false, reason: "PLAYER_UNAVAILABLE" };
    if (p.inCombatTimer > 0) return { ok: false, reason: "IN_COMBAT" };
    if (p.teleportCdTimer > 0) return { ok: false, reason: "TELEPORT_ON_COOLDOWN" };

    const zoneDef = this.gameData.zones.zones.find((z) => z.id === this.zoneId);
    const stone = zoneDef?.travelStones.find((ts) => ts.id === travelStoneId);
    if (!stone) return { ok: false, reason: "TRAVEL_STONE_NOT_FOUND" };

    p.x = this.clampCoord(stone.pos.x);
    p.y = stone.pos.y;
    p.z = this.clampCoord(stone.pos.z);
    p.targetX = p.x;
    p.targetZ = p.z;
    p.teleportCdTimer = 10.0;
    this.aoi.upsert(p.entityId, p.x, p.z);

    this.pendingEvents.push({
      v: PROTOCOL_VERSION,
      t: "TELEPORTED",
      entityId: p.entityId,
      travelStoneId: stone.id,
      x: p.x,
      y: p.y,
      z: p.z,
    });
    return { ok: true };
  }

  /**
   * Advances simulation by dtSeconds:
   * 1. Player movement, cooldowns & buff timers
   * 2. Mob FSM (IDLE / CHASE / ATTACK / LEASH / DEAD respawn)
   * 3. Per-player AOI deltas & snapshots
   */
  step(dtSeconds: number): PlayerTickDelta[] {
    // 0. Instance timers (BUGFIX: prima i timer dei dungeon non venivano mai scalati)
    this.dungeons.tick(dtSeconds);
    this.gates.tick(dtSeconds);

    // 0b. Red Gate stability -> Dungeon Break (ZONE_BREACH_STARTED) + boss spawn
    for (const breach of this.redGates.tick(dtSeconds)) {
      this.pendingEvents.push(breach);
      const gateState = this.redGates.get(breach.gateId);
      if (gateState) {
        const rankKey = gateState.def.rank.toLowerCase().replace("+", "");
        const boss = this.spawnMob(`red_gate_boss_${rankKey}`, gateState.def.position[0], gateState.def.position[2]);
        if (boss) this.redGates.markBossSpawned(gateState.def.id, boss.entityId);
      }
    }

    // 1. Update players
    for (const p of this.players.values()) {
      p.attackCdTimer = Math.max(0, p.attackCdTimer - dtSeconds);
      p.inCombatTimer = Math.max(0, p.inCombatTimer - dtSeconds);
      p.teleportCdTimer = Math.max(0, p.teleportCdTimer - dtSeconds);
      if (p.comboResetTimer > 0) {
        p.comboResetTimer = Math.max(0, p.comboResetTimer - dtSeconds);
        if (p.comboResetTimer === 0) p.comboIndex = 0;
      }
      for (const [skId, cd] of p.skillCooldowns.entries()) {
        const next = cd - dtSeconds;
        if (next <= 0) p.skillCooldowns.delete(skId);
        else p.skillCooldowns.set(skId, next);
      }
      for (const [skId, buff] of p.activeBuffs.entries()) {
        buff.remainingSec -= dtSeconds;
        if (buff.remainingSec <= 0) p.activeBuffs.delete(skId);
      }

      if (p.isDead) continue;

      const dx = p.targetX - p.x;
      const dz = p.targetZ - p.z;
      const dist = Math.hypot(dx, dz);
      const maxStep = p.moveSpeed * dtSeconds;

      if (dist > 0.001) {
        if (dist <= maxStep) {
          p.x = p.targetX;
          p.z = p.targetZ;
        } else {
          const ratio = maxStep / dist;
          p.x = this.clampCoord(p.x + dx * ratio);
          p.z = this.clampCoord(p.z + dz * ratio);
        }
        p.yaw = Math.atan2(-dx, -dz);
        this.aoi.upsert(p.entityId, p.x, p.z);
      }
    }

    // 2. Update mobs FSM
    for (const m of this.mobs.values()) {
      if (m.state === "DEAD") {
        m.respawnTimer -= dtSeconds;
        if (m.respawnTimer <= 0) {
          m.state = "IDLE";
          m.hp = m.maxHp;
          m.x = m.spawnX;
          m.z = m.spawnZ;
          m.triggeredWaves.clear();
          this.aoi.upsert(m.entityId, m.x, m.z);
        }
        continue;
      }

      if (m.isMonolith) continue;

      m.attackCdTimer = Math.max(0, m.attackCdTimer - dtSeconds);
      if (m.staggerTimer > 0) {
        m.staggerTimer = Math.max(0, m.staggerTimer - dtSeconds);
        continue;
      }

      if (m.state === "LEASH") {
        const dx = m.spawnX - m.x;
        const dz = m.spawnZ - m.z;
        const dist = Math.hypot(dx, dz);
        const stepDist = m.moveSpeed * 1.4 * dtSeconds;
        if (dist <= stepDist) {
          m.x = m.spawnX;
          m.z = m.spawnZ;
          m.hp = m.maxHp;
          m.state = "IDLE";
        } else {
          m.x += (dx / dist) * stepDist;
          m.z += (dz / dist) * stepDist;
        }
        this.aoi.upsert(m.entityId, m.x, m.z);
        continue;
      }

      if (m.state === "IDLE") {
        for (const p of this.players.values()) {
          if (p.isDead) continue;
          if (Math.hypot(p.x - m.x, p.z - m.z) <= m.aggroRange) {
            m.aggroTargetId = p.entityId;
            m.state = "CHASE";
            break;
          }
        }
        continue;
      }

      const target = m.aggroTargetId ? this.players.get(m.aggroTargetId) : undefined;
      if (!target || target.isDead || Math.hypot(m.x - m.spawnX, m.z - m.spawnZ) > 24.0) {
        m.aggroTargetId = null;
        m.state = "LEASH";
        continue;
      }

      const dx = target.x - m.x;
      const dz = target.z - m.z;
      const dist = Math.hypot(dx, dz);

      if (dist <= m.attackRange) {
        m.state = "ATTACK";
        if (m.attackCdTimer <= 0) {
          m.attackCdTimer = m.attackCooldownSec;
          const hit = resolveHitDamage({
            attackPower: m.physAtk,
            targetDefense: this.getEffectivePhysDef(target),
            multiplier: 1.0,
            critChance: 0.05,
            pierceChance: 0.0,
            rng: this.rng,
          });
          target.hp = Math.max(0, target.hp - hit.damage);
          this.pendingEvents.push({
            v: PROTOCOL_VERSION,
            t: "COMBAT_EVENT",
            attackerId: m.entityId,
            targetId: target.entityId,
            damage: hit.damage,
            isCrit: hit.isCrit,
            isPierce: hit.isPierce,
            knockbackApplied: false,
            targetHp: target.hp,
            targetMaxHp: target.maxHp,
          });
          if (target.hp <= 0) {
            target.isDead = true;
            this.pendingEvents.push({
              v: PROTOCOL_VERSION,
              t: "ENTITY_DIED",
              entityId: target.entityId,
              killerId: m.entityId,
              xpReward: 0,
              yangReward: 0,
            });
          }
        }
      } else {
        m.state = "CHASE";
        const stepDist = m.moveSpeed * dtSeconds;
        m.x = this.clampCoord(m.x + (dx / dist) * Math.min(stepDist, dist));
        m.z = this.clampCoord(m.z + (dz / dist) * Math.min(stepDist, dist));
        m.yaw = Math.atan2(-dx, -dz);
        this.aoi.upsert(m.entityId, m.x, m.z);
      }
    }

    // 2.5 Tick ground loot ownership & despawn timers
    const expiredDrops = this.economy.tickDrops(dtSeconds);
    for (const ev of expiredDrops) {
      this.pendingEvents.push(ev);
    }

    // 3. Compute AOI deltas & snapshots for every connected player
    const deltas: PlayerTickDelta[] = [];
    for (const p of this.players.values()) {
      const currentNearbyIds = this.aoi.getNearbyEntityIds(p.entityId);

      const entered: EntitySnapshot[] = [];
      for (const otherId of currentNearbyIds) {
        if (!p.knownNeighbors.has(otherId)) {
          const snap = this.getEntitySnapshot(otherId);
          if (snap) {
            p.knownNeighbors.add(otherId);
            entered.push(snap);
          }
        }
      }

      const left: string[] = [];
      for (const oldId of Array.from(p.knownNeighbors)) {
        if (!currentNearbyIds.has(oldId)) {
          p.knownNeighbors.delete(oldId);
          left.push(oldId);
        }
      }

      const nearby: EntitySnapshot[] = [];
      for (const otherId of p.knownNeighbors) {
        const snap = this.getEntitySnapshot(otherId);
        if (snap) {
          nearby.push(snap);
        }
      }

      deltas.push({
        entityId: p.entityId,
        ackSeq: p.lastSeq,
        self: this.toPlayerSnapshot(p),
        entered,
        left,
        nearby,
      });
    }

    return deltas;
  }
}
