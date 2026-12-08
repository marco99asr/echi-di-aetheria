import { randomUUID } from "node:crypto";
import type { FastifyInstance } from "fastify";
import { z } from "zod";
import type { GatewayDeps } from "../app.js";
import { createZoneTicket } from "../auth/jwt.js";
import { requireAuth } from "./auth.routes.js";

const MAX_CHARACTERS_PER_ACCOUNT = 4;

const createCharacterSchema = z.object({
  name: z
    .string()
    .trim()
    .min(3)
    .max(16)
    .regex(/^[a-zA-Z0-9_]+$/, "Nome personaggio alfanumerico (3-16 caratteri)"),
  raceId: z.string().min(1),
  classId: z.string().min(1),
  kingdom: z.enum(["solaris", "kharun", "lunaris"]),
});

const charIdParamsSchema = z.object({
  id: z.string().min(1),
});

export function registerCharacterRoutes(app: FastifyInstance, deps: GatewayDeps): void {
  const { gameData, jwtSecret, zonePublicUrl } = deps;

  const launchRaces = gameData.races.races.filter((r) => r.releasePhase === "launch");
  const launchClasses = gameData.classes.classes.filter((c) => c.releasePhase === "launch");
  const raceMap = new Map(launchRaces.map((r) => [r.id, r]));
  const classMap = new Map(launchClasses.map((c) => [c.id, c]));
  const zoneByKingdom = new Map(
    gameData.zones.zones
      .filter((zDef) => zDef.minLevel === 1 && zDef.kingdom !== "neutral")
      .map((zDef) => [zDef.kingdom, zDef])
  );

  // Public character creation catalog driven by @aetheria/shared/data (ADR-003)
  app.get("/game/catalog", async (_request, reply) => {
    return reply.code(200).send({
      maxCharactersPerAccount: MAX_CHARACTERS_PER_ACCOUNT,
      races: launchRaces,
      classes: launchClasses,
      kingdoms: [
        { id: "solaris", name: "Regno di Solaris", subtitle: "Cittadella del Sole & Commercio" },
        { id: "kharun", name: "Impero di Kharun", subtitle: "Bastione di Giada & Disciplina" },
        { id: "lunaris", name: "Santuario di Lunaris", subtitle: "Arcano della Luna & Spirito" },
      ],
    });
  });

  app.get("/characters", async (request, reply) => {
    const auth = requireAuth(request, reply, jwtSecret);
    if (!auth) {
      return;
    }

    const characters = await deps.db.db
      .selectFrom("characters")
      .select([
        "id",
        "name",
        "race_id",
        "class_id",
        "kingdom",
        "level",
        "xp",
        "yang",
        "hp",
        "mp",
        "vit",
        "intel",
        "str",
        "dex",
        "zone_id",
        "pos_x",
        "pos_y",
        "pos_z",
        "created_at",
      ])
      .where("account_id", "=", auth.sub)
      .where("deleted_at", "is", null)
      .orderBy("created_at", "asc")
      .execute();

    return reply.code(200).send({ characters });
  });

  app.post("/characters", async (request, reply) => {
    const auth = requireAuth(request, reply, jwtSecret);
    if (!auth) {
      return;
    }

    const parsed = createCharacterSchema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "VALIDATION_ERROR",
        issues: parsed.error.issues,
      });
    }

    const raceDef = raceMap.get(parsed.data.raceId);
    if (!raceDef) {
      return reply.code(400).send({
        error: "INVALID_RACE",
        message: `Razza non disponibile al lancio: ${parsed.data.raceId}`,
      });
    }

    const classDef = classMap.get(parsed.data.classId);
    if (!classDef) {
      return reply.code(400).send({
        error: "INVALID_CLASS",
        message: `Classe non disponibile al lancio: ${parsed.data.classId}`,
      });
    }

    const activeChars = await deps.db.db
      .selectFrom("characters")
      .select(["id"])
      .where("account_id", "=", auth.sub)
      .where("deleted_at", "is", null)
      .execute();

    if (activeChars.length >= MAX_CHARACTERS_PER_ACCOUNT) {
      return reply.code(400).send({
        error: "MAX_CHARACTERS_REACHED",
        message: `Limite massimo di ${MAX_CHARACTERS_PER_ACCOUNT} personaggi per account raggiunto`,
      });
    }

    const nameTaken = await deps.db.db
      .selectFrom("characters")
      .select(["id"])
      .where("name", "=", parsed.data.name)
      .executeTakeFirst();

    if (nameTaken) {
      return reply.code(409).send({
        error: "CHARACTER_NAME_TAKEN",
        message: "Nome personaggio gia in uso",
      });
    }

    const starterZone = zoneByKingdom.get(parsed.data.kingdom) ?? gameData.zones.zones[0];
    if (!starterZone) {
      return reply.code(500).send({ error: "NO_STARTER_ZONE_CONFIGURED" });
    }

    const charId = randomUUID();
    const base = classDef.baseStats;

    await deps.db.db
      .insertInto("characters")
      .values({
        id: charId,
        account_id: auth.sub,
        name: parsed.data.name,
        race_id: raceDef.id,
        class_id: classDef.id,
        kingdom: parsed.data.kingdom,
        level: 1,
        xp: 0,
        yang: 500,
        hp: base.baseHp,
        mp: base.baseMp,
        vit: base.vit,
        intel: base.intel,
        str: base.str,
        dex: base.dex,
        zone_id: starterZone.id,
        pos_x: starterZone.safeSpawn.x,
        pos_y: starterZone.safeSpawn.y,
        pos_z: starterZone.safeSpawn.z,
        deleted_at: null,
      })
      .execute();

    const created = await deps.db.db
      .selectFrom("characters")
      .selectAll()
      .where("id", "=", charId)
      .executeTakeFirstOrThrow();

    return reply.code(201).send({ character: created });
  });

  app.delete("/characters/:id", async (request, reply) => {
    const auth = requireAuth(request, reply, jwtSecret);
    if (!auth) {
      return;
    }

    const params = charIdParamsSchema.safeParse(request.params);
    if (!params.success) {
      return reply.code(400).send({ error: "VALIDATION_ERROR" });
    }

    const existing = await deps.db.db
      .selectFrom("characters")
      .select(["id"])
      .where("id", "=", params.data.id)
      .where("account_id", "=", auth.sub)
      .where("deleted_at", "is", null)
      .executeTakeFirst();

    if (!existing) {
      return reply.code(404).send({ error: "CHARACTER_NOT_FOUND" });
    }

    await deps.db.db
      .updateTable("characters")
      .set({ deleted_at: new Date().toISOString() })
      .where("id", "=", existing.id)
      .execute();

    return reply.code(200).send({ ok: true, id: existing.id });
  });

  app.post("/characters/:id/enter", async (request, reply) => {
    const auth = requireAuth(request, reply, jwtSecret);
    if (!auth) {
      return;
    }

    const params = charIdParamsSchema.safeParse(request.params);
    if (!params.success) {
      return reply.code(400).send({ error: "VALIDATION_ERROR" });
    }

    const character = await deps.db.db
      .selectFrom("characters")
      .select([
        "id",
        "name",
        "race_id",
        "class_id",
        "kingdom",
        "level",
        "zone_id",
        "pos_x",
        "pos_y",
        "pos_z",
      ])
      .where("id", "=", params.data.id)
      .where("account_id", "=", auth.sub)
      .where("deleted_at", "is", null)
      .executeTakeFirst();

    if (!character) {
      return reply.code(404).send({ error: "CHARACTER_NOT_FOUND" });
    }

    const zoneTicket = createZoneTicket(
      {
        accountId: auth.sub,
        charId: character.id,
        charName: character.name,
        zoneId: character.zone_id,
        channel: 1,
      },
      jwtSecret
    );

    return reply.code(200).send({
      zoneTicket,
      zoneWsUrl: zonePublicUrl,
      zoneId: character.zone_id,
      channel: 1,
      character,
    });
  });
}
