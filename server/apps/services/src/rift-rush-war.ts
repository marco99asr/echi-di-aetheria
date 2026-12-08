import type { CacheAndBus } from "@aetheria/shared";

export type KingdomId = "solaris" | "kharun" | "lunaris";

export interface RiftObjective {
  id: string;
  name: string;
  sectorIndex: number;
  progress: number; // 0..100
  captured: boolean;
}

export interface RiftCampaignState {
  campaignId: string;
  attackerKingdom: KingdomId;
  defenderKingdom: KingdomId;
  status: "ACTIVE" | "ATTACKER_VICTORY" | "DEFENDER_VICTORY";
  activeSectorIndex: number; // 0 = Sector A, 1 = Sector B, 2 = Sector C
  attackerTickets: number;
  remainingSeconds: number;
  objectives: RiftObjective[];
  winnerKingdom: KingdomId | null;
}

export interface KingdomVictoryBuff {
  kingdom: KingdomId;
  xpMult: number;
  dropMult: number;
  yangMult: number;
  expiresAtMs: number;
}

const DEFAULT_OBJECTIVES: Array<{ id: string; name: string; sectorIndex: number }> = [
  { id: "A1_GATE", name: "Porta del Bastione Nord", sectorIndex: 0 },
  { id: "A2_BEACON", name: "Faro d'Etere Est", sectorIndex: 0 },
  { id: "B1_RELAY", name: "Reliquia del Ponte", sectorIndex: 1 },
  { id: "B2_ALTAR", name: "Altare della Fenditura", sectorIndex: 1 },
  { id: "C1_CORE_CRYSTAL", name: "Cristallo del Nucleo", sectorIndex: 2 },
];

export class RiftRushWarEngine {
  private campaign: RiftCampaignState | null = null;
  private activeBuff: KingdomVictoryBuff | null = null;
  private campaignSeq = 1;

  constructor(private readonly bus: CacheAndBus) {}

  getCampaign(): RiftCampaignState | null {
    return this.campaign;
  }

  getActiveKingdomBuff(nowMs: number = Date.now()): KingdomVictoryBuff | null {
    if (!this.activeBuff) return null;
    if (nowMs >= this.activeBuff.expiresAtMs) {
      this.activeBuff = null;
      return null;
    }
    return this.activeBuff;
  }

  async startCampaign(params: {
    attackerKingdom: KingdomId;
    defenderKingdom: KingdomId;
    initialTickets?: number;
    durationSeconds?: number;
  }): Promise<RiftCampaignState> {
    if (params.attackerKingdom === params.defenderKingdom) {
      throw new Error("ATTACKER_AND_DEFENDER_MUST_DIFFER");
    }

    const campaignId = `rift_rush_${this.campaignSeq++}`;
    this.campaign = {
      campaignId,
      attackerKingdom: params.attackerKingdom,
      defenderKingdom: params.defenderKingdom,
      status: "ACTIVE",
      activeSectorIndex: 0,
      attackerTickets: params.initialTickets ?? 150,
      remainingSeconds: params.durationSeconds ?? 45 * 60,
      objectives: DEFAULT_OBJECTIVES.map((o) => ({
        ...o,
        progress: 0,
        captured: false,
      })),
      winnerKingdom: null,
    };

    await this.bus.publish(
      "wsd:events",
      JSON.stringify({
        type: "RIFT_CAMPAIGN_STARTED",
        campaignId,
        attackerKingdom: this.campaign.attackerKingdom,
        defenderKingdom: this.campaign.defenderKingdom,
        attackerTickets: this.campaign.attackerTickets,
      })
    );

    return this.campaign;
  }

