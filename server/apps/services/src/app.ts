import Fastify, { type FastifyInstance } from "fastify";
import {
  loadAndValidateAllGameData,
  type AppLogger,
  type CacheAndBus,
  type ValidatedGameData,
} from "@aetheria/shared";
import { z } from "zod";
import { EthicalCosmeticShopService } from "./cosmetic-shop.js";
import { GuildService } from "./guild-service.js";
import {
  LeaderboardAndAchievementService,
  type LeaderboardCategory,
} from "./leaderboard-service.js";
import { MarketService } from "./market-service.js";
import { WorldStateDirector } from "./world-state-director.js";

export interface ServicesRuntime {
  wsd: WorldStateDirector;
  guilds: GuildService;
  market: MarketService;
  shop: EthicalCosmeticShopService;
  leaderboards: LeaderboardAndAchievementService;
}

export interface BuildServicesAppOptions {
  bus: CacheAndBus;
  logger: AppLogger;
  gameData?: ValidatedGameData;
}

const createGuildBodySchema = z.object({
  leaderCharId: z.string().min(1),
  leaderName: z.string().min(1),
  kingdom: z.enum(["solaris", "kharun", "lunaris"]),
  name: z.string().min(3).max(24),
  tag: z.string().min(2).max(5),
  leaderYang: z.number().int().min(0),
});

const riftStartBodySchema = z.object({
  attackerKingdom: z.enum(["solaris", "kharun", "lunaris"]),
  defenderKingdom: z.enum(["solaris", "kharun", "lunaris"]),
});

export function buildServicesApp(options: BuildServicesAppOptions): {
  app: FastifyInstance;
  runtime: ServicesRuntime;
} {
  const gameData = options.gameData ?? loadAndValidateAllGameData();
  const wsd = new WorldStateDirector(options.bus, options.logger, 60_000, gameData);
  const guilds = new GuildService();
  const market = new MarketService(gameData.balance);
  const shop = new EthicalCosmeticShopService(gameData.balance);
  const leaderboards = new LeaderboardAndAchievementService();

  const runtime: ServicesRuntime = { wsd, guilds, market, shop, leaderboards };
  const app = Fastify({ logger: false });

  app.get("/health", async (_req, reply) => {
    const cacheOk = await options.bus.ping();
    return reply.code(cacheOk ? 200 : 503).send({
      status: cacheOk ? "ok" : "degraded",
      service: "services",
      cache: { ok: cacheOk, engine: options.bus.engine },
      activeWorldEvents: wsd.activeEvents.size,
      guildsCount: guilds.guilds.size,
    });
  });

  app.get("/world/status", async (_req, reply) => {
    return reply.code(200).send({
      activeEvents: Array.from(wsd.activeEvents.values()),
      riftCampaign: wsd.riftWar.getCampaign(),
      activeKingdomBuff: wsd.riftWar.getActiveKingdomBuff(),
    });
  });

  app.post("/world/events/:id/start", async (req, reply) => {
    const { id } = req.params as { id: string };
    const res = await wsd.startEvent(id);
    if (!res.ok) return reply.code(400).send({ error: res.reason });
    return reply.code(200).send({ event: res.event });
  });

  app.post("/world/rift-war/start", async (req, reply) => {
    const parsed = riftStartBodySchema.safeParse(req.body);
    if (!parsed.success) return reply.code(400).send({ error: "VALIDATION_ERROR" });
    try {
      const campaign = await wsd.riftWar.startCampaign(parsed.data);
      return reply.code(201).send({ campaign });
    } catch (err: unknown) {
      return reply.code(400).send({ error: err instanceof Error ? err.message : "RIFT_ERROR" });
    }
  });

  app.get("/guilds", async (_req, reply) => {
    const list = Array.from(guilds.guilds.values()).map((g) => ({
      guildId: g.guildId,
      name: g.name,
      tag: g.tag,
      kingdom: g.kingdom,
      level: g.level,
      memberCount: g.members.size,
      warWins: g.warWins,
    }));
    return reply.code(200).send({ guilds: list });
  });

  app.post("/guilds", async (req, reply) => {
    const parsed = createGuildBodySchema.safeParse(req.body);
    if (!parsed.success) return reply.code(400).send({ error: "VALIDATION_ERROR" });
    const res = guilds.createGuild(parsed.data);
    if (!res.ok || !res.guild) return reply.code(400).send({ error: res.reason });
    return reply.code(201).send({
      guildId: res.guild.guildId,
      name: res.guild.name,
      tag: res.guild.tag,
      remainingYang: res.remainingYang,
    });
  });

  app.get("/market/listings", async (_req, reply) => {
    return reply.code(200).send({ listings: market.searchListings() });
  });

  app.get("/shop/catalog", async (_req, reply) => {
    return reply.code(200).send({
      shopAllowsCombatStats: false,
      products: Array.from(shop.catalog.values()),
    });
  });

  app.get("/leaderboards/:category", async (req, reply) => {
    const { category } = req.params as { category: LeaderboardCategory };
    return reply.code(200).send({
      category,
      entries: leaderboards.getTop(category, 20),
    });
  });

  return { app, runtime };
}
