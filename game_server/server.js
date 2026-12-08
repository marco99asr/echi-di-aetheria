/**
 * Authoritative MMORPG Game Server in Node.js for "Echi di Aetheria".
 * Inspired by met1n2 mechanics: tab-targeting, monolith siege, mob waves, drop loot.
 */
import { NativeWebSocketServer } from './src/websocket_server.js';
import { GameDatabase } from './src/database.js';
import { CombatSystem } from './src/combat.js';
import { PlayerEntity, DropItemEntity } from './src/entity.js';
import { WorldSpawner } from './src/spawner.js';
import { SkillEngine } from './src/skills.js';
import { BlacksmithEngine } from './src/blacksmith.js';
import { SocketEngine } from './src/sockets.js';
import { EquipmentEngine } from './src/equipment.js';
import { DemonTowerInstance } from './src/dungeon.js';
import { FeatureRegistry } from './src/features/index.js';
import { LootTable } from './src/loot.js';
import {
  WORLD_BOUNDS,
  SAFE_SPAWN,
  PLAYER_MAX_SPEED,
  MOVE_BUCKET_CAP,
  PLAYER_RESPAWN_MS,
  PLAYER_RESPAWN_HP_RATIO,
  LOOT_OWNER_MS,
  CHAT_MAX_LEN,
  CHAT_COOLDOWN_MS,
  MOB_LEASH_RADIUS,
  MOB_RESPAWN_BASE_MS,
  MOB_RESPAWN_MAX_MS,
  MOB_RESPAWN_PER_LEVEL_MS,
  MONOLITH_RESPAWN_MS,
  HP_REGEN_PER_SEC,
  MP_REGEN_PER_SEC,
  REGEN_COMBAT_DELAY_MS,
  AUTOSAVE_INTERVAL_MS,
  MAX_NAME_LENGTH,
  VENDOR_POSITION,
  VENDOR_RADIUS
} from './src/constants.js';

const round2 = (value) => Math.round(value * 100) / 100;

function finiteNumber(value, fallback) {
  return typeof value === 'number' && Number.isFinite(value) ? value : fallback;
}

function clamp(value, min, max) {
  return Math.min(max, Math.max(min, value));
}

export const OPCODES = {
  C2S_LOGIN: 1,
  S2C_LOGIN_RESPONSE: 2,
  C2S_MOVE: 3,
  S2C_ENTITY_MOVE: 4,
  C2S_SELECT_TARGET: 5,
  S2C_TARGET_SELECTED: 6,
  C2S_ATTACK: 7,
  S2C_COMBAT_ACTION: 8,
  S2C_ENTITY_SPAWN: 9,
  S2C_ENTITY_DESPAWN: 10,
  S2C_SPAWN_WAVE: 11,
  S2C_ITEM_DROP: 12,
  C2S_PICKUP_ITEM: 13,
  S2C_INVENTORY_UPDATE: 14,
  C2S_CHAT: 15,
  S2C_CHAT_BROADCAST: 16,
  S2C_PLAYER_STATS: 17,
  C2S_PING: 18,
  S2C_PONG: 19,
  C2S_USE_SKILL: 20,
  S2C_SKILL_CAST: 21,
  C2S_UPGRADE_ITEM: 22,
  S2C_UPGRADE_RESULT: 23,
  S2C_BUFF_UPDATE: 24,
  C2S_INSERT_STONE: 25,
  S2C_STONE_RESULT: 26,
  C2S_EQUIP_ITEM: 27,
  C2S_UNEQUIP_ITEM: 28,
  S2C_EQUIPMENT_UPDATE: 29,
  C2S_ENTER_DUNGEON: 30,
  S2C_DUNGEON_EVENT: 31,
  C2S_FEATURE_ACTION: 32,
  S2C_FEATURE_EVENT: 33,
  S2C_PLAYER_DEATH: 34,
  S2C_PLAYER_RESPAWN: 35,
  C2S_USE_ITEM: 36,
  C2S_SELL_ITEM: 37,
  S2C_SELL_RESULT: 38
};

export class GameServer {
  constructor(port = 8080, host = '0.0.0.0', dbPath = null) {
    this.port = port;
    this.host = host;
    this.db = new GameDatabase(dbPath);
    this.spawner = new WorldSpawner();
    this.wsServer = new NativeWebSocketServer(port, host);
    this.skills = new SkillEngine();
    this.blacksmith = BlacksmithEngine;
    this.featureRegistry = new FeatureRegistry();
    this.loot = new LootTable();

    this.players = new Map(); // entityId -> PlayerEntity
    this.socketToPlayer = new Map(); // socket -> PlayerEntity
    this.mobs = new Map(); // entityId -> MobEntity
    this.monoliths = new Map(); // entityId -> MonolithEntity
    this.drops = new Map(); // dropId -> DropItemEntity
    this.dungeonInstances = new Map(); // instanceId -> DemonTowerInstance

    this.entityIdCounter = 100;
    this.dropIdCounter = 5000;
    this.dungeonIdCounter = 7000;
    this.isRunning = false;
    this.startedAt = Date.now();
    this.tickInterval = null;
    this.lastAutosaveAt = Date.now();

    this.wsServer.setHealthProvider(() => this.getHealthSnapshot());
    this._initializeWorld();
    this._setupSocketHandlers();
  }

  getHealthSnapshot() {
    let mobsAlive = 0;
    for (const m of this.mobs.values()) {
      if (!m.isDead) mobsAlive++;
    }
    let monolithsAlive = 0;
    for (const mo of this.monoliths.values()) {
      if (!mo.isDead) monolithsAlive++;
    }
    return {
      status: this.isRunning ? 'online' : 'stopped',
      uptime_seconds: Math.floor((Date.now() - this.startedAt) / 1000),
      players_online: this.players.size,
      mobs_alive: mobsAlive,
      mobs_total: this.mobs.size,
      monoliths_alive: monolithsAlive,
      monoliths_total: this.monoliths.size,
      drops_active: this.drops.size,
      dungeons_active: this.dungeonInstances.size,
      features_loaded: this.featureRegistry.features.size
    };
  }

  _initializeWorld() {
    const { monolith, mobs } = this.spawner.spawnInitialWorld();
    this.monoliths.set(monolith.entityId, monolith);
    for (const mob of mobs) {
      this.mobs.set(mob.entityId, mob);
    }
    console.log(`[GameServer] World initialized with 1 Monolith and ${this.mobs.size} Mobs.`);
  }

  _setupSocketHandlers() {
    this.wsServer.on('connection', (socket) => {
      console.log(`[GameServer] New client connected from ${socket.remoteAddress}`);

      socket.on('message', (messageText) => {
        try {
          const packet = JSON.parse(messageText);
          this._processPacket(socket, packet);
        } catch (err) {
          console.warn(`[GameServer] Invalid JSON from client: ${err.message}`);
        }
      });

      socket.on('close', () => {
        this._handleDisconnect(socket);
      });
    });
  }

  broadcast(packet, excludeSocket = null) {
    const jsonStr = JSON.stringify(packet);
    for (const player of this.players.values()) {
      if (player.socket !== excludeSocket) {
        player.socket.send(jsonStr);
      }
    }
  }

  sendPacket(socket, packet) {
    socket.send(JSON.stringify(packet));
  }

