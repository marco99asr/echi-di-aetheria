import type { BalanceConfig } from "@aetheria/shared";

export interface MarketListing {
  listingId: string;
  sellerCharId: string;
  itemInstanceId: string;
  itemDefId: string;
  qty: number;
  upgradeLevel: number;
  isPremiumCosmetic: boolean;
  priceYang: number;
  status: "ACTIVE" | "SOLD" | "CANCELLED" | "EXPIRED";
  createdAtMs: number;
  expiresAtMs: number;
}

export interface MarketPurchaseReceipt {
  listingId: string;
  buyerCharId: string;
  sellerCharId: string;
  grossYang: number;
  taxYang: number;
  netSellerYang: number;
  taxRate: number;
}

/** ADR-006: 10% anti-RMT tax on tradeable premium cosmetics & daily cap of 3 trades/account */
export const PREMIUM_COSMETIC_ANTI_RMT_TAX = 0.1;
export const DAILY_PREMIUM_COSMETIC_TRADE_LIMIT = 3;

export class MarketService {
  readonly listings = new Map<string, MarketListing>();
  /** key: `${charId}:${dayKey}` -> count */
  private readonly dailyCosmeticTrades = new Map<string, number>();
  private nextListingSeq = 1;

  constructor(private readonly balance: BalanceConfig) {}

  private dayKey(nowMs: number): string {
    return new Date(nowMs).toISOString().slice(0, 10);
  }

  createListing(params: {
    sellerCharId: string;
    itemInstanceId: string;
    itemDefId: string;
    qty: number;
    upgradeLevel?: number;
    isPremiumCosmetic?: boolean;
    priceYang: number;
    nowMs?: number;
  }): { ok: boolean; reason?: string; listing?: MarketListing } {
    if (!Number.isInteger(params.priceYang) || params.priceYang <= 0) {
      return { ok: false, reason: "INVALID_PRICE" };
    }
    if (!Number.isInteger(params.qty) || params.qty <= 0) {
      return { ok: false, reason: "INVALID_QTY" };
    }

    const nowMs = params.nowMs ?? Date.now();
    const isCosmetic = params.isPremiumCosmetic ?? false;
    if (isCosmetic) {
      const k = `${params.sellerCharId}:${this.dayKey(nowMs)}`;
      const used = this.dailyCosmeticTrades.get(k) ?? 0;
      if (used >= DAILY_PREMIUM_COSMETIC_TRADE_LIMIT) {
        return { ok: false, reason: "DAILY_COSMETIC_TRADE_LIMIT_REACHED" };
      }
      this.dailyCosmeticTrades.set(k, used + 1);
    }

    const listingId = `mkt_${this.nextListingSeq++}`;
    const listing: MarketListing = {
      listingId,
      sellerCharId: params.sellerCharId,
      itemInstanceId: params.itemInstanceId,
      itemDefId: params.itemDefId,
      qty: params.qty,
      upgradeLevel: params.upgradeLevel ?? 0,
      isPremiumCosmetic: isCosmetic,
      priceYang: params.priceYang,
      status: "ACTIVE",
      createdAtMs: nowMs,
      expiresAtMs: nowMs + 48 * 60 * 60 * 1000,
    };
    this.listings.set(listingId, listing);
    return { ok: true, listing };
  }

  searchListings(filter: { itemDefId?: string; maxPriceYang?: number; nowMs?: number } = {}): MarketListing[] {
    const nowMs = filter.nowMs ?? Date.now();
    const results: MarketListing[] = [];
    for (const l of this.listings.values()) {
      if (l.status !== "ACTIVE") continue;
      if (nowMs >= l.expiresAtMs) {
        l.status = "EXPIRED";
        continue;
      }
      if (filter.itemDefId && l.itemDefId !== filter.itemDefId) continue;
      if (filter.maxPriceYang !== undefined && l.priceYang > filter.maxPriceYang) continue;
      results.push(l);
    }
    return results.sort((a, b) => a.priceYang - b.priceYang);
  }

  buyListing(
    listingId: string,
    buyerCharId: string,
    buyerYang: number,
    nowMs: number = Date.now()
  ): { ok: boolean; reason?: string; receipt?: MarketPurchaseReceipt } {
    const l = this.listings.get(listingId);
    if (!l || l.status !== "ACTIVE") return { ok: false, reason: "LISTING_NOT_ACTIVE" };
    if (nowMs >= l.expiresAtMs) {
      l.status = "EXPIRED";
      return { ok: false, reason: "LISTING_EXPIRED" };
    }
    if (l.sellerCharId === buyerCharId) return { ok: false, reason: "CANNOT_BUY_OWN_LISTING" };
    if (buyerYang < l.priceYang) return { ok: false, reason: "INSUFFICIENT_YANG" };

    const taxRate = l.isPremiumCosmetic
      ? PREMIUM_COSMETIC_ANTI_RMT_TAX
      : this.balance.economy.marketSaleTaxRate;
    const taxYang = Math.floor(l.priceYang * taxRate);
    const netSellerYang = l.priceYang - taxYang;

    l.status = "SOLD";
    return {
      ok: true,
      receipt: {
        listingId: l.listingId,
        buyerCharId,
        sellerCharId: l.sellerCharId,
        grossYang: l.priceYang,
        taxYang,
        netSellerYang,
        taxRate,
      },
    };
  }

  cancelListing(listingId: string, sellerCharId: string): { ok: boolean; reason?: string } {
    const l = this.listings.get(listingId);
    if (!l || l.status !== "ACTIVE") return { ok: false, reason: "LISTING_NOT_ACTIVE" };
    if (l.sellerCharId !== sellerCharId) return { ok: false, reason: "NOT_SELLER" };
    l.status = "CANCELLED";
    return { ok: true };
  }
}
