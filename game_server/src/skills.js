import { CombatSystem } from './combat.js';

export class SkillEngine {
  constructor() {
    this.skills = new Map([
      [
        1,
        {
          id: 1,
          name: 'Taglio a Tre Vie',
          type: 'attack_combo',
          mpCost: 45,
          cooldownMs: 12000,
          multiplier: 1.65,
          aoeRadius: 2.8,
          description: 'Fendente triplo rapido a corta distanza'
        }
      ],
      [
        2,
        {
          id: 2,
          name: 'Vortice della Spada',
          type: 'attack_aoe',
          mpCost: 65,
          cooldownMs: 15000,
          multiplier: 2.30,
          aoeRadius: 5.5,
          description: 'Roteazione letale a 360 gradi ad area'
        }
      ],
      [
        3,
        {
          id: 3,
          name: 'Aura della Spada',
          type: 'buff_self',
          mpCost: 90,
          cooldownMs: 60000,
          durationMs: 60000,
          bonusAtk: 65,
          description: 'Aumenta notevolmente la potenza d attacco'
        }
      ],
      [
        4,
        {
          id: 4,
          name: 'Corpo Forte',
          type: 'buff_self',
          mpCost: 85,
          cooldownMs: 60000,
          durationMs: 60000,
          bonusDef: 75,
          description: 'Corazza indistruttibile che aumenta la difesa'
        }
      ]
    ]);

    // Track player cooldowns: `${playerId}_${skillId}` -> timestamp
    this.cooldowns = new Map();
    // Track active buffs: `${playerId}_${buffName}` -> { playerId, buffName, expiresAt, bonusAtk, bonusDef }
    this.activeBuffs = new Map();
  }

  executeSkill(player, skillId, targetId, mobsMap, monolithsMap) {
    const skill = this.skills.get(skillId);
    if (!skill) {
      return { success: false, reason: 'Abilità non trovata' };
    }

    const now = Date.now();
    const cdKey = `${player.entityId}_${skillId}`;
    const lastCast = this.cooldowns.get(cdKey) || 0;

    if (now - lastCast < skill.cooldownMs) {
      const remainingSec = Math.ceil((skill.cooldownMs - (now - lastCast)) / 1000);
      return { success: false, reason: `Abilità in ricarica (${remainingSec}s)` };
    }

    if (player.currentMp < skill.mpCost) {
      return { success: false, reason: 'Punti Magia (MP) insufficienti' };
    }

    // 1. Buff Skill (Aura della Spada, Corpo Forte)
    if (skill.type === 'buff_self') {
      player.currentMp -= skill.mpCost;
      this.cooldowns.set(cdKey, now);

      const buffKey = `${player.entityId}_${skill.name}`;
      const existing = this.activeBuffs.get(buffKey);
      const expiresAt = now + skill.durationMs;

      // Prevent infinite stacking: only apply stat bonus if not already active
      if (!existing) {
        if (skill.bonusAtk) {
          player.weaponAtk += skill.bonusAtk;
        }
        if (skill.bonusDef) {
          player.armorDef += skill.bonusDef;
        }
      }

      this.activeBuffs.set(buffKey, {
        playerId: player.entityId,
        buffName: skill.name,
        expiresAt,
        bonusAtk: skill.bonusAtk || 0,
        bonusDef: skill.bonusDef || 0
      });

      return {
        success: true,
        skill,
        isBuff: true,
        refreshed: Boolean(existing),
        affectedTargets: [player.entityId],
        totalDamage: 0
      };
    }

    // 2. Attack Skills: validate target & range BEFORE spending MP or cooldown
    const primaryTarget = mobsMap.get(targetId) || monolithsMap.get(targetId);
    if (!primaryTarget || primaryTarget.isDead) {
      return { success: false, reason: 'Bersaglio non valido o sconfitto' };
    }

    const dist = player.distanceTo(primaryTarget);
    if (dist > 5.5) {
      return { success: false, reason: 'Bersaglio fuori portata' };
    }

    // Deduct MP & record cooldown now that all preconditions passed
    player.currentMp -= skill.mpCost;
    this.cooldowns.set(cdKey, now);

    // Compute Base Damage with skill multiplier
    const rawAtk = CombatSystem.calculateAttackPower(22, player.weaponAtk, player.statStr, player.statDex);
    const boostedAtk = Math.floor(rawAtk * skill.multiplier);
    const targetDef = primaryTarget.defensePower || 6;
    const { damage, isCritical, isPierce } = CombatSystem.resolveCombatHit(boostedAtk, targetDef, 25.0, 10.0);

    primaryTarget.hp = Math.max(0, primaryTarget.hp - damage);
    const affected = [{
      targetId: primaryTarget.entityId,
      target: primaryTarget,
      damage,
      isCritical,
      isPierce,
      remainingHp: primaryTarget.hp,
      isDead: primaryTarget.hp === 0
    }];

    // If AOE, cleave nearby monsters within radius
    if (skill.aoeRadius) {
      for (const mob of mobsMap.values()) {
        if (mob.entityId !== primaryTarget.entityId && !mob.isDead && player.distanceTo(mob) <= skill.aoeRadius) {
          const aoeAtk = Math.floor(boostedAtk * 0.75);
          const aoeHit = CombatSystem.resolveCombatHit(aoeAtk, mob.defensePower || 5, 10.0, 5.0);
          mob.hp = Math.max(0, mob.hp - aoeHit.damage);
          affected.push({
            targetId: mob.entityId,
            target: mob,
            damage: aoeHit.damage,
            isCritical: aoeHit.isCritical,
            isPierce: aoeHit.isPierce,
            remainingHp: mob.hp,
            isDead: mob.hp === 0
          });
        }
      }
    }

    return {
      success: true,
      skill,
      isBuff: false,
      targetId: primaryTarget.entityId,
      totalDamage: damage,
      isCritical,
      isPierce,
      affectedTargets: affected.map(({ target, ...rest }) => rest),
      affectedEntries: affected
    };
  }

