/**
 * Shared authoritative gameplay constants.
 *
 * Keeping them in one module avoids the classic "server says 20m, client says
 * 18m" drift and lets the integration tests assert the exact same limits the
 * server enforces at runtime.
 */

export const WORLD_BOUNDS = Object.freeze({
  minX: -95.0,
  maxX: 95.0,
  minZ: -95.0,
  maxZ: 95.0,
});

/** Players always respawn in the Solaris safe plaza. */
export const SAFE_SPAWN = Object.freeze({ x: 0.0, y: 0.0, z: 0.0 });

/**
 * Authoritative movement ceiling in metres/second. The Godot client runs at
 * 7.5 m/s, so 14 m/s leaves room for latency spikes without allowing teleports.
 */
export const PLAYER_MAX_SPEED = 14.0;

/**
 * Burst allowance (metres) for movement. It absorbs login spawn jumps and
 * short lag spikes; every teleport larger than this is clamped by the server.
 */
export const MOVE_BUCKET_CAP = 15.0;

export const PLAYER_RESPAWN_MS = 5000;
export const PLAYER_RESPAWN_HP_RATIO = 0.5;

/** Out-of-combat recovery: starts 6s after the last hit taken. */
export const HP_REGEN_PER_SEC = 6.0;
export const MP_REGEN_PER_SEC = 4.0;
export const REGEN_COMBAT_DELAY_MS = 6000;

/** Persist online players periodically so a crash cannot roll back hours. */
export const AUTOSAVE_INTERVAL_MS = 30000;

export const MAX_NAME_LENGTH = 24;

/** Ground loot is reserved to its killer for this long, then free-for-all. */
export const LOOT_OWNER_MS = 15000;

export const CHAT_MAX_LEN = 240;
export const CHAT_COOLDOWN_MS = 800;

/** Merchant stall in the Solaris plaza (buy-back / sell point). */
export const VENDOR_POSITION = Object.freeze({ x: 5.4, z: -1.8 });
export const VENDOR_RADIUS = 6.5;

/** Mobs return home and heal when they are pulled too far from their spawn. */
export const MOB_LEASH_RADIUS = 22.0;
export const MOB_RESPAWN_BASE_MS = 20000;
export const MOB_RESPAWN_MAX_MS = 90000;
export const MOB_RESPAWN_PER_LEVEL_MS = 700;

/** Destroyed Calamity Monoliths fall from the sky again after this cooldown. */
export const MONOLITH_RESPAWN_MS = 45000;
