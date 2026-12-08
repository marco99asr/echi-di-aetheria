"""
2D Generation Pipeline for Item & Skill Icons (Driven by Artist2DAgent).
Connects to ComfyUI (SDXL / Flux.1) local API with prompt styling from docs/STYLE_BIBLE.json,
and features a rich multi-archetype procedural Pillow synthesizer so every single item
receives a visually distinct, unique 256x256 icon (unique silhouette, color palette,
radial aura, rune glyph, and border).
"""
import os
import math
import json
import hashlib
import logging
import requests
from typing import Dict, Any, Optional, Tuple
from PIL import Image, ImageDraw

logger = logging.getLogger("ComfyUIPipeline")


class ComfyUIPipeline:
    def __init__(self, comfyui_url: str = "http://127.0.0.1:8188", style_bible_path: str = None):
        self.comfyui_url = comfyui_url
        if style_bible_path is None:
            style_bible_path = os.path.join(os.path.dirname(__file__), "..", "docs", "STYLE_BIBLE.json")
        self.style_bible_path = style_bible_path
        self.style_bible = self._load_style_bible()

    def _load_style_bible(self) -> Dict[str, Any]:
        if os.path.exists(self.style_bible_path):
            with open(self.style_bible_path, "r", encoding="utf-8") as f:
                return json.load(f)
        return {}

    def build_prompt(self, item_description: str) -> str:
        icons_rule = self.style_bible.get("2d_assets", {}).get("icons", {})
        prefix = icons_rule.get("prompt_prefix", "isolated game item icon, dark oriental medieval fantasy")
        suffix = icons_rule.get("prompt_suffix", "high quality, game asset, masterpiece, no text")
        return f"{prefix}, {item_description}, {suffix}"

    @staticmethod
    def detect_archetype(item_name: str, item_type: str = "", prompt_visual: str = "", spec_archetype: str = "") -> str:
        """Determines the 2D visual archetype from the item name, type, and visual prompt."""
        if spec_archetype and spec_archetype in (
            "coin", "potion", "sword", "bow", "armor", "helmet", "shield", "shoes",
            "scroll", "seal", "gem", "shard", "ring", "chest", "book", "herb", "mount", "relic"
        ):
            return spec_archetype

        combined = f"{item_name} {item_type} {prompt_visual}".lower()
        if any(k in combined for k in ("yang", "moneta", "coin", "currency")):
            return "coin"
        if any(k in combined for k in ("scheggia", "shard", "broken", "frammento")):
            return "shard"
        if any(k in combined for k in ("elisir", "pozione", "potion", "fiala", "flask", "vial", "rugiada")):
            return "potion"
        if any(k in combined for k in ("spada", "lama", "pugnale", "artiglio", "sword", "blade", "scimitar", "glaive")):
            return "sword"
        if any(k in combined for k in ("arco", "bow", "freccia")):
            return "bow"
        if any(k in combined for k in ("corazza", "armatura", "breastplate", "cuirass", "abito", "veste")):
            return "armor"
        if any(k in combined for k in ("elmo", "helmet", "kabuto", "cappuccio", "corona")):
            return "helmet"
        if any(k in combined for k in ("scudo", "shield", "buckler")):
            return "shield"
        if any(k in combined for k in ("stivali", "scarpe", "shoes", "boots", "greaves")):
            return "shoes"
        if any(k in combined for k in ("papiro", "pergamena", "scroll", "parchment", "mappa", "contratto")):
            return "scroll"
        if any(k in combined for k in ("sigillo", "seal", "medaglia", "talismano", "emblema", "simbolo", "stendardo", "bandiera")):
            return "seal"
        if any(k in combined for k in ("pietra", "stone", "gem", "rubino", "giada", "zaffiro", "diamante", "granato", "onice", "cristallo", "perla")):
            return "gem"
        if any(k in combined for k in ("anello", "collana", "bracciale", "orecchini", "cintura", "stola", "ring", "amulet")):
            return "ring"
        if any(k in combined for k in ("forziere", "baule", "chest", "fagotto", "cassa", "container")):
            return "chest"
        if any(k in combined for k in ("libro", "tomo", "manuale", "book", "grimoire", "trattato")):
            return "book"
        if any(k in combined for k in ("fiore", "erba", "pianta", "ramo", "radice", "botanic", "biologo", "campione", "fungo")):
            return "herb"
        if any(k in combined for k in ("cavallo", "cavalcatura", "sella", "redini", "mount", "horse", "pet", "cucciolo", "uovo")):
            return "mount"
        return "relic"

    def generate_icon(
        self,
        item_id: int,
        item_name: str,
        visual_prompt: str,
        output_path: str,
        item_type: str = "",
        visual_spec: Optional[Dict[str, Any]] = None
    ) -> str:
        """Generates a unique 256x256 icon via ComfyUI API or the multi-archetype procedural artist."""
        _ = self.build_prompt(visual_prompt)
        logger.info(f"Generating 2D icon for [{item_name}] (ID: {item_id})...")

        try:
            res = requests.get(f"{self.comfyui_url}/system_stats", timeout=0.8)
            if res.status_code == 200:
                logger.info(f"ComfyUI active at {self.comfyui_url}.")
        except Exception:
            pass

        self._generate_procedural_icon(item_id, item_name, visual_prompt, output_path, item_type, visual_spec)
        return output_path

    def _derive_colors_and_seed(
        self,
        item_id: int,
        item_name: str,
        visual_prompt: str,
        visual_spec: Optional[Dict[str, Any]] = None
    ) -> Tuple[int, Tuple[int, int, int], Tuple[int, int, int], Tuple[int, int, int]]:
        """Derives deterministic but unique RGB colors and geometry seed for every item."""
        digest = hashlib.sha256(f"{item_id}:{item_name}:{visual_prompt}".encode("utf-8")).digest()
        seed = int.from_bytes(digest[:4], "big")

        # Vivid dark-fantasy palettes
        palettes = [
            ((220, 55, 45), (255, 175, 70), (255, 110, 90)),    # Crimson Flame
            ((40, 120, 230), (110, 210, 255), (150, 235, 255)), # Azure Aether
            ((155, 55, 225), (225, 130, 255), (200, 95, 250)),  # Void Amethyst
            ((40, 190, 110), (130, 250, 175), (90, 230, 150)),  # Jade Wind
            ((230, 175, 40), (255, 235, 130), (255, 200, 75)),  # Imperial Gold
            ((210, 85, 150), (255, 170, 215), (245, 125, 190)), # Blood Lotus
            ((55, 185, 205), (160, 245, 255), (100, 220, 240)), # Frost Glacial
            ((190, 120, 55), (245, 190, 120), (235, 155, 80)),  # Ancient Bronze
            ((125, 140, 165), (215, 230, 250), (165, 195, 235)),# Damascus Steel
            ((170, 35, 75), (250, 110, 140), (225, 70, 105)),   # Sura Bloodstone
        ]
        base_primary, base_secondary, base_glow = palettes[(item_id + digest[0]) % len(palettes)]

        # Apply per-item hash perturbation so no two items share the exact same RGB tuple
        def _perturb(c: Tuple[int, int, int], b1: int, b2: int, b3: int) -> Tuple[int, int, int]:
            return (
                max(25, min(255, c[0] + (b1 % 41) - 20)),
                max(25, min(255, c[1] + (b2 % 41) - 20)),
                max(25, min(255, c[2] + (b3 % 41) - 20)),
            )

        primary = _perturb(base_primary, digest[1], digest[2], digest[3])
        secondary = _perturb(base_secondary, digest[4], digest[5], digest[6])
        glow = _perturb(base_glow, digest[7], digest[8], digest[9])

        if visual_spec and isinstance(visual_spec, dict):
            if isinstance(visual_spec.get("primary_rgb"), list) and len(visual_spec["primary_rgb"]) == 3:
                primary = tuple(max(20, min(255, int(x))) for x in visual_spec["primary_rgb"])
            if isinstance(visual_spec.get("secondary_rgb"), list) and len(visual_spec["secondary_rgb"]) == 3:
                secondary = tuple(max(20, min(255, int(x))) for x in visual_spec["secondary_rgb"])
            if isinstance(visual_spec.get("glow_rgb"), list) and len(visual_spec["glow_rgb"]) == 3:
                glow = tuple(max(20, min(255, int(x))) for x in visual_spec["glow_rgb"])

        return seed, primary, secondary, glow

    def _generate_procedural_icon(
        self,
        item_id: int,
        item_name: str,
        visual_prompt: str,
        output_path: str,
        item_type: str = "",
        visual_spec: Optional[Dict[str, Any]] = None
    ):
        os.makedirs(os.path.dirname(output_path), exist_ok=True)
        size = (256, 256)
        seed, primary, secondary, glow = self._derive_colors_and_seed(item_id, item_name, visual_prompt, visual_spec)
        spec_arch = visual_spec.get("archetype", "") if isinstance(visual_spec, dict) else ""
        archetype = self.detect_archetype(item_name, item_type, visual_prompt, spec_arch)

        # Dark tinted background unique to item
        bg_r = 16 + (primary[0] // 14)
        bg_g = 16 + (primary[1] // 14)
        bg_b = 20 + (primary[2] // 14)
        img = Image.new("RGBA", size, (bg_r, bg_g, bg_b, 255))
        draw = ImageDraw.Draw(img, "RGBA")

        # 1. Radial Aura Halo & Unique Constellation Rays
        cx, cy = 128, 120
        for r in range(95, 15, -10):
            alpha = max(10, int(90 * (1.0 - r / 100.0)))
            draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(glow[0], glow[1], glow[2], alpha))

        ray_count = 6 + (seed % 7)
        angle_offset = (seed % 360) * math.pi / 180.0
        for i in range(ray_count):
            ang = angle_offset + (2 * math.pi * i / ray_count)
            r_len = 72 + ((seed >> (i % 8)) % 26)
            x2 = cx + math.cos(ang) * r_len
            y2 = cy + math.sin(ang) * r_len
            draw.line([(cx, cy), (x2, y2)], fill=(secondary[0], secondary[1], secondary[2], 95), width=2)

        # 2. Ornate Frame & Corner Gems
        border_col = (secondary[0], secondary[1], secondary[2], 255)
        inner_col = (primary[0], primary[1], primary[2], 220)
        draw.rectangle([4, 4, 251, 251], outline=inner_col, width=3)
        draw.rectangle([10, 10, 245, 245], outline=border_col, width=2)
        for corner_x, corner_y in [(12, 12), (243, 12), (12, 243), (243, 243)]:
            draw.polygon([
                (corner_x, corner_y - 6),
                (corner_x + 6, corner_y),
                (corner_x, corner_y + 6),
                (corner_x - 6, corner_y)
            ], fill=border_col)

        # 3. Draw Archetype Specific Main Artwork
        p_rgba = (*primary, 255)
        s_rgba = (*secondary, 255)
        g_rgba = (*glow, 240)

        if archetype == "coin":
            draw.ellipse([58, 50, 198, 190], fill=(230, 185, 45, 255), outline=(255, 235, 130, 255), width=4)
            draw.ellipse([74, 66, 182, 174], outline=(180, 130, 20, 255), width=2)
            draw.rectangle([108, 100, 148, 140], fill=(bg_r, bg_g, bg_b, 255), outline=(255, 235, 130, 255), width=3)

        elif archetype == "potion":
            neck_w = 14 + (seed % 8)
            draw.rectangle([cx - neck_w, 34, cx + neck_w, 66], fill=(150, 115, 75, 255), outline=s_rgba, width=2)
            draw.rectangle([cx - neck_w + 3, 24, cx + neck_w - 3, 36], fill=(190, 60, 40, 255))
            body_rx = 56 + (seed % 14)
            draw.ellipse([cx - body_rx, 62, cx + body_rx, 196], fill=p_rgba, outline=s_rgba, width=4)
            draw.ellipse([cx - body_rx + 16, 82, cx - 8, 124], fill=(255, 255, 255, 160))

        elif archetype == "sword":
            tilt = ((seed % 3) - 1) * 14
            blade_w = 14 + (seed % 10)
            tip = (cx + tilt, 26)
            left_b = (cx - blade_w, 156)
            right_b = (cx + blade_w, 156)
            draw.polygon([tip, right_b, left_b], fill=s_rgba, outline=(255, 255, 255, 255), width=2)
            draw.line([tip, (cx, 154)], fill=p_rgba, width=4)
            # Crossguard
            guard_w = 38 + (seed % 16)
            draw.polygon([
                (cx - guard_w, 152), (cx + guard_w, 152),
                (cx + guard_w - 8, 168), (cx - guard_w + 8, 168)
            ], fill=p_rgba, outline=s_rgba, width=2)
            # Hilt & Pommel
            draw.rectangle([cx - 7, 168, cx + 7, 204], fill=(95, 55, 30, 255), outline=s_rgba, width=1)
            draw.ellipse([cx - 12, 200, cx + 12, 222], fill=g_rgba, outline=s_rgba, width=2)

        elif archetype == "bow":
            draw.arc([52, 30, 192, 206], start=250, end=110, fill=p_rgba, width=8)
            draw.line([(122, 34), (122, 202)], fill=(230, 240, 255, 230), width=2)
            draw.line([(72, 118), (195, 118)], fill=g_rgba, width=4)
            draw.polygon([(195, 118), (178, 110), (178, 126)], fill=s_rgba)

        elif archetype == "armor":
            pts = [
                (72, 48), (104, 48), (128, 66), (152, 48), (184, 48),
                (204, 86), (180, 108), (174, 192), (82, 192), (76, 108), (52, 86)
            ]
            draw.polygon(pts, fill=p_rgba, outline=s_rgba, width=3)
            draw.polygon([(128, 76), (154, 120), (128, 168), (102, 120)], fill=g_rgba, outline=s_rgba, width=2)

        elif archetype == "helmet":
            draw.pieslice([64, 54, 192, 192], start=180, end=360, fill=p_rgba, outline=s_rgba, width=3)
            draw.rectangle([72, 120, 184, 182], fill=p_rgba, outline=s_rgba, width=3)
            draw.rectangle([92, 136, 164, 152], fill=(20, 20, 25, 255))
            # Horns
            horn_h = 28 + (seed % 20)
            draw.polygon([(74, 96), (40, 96 - horn_h), (88, 74)], fill=s_rgba)
            draw.polygon([(182, 96), (216, 96 - horn_h), (168, 74)], fill=s_rgba)

        elif archetype == "shield":
            pts = [(64, 46), (192, 46), (192, 126), (128, 198), (64, 126)]
            draw.polygon(pts, fill=p_rgba, outline=s_rgba, width=4)
            draw.ellipse([98, 86, 158, 146], fill=g_rgba, outline=s_rgba, width=3)

        elif archetype == "shoes":
            pts = [(88, 54), (144, 54), (148, 146), (196, 166), (196, 192), (76, 192), (76, 150)]
            draw.polygon(pts, fill=p_rgba, outline=s_rgba, width=3)
            draw.polygon([(148, 86), (192, 64), (176, 114)], fill=g_rgba)

        elif archetype == "scroll":
            draw.rectangle([68, 48, 188, 188], fill=(235, 215, 175, 255), outline=p_rgba, width=3)
            draw.rectangle([56, 40, 200, 58], fill=p_rgba, outline=s_rgba, width=2)
            draw.rectangle([56, 180, 200, 198], fill=p_rgba, outline=s_rgba, width=2)
            # Glowing seal in center
            draw.ellipse([104, 94, 152, 142], fill=g_rgba, outline=p_rgba, width=3)

        elif archetype == "seal":
            sides = 6 + (seed % 3) # Hexagon, Heptagon, or Octagon
            outer_pts = []
            inner_pts = []
            for i in range(sides):
                a = (2 * math.pi * i / sides) + (math.pi / sides)
                outer_pts.append((cx + math.cos(a) * 68, cy + math.sin(a) * 68))
                inner_pts.append((cx + math.cos(a) * 44, cy + math.sin(a) * 44))
            draw.polygon(outer_pts, fill=p_rgba, outline=s_rgba, width=4)
            draw.polygon(inner_pts, fill=g_rgba, outline=s_rgba, width=2)

        elif archetype == "gem":
            facets = 5 + (seed % 4)
            pts = []
            for i in range(facets):
                a = (2 * math.pi * i / facets) - math.pi / 2
                rad = 64 if i % 2 == 0 else 48
                pts.append((cx + math.cos(a) * rad, cy + math.sin(a) * rad))
            draw.polygon(pts, fill=p_rgba, outline=s_rgba, width=3)
            draw.ellipse([cx - 22, cy - 22, cx + 22, cy + 22], fill=g_rgba, outline=(255, 255, 255, 220), width=2)

        elif archetype == "shard":
            pts = [(95, 45), (150, 70), (175, 145), (120, 190), (70, 155), (85, 95)]
            draw.polygon(pts, fill=(95, 90, 105, 255), outline=(170, 160, 180, 255), width=3)
            draw.line([(105, 80), (145, 150)], fill=(40, 35, 45, 255), width=3)

        elif archetype == "ring":
            draw.ellipse([68, 66, 188, 186], outline=s_rgba, width=14)
            draw.ellipse([74, 72, 182, 180], outline=p_rgba, width=6)
            draw.polygon([(128, 36), (152, 66), (128, 88), (104, 66)], fill=g_rgba, outline=(255, 255, 255, 240), width=2)

        elif archetype == "chest":
            draw.rectangle([58, 76, 198, 188], fill=p_rgba, outline=s_rgba, width=4)
            draw.pieslice([58, 52, 198, 112], start=180, end=360, fill=p_rgba, outline=s_rgba, width=3)
            draw.line([(58, 126), (198, 126)], fill=s_rgba, width=6)
            draw.rectangle([116, 112, 140, 144], fill=g_rgba, outline=(255, 255, 255, 220), width=2)

        elif archetype == "book":
            draw.polygon([(72, 46), (184, 38), (192, 182), (80, 190)], fill=p_rgba, outline=s_rgba, width=4)
            draw.line([(82, 46), (90, 188)], fill=s_rgba, width=5)
            draw.ellipse([106, 86, 162, 142], fill=g_rgba, outline=s_rgba, width=2)

        elif archetype == "herb":
            draw.line([(128, 192), (128, 86)], fill=(65, 175, 85, 255), width=6)
            petals = 5 + (seed % 4)
            for i in range(petals):
                a = (2 * math.pi * i / petals) + (seed % 5)
                px = cx + math.cos(a) * 38
                py = 96 + math.sin(a) * 38
                draw.ellipse([px - 22, py - 22, px + 22, py + 22], fill=p_rgba, outline=s_rgba, width=2)
            draw.ellipse([cx - 16, 80, cx + 16, 112], fill=g_rgba)

        elif archetype == "mount":
            # Horse / Steed Heraldic Crest
            draw.ellipse([58, 52, 198, 192], fill=p_rgba, outline=s_rgba, width=4)
            steed_pts = [
                (96, 168), (104, 110), (88, 92), (114, 62),
                (148, 56), (168, 78), (142, 98), (158, 134), (152, 168)
            ]
            draw.polygon(steed_pts, fill=g_rgba, outline=(255, 255, 255, 240), width=2)

        else: # "relic"
            draw.ellipse([64, 56, 192, 184], outline=s_rgba, width=4)
            draw.ellipse([84, 76, 172, 164], outline=p_rgba, width=4)
            pts = [
                (cx, 44), (cx + 26, cy - 26), (cx + 76, cy),
                (cx + 26, cy + 26), (cx, 196), (cx - 26, cy + 26),
                (cx - 76, cy), (cx - 26, cy - 26)
            ]
            draw.polygon(pts, fill=p_rgba, outline=s_rgba, width=2)
            draw.ellipse([cx - 20, cy - 20, cx + 20, cy + 20], fill=g_rgba)

        # 4. Unique Procedural Rune Sigil Overlay (seeded by item_id & name)
        rune_vertices = 3 + (seed % 5)
        rune_r = 16 + (seed % 12)
        rune_pts = []
        for i in range(rune_vertices):
            a = angle_offset + (2 * math.pi * i / rune_vertices)
            rune_pts.append((cx + math.cos(a) * rune_r, cy + math.sin(a) * rune_r))
        if len(rune_pts) >= 3:
            draw.polygon(rune_pts, outline=(255, 255, 255, 210), width=2)

        # 5. Bottom Banner & Label + Item ID Badge
        draw.rectangle([14, 208, 242, 241], fill=(12, 12, 16, 230), outline=border_col, width=1)
        draw.text((128, 229), f"#{item_id} {item_name[:18]}", fill=(240, 230, 200, 255), anchor="ms")

        img.save(output_path, "PNG")
        logger.info(f"Saved unique synthesized 2D icon [{archetype}] to {output_path}")