  /**
   * Expires elapsed buffs and restores the player's baseline weaponAtk / armorDef.
   * Returns a list of expired buff descriptors so the server can notify clients.
   */
  updateBuffs(playersMap, now = Date.now()) {
    const expired = [];
    for (const [buffKey, buff] of this.activeBuffs.entries()) {
      if (now < buff.expiresAt) continue;

      this.activeBuffs.delete(buffKey);
      const player = playersMap.get(buff.playerId);
      if (player) {
        if (buff.bonusAtk) {
          player.weaponAtk = Math.max(0, player.weaponAtk - buff.bonusAtk);
        }
        if (buff.bonusDef) {
          player.armorDef = Math.max(0, player.armorDef - buff.bonusDef);
        }
        expired.push({
          player,
          buffName: buff.buffName,
          bonusStat: buff.bonusAtk ? 'ATK' : 'DEF'
        });
      }
    }
    return expired;
  }

  /**
   * Removes all active buffs from a player (called on death or logout).
   */
  clearPlayerBuffs(player) {
    if (!player) return [];
    const removed = [];
    const prefix = `${player.entityId}_`;
    for (const [buffKey, buff] of this.activeBuffs.entries()) {
      if (!buffKey.startsWith(prefix)) continue;
      this.activeBuffs.delete(buffKey);
      if (buff.bonusAtk) {
        player.weaponAtk = Math.max(0, player.weaponAtk - buff.bonusAtk);
      }
      if (buff.bonusDef) {
        player.armorDef = Math.max(0, player.armorDef - buff.bonusDef);
      }
      removed.push({
        buffName: buff.buffName,
        bonusStat: buff.bonusAtk ? 'ATK' : 'DEF'
      });
    }
    return removed;
  }
}
