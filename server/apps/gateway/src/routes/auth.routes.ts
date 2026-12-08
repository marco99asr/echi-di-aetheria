import { randomUUID } from "node:crypto";
import type { FastifyInstance, FastifyReply, FastifyRequest } from "fastify";
import { z } from "zod";
import type { GatewayDeps } from "../app.js";
import {
  createAccessToken,
  generateRefreshToken,
  hashRefreshToken,
  verifyJwt,
  type AccessTokenPayload,
} from "../auth/jwt.js";
import { hashPassword, verifyPassword } from "../auth/password.js";

const registerBodySchema = z.object({
  email: z.string().trim().email().max(120),
  username: z
    .string()
    .trim()
    .min(3)
    .max(20)
    .regex(/^[a-zA-Z0-9_]+$/, "Username must be alphanumeric or underscore"),
  password: z.string().min(8).max(128),
});

const loginBodySchema = z.object({
  identifier: z.string().trim().min(3).max(120),
  password: z.string().min(1).max(128),
});

const refreshBodySchema = z.object({
  refreshToken: z.string().min(16),
});

const REFRESH_TTL_MS = 7 * 24 * 60 * 60 * 1000;

export function extractBearerAuth(
  request: FastifyRequest,
  jwtSecret: string
): AccessTokenPayload | null {
  const header = request.headers.authorization;
  if (!header || !header.startsWith("Bearer ")) {
    return null;
  }
  const token = header.slice("Bearer ".length).trim();
  const payload = verifyJwt<AccessTokenPayload>(token, jwtSecret);
  if (!payload || payload.type !== "access") {
    return null;
  }
  return payload;
}

export function requireAuth(
  request: FastifyRequest,
  reply: FastifyReply,
  jwtSecret: string
): AccessTokenPayload | null {
  const auth = extractBearerAuth(request, jwtSecret);
  if (!auth) {
    void reply.code(401).send({ error: "UNAUTHORIZED", message: "Token non valido o scaduto" });
    return null;
  }
  return auth;
}

