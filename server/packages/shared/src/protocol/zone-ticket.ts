import { createHmac, timingSafeEqual } from "node:crypto";

export interface SharedZoneTicketPayload {
  sub: string;
  charId: string;
  charName: string;
  zoneId: string;
  channel: number;
  type: "zone_ticket";
  iat: number;
  exp: number;
}

function base64UrlEncode(input: string): string {
  return Buffer.from(input, "utf-8").toString("base64url");
}

function base64UrlDecode(input: string): string {
  return Buffer.from(input, "base64url").toString("utf-8");
}

export function signZoneTicket(
  params: { accountId: string; charId: string; charName: string; zoneId: string; channel: number },
  secret: string,
  ttlSec: number = 60
): string {
  const nowSec = Math.floor(Date.now() / 1000);
  const payload: SharedZoneTicketPayload = {
    sub: params.accountId,
    charId: params.charId,
    charName: params.charName,
    zoneId: params.zoneId,
    channel: params.channel,
    type: "zone_ticket",
    iat: nowSec,
    exp: nowSec + ttlSec,
  };
  const header = base64UrlEncode(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const body = base64UrlEncode(JSON.stringify(payload));
  const signingInput = `${header}.${body}`;
  const sig = createHmac("sha256", secret).update(signingInput).digest("base64url");
  return `${signingInput}.${sig}`;
}

export function verifyZoneTicket(
  token: string,
  secret: string
): SharedZoneTicketPayload | null {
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
    const parsed = JSON.parse(base64UrlDecode(bodyB64)) as SharedZoneTicketPayload;
    const nowSec = Math.floor(Date.now() / 1000);
    if (parsed.type !== "zone_ticket" || typeof parsed.exp !== "number" || parsed.exp <= nowSec) {
      return null;
    }
    return parsed;
  } catch {
    return null;
  }
}
