import type { AddressInfo } from "node:net";
import { WebSocket, WebSocketServer } from "ws";
import {
  C2SMessageSchema,
  loadCharacterState,
  PROTOCOL_VERSION,
  verifyZoneTicket,
  type AetheriaDatabase,
  type AppLogger,
  type DatabaseHandle,
  type S2CMessage,
} from "@aetheria/shared";
import { ZonePersistenceManager } from "./persistence-manager.js";
import { ZoneTickLoop, type TickMetrics } from "./tick-loop.js";
import { WorldSim, type WorldCombatEvent } from "./world-sim.js";

export interface InitialMobSpawn {
  mobDefId: string;
  x: number;
  z: number;
}

export interface ZoneServerOptions {
  port: number;
  zoneId: string;
  channel: number;
  jwtSecret: string;
  logger: AppLogger;
  db?: DatabaseHandle<AetheriaDatabase>;
  writeBehindMs?: number;
  tickHz?: number;
  zoneSizeMeters?: number;
  aoiCellSize?: number;
  autoStartLoop?: boolean;
  initialMobs?: InitialMobSpawn[];
  rng?: () => number;
  resolveSpawnPos?: (charId: string) => { x: number; y: number; z: number };
}

export class ZoneServer {
  readonly wss: WebSocketServer;
  readonly sim: WorldSim;
  readonly loop: ZoneTickLoop;
  readonly persistence: ZonePersistenceManager | null;
  private readonly socketByEntity = new Map<string, WebSocket>();
  private readonly entityBySocket = new Map<WebSocket, string>();
  private readonly entityByCharId = new Map<string, string>();
  private nextEntitySeq = 1;
  private currentTick = 0;

  constructor(private readonly options: ZoneServerOptions) {
    this.sim = new WorldSim({
      zoneId: options.zoneId,
      zoneSizeMeters: options.zoneSizeMeters ?? 512,
      aoiCellSize: options.aoiCellSize ?? 32,
      rng: options.rng,
    });

    if (options.initialMobs) {
      for (const spawn of options.initialMobs) {
        this.sim.spawnMob(spawn.mobDefId, spawn.x, spawn.z);
      }
    }

    this.wss = new WebSocketServer({ port: options.port });
    this.loop = new ZoneTickLoop((dt, tickNumber) => {
      this.currentTick = tickNumber;
      this.onSimulationTick(dt, tickNumber);
    }, options.tickHz ?? 20);

    this.persistence = options.db
      ? new ZonePersistenceManager(
          options.db,
          options.zoneId,
          options.logger,
          options.writeBehindMs ?? 30_000
        )
      : null;

    this.wss.on("connection", (ws) => this.handleConnection(ws));

    if (options.autoStartLoop !== false) {
      this.loop.start();
      if (this.persistence) {
        this.persistence.start(() => this.sim.players);
      }
    }
  }

  getPort(): number {
    const addr = this.wss.address() as AddressInfo | null;
    return addr ? addr.port : this.options.port;
  }

  stepTick(): TickMetrics {
    return this.loop.step();
  }

  async flushDirty(): Promise<number> {
    if (!this.persistence) return 0;
    return this.persistence.flushDirty(this.sim.players);
  }

  async close(): Promise<void> {
    this.loop.stop();
    if (this.persistence) {
      this.persistence.stop();
      await this.persistence.flushAll(this.sim.players);
    }
    for (const ws of this.wss.clients) {
      ws.close(1001, "Server shutting down");
    }
    await new Promise<void>((resolve, reject) => {
      this.wss.close((err) => (err ? reject(err) : resolve()));
    });
  }

  private send(ws: WebSocket, msg: S2CMessage): void {
    if (ws.readyState === WebSocket.OPEN) {
      ws.send(JSON.stringify(msg));
    }
  }

  private broadcastCombatEvents(events: WorldCombatEvent[]): void {
    if (events.length === 0) return;
    for (const ev of events) {
      for (const ws of this.socketByEntity.values()) {
        this.send(ws, ev);
      }
    }
  }

