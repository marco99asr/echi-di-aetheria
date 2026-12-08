import {
  PROTOCOL_VERSION,
  type ChatChannel,
  type PartyMemberSummary,
  type S2CChatMessage,
  type S2CPartyUpdate,
} from "@aetheria/shared";

export interface SocialActor {
  entityId: string;
  charName: string;
  kingdom: string;
  level: number;
  hp: number;
  maxHp: number;
  x: number;
  z: number;
  isDead: boolean;
}

export interface PartyState {
  partyId: string;
  leaderId: string;
  memberIds: Set<string>;
  pendingInvites: Set<string>;
}

export const MAX_PARTY_SIZE = 8;
export const MAX_CHAT_LENGTH = 240;

export function sanitizeChatText(raw: string): string {
  // Strip ASCII control characters (0x00..0x1F, 0x7F) and trim to MAX_CHAT_LENGTH
  let cleaned = "";
  for (let i = 0; i < raw.length; i++) {
    const code = raw.charCodeAt(i);
    if (code >= 32 && code !== 127) {
      cleaned += raw[i];
    }
  }
  return cleaned.trim().slice(0, MAX_CHAT_LENGTH);
}

export class SocialSim {
  readonly parties = new Map<string, PartyState>();
  readonly partyByMember = new Map<string, string>();
  private readonly chatTimestamps = new Map<string, number[]>();
  private nextPartySeq = 1;

  removePlayer(entityId: string, players: Map<string, SocialActor>): {
    updates: Array<{ recipientId: string; msg: S2CPartyUpdate }>;
  } {
    this.chatTimestamps.delete(entityId);
    const partyId = this.partyByMember.get(entityId);
    if (!partyId) return { updates: [] };
    return this.leaveParty(entityId, players);
  }

  processChat(
    sender: SocialActor,
    channel: ChatChannel,
    rawText: string,
    players: Map<string, SocialActor>,
    targetName?: string,
    nowMs: number = Date.now()
  ): {
    ok: boolean;
    reason?: string;
    recipients?: string[];
    message?: S2CChatMessage;
  } {
    const text = sanitizeChatText(rawText);
    if (text.length === 0) {
      return { ok: false, reason: "EMPTY_MESSAGE" };
    }

    // Rate limit: max 5 messages per 5 seconds
    const recent = (this.chatTimestamps.get(sender.entityId) ?? []).filter(
      (ts) => nowMs - ts < 5000
    );
    if (recent.length >= 5) {
      return { ok: false, reason: "CHAT_RATE_LIMITED" };
    }
    recent.push(nowMs);
    this.chatTimestamps.set(sender.entityId, recent);

    const recipients: string[] = [];

    if (channel === "ZONE") {
      for (const p of players.values()) recipients.push(p.entityId);
    } else if (channel === "KINGDOM") {
      for (const p of players.values()) {
        if (p.kingdom === sender.kingdom) recipients.push(p.entityId);
      }
    } else if (channel === "PARTY") {
      const partyId = this.partyByMember.get(sender.entityId);
      const party = partyId ? this.parties.get(partyId) : undefined;
      if (!party) return { ok: false, reason: "NOT_IN_PARTY" };
      for (const mid of party.memberIds) recipients.push(mid);
    } else if (channel === "WHISPER") {
      if (!targetName) return { ok: false, reason: "MISSING_WHISPER_TARGET" };
      let target: SocialActor | undefined;
      for (const p of players.values()) {
        if (p.charName.toLowerCase() === targetName.toLowerCase()) {
          target = p;
          break;
        }
      }
      if (!target) return { ok: false, reason: "WHISPER_TARGET_NOT_FOUND" };
      recipients.push(sender.entityId);
      if (target.entityId !== sender.entityId) {
        recipients.push(target.entityId);
      }
    }

    const message: S2CChatMessage = {
      v: PROTOCOL_VERSION,
      t: "CHAT_MESSAGE",
      channel,
      senderId: sender.entityId,
      senderName: sender.charName,
      text,
      timestampMs: nowMs,
    };

    return { ok: true, recipients, message };
  }

  createParty(
    leaderId: string,
    players: Map<string, SocialActor>
  ): {
    ok: boolean;
    reason?: string;
    partyId?: string;
    updates: Array<{ recipientId: string; msg: S2CPartyUpdate }>;
  } {
    if (this.partyByMember.has(leaderId)) {
      return { ok: false, reason: "ALREADY_IN_PARTY", updates: [] };
    }
    const partyId = `pty_${this.nextPartySeq++}`;
    const party: PartyState = {
      partyId,
      leaderId,
      memberIds: new Set([leaderId]),
      pendingInvites: new Set(),
    };
    this.parties.set(partyId, party);
    this.partyByMember.set(leaderId, partyId);
    return { ok: true, partyId, updates: this.buildPartyUpdates(party, players) };
  }

