import { describe, expect, it } from "vitest";
import { loadAndValidateAllGameData } from "@aetheria/shared";
import { MarketService } from "../market-service.js";

describe("@aetheria/services Global Market & Anti-RMT Taxes (S13)", () => {
  it("applies 5% standard tax, 10% anti-RMT cosmetic tax, and daily cosmetic trade cap", () => {
    const data = loadAndValidateAllGameData();
    const mkt = new MarketService(data.balance);
    const now = 1_700_000_000_000;

    // 1. Standard item listing (5% tax)
    const std = mkt.createListing({
      sellerCharId: "seller_1",
      itemInstanceId: "it_1",
      itemDefId: "sword_broad",
      qty: 1,
      upgradeLevel: 7,
      priceYang: 10_000,
      nowMs: now,
    });
    expect(std.ok).toBe(true);

    const search = mkt.searchListings({ itemDefId: "sword_broad", nowMs: now });
    expect(search).toHaveLength(1);

    const buyStd = mkt.buyListing(std.listing!.listingId, "buyer_1", 20_000, now);
    expect(buyStd.ok).toBe(true);
    expect(buyStd.receipt?.taxRate).toBe(0.05);
    expect(buyStd.receipt?.taxYang).toBe(500);
    expect(buyStd.receipt?.netSellerYang).toBe(9_500);

    // 2. Premium cosmetic listing (10% anti-RMT tax + daily cap of 3)
    const cos1 = mkt.createListing({
      sellerCharId: "seller_1",
      itemInstanceId: "skin_1",
      itemDefId: "skin_dragon_armor",
      qty: 1,
      isPremiumCosmetic: true,
      priceYang: 100_000,
      nowMs: now,
    });
    expect(cos1.ok).toBe(true);
    const buyCos = mkt.buyListing(cos1.listing!.listingId, "buyer_1", 200_000, now);
    expect(buyCos.receipt?.taxRate).toBe(0.1);
    expect(buyCos.receipt?.taxYang).toBe(10_000);
    expect(buyCos.receipt?.netSellerYang).toBe(90_000);

    // 2 more cosmetic listings reach daily limit (3); 4th rejected
    expect(
      mkt.createListing({
        sellerCharId: "seller_1",
        itemInstanceId: "skin_2",
        itemDefId: "skin_a",
        qty: 1,
        isPremiumCosmetic: true,
        priceYang: 50_000,
        nowMs: now,
      }).ok
    ).toBe(true);
    expect(
      mkt.createListing({
        sellerCharId: "seller_1",
        itemInstanceId: "skin_3",
        itemDefId: "skin_b",
        qty: 1,
        isPremiumCosmetic: true,
        priceYang: 50_000,
        nowMs: now,
      }).ok
    ).toBe(true);
    const fourth = mkt.createListing({
      sellerCharId: "seller_1",
      itemInstanceId: "skin_4",
      itemDefId: "skin_c",
      qty: 1,
      isPremiumCosmetic: true,
      priceYang: 50_000,
      nowMs: now,
    });
    expect(fourth.ok).toBe(false);
    expect(fourth.reason).toBe("DAILY_COSMETIC_TRADE_LIMIT_REACHED");
  });
});
