import { Redis } from "ioredis";

export type MessageHandler = (channel: string, payload: string) => void;

export interface CacheAndBus {
  readonly engine: "redis" | "memory";
  get(key: string): Promise<string | null>;
  set(key: string, value: string, ttlSeconds?: number): Promise<void>;
  del(key: string): Promise<number>;
  publish(channel: string, payload: string): Promise<number>;
  subscribe(channel: string, handler: MessageHandler): Promise<() => Promise<void>>;
  zadd(key: string, score: number, member: string): Promise<void>;
  zrevrange(key: string, start: number, stop: number): Promise<Array<{ member: string; score: number }>>;
  ping(): Promise<boolean>;
  close(): Promise<void>;
}

interface StoredEntry {
  value: string;
  expiresAt: number | null;
}

export class InMemoryCacheAndBus implements CacheAndBus {
  readonly engine = "memory" as const;
  private readonly kv = new Map<string, StoredEntry>();
  private readonly sortedSets = new Map<string, Map<string, number>>();
  private readonly listeners = new Map<string, Set<MessageHandler>>();

  async get(key: string): Promise<string | null> {
    const entry = this.kv.get(key);
    if (!entry) return null;
    if (entry.expiresAt !== null && Date.now() >= entry.expiresAt) {
      this.kv.delete(key);
      return null;
    }
    return entry.value;
  }

  async set(key: string, value: string, ttlSeconds?: number): Promise<void> {
    const expiresAt =
      typeof ttlSeconds === "number" && ttlSeconds > 0 ? Date.now() + ttlSeconds * 1000 : null;
    this.kv.set(key, { value, expiresAt });
  }

  async del(key: string): Promise<number> {
    return this.kv.delete(key) ? 1 : 0;
  }

  async publish(channel: string, payload: string): Promise<number> {
    const subs = this.listeners.get(channel);
    if (!subs || subs.size === 0) return 0;
    for (const handler of subs) {
      handler(channel, payload);
    }
    return subs.size;
  }

  async subscribe(channel: string, handler: MessageHandler): Promise<() => Promise<void>> {
    let subs = this.listeners.get(channel);
    if (!subs) {
      subs = new Set<MessageHandler>();
      this.listeners.set(channel, subs);
    }
    subs.add(handler);
    return async () => {
      subs?.delete(handler);
    };
  }

  async zadd(key: string, score: number, member: string): Promise<void> {
    let zset = this.sortedSets.get(key);
    if (!zset) {
      zset = new Map<string, number>();
      this.sortedSets.set(key, zset);
    }
    zset.set(member, score);
  }

  async zrevrange(
    key: string,
    start: number,
    stop: number
  ): Promise<Array<{ member: string; score: number }>> {
    const zset = this.sortedSets.get(key);
    if (!zset) return [];
    const sorted = Array.from(zset.entries())
      .map(([member, score]) => ({ member, score }))
      .sort((a, b) => b.score - a.score || a.member.localeCompare(b.member));
    const end = stop < 0 ? sorted.length + stop + 1 : stop + 1;
    return sorted.slice(start, end);
  }

  async ping(): Promise<boolean> {
    return true;
  }

  async close(): Promise<void> {
    this.kv.clear();
    this.sortedSets.clear();
    this.listeners.clear();
  }
}

export class RedisCacheAndBus implements CacheAndBus {
  readonly engine = "redis" as const;
  private readonly client: Redis;
  private readonly subscriber: Redis;
  private readonly listeners = new Map<string, Set<MessageHandler>>();

  constructor(redisUrl: string) {
    this.client = new Redis(redisUrl, { lazyConnect: true });
    this.subscriber = new Redis(redisUrl, { lazyConnect: true });
    this.subscriber.on("message", (channel: string, payload: string) => {
      const subs = this.listeners.get(channel);
      if (!subs) return;
      for (const handler of subs) {
        handler(channel, payload);
      }
    });
  }

  async get(key: string): Promise<string | null> {
    return this.client.get(key);
  }

  async set(key: string, value: string, ttlSeconds?: number): Promise<void> {
    if (typeof ttlSeconds === "number" && ttlSeconds > 0) {
      await this.client.set(key, value, "EX", Math.ceil(ttlSeconds));
    } else {
      await this.client.set(key, value);
    }
  }

  async del(key: string): Promise<number> {
    return this.client.del(key);
  }

  async publish(channel: string, payload: string): Promise<number> {
    return this.client.publish(channel, payload);
  }

  async subscribe(channel: string, handler: MessageHandler): Promise<() => Promise<void>> {
    let subs = this.listeners.get(channel);
    if (!subs) {
      subs = new Set<MessageHandler>();
      this.listeners.set(channel, subs);
      await this.subscriber.subscribe(channel);
    }
    subs.add(handler);
    return async () => {
      subs?.delete(handler);
      if (subs && subs.size === 0) {
        this.listeners.delete(channel);
        await this.subscriber.unsubscribe(channel);
      }
    };
  }

  async zadd(key: string, score: number, member: string): Promise<void> {
    await this.client.zadd(key, score, member);
  }

  async zrevrange(
    key: string,
    start: number,
    stop: number
  ): Promise<Array<{ member: string; score: number }>> {
    const raw = await this.client.zrevrange(key, start, stop, "WITHSCORES");
    const out: Array<{ member: string; score: number }> = [];
    for (let i = 0; i + 1 < raw.length; i += 2) {
      const member = raw[i];
      const score = raw[i + 1];
      if (member !== undefined && score !== undefined) {
        out.push({ member, score: Number(score) });
      }
    }
    return out;
  }

  async ping(): Promise<boolean> {
    return (await this.client.ping()) === "PONG";
  }

  async close(): Promise<void> {
    await Promise.all([this.client.quit(), this.subscriber.quit()]);
  }
}

export function createCacheAndBus(redisUrl?: string): CacheAndBus {
  if (redisUrl) {
    return new RedisCacheAndBus(redisUrl);
  }
  return new InMemoryCacheAndBus();
}
