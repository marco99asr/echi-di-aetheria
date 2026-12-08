/**
 * Multi-player Bot Client Simulator in Node.js (uses native global WebSocket).
 */
import { EventEmitter } from 'node:events';
import { OPCODES } from './server.js';

export class AetheriaBot extends EventEmitter {
  constructor(username, serverUrl = 'ws://127.0.0.1:8080') {
    super();
    this.username = username;
    this.serverUrl = serverUrl;
    this.ws = null;
    this.playerId = null;
    this.x = 0.0;
    this.z = 0.0;
    this.hp = 750;
    this.maxHp = 750;
    this.mp = 250;
    this.maxMp = 250;
    this.exp = 0;
    this.level = 1;
    this.yang = 1000;
    this.knownEntities = new Map();
    this.groundDrops = new Map();
    this.monolithId = null;
    this.isDead = false;
    this.deathCount = 0;
    this.lastDeath = null;
    this.lastRespawn = null;
  }

  async connectAndLogin() {
    return new Promise((resolve, reject) => {
      this.ws = new WebSocket(this.serverUrl);

      this.ws.onopen = () => {
        // Send Login
        this.ws.send(JSON.stringify({
          opcode: OPCODES.C2S_LOGIN,
          username: this.username,
          character_name: this.username
        }));
      };

      this.ws.onerror = (err) => {
        reject(err);
      };

      this.ws.onmessage = (event) => {
        try {
          const msg = JSON.parse(event.data);
          this._handleMessage(msg);
          if (msg.opcode === OPCODES.S2C_LOGIN_RESPONSE && msg.success) {
            resolve(this);
          }
        } catch (e) {
          console.warn(`[${this.username}] Parse error: ${e.message}`);
        }
      };
    });
  }

  _handleMessage(msg) {
    const opcode = msg.opcode;

    if (opcode === OPCODES.S2C_LOGIN_RESPONSE) {
      this.playerId = msg.player_id;
      this.x = msg.spawn_position.x;
      this.z = msg.spawn_position.z;
      this.hp = msg.stats.hp;
      this.yang = msg.stats.yang;
      this.emit('login', msg);
    } else if (opcode === OPCODES.S2C_ENTITY_SPAWN) {
      this.knownEntities.set(msg.entity_id, msg);
      if (msg.entity_type === 'metin') {
        this.monolithId = msg.entity_id;
      }
      this.emit('spawn', msg);
    } else if (opcode === OPCODES.S2C_ENTITY_DESPAWN) {
      this.knownEntities.delete(msg.entity_id);
      this.groundDrops.delete(msg.entity_id);
      this.emit('despawn', msg);
    } else if (opcode === OPCODES.S2C_SPAWN_WAVE) {
      this.emit('wave', msg);
    } else if (opcode === OPCODES.S2C_COMBAT_ACTION) {
      this.emit('combat', msg);
    } else if (opcode === OPCODES.S2C_ITEM_DROP) {
      this.groundDrops.set(msg.drop_id, msg);
      this.emit('drop', msg);
    } else if (opcode === OPCODES.S2C_INVENTORY_UPDATE) {
      this.yang = msg.yang;
      this.emit('inventory', msg);
    } else if (opcode === OPCODES.S2C_CHAT_BROADCAST) {
      this.emit('chat', msg);
    } else if (opcode === OPCODES.S2C_SKILL_CAST) {
      this.emit('skill', msg);
    } else if (opcode === OPCODES.S2C_UPGRADE_RESULT) {
      this.emit('upgrade', msg);
    } else if (opcode === OPCODES.S2C_BUFF_UPDATE) {
      this.emit('buff', msg);
    } else if (opcode === OPCODES.S2C_STONE_RESULT) {
      this.emit('stone', msg);
    } else if (opcode === OPCODES.S2C_EQUIPMENT_UPDATE) {
      this.emit('equipment', msg);
    } else if (opcode === OPCODES.S2C_DUNGEON_EVENT) {
      this.emit('dungeon', msg);
    } else if (opcode === OPCODES.S2C_FEATURE_EVENT) {
      this.emit('feature', msg);
    } else if (opcode === OPCODES.S2C_PLAYER_STATS) {
      this.hp = msg.hp;
      this.maxHp = msg.max_hp;
      this.mp = msg.mp;
      this.maxMp = msg.max_mp;
      this.level = msg.level;
      this.exp = msg.exp;
      this.yang = msg.yang;
      if (typeof msg.is_dead === 'boolean') this.isDead = msg.is_dead;
      this.emit('stats', msg);
    } else if (opcode === OPCODES.S2C_PLAYER_DEATH) {
      this.isDead = true;
      this.deathCount += 1;
      this.lastDeath = msg;
      this.emit('death', msg);
    } else if (opcode === OPCODES.S2C_PLAYER_RESPAWN) {
      this.isDead = false;
      this.lastRespawn = msg;
      if (msg.position) {
        this.x = msg.position.x;
        this.z = msg.position.z;
      }
      this.emit('respawn', msg);
    } else if (opcode === OPCODES.S2C_SELL_RESULT) {
      if (typeof msg.yang_total === 'number') this.yang = msg.yang_total;
      this.emit('sell', msg);
    }
  }

  triggerFeatureAction(featureId, action = 'execute', payload = {}) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_FEATURE_ACTION,
      feature_id: featureId,
      action,
      payload
    }));
  }

  insertStone(slotIndex, stoneSlotIndex, forceRoll = null) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_INSERT_STONE,
      slot_index: slotIndex,
      stone_slot_index: stoneSlotIndex,
      force_roll: forceRoll
    }));
  }

  equipItem(slotIndex) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_EQUIP_ITEM,
      slot_index: slotIndex
    }));
  }

  unequipItem(slotName) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_UNEQUIP_ITEM,
      slot_name: slotName
    }));
  }

  enterDungeon(dungeonType = 'demon_tower') {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_ENTER_DUNGEON,
      dungeon_type: dungeonType
    }));
  }

  useItem(itemId) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_USE_ITEM,
      item_id: itemId
    }));
  }

  useSkill(skillId, targetId = null) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_USE_SKILL,
      skill_id: skillId,
      target_entity_id: targetId || this.monolithId
    }));
  }

  upgradeItem(slotIndex, useBlessedScroll = false) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_UPGRADE_ITEM,
      slot_index: slotIndex,
      use_blessed_scroll: useBlessedScroll
    }));
  }

  moveTo(targetX, targetZ) {
    this.x = targetX;
    this.z = targetZ;
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_MOVE,
      x: this.x,
      y: 0.0,
      z: this.z,
      rotation_y: 0.0,
      is_moving: true
    }));
  }

  selectTarget(targetId) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_SELECT_TARGET,
      target_entity_id: targetId
    }));
  }

  attack(targetId) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_ATTACK,
      target_entity_id: targetId
    }));
  }

  pickupItem(dropId) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_PICKUP_ITEM,
      drop_id: dropId
    }));
  }

  sendChat(message) {
    this.ws.send(JSON.stringify({
      opcode: OPCODES.C2S_CHAT,
      channel: 'global',
      message
    }));
  }

  sellItem(itemId, count = 0) {
    const packet = {
      opcode: OPCODES.C2S_SELL_ITEM,
      item_id: itemId
    };
    if (count > 0) {
      packet.count = count;
    }
    this.ws.send(JSON.stringify(packet));
  }

  close() {
    if (this.ws) {
      this.ws.close();
    }
  }
}
