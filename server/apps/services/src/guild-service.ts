export type GuildRole = "LEADER" | "OFFICER" | "MEMBER";

export interface GuildMember {
  charId: string;
  charName: string;
  role: GuildRole;
  joinedAtMs: number;
}

export interface GuildBankEntry {
  charId: string;
  action: "DEPOSIT" | "WITHDRAW";
  amount: number;
  timestampMs: number;
}

export interface Guild {
  guildId: string;
  name: string;
  tag: string;
  kingdom: "solaris" | "kharun" | "lunaris";
  level: number;
  xp: number;
  bankYang: number;
  warWins: number;
  members: Map<string, GuildMember>;
  bankLog: GuildBankEntry[];
}

export interface GuildWarMatch {
  warId: string;
  guildAId: string;
  guildBId: string;
  scoreA: number;
  scoreB: number;
  targetKills: number;
  status: "ACTIVE" | "FINISHED";
  winnerGuildId: string | null;
}

export const MAX_GUILD_MEMBERS = 50;
export const GUILD_FOUNDATION_COST = 50_000;

export class GuildService {
  readonly guilds = new Map<string, Guild>();
  readonly guildByChar = new Map<string, string>();
  readonly wars = new Map<string, GuildWarMatch>();
  private nextGuildSeq = 1;
  private nextWarSeq = 1;

  createGuild(params: {
    leaderCharId: string;
    leaderName: string;
    kingdom: "solaris" | "kharun" | "lunaris";
    name: string;
    tag: string;
    leaderYang: number;
    nowMs?: number;
  }): { ok: boolean; reason?: string; guild?: Guild; remainingYang?: number } {
    if (this.guildByChar.has(params.leaderCharId)) {
      return { ok: false, reason: "ALREADY_IN_GUILD" };
    }
    if (params.leaderYang < GUILD_FOUNDATION_COST) {
      return { ok: false, reason: "INSUFFICIENT_YANG" };
    }
    const cleanName = params.name.trim();
    const cleanTag = params.tag.trim().toUpperCase();
    if (cleanName.length < 3 || cleanName.length > 24 || cleanTag.length < 2 || cleanTag.length > 5) {
      return { ok: false, reason: "INVALID_GUILD_NAME_OR_TAG" };
    }
    for (const g of this.guilds.values()) {
      if (g.name.toLowerCase() === cleanName.toLowerCase() || g.tag === cleanTag) {
        return { ok: false, reason: "GUILD_NAME_OR_TAG_TAKEN" };
      }
    }

    const guildId = `gld_${this.nextGuildSeq++}`;
    const members = new Map<string, GuildMember>();
    members.set(params.leaderCharId, {
      charId: params.leaderCharId,
      charName: params.leaderName,
      role: "LEADER",
      joinedAtMs: params.nowMs ?? Date.now(),
    });

    const guild: Guild = {
      guildId,
      name: cleanName,
      tag: cleanTag,
      kingdom: params.kingdom,
      level: 1,
      xp: 0,
      bankYang: 0,
      warWins: 0,
      members,
      bankLog: [],
    };
    this.guilds.set(guildId, guild);
    this.guildByChar.set(params.leaderCharId, guildId);
    return { ok: true, guild, remainingYang: params.leaderYang - GUILD_FOUNDATION_COST };
  }

  addMember(
    guildId: string,
    actorCharId: string,
    newCharId: string,
    newCharName: string,
    nowMs: number = Date.now()
  ): { ok: boolean; reason?: string } {
    const g = this.guilds.get(guildId);
    if (!g) return { ok: false, reason: "GUILD_NOT_FOUND" };
    const actor = g.members.get(actorCharId);
    if (!actor || (actor.role !== "LEADER" && actor.role !== "OFFICER")) {
      return { ok: false, reason: "INSUFFICIENT_GUILD_ROLE" };
    }
    if (g.members.size >= MAX_GUILD_MEMBERS) return { ok: false, reason: "GUILD_FULL" };
    if (this.guildByChar.has(newCharId)) return { ok: false, reason: "TARGET_ALREADY_IN_GUILD" };

    g.members.set(newCharId, {
      charId: newCharId,
      charName: newCharName,
      role: "MEMBER",
      joinedAtMs: nowMs,
    });
    this.guildByChar.set(newCharId, guildId);
    return { ok: true };
  }

