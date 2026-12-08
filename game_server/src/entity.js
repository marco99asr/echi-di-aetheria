import { MOVE_BUCKET_CAP } from './constants.js';

export class Entity {
  constructor(entityId, entityType, name, x, y, z, hp, maxHp) {
    this.entityId = entityId;
    this.entityType = entityType;
    this.name = name;
    this.x = x;
    this.y = y;
    this.z = z;
    this.rotationY = 0.0;
    this.hp = hp;
    this.maxHp = maxHp;
    this.isDead = false;
    this.isMoving = false;
  }

  distanceTo(other) {
    return Math.hypot(this.x - other.x, this.z - other.z);
  }

  toSpawnDict() {
    return {
      entity_id: this.entityId,
      entity_type: this.entityType,
      template_id: this.templateId || 0,
      name: this.name,
      level: this.level || 1,
      hp: this.hp,
      max_hp: this.maxHp,
      position: {
        x: Math.round(this.x * 100) / 100,
        y: Math.round(this.y * 100) / 100,
        z: Math.round(this.z * 100) / 100
      },
      rotation_y: Math.round(this.rotationY * 100) / 100
    };
  }
}

export class PlayerEntity extends Entity {
  constructor(entityId, characterData, socket) {
    super(
      entityId,
      'player',
      characterData.name,
      characterData.posX || 0.0,
      characterData.posY || 0.0,
      characterData.posZ || 0.0,
      Math.max(1, characterData.currentHp ?? 750),
      characterData.maxHp || 750
    );
    this.characterId = characterData.id;
    this.socket = socket;
    this.level = characterData.level || 1;
    this.exp = characterData.exp || 0;
    this.yang = characterData.yang || 1000;
    this.statStr = characterData.statStr || 16;
    this.statDex = characterData.statDex || 12;
    this.statInt = characterData.statInt || 5;
    this.statCon = characterData.statCon || 15;
    this.currentMp = characterData.currentMp || 250;
    this.maxMp = characterData.maxMp || 250;

    this.weaponAtk = 22;
    this.armorDef = 12;
    this.currentTargetId = null;
    this.lastAttackTime = 0;
    this.attackCooldown = 800; // ms between swings

    // Authoritative movement / lifecycle state.
    this.isDead = false;
    this.lastMoveAt = Date.now();
    this.moveAllowance = MOVE_BUCKET_CAP;
    this.respawnAt = 0;
    this.deathCount = 0;
    this.killCount = 0;
    this.lastChatAt = 0;

    // Recovery / autosave bookkeeping.
    this.lastDamageTakenAt = Date.now();
    this.regenHpCarry = 0;
    this.regenMpCarry = 0;
    this.lastRegenSyncAt = 0;
  }
}

export class MobEntity extends Entity {
  constructor(entityId, templateId, templateData, x, y, z) {
    super(
      entityId,
      'mob',
      templateData.name,
      x,
      y,
      z,
      templateData.max_hp || 240,
      templateData.max_hp || 240
    );
    this.templateId = templateId;
    this.level = templateData.level || 1;
    this.attackPower = templateData.attack_power || 22;
    this.defensePower = templateData.defense_power || 6;
    this.speed = templateData.speed || 3.8;
    this.aggroRange = templateData.aggro_range || 6.5;
    this.attackRange = templateData.attack_range || 2.0;
    this.expReward = templateData.exp_reward || 35;

    this.spawnX = x;
    this.spawnZ = z;
    this.targetEntityId = null;
    this.state = 'patrol'; // patrol, aggro, return
    this.lastAttackTime = 0;

    // World lifecycle: regular mobs respawn at their camp; wave mobs do not.
    this.isWaveMob = false;
    this.respawnAt = 0;
    this.respawnDelayMs = 0;
    this.isBoss = templateData.type === 'boss';
  }
}

export class MonolithEntity extends Entity {
  constructor(entityId, templateData, x = 0.0, y = 0.0, z = 15.0) {
    super(
      entityId,
      'metin', // Compatible with client Metin/Monolith entity tag
      templateData.name || 'Monolito della Calamita',
      x,
      y,
      z,
      templateData.max_hp || 10000,
      templateData.max_hp || 10000
    );
    this.templateId = 8001;
    this.level = templateData.level || 5;
    this.defensePower = templateData.defense_power || 20;
    this.triggeredWaves = new Set();
  }
}

export class DropItemEntity {
  constructor(dropId, itemId, itemName, count, x, y, z, ownerPlayerId, lifetime = 60.0) {
    this.dropId = dropId;
    this.itemId = itemId;
    this.itemName = itemName;
    this.count = count;
    this.x = x;
    this.y = y;
    this.z = z;
    this.ownerPlayerId = ownerPlayerId;
    this.createdAt = Date.now();
    this.lifetime = lifetime * 1000; // ms
  }

  isExpired() {
    return (Date.now() - this.createdAt) > this.lifetime;
  }

  toDict() {
    return {
      drop_id: this.dropId,
      item_id: this.itemId,
      item_name: this.itemName,
      count: this.count,
      position: {
        x: Math.round(this.x * 100) / 100,
        y: Math.round(this.y * 100) / 100,
        z: Math.round(this.z * 100) / 100
      },
      owner_player_id: this.ownerPlayerId,
      despawn_seconds: Math.max(0, Math.round(((this.lifetime - (Date.now() - this.createdAt)) / 1000) * 10) / 10)
    };
  }
}
