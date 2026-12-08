import {
  saveCharacterSnapshot,
  type AetheriaDatabase,
  type AppLogger,
  type DatabaseHandle,
} from "@aetheria/shared";
import type { SimPlayer } from "./world-sim.js";

export class ZonePersistenceManager {
  private readonly dirtyEntities = new Set<string>();
  private timer: NodeJS.Timeout | null = null;

  constructor(
    private readonly db: DatabaseHandle<AetheriaDatabase>,
    private readonly zoneId: string,
    private readonly logger: AppLogger,
    private readonly intervalMs: number = 30_000
  ) {}

  markDirty(entityId: string): void {
    this.dirtyEntities.add(entityId);
  }

  start(getPlayers: () => Map<string, SimPlayer>): void {
    if (this.timer) return;
    this.timer = setInterval(() => {
      void this.flushDirty(getPlayers());
    }, this.intervalMs);
  }

  stop(): void {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  async flushPlayer(player: SimPlayer): Promise<boolean> {
    this.dirtyEntities.delete(player.entityId);
    try {
      return await saveCharacterSnapshot(this.db.db, {
        charId: player.charId,
        zoneId: this.zoneId,
        posX: player.x,
        posY: player.y,
        posZ: player.z,
      });
    } catch (err: unknown) {
      this.logger.error({ err, charId: player.charId }, "Failed to persist player snapshot");
      return false;
    }
  }

  async flushDirty(players: Map<string, SimPlayer>): Promise<number> {
    const ids = Array.from(this.dirtyEntities);
    let savedCount = 0;
    for (const entityId of ids) {
      const player = players.get(entityId);
      if (!player) {
        this.dirtyEntities.delete(entityId);
        continue;
      }
      const ok = await this.flushPlayer(player);
      if (ok) savedCount += 1;
    }
    return savedCount;
  }

  async flushAll(players: Map<string, SimPlayer>): Promise<number> {
    let savedCount = 0;
    for (const player of players.values()) {
      const ok = await this.flushPlayer(player);
      if (ok) savedCount += 1;
    }
    return savedCount;
  }
}