  promoteMember(
    guildId: string,
    leaderCharId: string,
    targetCharId: string,
    newRole: "OFFICER" | "MEMBER"
  ): { ok: boolean; reason?: string } {
    const g = this.guilds.get(guildId);
    if (!g) return { ok: false, reason: "GUILD_NOT_FOUND" };
    if (g.members.get(leaderCharId)?.role !== "LEADER") {
      return { ok: false, reason: "ONLY_LEADER_CAN_PROMOTE" };
    }
    const target = g.members.get(targetCharId);
    if (!target || target.role === "LEADER") return { ok: false, reason: "INVALID_TARGET" };
    target.role = newRole;
    return { ok: true };
  }

  depositYang(
    guildId: string,
    charId: string,
    amount: number,
    nowMs: number = Date.now()
  ): { ok: boolean; reason?: string; bankYang?: number } {
    const g = this.guilds.get(guildId);
    if (!g || !g.members.has(charId)) return { ok: false, reason: "NOT_A_MEMBER" };
    if (!Number.isInteger(amount) || amount <= 0) return { ok: false, reason: "INVALID_AMOUNT" };
    g.bankYang += amount;
    g.bankLog.push({ charId, action: "DEPOSIT", amount, timestampMs: nowMs });
    return { ok: true, bankYang: g.bankYang };
  }

  withdrawYang(
    guildId: string,
    charId: string,
    amount: number,
    nowMs: number = Date.now()
  ): { ok: boolean; reason?: string; bankYang?: number } {
    const g = this.guilds.get(guildId);
    if (!g) return { ok: false, reason: "GUILD_NOT_FOUND" };
    const member = g.members.get(charId);
    if (!member || (member.role !== "LEADER" && member.role !== "OFFICER")) {
      return { ok: false, reason: "WITHDRAW_FORBIDDEN_FOR_ROLE" };
    }
    if (!Number.isInteger(amount) || amount <= 0) return { ok: false, reason: "INVALID_AMOUNT" };
    if (g.bankYang < amount) return { ok: false, reason: "INSUFFICIENT_GUILD_FUNDS" };
    g.bankYang -= amount;
    g.bankLog.push({ charId, action: "WITHDRAW", amount, timestampMs: nowMs });
    return { ok: true, bankYang: g.bankYang };
  }

  declareWar(
    guildAId: string,
    guildBId: string,
    targetKills: number = 100
  ): { ok: boolean; reason?: string; war?: GuildWarMatch } {
    if (guildAId === guildBId) return { ok: false, reason: "CANNOT_WAR_SELF" };
    if (!this.guilds.has(guildAId) || !this.guilds.has(guildBId)) {
      return { ok: false, reason: "GUILD_NOT_FOUND" };
    }
    const warId = `gwar_${this.nextWarSeq++}`;
    const war: GuildWarMatch = {
      warId,
      guildAId,
      guildBId,
      scoreA: 0,
      scoreB: 0,
      targetKills,
      status: "ACTIVE",
      winnerGuildId: null,
    };
    this.wars.set(warId, war);
    return { ok: true, war };
  }

  recordWarKill(warId: string, killerGuildId: string): { ok: boolean; finished: boolean; winnerGuildId: string | null } {
    const war = this.wars.get(warId);
    if (!war || war.status !== "ACTIVE") {
      return { ok: false, finished: false, winnerGuildId: null };
    }
    if (killerGuildId === war.guildAId) war.scoreA += 1;
    else if (killerGuildId === war.guildBId) war.scoreB += 1;
    else return { ok: false, finished: false, winnerGuildId: null };

    if (war.scoreA >= war.targetKills) {
      war.status = "FINISHED";
      war.winnerGuildId = war.guildAId;
      const winner = this.guilds.get(war.guildAId);
      if (winner) winner.warWins += 1;
      return { ok: true, finished: true, winnerGuildId: war.guildAId };
    }
    if (war.scoreB >= war.targetKills) {
      war.status = "FINISHED";
      war.winnerGuildId = war.guildBId;
      const winner = this.guilds.get(war.guildBId);
      if (winner) winner.warWins += 1;
      return { ok: true, finished: true, winnerGuildId: war.guildBId };
    }
    return { ok: true, finished: false, winnerGuildId: null };
  }
}
