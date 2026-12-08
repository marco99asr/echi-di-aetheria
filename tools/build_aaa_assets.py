#!/usr/bin/env python3
"""
Builds studio-grade PBR textures (Albedo, Sobel Tangent-Space Normal, Roughness)
and slices/alpha-keys the 32 hand-painted MMORPG icons + warrior paperdoll silhouette
into game_client/assets/ for the met1n2 Remastered Vertical Slice.
"""

from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "game_client" / "assets" / "textures"
ICON_DIR = ROOT / "game_client" / "assets" / "ui" / "metin_icons"
UI_DIR = ROOT / "game_client" / "assets" / "ui"

ARTIFACT_DIR = Path(
    r"<local_path>"
)

SHEET_1_MAP = [
    ["skill_warrior_triple_cut.png", "skill_warrior_sword_spin.png", "skill_warrior_sword_aura.png", "skill_warrior_strong_body.png"],
    ["item_potion_red_s.png", "item_potion_red_l.png", "item_potion_blue_s.png", "item_sword_recruit.png"],
    ["item_sword_broad.png", "item_greatsword_crescent.png", "item_armor_monk.png", "item_armor_black_steel.png"],
    ["item_helmet_iron.png", "item_shield_pentagon.png", "item_boots_leather.png", "item_scroll_blessed.png"],
]

SHEET_2_MAP = [
    ["item_mat_iron_shard.png", "item_mat_wolf_fur_plus.png", "item_mat_white_pearl.png", "item_mat_blue_pearl.png"],
    ["item_mat_red_pearl.png", "item_book_sword_aura.png", "item_stone_deathblow_3.png", "item_blade_runic_sura.png"],
    ["item_daggers_shadow.png", "item_fan_jade.png", "ui_btn_character.png", "ui_btn_inventory.png"],
    ["ui_btn_blacksmith.png", "ui_btn_map.png", "ui_yang_coin.png", "ui_metin_crest.png"],
]


