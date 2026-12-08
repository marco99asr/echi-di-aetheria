import { describe, expect, it } from "vitest";
import { loadAndValidateAllGameData } from "@aetheria/shared";
import { EthicalCosmeticShopService } from "../cosmetic-shop.js";

describe("@aetheria/services Ethical Cosmetic Shop & Transmog Wardrobe (S15)", () => {
  it("strictly forbids Pay-to-Win combat stats and supports skin purchase + transmog", () => {
    const data = loadAndValidateAllGameData();
    const shop = new EthicalCosmeticShopService(data.balance);

    // Registering ANY product with combat stats throws PAY_TO_WIN_FORBIDDEN
    expect(() =>
      shop.registerProduct({
        id: "skin_p2w_illegal",
        name: "Spada Vietata",
        slot: "weapon_skin",
        rarity: "mythic",
        priceGems: 100,
        tradeableOnMarket: false,
        combatStats: { phys_atk: 50 },
      })
    ).toThrow(/PAY_TO_WIN_FORBIDDEN/);

    // Cannot equip unowned skin
    expect(shop.equipTransmog("acc_1", "char_1", "skin_solaris_imperator").reason).toBe(
      "SKIN_NOT_OWNED"
    );

    // Credit gems, purchase skin, equip transmog
    shop.creditGems("acc_1", 2000);
    const buy = shop.purchaseSkin("acc_1", "skin_solaris_imperator");
    expect(buy.ok).toBe(true);
    expect(buy.remainingGems).toBe(800);

    const eq = shop.equipTransmog("acc_1", "char_1", "skin_solaris_imperator");
    expect(eq.ok).toBe(true);
    expect(shop.getWardrobe("char_1").armor_skin).toBe("skin_solaris_imperator");
  });
});
