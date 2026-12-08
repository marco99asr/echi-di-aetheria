import { describe, expect, it } from "vitest";
import { GUILD_FOUNDATION_COST, GuildService } from "../guild-service.js";

describe("@aetheria/services Guilds, Guild Bank & Guild War (S12)", () => {
  it("founds guilds, enforces role permissions on Guild Bank, and resolves Guild War", () => {
    const svc = new GuildService();

    const g1 = svc.createGuild({
      leaderCharId: "c1",
      leaderName: "Kaelen",
      kingdom: "solaris",
      name: "Ordine del Sole",
      tag: "SOL",
      leaderYang: 60_000,
    });
    expect(g1.ok).toBe(true);
    expect(g1.remainingYang).toBe(60_000 - GUILD_FOUNDATION_COST);

    const g2 = svc.createGuild({
      leaderCharId: "c2",
      leaderName: "Vaelor",
      kingdom: "lunaris",
      name: "Guardia Lunare",
      tag: "LUN",
      leaderYang: 60_000,
    });
    expect(g2.ok).toBe(true);

    // Add member c3 -> can deposit, CANNOT withdraw until promoted to OFFICER
    expect(svc.addMember(g1.guild!.guildId, "c1", "c3", "Lyra").ok).toBe(true);
    expect(svc.depositYang(g1.guild!.guildId, "c3", 10_000).bankYang).toBe(10_000);
    const denied = svc.withdrawYang(g1.guild!.guildId, "c3", 5_000);
    expect(denied.ok).toBe(false);
    expect(denied.reason).toBe("WITHDRAW_FORBIDDEN_FOR_ROLE");

    expect(svc.promoteMember(g1.guild!.guildId, "c1", "c3", "OFFICER").ok).toBe(true);
    expect(svc.withdrawYang(g1.guild!.guildId, "c3", 4_000).bankYang).toBe(6_000);

    // Guild War to 3 kills
    const warRes = svc.declareWar(g1.guild!.guildId, g2.guild!.guildId, 3);
    expect(warRes.ok).toBe(true);
    const warId = warRes.war!.warId;

    svc.recordWarKill(warId, g1.guild!.guildId);
    svc.recordWarKill(warId, g2.guild!.guildId);
    svc.recordWarKill(warId, g1.guild!.guildId);
    const win = svc.recordWarKill(warId, g1.guild!.guildId);
    expect(win.finished).toBe(true);
    expect(win.winnerGuildId).toBe(g1.guild!.guildId);
    expect(g1.guild!.warWins).toBe(1);
  });
});
