import { createHash, createHmac, randomBytes, timingSafeEqual } from "node:crypto";

export interface AccessTokenPayload {
  sub: string;
  username: string;
  role: string;
  type: "access";
  iat: number;
  exp: number;
}

export interface ZoneTicketPayload {
  sub: string;
  charId: string;
  charName: string;
  zoneId: string;
  channel: number;
  type: "zone_ticket";
  iat: number;
  exp: number;
}

type JwtPayload = AccessTokenPayload | ZoneTicketPayload;

function base64UrlEncode(input: Buffer | string): string {
  const buf = typeof input === "string" ? Buffer.from(input, "utf-8") : input;
  return buf.toString("base64url");
}

function base64UrlDecode(input: string): string {
  return Buffer.from(input, "base64url").toString("utf-8");
}

export function signJwt<T extends JwtPayload>(payload: T, secret: string): string {
  const header = base64UrlEncode(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const body = base64UrlEncode(JSON.stringify(payload));
  const signingInput = `${header}.${body}`;
  const signature = createHmac("sha256", secret).update(signingInput).digest("base64url");
  return `${signingInput}.${signature}`;
}

export function verifyJwt<T extends JwtPayload>(token: string, secret: string): T | null {
  const parts = token.split(".");
  if (parts.length !== 3) {
    return null;
  }
  const [headerB64, bodyB64, sigB64] = parts;
  if (!headerB64 || !bodyB64 || !sigB64) {
    return null;
  }

  const signingInput = `${headerB64}.${bodyB64}`;
  const expectedSig = createHmac("sha256", secret).update(signingInput).digest();
  const actualSig = Buffer.from(sigB64, "base64url");

  if (expectedSig.length !== actualSig.length || !timingSafeEqual(expectedSig, actualSig)) {
    return null;
  }

  try {
    const parsed = JSON.parse(base64UrlDecode(bodyB64)) as T;
    const nowSec = Math.floor(Date.now() / 1000);
    if (typeof parsed.exp !== "number" || parsed.exp <= nowSec) {
      return null;
    }
    return parsed;
  } catch {
    return null;
  }
}

export function createAccessToken(
  params: { accountId: string; username: string; role: string },
  secret: string,
  ttlSec: number = 15 * 60
): string {
  const nowSec = Math.floor(Date.now() / 1000);
  return signJwt<AccessTokenPayload>(
    {
      sub: params.accountId,
      username: params.username,
      role: params.role,
      type: "access",
      iat: nowSec,
      exp: nowSec + ttlSec,
    },
    secret
  );
}

export function createZoneTicket(
  params: { accountId: string; charId: string; charName: string; zoneId: string; channel: number },
  secret: string,
  ttlSec: number = 60
): string {
  const nowSec = Math.floor(Date.now() / 1000);
  return signJwt<ZoneTicketPayload>(
    {
      sub: params.accountId,
      charId: params.charId,
      charName: params.charName,
      zoneId: params.zoneId,
      channel: params.channel,
      type: "zone_ticket",
      iat: nowSec,
      exp: nowSec + ttlSec,
    },
    secret
  );
}

export function generateRefreshToken(): string {
  return randomBytes(48).toString("base64url");
}

export function hashRefreshToken(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}
