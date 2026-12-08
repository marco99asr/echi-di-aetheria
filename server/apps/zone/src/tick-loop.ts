export interface TickMetrics {
  tickCount: number;
  targetHz: number;
  budgetMs: number;
  lastDurationMs: number;
  maxDurationMs: number;
  avgDurationMs: number;
}

export class ZoneTickLoop {
  readonly targetHz: number;
  readonly budgetMs: number;
  private timer: NodeJS.Timeout | null = null;
  private tickCount = 0;
  private totalDurationMs = 0;
  private lastDurationMs = 0;
  private maxDurationMs = 0;

  constructor(
    private readonly onTick: (dtSeconds: number, tickNumber: number) => void,
    targetHz: number = 20
  ) {
    this.targetHz = targetHz;
    this.budgetMs = 1000 / targetHz;
  }

  step(): TickMetrics {
    const t0 = performance.now();
    this.tickCount += 1;
    this.onTick(this.budgetMs / 1000, this.tickCount);
    const elapsed = performance.now() - t0;
    this.lastDurationMs = elapsed;
    this.totalDurationMs += elapsed;
    if (elapsed > this.maxDurationMs) {
      this.maxDurationMs = elapsed;
    }
    return this.getMetrics();
  }

  start(): void {
    if (this.timer) return;
    this.timer = setInterval(() => {
      this.step();
    }, this.budgetMs);
  }

  stop(): void {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  getMetrics(): TickMetrics {
    return {
      tickCount: this.tickCount,
      targetHz: this.targetHz,
      budgetMs: this.budgetMs,
      lastDurationMs: this.lastDurationMs,
      maxDurationMs: this.maxDurationMs,
      avgDurationMs: this.tickCount > 0 ? this.totalDurationMs / this.tickCount : 0,
    };
  }
}