export function registerAuthRoutes(app: FastifyInstance, deps: GatewayDeps): void {
  const jwtSecret = deps.jwtSecret;

  app.post("/auth/register", async (request, reply) => {
    const parsed = registerBodySchema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "VALIDATION_ERROR",
        issues: parsed.error.issues,
      });
    }

    const emailLower = parsed.data.email.toLowerCase();
    const username = parsed.data.username;

    const existing = await deps.db.db
      .selectFrom("accounts")
      .select(["id", "email", "username"])
      .where((eb) => eb.or([eb("email", "=", emailLower), eb("username", "=", username)]))
      .executeTakeFirst();

    if (existing) {
      return reply.code(409).send({
        error: "ACCOUNT_EXISTS",
        message: "Email o username gia registrati",
      });
    }

    const accountId = randomUUID();
    const passwordHash = await hashPassword(parsed.data.password);
    const nowIso = new Date().toISOString();

    await deps.db.db
      .insertInto("accounts")
      .values({
        id: accountId,
        email: emailLower,
        username,
        password_hash: passwordHash,
        role: "player",
        last_login_at: nowIso,
      })
      .execute();

    const accessToken = createAccessToken({ accountId, username, role: "player" }, jwtSecret);
    const refreshToken = generateRefreshToken();
    const expiresAt = new Date(Date.now() + REFRESH_TTL_MS).toISOString();

    await deps.db.db
      .insertInto("refresh_tokens")
      .values({
        id: randomUUID(),
        account_id: accountId,
        token_hash: hashRefreshToken(refreshToken),
        expires_at: expiresAt,
        revoked_at: null,
      })
      .execute();

    return reply.code(201).send({
      account: { id: accountId, email: emailLower, username, role: "player" },
      accessToken,
      refreshToken,
    });
  });

  app.post("/auth/login", async (request, reply) => {
    const parsed = loginBodySchema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "VALIDATION_ERROR",
        issues: parsed.error.issues,
      });
    }

    const idLower = parsed.data.identifier.toLowerCase();
    const account = await deps.db.db
      .selectFrom("accounts")
      .select(["id", "email", "username", "password_hash", "role"])
      .where((eb) =>
        eb.or([eb("email", "=", idLower), eb("username", "=", parsed.data.identifier)])
      )
      .executeTakeFirst();

    if (!account) {
      return reply.code(401).send({
        error: "INVALID_CREDENTIALS",
        message: "Credenziali non valide",
      });
    }

    const valid = await verifyPassword(parsed.data.password, account.password_hash);
    if (!valid) {
      return reply.code(401).send({
        error: "INVALID_CREDENTIALS",
        message: "Credenziali non valide",
      });
    }

    await deps.db.db
      .updateTable("accounts")
      .set({ last_login_at: new Date().toISOString() })
      .where("id", "=", account.id)
      .execute();

    const accessToken = createAccessToken(
      { accountId: account.id, username: account.username, role: account.role },
      jwtSecret
    );
    const refreshToken = generateRefreshToken();
    const expiresAt = new Date(Date.now() + REFRESH_TTL_MS).toISOString();

    await deps.db.db
      .insertInto("refresh_tokens")
      .values({
        id: randomUUID(),
        account_id: account.id,
        token_hash: hashRefreshToken(refreshToken),
        expires_at: expiresAt,
        revoked_at: null,
      })
      .execute();

    return reply.code(200).send({
      account: {
        id: account.id,
        email: account.email,
        username: account.username,
        role: account.role,
      },
      accessToken,
      refreshToken,
    });
  });

  app.post("/auth/refresh", async (request, reply) => {
    const parsed = refreshBodySchema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: "VALIDATION_ERROR",
        issues: parsed.error.issues,
      });
    }

    const tokenHash = hashRefreshToken(parsed.data.refreshToken);
    const record = await deps.db.db
      .selectFrom("refresh_tokens")
      .select(["id", "account_id", "expires_at", "revoked_at"])
      .where("token_hash", "=", tokenHash)
      .executeTakeFirst();

    if (!record || record.revoked_at !== null || new Date(record.expires_at).getTime() <= Date.now()) {
      return reply.code(401).send({
        error: "INVALID_REFRESH_TOKEN",
        message: "Refresh token non valido o revocato",
      });
    }

    const account = await deps.db.db
      .selectFrom("accounts")
      .select(["id", "email", "username", "role"])
      .where("id", "=", record.account_id)
      .executeTakeFirst();

    if (!account) {
      return reply.code(401).send({ error: "ACCOUNT_NOT_FOUND" });
    }

    // Rotate refresh token
    await deps.db.db
      .updateTable("refresh_tokens")
      .set({ revoked_at: new Date().toISOString() })
      .where("id", "=", record.id)
      .execute();

    const newRefreshToken = generateRefreshToken();
    await deps.db.db
      .insertInto("refresh_tokens")
      .values({
        id: randomUUID(),
        account_id: account.id,
        token_hash: hashRefreshToken(newRefreshToken),
        expires_at: new Date(Date.now() + REFRESH_TTL_MS).toISOString(),
        revoked_at: null,
      })
      .execute();

    const accessToken = createAccessToken(
      { accountId: account.id, username: account.username, role: account.role },
      jwtSecret
    );

    return reply.code(200).send({
      accessToken,
      refreshToken: newRefreshToken,
    });
  });

  app.post("/auth/logout", async (request, reply) => {
    const parsed = refreshBodySchema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: "VALIDATION_ERROR" });
    }

    const tokenHash = hashRefreshToken(parsed.data.refreshToken);
    await deps.db.db
      .updateTable("refresh_tokens")
      .set({ revoked_at: new Date().toISOString() })
      .where("token_hash", "=", tokenHash)
      .where("revoked_at", "is", null)
      .execute();

    return reply.code(200).send({ ok: true });
  });

  app.get("/auth/me", async (request, reply) => {
    const auth = requireAuth(request, reply, jwtSecret);
    if (!auth) {
      return;
    }

    const account = await deps.db.db
      .selectFrom("accounts")
      .select(["id", "email", "username", "role", "created_at", "last_login_at"])
      .where("id", "=", auth.sub)
      .executeTakeFirst();

    if (!account) {
      return reply.code(404).send({ error: "ACCOUNT_NOT_FOUND" });
    }

    return reply.code(200).send({ account });
  });
}