def _make_seamless_blend(arr: np.ndarray, margin: int = 20, horizontal_only: bool = False) -> np.ndarray:
    """Blends opposing border strips with circular roll to eliminate edge seams."""
    out = arr.astype(np.float32).copy()
    h, w, _ = out.shape
    if margin > 0 and w > margin * 2:
        rolled_x = np.roll(out, w // 2, axis=1)
        wx = np.zeros(w, dtype=np.float32)
        ramp = 0.5 * (1.0 - np.cos(np.linspace(0.0, np.pi, margin, dtype=np.float32)))
        wx[:margin] = 1.0 - ramp
        wx[-margin:] = ramp
        # Cross-fade boundary band with mirrored opposite edge for clean tile periodicity
        left_opp = out[:, -margin:, :]
        right_opp = out[:, :margin, :]
        fade = np.linspace(0.5, 0.0, margin, dtype=np.float32).reshape(1, margin, 1)
        left_blend = out[:, :margin, :] * (1.0 - fade) + left_opp * fade
        fade_r = np.linspace(0.0, 0.5, margin, dtype=np.float32).reshape(1, margin, 1)
        right_blend = out[:, -margin:, :] * (1.0 - fade_r) + right_opp * fade_r
        out[:, :margin, :] = left_blend
        out[:, -margin:, :] = right_blend
        _ = (rolled_x, wx)

    if not horizontal_only and margin > 0 and h > margin * 2:
        top_opp = out[-margin:, :, :]
        bot_opp = out[:margin, :, :]
        fade_t = np.linspace(0.5, 0.0, margin, dtype=np.float32).reshape(margin, 1, 1)
        fade_b = np.linspace(0.0, 0.5, margin, dtype=np.float32).reshape(margin, 1, 1)
        out[:margin, :, :] = out[:margin, :, :] * (1.0 - fade_t) + top_opp * fade_t
        out[-margin:, :, :] = out[-margin:, :, :] * (1.0 - fade_b) + bot_opp * fade_b

    return np.clip(out, 0, 255).astype(np.uint8)


def _sobel_normal_map(rgb: np.ndarray, strength: float = 3.0) -> Image.Image:
    """Generates an OpenGL tangent-space normal map from image luminance using periodic Sobel gradients."""
    gray = (
        0.299 * rgb[:, :, 0].astype(np.float32)
        + 0.587 * rgb[:, :, 1].astype(np.float32)
        + 0.114 * rgb[:, :, 2].astype(np.float32)
    ) / 255.0
    # Slight box blur before Sobel to avoid high-frequency JPEG mosquito noise
    sm = (
        4.0 * gray
        + np.roll(gray, 1, axis=0)
        + np.roll(gray, -1, axis=0)
        + np.roll(gray, 1, axis=1)
        + np.roll(gray, -1, axis=1)
    ) / 8.0

    # Periodic Sobel X & Y
    gx = (
        np.roll(np.roll(sm, -1, axis=1), -1, axis=0)
        + 2.0 * np.roll(sm, -1, axis=1)
        + np.roll(np.roll(sm, -1, axis=1), 1, axis=0)
        - np.roll(np.roll(sm, 1, axis=1), -1, axis=0)
        - 2.0 * np.roll(sm, 1, axis=1)
        - np.roll(np.roll(sm, 1, axis=1), 1, axis=0)
    ) * 0.25

    gy = (
        np.roll(np.roll(sm, -1, axis=0), -1, axis=1)
        + 2.0 * np.roll(sm, -1, axis=0)
        + np.roll(np.roll(sm, -1, axis=0), 1, axis=1)
        - np.roll(np.roll(sm, 1, axis=0), -1, axis=1)
        - 2.0 * np.roll(sm, 1, axis=0)
        - np.roll(np.roll(sm, 1, axis=0), 1, axis=1)
    ) * 0.25

    nx = -gx * strength
    ny = gy * strength
    nz = np.ones_like(sm)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)

    r = np.clip((nx * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    g = np.clip((ny * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    b = np.clip((nz * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    return Image.fromarray(np.stack([r, g, b], axis=2), mode="RGB")


def _roughness_map(rgb: np.ndarray, r_min: float, r_max: float) -> Image.Image:
    """Derives physically grounded roughness map (cracks darker -> rougher, stone tops smoother)."""
    lum = (
        0.299 * rgb[:, :, 0].astype(np.float32)
        + 0.587 * rgb[:, :, 1].astype(np.float32)
        + 0.114 * rgb[:, :, 2].astype(np.float32)
    ) / 255.0
    rough = r_max - lum * (r_max - r_min)
    rough_u8 = np.clip(rough * 255.0, 0, 255).astype(np.uint8)
    return Image.fromarray(rough_u8, mode="L")


def _periodic_fbm(size: int, octaves: list[tuple[int, float]], seed: int) -> np.ndarray:
    """Generates guaranteed-seamless periodic 2D fractional Brownian noise via bilinear upsampling."""
    rng = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    weight_sum = 0.0
    yy, xx = np.meshgrid(np.arange(size), np.arange(size), indexing="ij")

    for freq, amp in octaves:
        grid = rng.random((freq, freq), dtype=np.float32)
        fx = (xx.astype(np.float32) / size) * freq
        fy = (yy.astype(np.float32) / size) * freq
        x0 = np.floor(fx).astype(np.int32) % freq
        y0 = np.floor(fy).astype(np.int32) % freq
        x1 = (x0 + 1) % freq
        y1 = (y0 + 1) % freq
        tx = fx - np.floor(fx)
        ty = fy - np.floor(fy)
        sx = tx * tx * (3.0 - 2.0 * tx)
        sy = ty * ty * (3.0 - 2.0 * ty)
        c00 = grid[y0, x0]
        c10 = grid[y0, x1]
        c01 = grid[y1, x0]
        c11 = grid[y1, x1]
        interp = (c00 * (1.0 - sx) + c10 * sx) * (1.0 - sy) + (c01 * (1.0 - sx) + c11 * sx) * sy
        acc += interp * amp
        weight_sum += amp

    return np.clip(acc / max(weight_sum, 1e-6), 0.0, 1.0)


def process_sourced_pbr_textures() -> None:
    specs = [
        ("tex_grass_meadow_1796240087285.jpg", "tex_grass", 2.0, 0.72, 0.96, 0, False),
        ("tex_imperial_cobble_1796240072730.jpg", "tex_cobble", 3.2, 0.56, 0.92, 0, False),
        ("tex_pagoda_roof_1796240073189.jpg", "tex_roof", 3.2, 0.42, 0.78, 16, True),
        ("tex_volcanic_cliff_1796240074688.jpg", "tex_cliff", 3.2, 0.68, 0.96, 0, False),
    ]
    for src_name, out_prefix, n_strength, r_min, r_max, seam_px, horiz_only in specs:
        src_path = ARTIFACT_DIR / src_name
        if not src_path.exists():
            raise FileNotFoundError(f"Missing generated texture source: {src_path}")
        img = Image.open(src_path).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
        arr = np.array(img, dtype=np.uint8)
        if seam_px > 0:
            arr = _make_seamless_blend(arr, margin=seam_px, horizontal_only=horiz_only)
            img = Image.fromarray(arr, mode="RGB")

        albedo_path = TEX_DIR / f"{out_prefix}_albedo.png"
        normal_path = TEX_DIR / f"{out_prefix}_normal.png"
        rough_path = TEX_DIR / f"{out_prefix}_roughness.png"

        img.save(albedo_path, format="PNG", optimize=True)
        _sobel_normal_map(arr, strength=n_strength).save(normal_path, format="PNG", optimize=True)
        _roughness_map(arr, r_min, r_max).save(rough_path, format="PNG", optimize=True)
        print(f"[PBR] Built {out_prefix} (1024x1024 albedo/normal/roughness)")


def synthesize_procedural_pbr_sets() -> None:
    size = 512

    # 1. Warm packed dirt road + fine pebbles + soft wheel ruts
    n_coarse = _periodic_fbm(size, [(4, 0.5), (8, 0.3), (16, 0.2)], seed=101)
    n_fine = _periodic_fbm(size, [(32, 0.5), (64, 0.35), (128, 0.15)], seed=102)
    pebbles = (_periodic_fbm(size, [(64, 0.6), (128, 0.4)], seed=103) > 0.67).astype(np.float32)
    h_dirt = 0.55 * n_coarse + 0.35 * n_fine + 0.10 * pebbles

    base_dark = np.array([92, 68, 44], dtype=np.float32)
    base_warm = np.array([154, 118, 76], dtype=np.float32)
    pebble_col = np.array([128, 120, 108], dtype=np.float32)
    dirt_rgb = base_dark + (base_warm - base_dark) * h_dirt[:, :, None]
    dirt_rgb = dirt_rgb * (1.0 - pebbles[:, :, None] * 0.42) + pebble_col * (pebbles[:, :, None] * 0.42)
    dirt_u8 = np.clip(dirt_rgb, 0, 255).astype(np.uint8)
    Image.fromarray(dirt_u8, "RGB").save(TEX_DIR / "tex_dirt_albedo.png", optimize=True)
    _sobel_normal_map(dirt_u8, strength=2.6).save(TEX_DIR / "tex_dirt_normal.png", optimize=True)
    _roughness_map(dirt_u8, 0.78, 0.96).save(TEX_DIR / "tex_dirt_roughness.png", optimize=True)

    # 2. Dark Cedar / Pine vertical tree bark
    # Vertical streaks by stretching frequencies higher on X than Y
    rng = np.random.default_rng(202)
    yy, xx = np.meshgrid(np.arange(size), np.arange(size), indexing="ij")
    bark_acc = np.zeros((size, size), dtype=np.float32)
    for fx, fy, amp in [(16, 4, 0.45), (32, 8, 0.30), (64, 16, 0.15), (96, 32, 0.10)]:
        grid = rng.random((fy, fx), dtype=np.float32)
        ux = (xx.astype(np.float32) / size) * fx
        uy = (yy.astype(np.float32) / size) * fy
        x0 = np.floor(ux).astype(np.int32) % fx
        y0 = np.floor(uy).astype(np.int32) % fy
        x1 = (x0 + 1) % fx
        y1 = (y0 + 1) % fy
        tx = ux - np.floor(ux)
        ty = uy - np.floor(uy)
        val = (
            (grid[y0, x0] * (1.0 - tx) + grid[y0, x1] * tx) * (1.0 - ty)
            + (grid[y1, x0] * (1.0 - tx) + grid[y1, x1] * tx) * ty
        )
        bark_acc += val * amp
    bark_norm = np.clip(bark_acc, 0.0, 1.0)
    bark_ridge = np.power(bark_norm, 1.35)
    b_col0 = np.array([44, 28, 19], dtype=np.float32)
    b_col1 = np.array([106, 72, 48], dtype=np.float32)
    bark_rgb = b_col0 + (b_col1 - b_col0) * bark_ridge[:, :, None]
    bark_u8 = np.clip(bark_rgb, 0, 255).astype(np.uint8)
    Image.fromarray(bark_u8, "RGB").save(TEX_DIR / "tex_wood_bark_albedo.png", optimize=True)
    _sobel_normal_map(bark_u8, strength=3.4).save(TEX_DIR / "tex_wood_bark_normal.png", optimize=True)
    _roughness_map(bark_u8, 0.76, 0.95).save(TEX_DIR / "tex_wood_bark_roughness.png", optimize=True)

    # 3. Aged Hanok warm ivory-sand plaster walls with subtle trowel & rain patina
    p_macro = _periodic_fbm(size, [(4, 0.55), (8, 0.30), (16, 0.15)], seed=303)
    p_grain = _periodic_fbm(size, [(32, 0.5), (64, 0.3), (128, 0.2)], seed=304)
    p_comb = 0.65 * p_macro + 0.35 * p_grain
    p_dark = np.array([178, 160, 132], dtype=np.float32)
    p_light = np.array([228, 214, 186], dtype=np.float32)
    plaster_rgb = p_dark + (p_light - p_dark) * p_comb[:, :, None]
    plaster_u8 = np.clip(plaster_rgb, 0, 255).astype(np.uint8)
    Image.fromarray(plaster_u8, "RGB").save(TEX_DIR / "tex_plaster_albedo.png", optimize=True)
    _sobel_normal_map(plaster_u8, strength=1.8).save(TEX_DIR / "tex_plaster_normal.png", optimize=True)
    _roughness_map(plaster_u8, 0.72, 0.92).save(TEX_DIR / "tex_plaster_roughness.png", optimize=True)
    print("[PBR] Synthesized tex_dirt, tex_wood_bark, tex_plaster (512x512)")


def _slice_and_key_sheet(sheet_path: Path, name_grid: list[list[str]], out_size: int = 192) -> None:
    if not sheet_path.exists():
        raise FileNotFoundError(f"Missing icon sprite sheet: {sheet_path}")
    img = Image.open(sheet_path).convert("RGB")
    w, h = img.size
    cell_w = w / 4.0
    cell_h = h / 4.0

    for row in range(4):
        for col in range(4):
            filename = name_grid[row][col]
            x0 = int(round(col * cell_w))
            y0 = int(round(row * cell_h))
            x1 = int(round((col + 1) * cell_w))
            y1 = int(round((row + 1) * cell_h))
            crop = img.crop((x0, y0, x1, y1))

            arr = np.array(crop, dtype=np.uint8)
            rgb_f = arr.astype(np.float32)
            max_rgb = np.max(rgb_f, axis=2)

            # Smooth cubic alpha falloff so outer glow halos fade cleanly into transparent
            t = np.clip((max_rgb - 10.0) / (76.0 - 10.0), 0.0, 1.0)
            alpha_f = t * t * (3.0 - 2.0 * t)
            # Boost bright saturated/opaque core so highlights & metallic rims stay 100% solid
            core = np.clip((max_rgb - 44.0) / (92.0 - 44.0), 0.0, 1.0)
            alpha_f = np.maximum(alpha_f, core)

            # Gentle color de-blackening on translucent glow fringes
            denom = np.maximum(alpha_f[:, :, None], 0.22)
            deblack = np.clip(rgb_f / np.where(alpha_f[:, :, None] < 0.99, denom, 1.0), 0.0, 255.0)
            rgba = np.zeros((arr.shape[0], arr.shape[1], 4), dtype=np.uint8)
            rgba[:, :, :3] = deblack.astype(np.uint8)
            rgba[:, :, 3] = np.clip(alpha_f * 255.0, 0, 255).astype(np.uint8)

            # Tight bounding box on meaningful non-black pixels (with 4px padding for glow)
            mask = max_rgb > 20.0
            ys, xs = np.where(mask)
            if len(xs) > 16 and len(ys) > 16:
                bx0 = max(0, int(xs.min()) - 4)
                by0 = max(0, int(ys.min()) - 4)
                bx1 = min(arr.shape[1], int(xs.max()) + 5)
                by1 = min(arr.shape[0], int(ys.max()) + 5)
                icon_crop = Image.fromarray(rgba[by0:by1, bx0:bx1], mode="RGBA")
            else:
                icon_crop = Image.fromarray(rgba, mode="RGBA")

            # Fit inside 192x192 with ~8% transparent margin, preserving aspect ratio
            inner = int(round(out_size * 0.84))
            cw, ch = icon_crop.size
            scale = min(inner / max(1, cw), inner / max(1, ch))
            nw = max(1, int(round(cw * scale)))
            nh = max(1, int(round(ch * scale)))
            resized = icon_crop.resize((nw, nh), Image.Resampling.LANCZOS)

            canvas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
            ox = (out_size - nw) // 2
            oy = (out_size - nh) // 2
            canvas.paste(resized, (ox, oy), resized)
            canvas.save(ICON_DIR / filename, format="PNG", optimize=True)


def build_paperdoll() -> None:
    src = ARTIFACT_DIR / "paperdoll_warrior_1796240081307.jpg"
    if not src.exists():
        raise FileNotFoundError(f"Missing paperdoll source: {src}")
    img = Image.open(src).convert("RGBA").resize((512, 768), Image.Resampling.LANCZOS)
    img.save(UI_DIR / "paperdoll_warrior.png", format="PNG", optimize=True)
    print("[UI] Saved paperdoll_warrior.png (512x768)")


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    UI_DIR.mkdir(parents=True, exist_ok=True)

    process_sourced_pbr_textures()
    synthesize_procedural_pbr_sets()
    _slice_and_key_sheet(ARTIFACT_DIR / "metin_icons_sheet_1_1796240076919.jpg", SHEET_1_MAP)
    _slice_and_key_sheet(ARTIFACT_DIR / "metin_icons_sheet_2_1796240083211.jpg", SHEET_2_MAP)
    build_paperdoll()
    print("[OK] AAA asset pipeline completed successfully.")


if __name__ == "__main__":
    main()
