export interface RaidBossEncounter {
  bossId: string;
  name: string;
  defeated: boolean;
  raidTokenReward: number;
}

export interface RaidContribution {
  damageDealt: number;
  healingDone: number;
}

export interface RaidInstance {
  raidId: string;
  name: string;
  weekKey: string;
  memberCharIds: Set<string>;
  encounters: RaidBossEncounter[];
  contributions: Map<string, RaidContribution>;
  status: "ACTIVE" | "CLEARED";
}

export const MAX_RAID_SIZE = 12;

export class RaidInstanceManager {
  readonly raids = new Map<string, RaidInstance>();
  /** key: `${charId}:${weekKey}:${bossId}` */
  private readonly weeklyLockouts = new Set<string>();
  private nextRaidSeq = 1;

  createRaid(memberCharIds: string[], weekKey: string = "2026-W49"): {
    ok: boolean;
    reason?: string;
    raid?: RaidInstance;
  } {
    if (memberCharIds.length === 0 || memberCharIds.length > MAX_RAID_SIZE) {
      return { ok: false, reason: "INVALID_RAID_SIZE" };
    }
    const raidId = `raid_${this.nextRaidSeq++}`;
    const raid: RaidInstance = {
      raidId,
      name: "Cittadella dell'Eclissi (12G)",
      weekKey,
      memberCharIds: new Set(memberCharIds),
      encounters: [
        { bossId: "boss_gatekeeper", name: "Custode delle Fiamme", defeated: false, raidTokenReward: 15 },
        { bossId: "boss_archmage", name: "Arcimago d'Etere", defeated: false, raidTokenReward: 20 },
        { bossId: "boss_eclipse_dragon", name: "Drago dell'Eclissi", defeated: false, raidTokenReward: 35 },
      ],
      contributions: new Map(),
      status: "ACTIVE",
    };
    this.raids.set(raidId, raid);
    return { ok: true, raid };
  }

  recordContribution(raidId: string, charId: string, damage: number, healing: number): void {
    const raid = this.raids.get(raidId);
    if (!raid || !raid.memberCharIds.has(charId)) return;
    const prev = raid.contributions.get(charId) ?? { damageDealt: 0, healingDone: 0 };
    raid.contributions.set(charId, {
      damageDealt: prev.damageDealt + Math.max(0, damage),
      healingDone: prev.healingDone + Math.max(0, healing),
    });
  }

  defeatBoss(raidId: string, bossId: string): {
    ok: boolean;
    reason?: string;
    rewardedCharIds?: string[];
    tokensPerEligible?: number;
    raidCleared?: boolean;
  } {
    const raid = this.raids.get(raidId);
    if (!raid) return { ok: false, reason: "RAID_NOT_FOUND" };
    const enc = raid.encounters.find((e) => e.bossId === bossId);
    if (!enc) return { ok: false, reason: "BOSS_NOT_FOUND" };
    if (enc.defeated) return { ok: false, reason: "BOSS_ALREADY_DEFEATED" };

    enc.defeated = true;
    const rewardedCharIds: string[] = [];

    for (const charId of raid.memberCharIds) {
      const lockKey = `${charId}:${raid.weekKey}:${bossId}`;
      if (!this.weeklyLockouts.has(lockKey)) {
        this.weeklyLockouts.add(lockKey);
        rewardedCharIds.push(charId);
      }
    }

    const raidCleared = raid.encounters.every((e) => e.defeated);
    if (raidCleared) {
      raid.status = "CLEARED";
    }

    return {
      ok: true,
      rewardedCharIds,
      tokensPerEligible: enc.raidTokenReward,
      raidCleared,
    };
  }
}
