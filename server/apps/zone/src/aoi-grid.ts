export class SpatialAoiGrid {
  private readonly cells = new Map<string, Set<string>>();
  private readonly entityCell = new Map<string, { cx: number; cz: number; key: string }>();

  constructor(
    readonly cellSize: number = 32,
    readonly radiusCells: number = 1
  ) {}

  private coordsToCell(x: number, z: number): { cx: number; cz: number; key: string } {
    const cx = Math.floor(x / this.cellSize);
    const cz = Math.floor(z / this.cellSize);
    return { cx, cz, key: `${cx}:${cz}` };
  }

  upsert(entityId: string, x: number, z: number): void {
    const next = this.coordsToCell(x, z);
    const prev = this.entityCell.get(entityId);
    if (prev && prev.key === next.key) {
      return;
    }
    if (prev) {
      const oldBucket = this.cells.get(prev.key);
      if (oldBucket) {
        oldBucket.delete(entityId);
        if (oldBucket.size === 0) {
          this.cells.delete(prev.key);
        }
      }
    }
    let bucket = this.cells.get(next.key);
    if (!bucket) {
      bucket = new Set<string>();
      this.cells.set(next.key, bucket);
    }
    bucket.add(entityId);
    this.entityCell.set(entityId, next);
  }

  remove(entityId: string): void {
    const prev = this.entityCell.get(entityId);
    if (!prev) {
      return;
    }
    const bucket = this.cells.get(prev.key);
    if (bucket) {
      bucket.delete(entityId);
      if (bucket.size === 0) {
        this.cells.delete(prev.key);
      }
    }
    this.entityCell.delete(entityId);
  }

  getNearbyEntityIds(entityId: string): Set<string> {
    const pos = this.entityCell.get(entityId);
    const result = new Set<string>();
    if (!pos) {
      return result;
    }
    for (let dx = -this.radiusCells; dx <= this.radiusCells; dx++) {
      for (let dz = -this.radiusCells; dz <= this.radiusCells; dz++) {
        const bucket = this.cells.get(`${pos.cx + dx}:${pos.cz + dz}`);
        if (!bucket) continue;
        for (const otherId of bucket) {
          if (otherId !== entityId) {
            result.add(otherId);
          }
        }
      }
    }
    return result;
  }
}
