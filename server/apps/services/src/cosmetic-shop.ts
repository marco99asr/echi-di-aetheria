import type { BalanceConfig } from "@aetheria/shared";

export type CosmeticSlot = "armor_skin" | "weapon_skin" | "mount_skin" | "aura_effect";

export interface CosmeticProduct {
  id: string;
  name: string;
  slot: CosmeticSlot;
  rarity: "rare" | "epic" | "mythic";
  priceGems: number;
  tradeableOnMarket: boolean;
  /** Strictly forbidden to be non-empty when balance.economy.shopAllowsCombatStats === false */
  combatStats?: Record<string, number>;
}

export const DEFAULT_COSMETIC_CATALOG: readonly CosmeticProduct[] = [
  {
    id: "skin_solaris_imperator",
    name: "Armatura Imperiale di Solaris",
    slot: "armor_skin",
    rarity: "mythic",
    priceGems: 1200,
    tradeableOnMarket: true,
  },
  {
    id: "skin_eclipse_blade",
    name: "Lama dell'Eclissi Cremisi",
    slot: "weapon_skin",
    rarity: "epic",
    priceGems: 850,
    tradeableOnMarket: true,
  },
  {
    id: "skin_jade_tiger_mount",
    name: "Bardatura di Giada per Tigre",
    slot: "mount_skin",
    rarity: "epic",
    priceGems: 900,
    tradeableOnMarket: true,
  },
  {
    id: "skin_starlight_aura",
    name: "Aura Stellare d'Aetheria",
    slot: "aura_effect",
    rarity: "rare",
    priceGems: 500,
    tradeableOnMarket: false,
  },
] as const;

export class EthicalCosmeticShopService {
  readonly catalog = new Map<string, CosmeticProduct>();
  private readonly gemBalances = new Map<string, number>();
  private readonly ownedSkins = new Map<string, Set<string>>();
  private readonly equippedTransmog = new Map<string, Partial<Record<CosmeticSlot, string>>>();

  constructor(
    private readonly balance: BalanceConfig,
    products: readonly CosmeticProduct[] = DEFAULT_COSMETIC_CATALOG
  ) {
    for (const p of products) {
      this.registerProduct(p);
    }
  }

  /**
   * Enforces ADR-006 & balance.json: rejects ANY product carrying combat stats (zero Pay-to-Win).
   */
  registerProduct(product: CosmeticProduct): void {
    const hasCombatStats =
      product.combatStats !== undefined && Object.keys(product.combatStats).length > 0;
    if (!this.balance.economy.shopAllowsCombatStats && hasCombatStats) {
      throw new Error(`PAY_TO_WIN_FORBIDDEN:${product.id}`);
    }
    this.catalog.set(product.id, product);
  }

  creditGems(accountId: string, gems: number): number {
    const next = (this.gemBalances.get(accountId) ?? 0) + Math.max(0, Math.floor(gems));
    this.gemBalances.set(accountId, next);
    return next;
  }

  getGems(accountId: string): number {
    return this.gemBalances.get(accountId) ?? 0;
  }

  purchaseSkin(
    accountId: string,
    productId: string
  ): { ok: boolean; reason?: string; remainingGems?: number } {
    const product = this.catalog.get(productId);
    if (!product) return { ok: false, reason: "PRODUCT_NOT_FOUND" };

    let owned = this.ownedSkins.get(accountId);
    if (!owned) {
      owned = new Set();
      this.ownedSkins.set(accountId, owned);
    }
    if (owned.has(productId)) return { ok: false, reason: "ALREADY_OWNED" };

    const bal = this.getGems(accountId);
    if (bal < product.priceGems) return { ok: false, reason: "INSUFFICIENT_GEMS" };

    this.gemBalances.set(accountId, bal - product.priceGems);
    owned.add(productId);
    return { ok: true, remainingGems: bal - product.priceGems };
  }

  equipTransmog(
    accountId: string,
    charId: string,
    productId: string
  ): { ok: boolean; reason?: string; wardrobe?: Partial<Record<CosmeticSlot, string>> } {
    const product = this.catalog.get(productId);
    if (!product) return { ok: false, reason: "PRODUCT_NOT_FOUND" };
    if (!this.ownedSkins.get(accountId)?.has(productId)) {
      return { ok: false, reason: "SKIN_NOT_OWNED" };
    }

    let wardrobe = this.equippedTransmog.get(charId);
    if (!wardrobe) {
      wardrobe = {};
      this.equippedTransmog.set(charId, wardrobe);
    }
    wardrobe[product.slot] = product.id;
    return { ok: true, wardrobe: { ...wardrobe } };
  }

  getWardrobe(charId: string): Partial<Record<CosmeticSlot, string>> {
    return { ...(this.equippedTransmog.get(charId) ?? {}) };
  }
}