  _handleDisconnect(socket) {
    const player = this.socketToPlayer.get(socket);
    if (!player) return;

    this.players.delete(player.entityId);
    this.socketToPlayer.delete(socket);
    this.skills.clearPlayerBuffs(player);
    console.log(`[GameServer] Player ${player.name} (ID: ${player.entityId}) disconnected.`);

    // Save the full authoritative snapshot (stats, position, progression).
    this._persistPlayer(player);

    // Broadcast despawn
    this.broadcast({
      opcode: OPCODES.S2C_ENTITY_DESPAWN,
      entity_id: player.entityId,
      reason: 'logout'
    });
  }

  _processPacket(socket, packet) {
    const opcode = packet.opcode;

    // 1. C2S_LOGIN
    if (opcode === OPCODES.C2S_LOGIN) {
      this._handleLogin(socket, packet);
      return;
    }

    const player = this.socketToPlayer.get(socket);
    if (!player) return;

    // Dead players keep receiving broadcasts (so they see the respawn world)
    // but cannot move, fight, loot or trade until the server revives them.
    if (player.isDead && opcode !== OPCODES.C2S_PING) {
      return;
    }

    // 3. C2S_MOVE
    if (opcode === OPCODES.C2S_MOVE) {
      this._handlePlayerMove(player, packet);
    }

    // 5. C2S_SELECT_TARGET
    else if (opcode === OPCODES.C2S_SELECT_TARGET) {
      const targetId = packet.target_entity_id;
      const target = this.mobs.get(targetId) || this.monoliths.get(targetId) || this.players.get(targetId);
      if (target && !target.isDead) {
        player.currentTargetId = targetId;
        this.sendPacket(socket, {
          opcode: OPCODES.S2C_TARGET_SELECTED,
          target_entity_id: target.entityId,
          name: target.name,
          level: target.level || 1,
          current_hp: target.hp,
          max_hp: target.maxHp
        });
      }
    }

    // 7. C2S_ATTACK
    else if (opcode === OPCODES.C2S_ATTACK) {
      this._handlePlayerAttack(player, packet);
    }

    // 13. C2S_PICKUP_ITEM
    else if (opcode === OPCODES.C2S_PICKUP_ITEM) {
      this._handlePickupItem(player, packet);
    }

    // 36. C2S_USE_ITEM (consumables: health / mana elixirs)
    else if (opcode === OPCODES.C2S_USE_ITEM) {
      this._handleUseItem(player, packet);
    }

    // 37. C2S_SELL_ITEM (merchant buy-back)
    else if (opcode === OPCODES.C2S_SELL_ITEM) {
      this._handleSellItem(player, packet);
    }

    // 15. C2S_CHAT
    else if (opcode === OPCODES.C2S_CHAT) {
      this._handleChat(player, packet);
    }

    // 18. C2S_PING
    else if (opcode === OPCODES.C2S_PING) {
      this.sendPacket(socket, { opcode: OPCODES.S2C_PONG });
    }

    // 20. C2S_USE_SKILL
    else if (opcode === OPCODES.C2S_USE_SKILL) {
      const skillId = packet.skill_id;
      const targetId = packet.target_entity_id || player.currentTargetId;
      const result = this.skills.executeSkill(player, skillId, targetId, this.mobs, this.monoliths);
      if (result.success) {
        this.broadcast({
          opcode: OPCODES.S2C_SKILL_CAST,
          caster_id: player.entityId,
          skill_id: skillId,
          skill_name: result.skill.name,
          target_id: result.targetId,
          total_damage: result.totalDamage,
          affected_targets: result.affectedTargets,
          is_critical: result.isCritical || false
        });

        // Process monolith waves, mob aggro, and kills for every entity hit by the skill
        if (!result.isBuff && Array.isArray(result.affectedEntries)) {
          for (const entry of result.affectedEntries) {
            const hitTarget = entry.target;
            if (!hitTarget || hitTarget.isDead) continue;

            this.broadcast({
              opcode: OPCODES.S2C_COMBAT_ACTION,
              attacker_id: player.entityId,
              target_id: hitTarget.entityId,
              damage: entry.damage,
              is_critical: Boolean(entry.isCritical),
              is_pierce: Boolean(entry.isPierce),
              target_remaining_hp: hitTarget.hp,
              is_dead: entry.isDead
            });

            if (this.mobs.has(hitTarget.entityId) && !entry.isDead) {
              hitTarget.targetEntityId = player.entityId;
              hitTarget.state = 'aggro';
            }

            if (this.monoliths.has(hitTarget.entityId) && !entry.isDead) {
              this._checkMonolithWaves(hitTarget, player);
            }

            if (entry.isDead) {
              hitTarget.isDead = true;
              this._handleEntityDeath(hitTarget, player);
            }
          }
        }

        // Sync updated player MP & stats
        this.sendPacket(player.socket, {
          opcode: OPCODES.S2C_PLAYER_STATS,
          level: player.level,
          hp: player.hp,
          max_hp: player.maxHp,
          mp: player.currentMp,
          max_mp: player.maxMp,
          exp: player.exp,
          max_exp: CombatSystem.calculateExpRequired(player.level),
          yang: player.yang
        });

        if (result.isBuff) {
          this.sendPacket(player.socket, {
            opcode: OPCODES.S2C_BUFF_UPDATE,
            buff_name: result.skill.name,
            duration_remaining: result.skill.durationMs / 1000,
            bonus_stat: result.skill.bonusAtk ? 'ATK' : 'DEF',
            bonus_amount: result.skill.bonusAtk || result.skill.bonusDef
          });
        }
      } else {
        this.sendPacket(player.socket, {
          opcode: OPCODES.S2C_CHAT_BROADCAST,
          sender_name: 'SISTEMA',
          channel: 'local',
          message: result.reason
        });
      }
    }

    // 22. C2S_UPGRADE_ITEM
    else if (opcode === OPCODES.C2S_UPGRADE_ITEM) {
      const slotIndex = packet.slot_index;
      const useBlessedScroll = Boolean(packet.use_blessed_scroll);
      const result = this.blacksmith.upgradeItem(player, slotIndex, useBlessedScroll, this.db);

      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_UPGRADE_RESULT,
        ...result
      });