  private handleConnection(ws: WebSocket): void {
    ws.on("message", (raw) => {
      let json: unknown;
      try {
        json = JSON.parse(raw.toString("utf-8")) as unknown;
      } catch {
        this.send(ws, {
          v: PROTOCOL_VERSION,
          t: "ERROR",
          code: "INVALID_JSON",
          message: "Payload JSON non valido",
        });
        return;
      }

      const parsed = C2SMessageSchema.safeParse(json);
      if (!parsed.success) {
        this.send(ws, {
          v: PROTOCOL_VERSION,
          t: "ERROR",
          code: "INVALID_MESSAGE",
          message: "Messaggio protocollo non valido",
        });
        return;
      }

      const msg = parsed.data;
      if (msg.t === "HELLO") {
        void this.handleHello(ws, msg.ticket);
        return;
      }

      const entityId = this.entityBySocket.get(ws);
      if (!entityId) {
        this.send(ws, {
          v: PROTOCOL_VERSION,
          t: "ERROR",
          code: "UNAUTHENTICATED",
          message: "Invia prima HELLO con un zoneTicket valido",
        });
        ws.close(4001, "Unauthenticated");
        return;
      }

      if (msg.t === "PING") {
        this.send(ws, {
          v: PROTOCOL_VERSION,
          t: "PONG",
          clientTimeMs: msg.clientTimeMs,
          serverTimeMs: Date.now(),
        });
        return;
      }

      if (msg.t === "MOVE_INPUT") {
        this.sim.queueMoveInput(entityId, msg.seq, msg.targetX, msg.targetZ, msg.yaw);
        if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        return;
      }

      if (msg.t === "ATTACK") {
        const res = this.sim.performBasicAttack(entityId, msg.targetId);
        if (res.ok && this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "CAST_SKILL") {
        const res = this.sim.castSkillSlot(entityId, msg.slot, msg.targetId);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "SKILL_FAILED",
            message: `Impossibile lanciare abilita slot ${msg.slot}: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "ALLOCATE_STAT") {
        const res = this.sim.allocateStat(entityId, msg.stat, msg.points);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "STAT_ALLOCATION_FAILED",
            message: `Impossibile assegnare punti a ${msg.stat}: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "PICKUP_LOOT") {
        const res = this.sim.pickupLoot(entityId, msg.dropId);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "PICKUP_FAILED",
            message: `Impossibile raccogliere loot: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        const player = this.sim.players.get(entityId);
        if (res.ok && player) {
          this.send(ws, this.sim.buildInventorySync(player));
          this.send(ws, this.sim.buildVitals(player));
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "UPGRADE_ITEM") {
        const res = this.sim.upgradeItem(entityId, msg.itemInstanceId, msg.useBlessedScroll);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "UPGRADE_FAILED",
            message: `Forgia fallita: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        const player = this.sim.players.get(entityId);
        if (res.ok && player) {
          this.send(ws, this.sim.buildInventorySync(player));
        }
        return;
      }

      if (msg.t === "SELL_ITEM") {
        const res = this.sim.sellItem(entityId, msg.itemInstanceId, msg.qty);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "SELL_FAILED",
            message: `Vendita fallita: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        const player = this.sim.players.get(entityId);
        if (res.ok && player) {
          this.send(ws, this.sim.buildInventorySync(player));
          this.send(ws, this.sim.buildVitals(player));
        }
        return;
      }

      if (msg.t === "AUTO_LOOT") {
        const res = this.sim.autoLootNearby(entityId);
        if (res.ok && res.pickedCount > 0 && this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        if (res.ok && res.pickedCount > 0) {
          const player = this.sim.players.get(entityId);
          if (player) {
            this.send(ws, this.sim.buildInventorySync(player));
            this.send(ws, this.sim.buildVitals(player));
          }
        }
        return;
      }

      if (msg.t === "USE_ITEM") {
        const res = this.sim.useItem(entityId, msg.itemInstanceId);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "USE_ITEM_FAILED",
            message: `Impossibile usare l'oggetto: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        const player = this.sim.players.get(entityId);
        if (res.ok && player) {
          this.send(ws, this.sim.buildInventorySync(player));
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "RESPAWN") {
        const res = this.sim.respawnPlayer(entityId);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "RESPAWN_FAILED",
            message: `Respawn impossibile: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "TELEPORT_TRAVEL_STONE") {
        const res = this.sim.teleportToTravelStone(entityId, msg.travelStoneId);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "TELEPORT_FAILED",
            message: `Teletrasporto fallito: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "ADVENTURE_ACTION") {
        const res = this.sim.handleAdventureAction(entityId, msg);
        if (!res.ok) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "ADVENTURE_ACTION_FAILED",
            message: `Azione avventura fallita: ${res.reason ?? "errore"}`,
          });
        } else if (this.persistence) {
          this.persistence.markDirty(entityId);
        }
        const player = this.sim.players.get(entityId);
        if (player) {
          this.send(ws, this.sim.buildAdventureState(player));
          this.send(ws, this.sim.buildInventorySync(player));
          this.send(ws, this.sim.buildVitals(player));
        }
        this.broadcastCombatEvents(this.sim.drainCombatEvents());
        return;
      }

      if (msg.t === "CHAT_SEND") {
        const sender = this.sim.players.get(entityId);
        if (!sender) return;
        const res = this.sim.social.processChat(
          sender,
          msg.channel,
          msg.text,
          this.sim.players,
          msg.targetName
        );
        if (!res.ok || !res.message || !res.recipients) {
          this.send(ws, {
            v: PROTOCOL_VERSION,
            t: "ERROR",
            code: res.reason ?? "CHAT_FAILED",
            message: `Chat fallita: ${res.reason ?? "errore"}`,
          });
          return;
        }
        for (const recId of res.recipients) {
          const recWs = this.socketByEntity.get(recId);
          if (recWs) this.send(recWs, res.message);
        }
        return;
      }

      if (msg.t === "PARTY_ACTION") {
        if (msg.action === "CREATE") {
          const res = this.sim.social.createParty(entityId, this.sim.players);
          for (const u of res.updates) {
            const rws = this.socketByEntity.get(u.recipientId);
            if (rws) this.send(rws, u.msg);
          }
        } else if (msg.action === "INVITE" && msg.targetEntityId) {
          const res = this.sim.social.inviteToParty(entityId, msg.targetEntityId, this.sim.players);
          if (!res.ok) {
            this.send(ws, {
              v: PROTOCOL_VERSION,
              t: "ERROR",
              code: res.reason ?? "INVITE_FAILED",
              message: `Invito party fallito: ${res.reason ?? "errore"}`,
            });
          }
        } else if (msg.action === "ACCEPT" && msg.partyId) {
          const res = this.sim.social.acceptInvite(entityId, msg.partyId, this.sim.players);
          for (const u of res.updates) {
            const rws = this.socketByEntity.get(u.recipientId);
            if (rws) this.send(rws, u.msg);
          }
        } else if (msg.action === "LEAVE") {
          const res = this.sim.social.leaveParty(entityId, this.sim.players);
          for (const u of res.updates) {
            const rws = this.socketByEntity.get(u.recipientId);
            if (rws) this.send(rws, u.msg);
          }
        } else if (msg.action === "KICK" && msg.targetEntityId) {
          const res = this.sim.social.kickFromParty(entityId, msg.targetEntityId, this.sim.players);
          for (const u of res.updates) {
            const rws = this.socketByEntity.get(u.recipientId);
            if (rws) this.send(rws, u.msg);
          }
        }
      }
    });