  inviteToParty(
    leaderId: string,
    targetEntityId: string,
    players: Map<string, SocialActor>
  ): { ok: boolean; reason?: string; partyId?: string } {
    const partyId = this.partyByMember.get(leaderId);
    const party = partyId ? this.parties.get(partyId) : undefined;
    if (!party) return { ok: false, reason: "NOT_IN_PARTY" };
    if (party.leaderId !== leaderId) return { ok: false, reason: "NOT_PARTY_LEADER" };
    if (party.memberIds.size >= MAX_PARTY_SIZE) return { ok: false, reason: "PARTY_FULL" };
    if (!players.has(targetEntityId)) return { ok: false, reason: "TARGET_NOT_FOUND" };
    if (this.partyByMember.has(targetEntityId)) return { ok: false, reason: "TARGET_ALREADY_IN_PARTY" };

    party.pendingInvites.add(targetEntityId);
    return { ok: true, partyId };
  }

  acceptInvite(
    entityId: string,
    partyId: string,
    players: Map<string, SocialActor>
  ): {
    ok: boolean;
    reason?: string;
    updates: Array<{ recipientId: string; msg: S2CPartyUpdate }>;
  } {
    if (this.partyByMember.has(entityId)) {
      return { ok: false, reason: "ALREADY_IN_PARTY", updates: [] };
    }
    const party = this.parties.get(partyId);
    if (!party || !party.pendingInvites.has(entityId)) {
      return { ok: false, reason: "INVITE_NOT_FOUND", updates: [] };
    }
    if (party.memberIds.size >= MAX_PARTY_SIZE) {
      party.pendingInvites.delete(entityId);
      return { ok: false, reason: "PARTY_FULL", updates: [] };
    }

    party.pendingInvites.delete(entityId);
    party.memberIds.add(entityId);
    this.partyByMember.set(entityId, partyId);
    return { ok: true, updates: this.buildPartyUpdates(party, players) };
  }

  leaveParty(
    entityId: string,
    players: Map<string, SocialActor>
  ): { updates: Array<{ recipientId: string; msg: S2CPartyUpdate }> } {
    const partyId = this.partyByMember.get(entityId);
    if (!partyId) return { updates: [] };
    const party = this.parties.get(partyId);
    this.partyByMember.delete(entityId);

    const updates: Array<{ recipientId: string; msg: S2CPartyUpdate }> = [
      {
        recipientId: entityId,
        msg: { v: PROTOCOL_VERSION, t: "PARTY_UPDATE", partyId: null, leaderId: null, members: [] },
      },
    ];

    if (!party) return { updates };
    party.memberIds.delete(entityId);

    if (party.memberIds.size === 0) {
      this.parties.delete(partyId);
      return { updates };
    }

    if (party.leaderId === entityId) {
      const nextLeader = party.memberIds.values().next().value;
      if (nextLeader) party.leaderId = nextLeader;
    }

    updates.push(...this.buildPartyUpdates(party, players));
    return { updates };
  }

  kickFromParty(
    leaderId: string,
    targetEntityId: string,
    players: Map<string, SocialActor>
  ): {
    ok: boolean;
    reason?: string;
    updates: Array<{ recipientId: string; msg: S2CPartyUpdate }>;
  } {
    const partyId = this.partyByMember.get(leaderId);
    const party = partyId ? this.parties.get(partyId) : undefined;
    if (!party || party.leaderId !== leaderId) {
      return { ok: false, reason: "NOT_PARTY_LEADER", updates: [] };
    }
    if (!party.memberIds.has(targetEntityId) || targetEntityId === leaderId) {
      return { ok: false, reason: "INVALID_KICK_TARGET", updates: [] };
    }
    return { ok: true, ...this.leaveParty(targetEntityId, players) };
  }

  /**
   * Returns nearby living party members (including killer) within 40m for XP sharing.
   */
  getXpShareRecipients(
    killer: SocialActor,
    players: Map<string, SocialActor>,
    maxDistM: number = 40.0
  ): SocialActor[] {
    const partyId = this.partyByMember.get(killer.entityId);
    if (!partyId) return [killer];
    const party = this.parties.get(partyId);
    if (!party) return [killer];

    const list: SocialActor[] = [];
    for (const mid of party.memberIds) {
      const member = players.get(mid);
      if (!member || member.isDead) continue;
      if (Math.hypot(member.x - killer.x, member.z - killer.z) <= maxDistM) {
        list.push(member);
      }
    }
    return list.length > 0 ? list : [killer];
  }

  private buildPartyUpdates(
    party: PartyState,
    players: Map<string, SocialActor>
  ): Array<{ recipientId: string; msg: S2CPartyUpdate }> {
    const members: PartyMemberSummary[] = [];
    for (const mid of party.memberIds) {
      const p = players.get(mid);
      if (!p) continue;
      members.push({
        entityId: p.entityId,
        name: p.charName,
        level: p.level,
        hp: p.hp,
        maxHp: p.maxHp,
      });
    }
    const msg: S2CPartyUpdate = {
      v: PROTOCOL_VERSION,
      t: "PARTY_UPDATE",
      partyId: party.partyId,
      leaderId: party.leaderId,
      members,
    };
    return Array.from(party.memberIds).map((recipientId) => ({ recipientId, msg }));
  }
}