      if (result.success) {
        this.sendPacket(player.socket, {
          opcode: OPCODES.S2C_INVENTORY_UPDATE,
          slot_index: slotIndex,
          item_id: result.itemId,
          item_name: result.itemName,
          count: result.status === 'FAILED_DESTROYED' ? 0 : 1,
          yang: result.remainingYang
        });

        // High upgrade global announcement
        if (result.status === 'SUCCESS' && result.newLevel >= 7) {
          this.broadcast({
            opcode: OPCODES.S2C_CHAT_BROADCAST,
            sender_name: 'MASTRO FORGIATORE',
            channel: 'global',
            message: `Congratulazioni a ${player.name} per aver forgiato con successo ${result.itemName}!`
          });
        }
      }
    }

    // 25. C2S_INSERT_STONE
    else if (opcode === OPCODES.C2S_INSERT_STONE) {
      const slotIndex = packet.slot_index;
      const stoneSlotIndex = packet.stone_slot_index;
      const inv = this.db.getInventory(player.characterId);
      const targetItem = inv.find(s => s.slotIndex === slotIndex);
      const stoneItem = inv.find(s => s.slotIndex === stoneSlotIndex);

      if (!targetItem || !stoneItem) {
        this.sendPacket(player.socket, {
          opcode: OPCODES.S2C_STONE_RESULT,
          success: false,
          reason: 'Oggetto o pietra non trovati'
        });
        return;
      }

      const forceRoll = typeof packet.force_roll === 'number' ? packet.force_roll : null;
      const res = SocketEngine.insertStone(targetItem, stoneItem.itemId, forceRoll);

      if (res.success) {
        if (stoneItem.count > 1) {
          stoneItem.count--;
        } else {
          const idx = inv.indexOf(stoneItem);
          if (idx !== -1) inv.splice(idx, 1);
        }
        this.db._save();
      }

      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_STONE_RESULT,
        ...res
      });
    }

    // 27. C2S_EQUIP_ITEM
    else if (opcode === OPCODES.C2S_EQUIP_ITEM) {
      const slotIndex = packet.slot_index;
      const res = EquipmentEngine.equipItem(player, slotIndex, this.db);
      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_EQUIPMENT_UPDATE,
        action: 'equip',
        ...res
      });
      if (res.success) {
        this._persistPlayer(player);
        this.sendPacket(player.socket, {
          opcode: OPCODES.S2C_PLAYER_STATS,
          level: player.level,
          hp: player.hp,
          max_hp: player.maxHp,
          mp: player.currentMp,
          max_mp: player.maxMp,
          exp: player.exp,
          max_exp: CombatSystem.calculateExpRequired(player.level),
          yang: player.yang,
          attack_power: player.weaponAtk,
          defense: player.armorDef
        });
      }
    }

    // 28. C2S_UNEQUIP_ITEM
    else if (opcode === OPCODES.C2S_UNEQUIP_ITEM) {
      const slotName = packet.slot_name;
      const res = EquipmentEngine.unequipItem(player, slotName, this.db);
      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_EQUIPMENT_UPDATE,
        action: 'unequip',
        ...res
      });
      if (res.success) {
        this._persistPlayer(player);
        this.sendPacket(player.socket, {
          opcode: OPCODES.S2C_PLAYER_STATS,
          level: player.level,
          hp: player.hp,
          max_hp: player.maxHp,
          mp: player.currentMp,
          max_mp: player.maxMp,
          exp: player.exp,
          max_exp: CombatSystem.calculateExpRequired(player.level),
          yang: player.yang,
          attack_power: player.weaponAtk,
          defense: player.armorDef
        });
      }
    }

    // 30. C2S_ENTER_DUNGEON
    else if (opcode === OPCODES.C2S_ENTER_DUNGEON) {
      const instId = ++this.dungeonIdCounter;
      const inst = new DemonTowerInstance(instId, [player]);
      this.dungeonInstances.set(instId, inst);
      player.dungeonInstanceId = instId;

      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_DUNGEON_EVENT,
        event: 'DUNGEON_ENTERED',
        instance_id: instId,
        floor: inst.currentFloorNumber,
        floor_name: inst.getCurrentFloor().name,
        objective: inst.getCurrentFloor().objectiveDescription
      });
    }

    // 32. C2S_FEATURE_ACTION
    else if (opcode === OPCODES.C2S_FEATURE_ACTION) {
      const res = this.featureRegistry.handleFeatureAction(player, packet, this);
      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_FEATURE_EVENT,
        ...res
      });
    }
  }

  _sanitizeName(value, fallback) {
    const cleaned = String(value ?? '')
      .replace(/[\u0000-\u001f\u007f]/g, ' ')
      .replace(/\s+/g, ' ')
      .trim()
      .slice(0, MAX_NAME_LENGTH);
    return cleaned || fallback;
  }

  _handleLogin(socket, packet) {
    const username = this._sanitizeName(packet.username, 'Viandante');
    const charName = this._sanitizeName(packet.character_name || packet.username, username);

    const charData = this.db.getOrCreateCharacter(username, charName);

    // Single-session rule: the same character cannot stay online twice. The
    // newest login wins, the stale socket is closed after saving its progress.
    for (const [entityId, existing] of this.players.entries()) {
      if (existing.characterId !== charData.id) continue;
      this._persistPlayer(existing);
      this.players.delete(entityId);
      this.socketToPlayer.delete(existing.socket);
      this.broadcast({
        opcode: OPCODES.S2C_ENTITY_DESPAWN,
        entity_id: existing.entityId,
        reason: 'logout'
      }, existing.socket);
      try {
        existing.socket.close();
      } catch (err) {
        console.warn(`[GameServer] Could not close stale socket: ${err.message}`);
      }
      console.log(`[GameServer] Character ${existing.name} reconnected: closed stale session.`);
      break;
    }

    const playerEntityId = ++this.entityIdCounter;

    const player = new PlayerEntity(playerEntityId, charData, socket);
    if (typeof this.db.getEquipment === 'function') {
      player.equipment = this.db.getEquipment(player.characterId);
      EquipmentEngine.recalculateStats(player);
    }
    this.players.set(playerEntityId, player);
    this.socketToPlayer.set(socket, player);

    const inventory = this.db.getInventory(player.characterId);

    // 1. Send Login Response
    this.sendPacket(socket, {
      opcode: OPCODES.S2C_LOGIN_RESPONSE,
      success: true,
      player_id: player.entityId,
      character_name: player.name,
      spawn_position: { x: player.x, y: player.y, z: player.z },
      stats: {
        level: player.level,
        hp: player.hp,
        max_hp: player.maxHp,
        mp: player.currentMp,
        max_mp: player.maxMp,
        exp: player.exp,
        max_exp: CombatSystem.calculateExpRequired(player.level),
        yang: player.yang
      },
      inventory,
      equipment: player.equipment || {}
    });

    // 2. Spawn existing players to new player
    for (const otherPlayer of this.players.values()) {
      if (otherPlayer.entityId !== player.entityId) {
        this.sendPacket(socket, {
          opcode: OPCODES.S2C_ENTITY_SPAWN,
          ...otherPlayer.toSpawnDict()
        });
      }
    }

    // 3. Spawn Monoliths
    for (const monolith of this.monoliths.values()) {
      if (!monolith.isDead) {
        this.sendPacket(socket, {
          opcode: OPCODES.S2C_ENTITY_SPAWN,
          ...monolith.toSpawnDict()
        });
      }
    }

    // 4. Spawn Mobs
    for (const mob of this.mobs.values()) {
      if (!mob.isDead) {
        this.sendPacket(socket, {
          opcode: OPCODES.S2C_ENTITY_SPAWN,
          ...mob.toSpawnDict()
        });
      }
    }

    // 5. Spawn active ground drops
    for (const drop of this.drops.values()) {
      if (!drop.isExpired()) {
        this.sendPacket(socket, {
          opcode: OPCODES.S2C_ITEM_DROP,
          ...drop.toDict()
        });
      }
    }

    // 6. Broadcast this new player to others
    this.broadcast({
      opcode: OPCODES.S2C_ENTITY_SPAWN,
      ...player.toSpawnDict()
    }, socket);

    console.log(`[GameServer] Player ${player.name} spawned into Aetheria at (${player.x}, ${player.z}).`);
  }

  /**
   * Authoritative movement: clamp to world bounds and to a refilling distance
   * budget. A legitimate 7.5 m/s client never consumes more than its budget;
   * a teleport packet larger than the remaining budget is corrected server-side.
   */
  _handlePlayerMove(player, packet) {
    const now = Date.now();
    const elapsed = clamp((now - player.lastMoveAt) / 1000.0, 0.0, 2.0);
    player.lastMoveAt = now;
    player.moveAllowance = Math.min(
      MOVE_BUCKET_CAP,
      player.moveAllowance + elapsed * PLAYER_MAX_SPEED
    );

    const requestedX = clamp(
      finiteNumber(packet.x, player.x),
      WORLD_BOUNDS.minX,
      WORLD_BOUNDS.maxX
    );
    const requestedY = clamp(finiteNumber(packet.y, player.y), -5.0, 25.0);
    const requestedZ = clamp(
      finiteNumber(packet.z, player.z),
      WORLD_BOUNDS.minZ,
      WORLD_BOUNDS.maxZ
    );

    const dx = requestedX - player.x;
    const dz = requestedZ - player.z;
    const distance = Math.hypot(dx, dz);
    let corrected = false;

    if (distance > player.moveAllowance && distance > 0.0001) {
      const scale = player.moveAllowance / distance;
      player.x += dx * scale;
      player.z += dz * scale;
      player.moveAllowance = 0;
      corrected = true;
    } else {
      player.x = requestedX;
      player.z = requestedZ;
      player.moveAllowance = Math.max(0, player.moveAllowance - distance);
    }

    player.y = requestedY;
    player.rotationY = clamp(
      finiteNumber(packet.rotation_y, player.rotationY),
      -Math.PI * 4,
      Math.PI * 4
    );
    player.isMoving = Boolean(packet.is_moving);

    if (corrected) {
      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_ENTITY_MOVE,
        entity_id: player.entityId,
        entity_type: 'player',
        x: round2(player.x),
        y: round2(player.y),
        z: round2(player.z),
        rotation_y: round2(player.rotationY),
        is_moving: false,
        correction: true
      });
    }

    this.broadcast({
      opcode: OPCODES.S2C_ENTITY_MOVE,
      entity_id: player.entityId,
      entity_type: 'player',
      x: round2(player.x),
      y: round2(player.y),
      z: round2(player.z),
      rotation_y: round2(player.rotationY),
      is_moving: player.isMoving
    }, player.socket);
  }

  _handleChat(player, packet) {
    const now = Date.now();
    if (now - player.lastChatAt < CHAT_COOLDOWN_MS) return;

    const raw = typeof packet.message === 'string' ? packet.message : '';
    const message = raw
      .replace(/[\u0000-\u001f\u007f]/g, ' ')
      .replace(/\s+/g, ' ')
      .trim()
      .slice(0, CHAT_MAX_LEN);
    if (!message) return;

    player.lastChatAt = now;

    // Authoritative slash commands (local system response, never spam global chat)
    if (message.startsWith('/')) {
      this._handleSlashCommand(player, message);
      return;
    }

    const channel = ['global', 'local', 'trade'].includes(packet.channel)
      ? packet.channel
      : 'global';
    this.broadcast({
      opcode: OPCODES.S2C_CHAT_BROADCAST,
      sender_name: player.name,
      channel,
      message
    });
  }

  _handleSlashCommand(player, message) {
    const cmd = message.split(' ')[0].toLowerCase();

    if (cmd === '/help') {
      this._sendSystemMessage(
        player,
        'Comandi disponibili: /stats (statistiche), /who (giocatori online), /pos (coordinate), /unstuck (torna in piazza), /dungeon (entra nella Torre dei Demoni).'
      );
      return;
    }

    if (cmd === '/stats') {
      const eq = player.equipment || {};
      const weaponName = eq.weapon?.name || 'Nessuna';
      const armorName = eq.armor?.name || 'Nessuna';
      this._sendSystemMessage(
        player,
        `${player.name} Lv.${player.level} | HP ${player.hp}/${player.maxHp} | MP ${player.currentMp}/${player.maxMp} | ATK ${player.weaponAtk} | DEF ${player.armorDef} | STR ${player.statStr} CON ${player.statCon} | Yang ${player.yang} | Kill ${player.killCount || 0} | Arma: ${weaponName} | Corazza: ${armorName}`
      );
      return;
    }

    if (cmd === '/who') {
      const names = Array.from(this.players.values()).map(p => `${p.name} (Lv.${p.level})`);
      const aliveMobs = Array.from(this.mobs.values()).filter(m => !m.isDead).length;
      const aliveMonoliths = Array.from(this.monoliths.values()).filter(m => !m.isDead).length;
      this._sendSystemMessage(
        player,
        `Online (${names.length}): ${names.join(', ')} | Mob vivi: ${aliveMobs} | Monoliti: ${aliveMonoliths}`
      );
      return;
    }

    if (cmd === '/pos') {
      const safe = this.spawner.isInsideSafeZone(player.x, player.z) ? 'Zona Sicura' : 'Zona Ostile';
      this._sendSystemMessage(
        player,
        `Posizione attuale: (${round2(player.x)}, ${round2(player.z)}) [${safe}]`
      );
      return;
    }

    if (cmd === '/unstuck') {
      if (Date.now() - player.lastDamageTakenAt < 3000) {
        this._sendSystemMessage(player, 'Impossibile usare /unstuck durante un combattimento attivo (attendi 3s).');
        return;
      }
      player.x = SAFE_SPAWN.x;
      player.y = SAFE_SPAWN.y;
      player.z = SAFE_SPAWN.z;
      player.moveAllowance = MOVE_BUCKET_CAP;
      player.lastMoveAt = Date.now();
      this._persistPlayer(player);
      this.broadcast({
        opcode: OPCODES.S2C_PLAYER_RESPAWN,
        entity_id: player.entityId,
        position: { x: SAFE_SPAWN.x, y: SAFE_SPAWN.y, z: SAFE_SPAWN.z },
        hp: player.hp,
        max_hp: player.maxHp
      });
      this._sendSystemMessage(player, 'Teletrasportato nella Piazza Sicura di Solaris.');
      return;
    }

    if (cmd === '/dungeon') {
      const instId = ++this.dungeonIdCounter;
      const inst = new DemonTowerInstance(instId, [player]);
      this.dungeonInstances.set(instId, inst);
      player.dungeonInstanceId = instId;
      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_DUNGEON_EVENT,
        event: 'DUNGEON_ENTERED',
        instance_id: instId,
        floor: inst.currentFloorNumber,
        floor_name: inst.getCurrentFloor().name,
        objective: inst.getCurrentFloor().objectiveDescription
      });
      this._sendSystemMessage(
        player,
        `Ingresso Dungeon #${instId} — Piano ${inst.currentFloorNumber}: ${inst.getCurrentFloor().name} (${inst.getCurrentFloor().objectiveDescription}).`
      );
      return;
    }

    this._sendSystemMessage(player, `Comando sconosciuto "${cmd}". Scrivi /help per l'elenco comandi.`);
  }

  _handlePlayerAttack(player, packet) {
    if (player.isDead) return;

    const now = Date.now();
    if (now - player.lastAttackTime < player.attackCooldown) {
      return; // Rate limit
    }
    player.lastAttackTime = now;

    const targetId = packet.target_entity_id || player.currentTargetId;
    const target = this.mobs.get(targetId) || this.monoliths.get(targetId);

    if (!target || target.isDead) return;

    // Melee range check (<= 4.5m)
    if (player.distanceTo(target) > 4.5) return;

    // Calculate combat resolution
    const playerAtk = CombatSystem.calculateAttackPower(22, player.weaponAtk, player.statStr, player.statDex);
    const targetDef = target.defensePower || 5;
    const { damage, isCritical, isPierce } = CombatSystem.resolveCombatHit(playerAtk, targetDef, 15.0, 5.0);

    target.hp = Math.max(0, target.hp - damage);
    const isDead = (target.hp === 0);

    // Broadcast combat action
    this.broadcast({
      opcode: OPCODES.S2C_COMBAT_ACTION,
      attacker_id: player.entityId,
      target_id: target.entityId,
      damage,
      is_critical: isCritical,
      is_pierce: isPierce,
      target_remaining_hp: target.hp,
      is_dead: isDead
    });

    // Check Monolith defensive waves (75%, 50%, 25%)
    if (this.monoliths.has(target.entityId) && !isDead) {
      this._checkMonolithWaves(target, player);
    }

    if (isDead) {
      target.isDead = true;
      this._handleEntityDeath(target, player);
    }
  }

  _checkMonolithWaves(monolith, attacker) {
    if (!monolith || monolith.isDead || monolith.maxHp <= 0) return;
    const hpRatio = monolith.hp / monolith.maxHp;
    const thresholds = [
      { ratio: 0.75, waveIndex: 1, count: 4 },
      { ratio: 0.50, waveIndex: 2, count: 5 },
      { ratio: 0.25, waveIndex: 3, count: 6 }
    ];

    for (const th of thresholds) {
      if (hpRatio <= th.ratio && !monolith.triggeredWaves.has(th.ratio)) {
        monolith.triggeredWaves.add(th.ratio);
        const waveMobs = this.spawner.spawnMonolithWave(monolith, th.waveIndex, th.count, attacker.entityId);
        for (const wm of waveMobs) {
          this.mobs.set(wm.entityId, wm);
          this.broadcast({
            opcode: OPCODES.S2C_ENTITY_SPAWN,
            ...wm.toSpawnDict()
          });
        }

        this.broadcast({
          opcode: OPCODES.S2C_SPAWN_WAVE,
          metin_id: monolith.entityId,
          wave_index: th.waveIndex,
          mob_count: th.count,
          message: `Il ${monolith.name} vibra con furia cosmica! Un'orda di guardiani emerge a difesa!`
        });
      }
    }
  }

  _handleEntityDeath(target, killer) {
    console.log(`[GameServer] ${target.name} (ID: ${target.entityId}) was destroyed by ${killer.name}!`);

    killer.killCount = (killer.killCount || 0) + 1;

    this.broadcast({
      opcode: OPCODES.S2C_ENTITY_DESPAWN,
      entity_id: target.entityId,
      reason: 'death'
    });

    // Award EXP and process every level-up earned by a single kill.
    const expGain = CombatSystem.calculateExpReward(killer.level, target.level || 1, target.expReward || 60);
    killer.exp += expGain;
    let leveledUp = false;

    while (killer.exp >= CombatSystem.calculateExpRequired(killer.level)) {
      killer.exp -= CombatSystem.calculateExpRequired(killer.level);
      killer.level += 1;
      killer.statStr += 2;
      killer.statCon += 2;
      killer.maxHp += 36;
      killer.maxMp += 12;
      killer.hp = killer.maxHp;
      killer.currentMp = killer.maxMp;
      leveledUp = true;
      console.log(`[GameServer] ${killer.name} leveled up to Level ${killer.level}!`);
    }

    if (leveledUp) {
      this._persistPlayer(killer);
      this.broadcast({
        opcode: OPCODES.S2C_CHAT_BROADCAST,
        sender_name: 'SISTEMA',
        channel: 'global',
        message: `${killer.name} ha raggiunto il livello ${killer.level}!`
      });
    }

    // Sync stats
    this.sendPacket(killer.socket, {
      opcode: OPCODES.S2C_PLAYER_STATS,
      level: killer.level,
      hp: killer.hp,
      max_hp: killer.maxHp,
      mp: killer.currentMp,
      max_mp: killer.maxMp,
      exp: killer.exp,
      max_exp: CombatSystem.calculateExpRequired(killer.level),
      yang: killer.yang,
      level_up: leveledUp,
      new_level: killer.level
    });

    // Spawn Drops
    if (this.monoliths.has(target.entityId)) {
      // Monolith loot explosion
      this._spawnGroundDrop(1, 'Moneta Aether (Yang)', 450, target.x - 1.2, target.z, killer.entityId);
      this._spawnGroundDrop(10, 'Elisir di Vitalita (P)', 5, target.x + 1.2, target.z, killer.entityId);
      this._spawnGroundDrop(105, "Lama Mezzaluna d'Argento", 1, target.x, target.z + 1.2, killer.entityId);
      this._spawnGroundDrop(201, 'Forziere della Calamita', 1, target.x, target.z - 1.2, killer.entityId);

      this.broadcast({
        opcode: OPCODES.S2C_CHAT_BROADCAST,
        sender_name: 'MONDO',
        channel: 'global',
        message: `Il ${target.name} e stato infranto dal guerriero ${killer.name}!`
      });

      // Schedule Monolith respawn so siege gameplay loops continuously
      target.respawnAt = Date.now() + MONOLITH_RESPAWN_MS;
    } else {
      // Normal mob drop: Yang plus data-driven loot from docs/drops.json.
      const yangAmount = Math.floor(20 + Math.random() * 45);
      this._spawnGroundDrop(1, 'Moneta Aether (Yang)', yangAmount, target.x, target.z, killer.entityId);
      this._spawnLootFromTable(target, killer);
    }

    // World continuity: regular mobs come back at their camp after a level-scaled
    // delay. Wave defenders are one-shot and are removed instead of respawning.
    if (target.entityType === 'mob' && this.mobs.has(target.entityId)) {
      if (target.isWaveMob) {
        this.mobs.delete(target.entityId);
      } else {
        const delay = clamp(
          MOB_RESPAWN_BASE_MS + (target.level || 1) * MOB_RESPAWN_PER_LEVEL_MS,
          MOB_RESPAWN_BASE_MS,
          MOB_RESPAWN_MAX_MS
        );
        target.respawnAt = Date.now() + delay;
        target.respawnDelayMs = delay;
      }
    }
  }

  /**
   * Rolls the authoritative loot table of a mob template and spawns the items
   * on the ground around its corpse. Generated content is farmable this way.
   */
  _spawnLootFromTable(target, killer) {
    const templateId = Number(target.templateId || 0);
    if (!templateId || target.entityId === undefined) return;
    let rolls = [];
    try {
      rolls = this.loot.roll(templateId, target.level || 1);
    } catch (err) {
      console.warn(`[GameServer] Loot roll failed for template ${templateId}: ${err.message}`);
      return;
    }
    rolls.forEach((roll, index) => {
      const angle = (2 * Math.PI / Math.max(1, rolls.length)) * index;
      const radius = 0.8 + (index % 3) * 0.45;
      const x = Math.round((target.x + Math.cos(angle) * radius) * 100) / 100;
      const z = Math.round((target.z + Math.sin(angle) * radius) * 100) / 100;
      this._spawnGroundDrop(roll.item_id, roll.item_name, roll.count, x, z, killer.entityId);
    });
  }

  _spawnGroundDrop(itemId, itemName, count, x, z, ownerPlayerId) {
    const dropId = ++this.dropIdCounter;
    const drop = new DropItemEntity(dropId, itemId, itemName, count, x, 0.0, z, ownerPlayerId);
    this.drops.set(dropId, drop);

    this.broadcast({
      opcode: OPCODES.S2C_ITEM_DROP,
      ...drop.toDict()
    });
  }

  _handlePickupItem(player, packet) {
    if (player.isDead) return;

    const dropId = packet.drop_id;
    const drop = this.drops.get(dropId);
    if (!drop || drop.isExpired()) return;

    if (Math.hypot(player.x - drop.x, player.z - drop.z) > 3.8) return;

    const now = Date.now();
    if (
      drop.ownerPlayerId &&
      drop.ownerPlayerId !== player.entityId &&
      now - drop.createdAt < LOOT_OWNER_MS
    ) {
      const remaining = Math.ceil((LOOT_OWNER_MS - (now - drop.createdAt)) / 1000);
      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_CHAT_BROADCAST,
        sender_name: 'SISTEMA',
        channel: 'local',
        message: `Bottino riservato all'attaccante per altri ${remaining}s.`
      });
      return;
    }

    let slotIndex = -1;
    if (drop.itemId === 1) {
      player.yang += drop.count;
    } else {
      slotIndex = this.db.addInventoryItem(player.characterId, drop.itemId, drop.itemName, drop.count);
      if (slotIndex === null) {
        this._sendSystemMessage(player, 'Inventario pieno: libera uno slot prima di raccogliere altro.');
        return;
      }
    }

    this.drops.delete(dropId);

    // `count` is the resulting stack size (for use/removal consistency),
    // `added` is how many units this pickup actually granted.
    let stackTotal = drop.count;
    if (drop.itemId !== 1 && slotIndex !== null) {
      const stored = this.db
        .getInventory(player.characterId)
        .find((entry) => entry.slotIndex === slotIndex);
      if (stored) stackTotal = stored.count;
    }

    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_INVENTORY_UPDATE,
      slot_index: slotIndex !== null ? slotIndex : 0,
      item_id: drop.itemId,
      item_name: drop.itemName,
      count: stackTotal,
      added: drop.count,
      yang: player.yang
    });

    this.broadcast({
      opcode: OPCODES.S2C_ENTITY_DESPAWN,
      entity_id: drop.dropId,
      reason: 'pickup'
    });
  }

  _sendSystemMessage(player, message) {
    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_CHAT_BROADCAST,
      sender_name: 'SISTEMA',
      channel: 'local',
      message
    });
  }

  /**
   * Consumes a health/mana elixir from the inventory.
   *
   * The request only carries an item id: the server resolves the first stack,
   * validates its type from the shared item catalog and clamps the restore to
   * the player's maximum. Running out of the item automatically frees the slot.
   */
  _handleUseItem(player, packet) {
    if (player.isDead) return;

    const itemId = Number(packet.item_id);
    if (!Number.isInteger(itemId)) return;

    const item = this.loot.items.get(itemId);
    if (!item) {
      this._sendSystemMessage(player, 'Oggetto sconosciuto.');
      return;
    }
    if (item.type !== 'consumable') {
      this._sendSystemMessage(player, `${item.name} non e un consumabile.`);
      return;
    }

    const healthRestore = Math.max(0, Number(item.health_restore) || 0);
    const manaRestore = Math.max(0, Number(item.mana_restore) || 0);
    if (healthRestore === 0 && manaRestore === 0) {
      this._sendSystemMessage(player, `${item.name} non ha effetti utilizzabili.`);
      return;
    }

    const needsHp = healthRestore > 0 && player.hp < player.maxHp;
    const needsMp = manaRestore > 0 && player.currentMp < player.maxMp;
    if (!needsHp && !needsMp) {
      this._sendSystemMessage(player, 'Sei gia al massimo della salute e del mana.');
      return;
    }

    const inventory = this.db.getInventory(player.characterId);
    const slot = inventory.find((entry) => entry.itemId === itemId && entry.count > 0);
    if (!slot) {
      this._sendSystemMessage(player, `${item.name} non e nel tuo inventario.`);
      return;
    }

    player.hp = Math.min(player.maxHp, player.hp + healthRestore);
    player.currentMp = Math.min(player.maxMp, player.currentMp + manaRestore);

    slot.count -= 1;
    if (slot.count <= 0) {
      const index = inventory.indexOf(slot);
      if (index !== -1) inventory.splice(index, 1);
    }
    this.db._save();

    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_PLAYER_STATS,
      level: player.level,
      hp: player.hp,
      max_hp: player.maxHp,
      mp: player.currentMp,
      max_mp: player.maxMp,
      exp: player.exp,
      max_exp: CombatSystem.calculateExpRequired(player.level),
      yang: player.yang
    });

    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_INVENTORY_UPDATE,
      slot_index: slot.slotIndex,
      item_id: itemId,
      item_name: item.name,
      count: Math.max(0, slot.count),
      yang: player.yang
    });

    this._sendSystemMessage(player, `Hai usato ${item.name}.`);
  }

  /**
   * Merchant buy-back. The player must stand near the Solaris stall; the price
   * comes from the shared item catalog (sell_value), so new loot is sellable
   * automatically without touching the server.
   */
  _handleSellItem(player, packet) {
    if (player.isDead) return;

    const distance = Math.hypot(player.x - VENDOR_POSITION.x, player.z - VENDOR_POSITION.z);
    if (distance > VENDOR_RADIUS) {
      this._sendSellResult(player, {
        success: false,
        reason: 'Il Mercante di Solaris e troppo lontano. Raggiungi la piazza.'
      });
      return;
    }

    const itemId = Number(packet.item_id);
    const item = this.loot.items.get(itemId);
    if (!Number.isInteger(itemId) || !item) {
      this._sendSellResult(player, { success: false, reason: 'Oggetto sconosciuto.' });
      return;
    }
    if (item.type === 'currency') {
      this._sendSellResult(player, { success: false, reason: 'La valuta non si vende al mercante.' });
      return;
    }

    const inventory = this.db.getInventory(player.characterId);
    const slot = inventory.find((entry) => entry.itemId === itemId && entry.count > 0);
    if (!slot) {
      this._sendSellResult(player, { success: false, reason: `${item.name} non e nel tuo inventario.` });
      return;
    }

    const stackable = ['consumable', 'spirit_stone', 'material'].includes(item.type);
    const requested = Number.isInteger(packet.count) ? packet.count : (stackable ? slot.count : 1);
    const sold = Math.max(1, Math.min(slot.count, requested));
    const unitPrice = Math.max(1, Math.floor(Number(item.sell_value) || 1));
    const gained = unitPrice * sold;

    slot.count -= sold;
    if (slot.count <= 0) {
      const index = inventory.indexOf(slot);
      if (index !== -1) inventory.splice(index, 1);
    }
    player.yang += gained;
    this.db._save();
    this._persistPlayer(player);

    this._sendSellResult(player, {
      success: true,
      item_id: itemId,
      item_name: item.name,
      count_sold: sold,
      unit_price: unitPrice,
      yang_gained: gained,
      yang_total: player.yang,
      remaining: Math.max(0, slot.count),
      slot_index: slot.slotIndex
    });

    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_INVENTORY_UPDATE,
      slot_index: slot.slotIndex,
      item_id: itemId,
      item_name: item.name,
      count: Math.max(0, slot.count),
      yang: player.yang
    });

    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_PLAYER_STATS,
      level: player.level,
      hp: player.hp,
      max_hp: player.maxHp,
      mp: player.currentMp,
      max_mp: player.maxMp,
      exp: player.exp,
      max_exp: CombatSystem.calculateExpRequired(player.level),
      yang: player.yang
    });
  }

  _sendSellResult(player, payload) {
    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_SELL_RESULT,
      ...payload
    });
  }

  /**
   * Authoritative player death: freezes the avatar, starts the respawn timer,
   * persists progress and notifies every client with a dedicated opcode.
   */
  _killPlayer(player, killer) {
    if (player.isDead) return;

    player.hp = 0;
    player.isDead = true;
    player.isMoving = false;
    player.currentTargetId = null;
    player.deathCount = (player.deathCount || 0) + 1;
    player.respawnAt = Date.now() + PLAYER_RESPAWN_MS;
    player.lastDamageTakenAt = Date.now();
    const clearedBuffs = this.skills.clearPlayerBuffs(player);
    for (const b of clearedBuffs) {
      this.sendPacket(player.socket, {
        opcode: OPCODES.S2C_BUFF_UPDATE,
        buff_name: b.buffName,
        duration_remaining: 0,
        bonus_stat: b.bonusStat,
        bonus_amount: 0
      });
    }
    this._persistPlayer(player);

    const killerName = killer && killer.name ? killer.name : 'Aetheria';

    this.broadcast({
      opcode: OPCODES.S2C_PLAYER_DEATH,
      entity_id: player.entityId,
      killer_id: killer && killer.entityId ? killer.entityId : 0,
      killer_name: killerName,
      respawn_in: Math.ceil(PLAYER_RESPAWN_MS / 1000)
    });

    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_PLAYER_STATS,
      level: player.level,
      hp: player.hp,
      max_hp: player.maxHp,
      mp: player.currentMp,
      max_mp: player.maxMp,
      exp: player.exp,
      max_exp: CombatSystem.calculateExpRequired(player.level),
      yang: player.yang,
      is_dead: true,
      respawn_in: Math.ceil(PLAYER_RESPAWN_MS / 1000)
    });

    this.broadcast({
      opcode: OPCODES.S2C_CHAT_BROADCAST,
      sender_name: 'MONDO',
      channel: 'global',
      message: `${player.name} e caduto in battaglia contro ${killerName}. Tornera alla Piazza di Solaris tra ${Math.ceil(PLAYER_RESPAWN_MS / 1000)} secondi.`
    });
  }

  _respawnPlayer(player) {
    player.isDead = false;
    player.respawnAt = 0;
    player.hp = Math.max(1, Math.floor(player.maxHp * PLAYER_RESPAWN_HP_RATIO));
    player.currentMp = player.maxMp;
    player.x = SAFE_SPAWN.x;
    player.y = SAFE_SPAWN.y;
    player.z = SAFE_SPAWN.z;
    player.rotationY = 0.0;
    player.isMoving = false;
    player.currentTargetId = null;
    player.moveAllowance = MOVE_BUCKET_CAP;
    player.lastMoveAt = Date.now();
    player.lastDamageTakenAt = Date.now();
    player.regenHpCarry = 0;
    player.regenMpCarry = 0;
    player.lastRegenSyncAt = 0;
    this._persistPlayer(player);

    this.broadcast({
      opcode: OPCODES.S2C_PLAYER_RESPAWN,
      entity_id: player.entityId,
      position: { x: round2(player.x), y: round2(player.y), z: round2(player.z) },
      hp: player.hp,
      max_hp: player.maxHp
    });

    this.sendPacket(player.socket, {
      opcode: OPCODES.S2C_PLAYER_STATS,
      level: player.level,
      hp: player.hp,
      max_hp: player.maxHp,
      mp: player.currentMp,
      max_mp: player.maxMp,
      exp: player.exp,
      max_exp: CombatSystem.calculateExpRequired(player.level),
      yang: player.yang,
      is_dead: false
    });
  }

  /**
   * Regenerates HP/MP after a few seconds out of combat. Values are applied as
   * whole points (carry accumulator) and synced to the client at most once per
   * second, so the 20 Hz tick never floods the network with stat packets.
   */
  _regeneratePlayers(now, dtSec) {
    for (const player of this.players.values()) {
      if (player.isDead) continue;
      if (now - player.lastDamageTakenAt < REGEN_COMBAT_DELAY_MS) continue;

      let changed = false;

      if (player.hp < player.maxHp) {
        player.regenHpCarry += HP_REGEN_PER_SEC * dtSec;
        const whole = Math.floor(player.regenHpCarry);
        if (whole > 0) {
          player.regenHpCarry -= whole;
          player.hp = Math.min(player.maxHp, player.hp + whole);
          changed = true;
        }
      }

      if (player.currentMp < player.maxMp) {
        player.regenMpCarry += MP_REGEN_PER_SEC * dtSec;
        const whole = Math.floor(player.regenMpCarry);
        if (whole > 0) {
          player.regenMpCarry -= whole;
          player.currentMp = Math.min(player.maxMp, player.currentMp + whole);
          changed = true;
        }
      }

      if (changed && now - player.lastRegenSyncAt >= 1000) {
        player.lastRegenSyncAt = now;
        this.sendPacket(player.socket, {
          opcode: OPCODES.S2C_PLAYER_STATS,
          level: player.level,
          hp: player.hp,
          max_hp: player.maxHp,
          mp: player.currentMp,
          max_mp: player.maxMp,
          exp: player.exp,
          max_exp: CombatSystem.calculateExpRequired(player.level),
          yang: player.yang
        });
      }
    }
  }

  _persistPlayer(player) {
    this.db.updateCharacterStats(player.characterId, {
      currentHp: player.hp,
      currentMp: player.currentMp,
      exp: player.exp,
      yang: player.yang,
      level: player.level,
      statStr: player.statStr,
      statCon: player.statCon,
      maxHp: player.maxHp,
      maxMp: player.maxMp,
      posX: player.x,
      posY: player.y,
      posZ: player.z,
      rotationY: player.rotationY
    });
  }

  _gameTick() {
    const tickIntervalSec = 0.05; // 50ms (20 Hz)
    const now = Date.now();

    // 1. Revive players when their respawn timer expires.
    for (const player of this.players.values()) {
      if (player.isDead && player.respawnAt && now >= player.respawnAt) {
        this._respawnPlayer(player);
      }
    }

    // 1b. Expire elapsed active skill buffs and notify affected players.
    const expiredBuffs = this.skills.updateBuffs(this.players, now);
    for (const exp of expiredBuffs) {
      this.sendPacket(exp.player.socket, {
        opcode: OPCODES.S2C_BUFF_UPDATE,
        buff_name: exp.buffName,
        duration_remaining: 0,
        bonus_stat: exp.bonusStat,
        bonus_amount: 0,
        expired: true
      });
      this.sendPacket(exp.player.socket, {
        opcode: OPCODES.S2C_PLAYER_STATS,
        level: exp.player.level,
        hp: exp.player.hp,
        max_hp: exp.player.maxHp,
        mp: exp.player.currentMp,
        max_mp: exp.player.maxMp,
        exp: exp.player.exp,
        max_exp: CombatSystem.calculateExpRequired(exp.player.level),
        yang: exp.player.yang,
        attack_power: exp.player.weaponAtk,
        defense: exp.player.armorDef
      });
    }

    // 1c. Out-of-combat HP/MP regeneration and periodic autosave.
    this._regeneratePlayers(now, tickIntervalSec);
    if (now - this.lastAutosaveAt >= AUTOSAVE_INTERVAL_MS) {
      this.lastAutosaveAt = now;
      for (const player of this.players.values()) {
        this._persistPlayer(player);
      }
    }

    // 2. Respawn regular mobs at their original camp (world continuity).
    for (const mob of this.mobs.values()) {
      if (!mob.isDead || !mob.respawnAt || now < mob.respawnAt) continue;

      mob.isDead = false;
      mob.hp = mob.maxHp;
      mob.x = mob.spawnX;
      mob.y = 0.0;
      mob.z = mob.spawnZ;
      mob.rotationY = 0.0;
      mob.targetEntityId = null;
      mob.state = 'patrol';
      mob.isMoving = false;
      mob.respawnAt = 0;

      this.broadcast({
        opcode: OPCODES.S2C_ENTITY_SPAWN,
        ...mob.toSpawnDict()
      });
    }

    // 2b. Respawn destroyed Calamity Monoliths after their cooldown.
    for (const monolith of this.monoliths.values()) {
      if (!monolith.isDead || !monolith.respawnAt || now < monolith.respawnAt) continue;

      monolith.isDead = false;
      monolith.hp = monolith.maxHp;
      monolith.triggeredWaves.clear();
      monolith.respawnAt = 0;

      this.broadcast({
        opcode: OPCODES.S2C_ENTITY_SPAWN,
        ...monolith.toSpawnDict()
      });
      this.broadcast({
        opcode: OPCODES.S2C_CHAT_BROADCAST,
        sender_name: 'MONDO',
        channel: 'global',
        message: `Un nuovo ${monolith.name} e precipitato dal cielo su Aetheria!`
      });
    }

    // 3. Authoritative mob AI: aggro, chase, attack, leash and return home.
    for (const mob of this.mobs.values()) {
      if (mob.isDead) continue;

      // Aggro check (players inside the safe plaza are never attacked).
      if (mob.targetEntityId === null) {
        for (const p of this.players.values()) {
          if (p.isDead) continue;
          if (this.spawner.isInsideSafeZone(p.x, p.z)) continue;
          if (mob.distanceTo(p) <= mob.aggroRange) {
            mob.targetEntityId = p.entityId;
            mob.state = 'aggro';
            break;
          }
        }
      }

      if (mob.targetEntityId !== null) {
        const targetPlayer = this.players.get(mob.targetEntityId);
        const homeDistance = Math.hypot(mob.x - mob.spawnX, mob.z - mob.spawnZ);
        const targetInSafeZone = targetPlayer
          ? this.spawner.isInsideSafeZone(targetPlayer.x, targetPlayer.z)
          : false;

        if (
          !targetPlayer ||
          targetPlayer.isDead ||
          targetInSafeZone ||
          mob.distanceTo(targetPlayer) > 18.0 ||
          homeDistance > MOB_LEASH_RADIUS
        ) {
          mob.targetEntityId = null;
          mob.state = 'return';
        } else {
          const dist = mob.distanceTo(targetPlayer);
          if (dist > mob.attackRange) {
            const dx = targetPlayer.x - mob.x;
            const dz = targetPlayer.z - mob.z;
            const len = Math.hypot(dx, dz);
            if (len > 0.01) {
              const step = mob.speed * tickIntervalSec;
              mob.x += (dx / len) * step;
              mob.z += (dz / len) * step;
              mob.rotationY = Math.atan2(dx, dz);
              mob.isMoving = true;

              this.broadcast({
                opcode: OPCODES.S2C_ENTITY_MOVE,
                entity_id: mob.entityId,
                entity_type: 'mob',
                x: round2(mob.x),
                y: 0.0,
                z: round2(mob.z),
                rotation_y: round2(mob.rotationY),
                is_moving: true
              });
            }
          } else {
            mob.isMoving = false;
            if (now - mob.lastAttackTime >= 1200) {
              mob.lastAttackTime = now;
              const { damage, isCritical, isPierce } = CombatSystem.resolveCombatHit(
                mob.attackPower,
                targetPlayer.armorDef,
                5.0,
                0.0
              );
              targetPlayer.hp = Math.max(0, targetPlayer.hp - damage);
              targetPlayer.lastDamageTakenAt = now;

              this.broadcast({
                opcode: OPCODES.S2C_COMBAT_ACTION,
                attacker_id: mob.entityId,
                target_id: targetPlayer.entityId,
                damage,
                is_critical: isCritical,
                is_pierce: isPierce,
                target_remaining_hp: targetPlayer.hp,
                is_dead: targetPlayer.hp === 0
              });

              if (targetPlayer.hp === 0) {
                this._killPlayer(targetPlayer, mob);
              }
            }
          }
        }
      }

      // Return to camp when idle or after a leash reset.
      if (mob.targetEntityId === null) {
        const homeDistance = Math.hypot(mob.x - mob.spawnX, mob.z - mob.spawnZ);
        if (homeDistance > 1.0) {
          const dx = mob.spawnX - mob.x;
          const dz = mob.spawnZ - mob.z;
          const len = Math.hypot(dx, dz);
          if (len > 0.01) {
            const step = Math.min(len, mob.speed * 0.8 * tickIntervalSec);
            mob.x += (dx / len) * step;
            mob.z += (dz / len) * step;
            mob.rotationY = Math.atan2(dx, dz);
            mob.isMoving = true;
            mob.state = 'return';

            this.broadcast({
              opcode: OPCODES.S2C_ENTITY_MOVE,
              entity_id: mob.entityId,
              entity_type: 'mob',
              x: round2(mob.x),
              y: 0.0,
              z: round2(mob.z),
              rotation_y: round2(mob.rotationY),
              is_moving: true
            });
          }
        } else {
          mob.isMoving = false;
          mob.state = 'patrol';
        }
      }
    }

    // Clean expired drops
    for (const [dropId, drop] of this.drops.entries()) {
      if (drop.isExpired()) {
        this.drops.delete(dropId);
        this.broadcast({
          opcode: OPCODES.S2C_ENTITY_DESPAWN,
          entity_id: drop.dropId,
          reason: 'expired'
        });
      }
    }
  }

  async start() {
    this.isRunning = true;
    await this.featureRegistry.loadAllFeatures();
    return new Promise((resolve) => {
      this.wsServer.listen(() => {
        console.log(`[GameServer] Authoritative Node.js Server listening on ws://${this.host}:${this.port} (${this.featureRegistry.features.size} sprint features loaded)`);
        this.tickInterval = setInterval(() => this._gameTick(), 50);
        resolve(this);
      });
    });
  }

  stop() {
    this.isRunning = false;
    if (this.tickInterval) {
      clearInterval(this.tickInterval);
      this.tickInterval = null;
    }
    return new Promise((resolve) => {
      this.wsServer.close(() => {
        console.log('[GameServer] Server stopped cleanly.');
        resolve();
      });
    });
  }
}

// Standalone execution
if (import.meta.url === `file:///${process.argv[1].replace(/\\/g, '/')}`) {
  const server = new GameServer(8080, '0.0.0.0');
  server.start();
}