  async progressObjective(
    kingdom: KingdomId,
    objectiveId: string,
    progressDelta: number,
    nowMs: number = Date.now()
  ): Promise<{ ok: boolean; reason?: string; sectorAdvanced?: boolean; ended?: boolean }> {
    if (!this.campaign || this.campaign.status !== "ACTIVE") {
      return { ok: false, reason: "NO_ACTIVE_CAMPAIGN" };
    }
    if (kingdom !== this.campaign.attackerKingdom) {
      return { ok: false, reason: "ONLY_ATTACKER_CAN_CAPTURE" };
    }
    if (progressDelta <= 0) {
      return { ok: false, reason: "INVALID_PROGRESS_DELTA" };
    }

    const obj = this.campaign.objectives.find((o) => o.id === objectiveId);
    if (!obj) {
      return { ok: false, reason: "OBJECTIVE_NOT_FOUND" };
    }
    if (obj.sectorIndex !== this.campaign.activeSectorIndex) {
      return { ok: false, reason: "SECTOR_LOCKED" };
    }
    if (obj.captured) {
      return { ok: false, reason: "OBJECTIVE_ALREADY_CAPTURED" };
    }

    obj.progress = Math.min(100, obj.progress + progressDelta);
    if (obj.progress < 100) {
      return { ok: true, sectorAdvanced: false, ended: false };
    }

    obj.captured = true;
    const sectorObjs = this.campaign.objectives.filter(
      (o) => o.sectorIndex === this.campaign!.activeSectorIndex
    );
    const sectorCleared = sectorObjs.every((o) => o.captured);

    if (!sectorCleared) {
      return { ok: true, sectorAdvanced: false, ended: false };
    }

    // Final sector C cleared -> Attacker Victory!
    if (this.campaign.activeSectorIndex >= 2) {
      await this.finishCampaign("ATTACKER_VICTORY", this.campaign.attackerKingdom, nowMs);
      return { ok: true, sectorAdvanced: true, ended: true };
    }

    // Advance frontline to next sector & replenish attacker tickets (+50)
    this.campaign.activeSectorIndex += 1;
    this.campaign.attackerTickets += 50;
    await this.bus.publish(
      "wsd:events",
      JSON.stringify({
        type: "RIFT_SECTOR_CAPTURED",
        campaignId: this.campaign.campaignId,
        newSectorIndex: this.campaign.activeSectorIndex,
        attackerTickets: this.campaign.attackerTickets,
      })
    );

    return { ok: true, sectorAdvanced: true, ended: false };
  }

  async consumeAttackerTickets(
    amount: number,
    nowMs: number = Date.now()
  ): Promise<{ ok: boolean; ended: boolean }> {
    if (!this.campaign || this.campaign.status !== "ACTIVE") {
      return { ok: false, ended: false };
    }
    this.campaign.attackerTickets = Math.max(0, this.campaign.attackerTickets - Math.max(1, amount));
    if (this.campaign.attackerTickets === 0) {
      await this.finishCampaign("DEFENDER_VICTORY", this.campaign.defenderKingdom, nowMs);
      return { ok: true, ended: true };
    }
    return { ok: true, ended: false };
  }

  async tickCampaign(dtSeconds: number, nowMs: number = Date.now()): Promise<boolean> {
    if (!this.campaign || this.campaign.status !== "ACTIVE") return false;
    this.campaign.remainingSeconds = Math.max(0, this.campaign.remainingSeconds - dtSeconds);
    if (this.campaign.remainingSeconds === 0) {
      await this.finishCampaign("DEFENDER_VICTORY", this.campaign.defenderKingdom, nowMs);
      return true;
    }
    return false;
  }

  private async finishCampaign(
    status: "ATTACKER_VICTORY" | "DEFENDER_VICTORY",
    winnerKingdom: KingdomId,
    nowMs: number
  ): Promise<void> {
    if (!this.campaign) return;
    this.campaign.status = status;
    this.campaign.winnerKingdom = winnerKingdom;

    // 6-hour realm-wide victory buff
    this.activeBuff = {
      kingdom: winnerKingdom,
      xpMult: 1.15,
      dropMult: 1.1,
      yangMult: 1.1,
      expiresAtMs: nowMs + 6 * 60 * 60 * 1000,
    };

    await this.bus.publish(
      "wsd:events",
      JSON.stringify({
        type: "RIFT_CAMPAIGN_ENDED",
        campaignId: this.campaign.campaignId,
        status,
        winnerKingdom,
        buff: this.activeBuff,
      })
    );
  }
}