    ws.on("close", () => {
      void this.handleDisconnect(ws);
    });
  }

  private async handleHello(ws: WebSocket, ticket: string): Promise<void> {
    const payload = verifyZoneTicket(ticket, this.options.jwtSecret);
    if (!payload) {
      this.send(ws, {
        v: PROTOCOL_VERSION,
        t: "ERROR",
        code: "INVALID_TICKET",
        message: "zoneTicket non valido o scaduto",
      });
      ws.close(4001, "Invalid ticket");
      return;
    }

    const staleEntityId = this.entityByCharId.get(payload.charId);
    if (staleEntityId) {
      const staleSocket = this.socketByEntity.get(staleEntityId);
      if (staleSocket) {
        staleSocket.close(4002, "Session replaced");
        await this.handleDisconnect(staleSocket);
      }
    }

    let spawn = this.options.resolveSpawnPos
      ? this.options.resolveSpawnPos(payload.charId)
      : { x: 0, y: 0, z: 0 };
    let classId = "warrior";
    let level = 1;
    let hp = 680;
    let mp = 220;
    let yang = 500;
    let xp = 0;
    let vit: number | undefined;
    let intel: number | undefined;
    let str: number | undefined;
    let dex: number | undefined;
    let loadedItems: Array<{
      item_def_id: string;
      qty: number;
      upgrade_level: number;
      equip_slot: string | null;
    }> = [];

    if (this.options.db) {
      const loaded = await loadCharacterState(this.options.db.db, payload.charId);
      if (loaded) {
        spawn = {
          x: loaded.character.pos_x,
          y: loaded.character.pos_y,
          z: loaded.character.pos_z,
        };
        classId = loaded.character.class_id;
        level = loaded.character.level;
        hp = loaded.character.hp;
        mp = loaded.character.mp;
        yang = loaded.character.yang;
        xp = loaded.character.xp;
        vit = loaded.character.vit;
        intel = loaded.character.intel;
        str = loaded.character.str;
        dex = loaded.character.dex;
        loadedItems = loaded.items;
      }
    }

    const entityId = `p_${this.nextEntitySeq++}`;
    const player = this.sim.addPlayer({
      entityId,
      accountId: payload.sub,
      charId: payload.charId,
      charName: payload.charName,
      classId,
      level,
      hp,
      mp,
      yang,
      xp,
      vit,
      intel,
      str,
      dex,
      x: spawn.x,
      y: spawn.y,
      z: spawn.z,
    });

    if (loadedItems.length > 0) {
      for (const row of loadedItems) {
        const item = this.sim.economy.giveItem(
          player,
          row.item_def_id,
          row.qty,
          row.upgrade_level
        );
        if (item && row.equip_slot) {
          player.equipped.set(row.equip_slot, item.instanceId);
        }
      }
    } else {
      this.sim.giveStarterLoadout(player);
    }

    this.socketByEntity.set(entityId, ws);
    this.entityBySocket.set(ws, entityId);
    this.entityByCharId.set(payload.charId, entityId);

    this.send(ws, {
      v: PROTOCOL_VERSION,
      t: "WELCOME",
      entityId,
      charId: player.charId,
      charName: player.charName,
      zoneId: this.options.zoneId,
      channel: this.options.channel,
      tickHz: this.loop.targetHz,
      pos: { x: player.x, y: player.y, z: player.z },
      yaw: player.yaw,
      classId: player.classId,
      level: player.level,
      xp: player.xp,
      xpRequired: this.getXpRequired(player.level, player.xp),
      statPoints: player.statPoints,
      vit: player.vit,
      intel: player.intel,
      str: player.str,
      dex: player.dex,
      hp: player.hp,
      maxHp: player.maxHp,
      mp: player.mp,
      maxMp: player.maxMp,
      yang: player.yang,
      physAtk: player.basePhysAtk,
      magAtk: player.baseMagAtk,
      physDef: player.basePhysDef,
      magDef: player.baseMagDef,
      critChance: player.critChance,
      pierceChance: player.pierceChance,
    });
    this.send(ws, this.sim.buildInventorySync(player));
  }

  private getXpRequired(level: number, xp: number): number {
    const def = this.sim.xpTable.find((entry) => entry.level === level);
    if (!def) return 0;
    return Math.max(0, def.xpRequired - xp);
  }

  private async handleDisconnect(ws: WebSocket): Promise<void> {
    const entityId = this.entityBySocket.get(ws);
    if (!entityId) return;

    const player = this.sim.players.get(entityId);
    if (player) {
      this.entityByCharId.delete(player.charId);
      if (this.persistence) {
        await this.persistence.flushPlayer(player);
      }
    }
    this.entityBySocket.delete(ws);
    this.socketByEntity.delete(entityId);

    const notifiedNeighbors = this.sim.removePlayer(entityId);
    for (const neighborId of notifiedNeighbors) {
      const nSocket = this.socketByEntity.get(neighborId);
      if (nSocket) {
        this.send(nSocket, {
          v: PROTOCOL_VERSION,
          t: "AOI_LEAVE",
          entityIds: [entityId],
        });
      }
    }
  }

  private onSimulationTick(dtSeconds: number, tickNumber: number): void {
    const deltas = this.sim.step(dtSeconds);
    this.broadcastCombatEvents(this.sim.drainCombatEvents());

    for (const delta of deltas) {
      const ws = this.socketByEntity.get(delta.entityId);
      if (!ws) continue;

      if (delta.entered.length > 0) {
        this.send(ws, {
          v: PROTOCOL_VERSION,
          t: "AOI_ENTER",
          entities: delta.entered,
        });
      }
      if (delta.left.length > 0) {
        this.send(ws, {
          v: PROTOCOL_VERSION,
          t: "AOI_LEAVE",
          entityIds: delta.left,
        });
      }
      this.send(ws, {
        v: PROTOCOL_VERSION,
        t: "SNAPSHOT",
        tick: tickNumber,
        ackSeq: delta.ackSeq,
        self: delta.self,
        nearby: delta.nearby,
      });
    }

    if (tickNumber % 1200 === 0) {
      this.options.logger.debug(
        { tick: this.currentTick, players: this.sim.players.size, metrics: this.loop.getMetrics() },
        "Zone heartbeat"
      );
    }
  }
}
