"""Generate high-resolution Aetheria (met1n2 x alone leveling) graphics & PBR map textures via local ComfyUI API."""
from __future__ import annotations

import json
import os
import time
import urllib.request
from pathlib import Path
from PIL import Image, ImageFilter
import numpy as np

COMFY_URL = "http://127.0.0.1:8188"
ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "game_client" / "assets" / "ui"
TEX_DIR = ROOT / "game_client" / "assets" / "textures"
CHECKPOINT = "DreamShaper_8_pruned.safetensors"


def queue_prompt(prompt_text: str, negative: str, width: int, height: int, seed: int, steps: int = 20) -> str:
    workflow = {
        "3": {
            "class_type": "KSampler",
            "inputs": {
                "seed": seed,
                "steps": steps,
                "cfg": 7.0,
                "sampler_name": "dpmpp_2m",
                "scheduler": "karras",
                "denoise": 1.0,
                "model": ["4", 0],
                "positive": ["6", 0],
                "negative": ["7", 0],
                "latent_image": ["5", 0],
            },
        },
        "4": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": CHECKPOINT}},
        "5": {"class_type": "EmptyLatentImage", "inputs": {"width": width, "height": height, "batch_size": 1}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt_text, "clip": ["4", 1]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": negative, "clip": ["4", 1]}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["4", 2]}},
        "9": {"class_type": "SaveImage", "inputs": {"filename_prefix": "aetheria_gen", "images": ["8", 0]}},
    }
    data = json.dumps({"prompt": workflow}).encode("utf-8")
    req = urllib.request.Request(f"{COMFY_URL}/prompt", data=data, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode("utf-8"))["prompt_id"]


def wait_for_image(prompt_id: str, timeout_s: int = 1200) -> bytes:
    t0 = time.time()
    while time.time() - t0 < timeout_s:
        with urllib.request.urlopen(f"{COMFY_URL}/history/{prompt_id}", timeout=15) as resp:
            hist = json.loads(resp.read().decode("utf-8"))
        if prompt_id in hist:
            outputs = hist[prompt_id].get("outputs", {})
            for node_out in outputs.values():
                imgs = node_out.get("images", [])
                if imgs:
                    info = imgs[0]
                    url = f"{COMFY_URL}/view?filename={info['filename']}&subfolder={info.get('subfolder','')}&type={info.get('type','output')}"
                    with urllib.request.urlopen(url, timeout=30) as img_resp:
                        return img_resp.read()
        time.sleep(1.5)
    raise TimeoutError(f"ComfyUI prompt {prompt_id} timed out")


def derive_normal_and_roughness(albedo_path: Path, normal_path: Path, rough_path: Path, strength: float = 2.4) -> None:
    img = Image.open(albedo_path).convert("RGB")
    gray = np.asarray(img.convert("L"), dtype=np.float32) / 255.0
    gx = np.roll(gray, -1, axis=1) - np.roll(gray, 1, axis=1)
    gy = np.roll(gray, -1, axis=0) - np.roll(gray, 1, axis=0)
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(gray)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=-1)
    Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), "RGB").save(normal_path)
    rough = np.clip((1.0 - gray * 0.45) * 255.0, 90, 235).astype(np.uint8)
    Image.fromarray(rough, "L").save(rough_path)


def main() -> None:
    jobs = [
        (
            UI_DIR / "login_splash_aetheria.png",
            1024,
            576,
            10421,
            "epic dark fantasy MMORPG key art, ancient Korean hanok temple valley at twilight, colossal glowing cyan and purple alone leveling dungeon gate portal floating above a crimson torii gate, mystical blue mana embers, met1n2 meets alone leveling aesthetic, ultra detailed digital painting, cinematic lighting, 8k, no text, no watermark",
            "text, watermark, logo, ui, blurry, lowres, modern city, deformed",
            False,
        ),
        (
            UI_DIR / "loading_splash_aetheria.png",
            1024,
            576,
            20884,
            "dark fantasy action RPG loading screen art, lone armored oriental warrior with glowing violet shadow monarch aura and radiant greatsword facing a colossal fractured obsidian monolith pulsing with magma and cyan aether cracks, mist-shrouded pine mountains, met1n2 x alone leveling, dramatic volumetric lighting, painterly masterpiece, no text",
            "text, watermark, logo, ui, blurry, lowres, cartoon, deformed",
            False,
        ),
        (
            TEX_DIR / "tex_dirt_albedo.png",
            512,
            512,
            31001,
            "seamless tileable top-down game texture of packed earthy medieval village dirt road with fine pebbles, subtle grass tufts, dry soil cracks, realistic stylized PBR albedo diffuse map, even flat lighting, no shadows, 4k game asset",
            "perspective, horizon, sky, strong shadows, text, watermark, blurry",
            True,
        ),
        (
            TEX_DIR / "tex_plaster_albedo.png",
            512,
            512,
            31002,
            "seamless tileable game texture of weathered warm ivory Korean hanok clay plaster wall with subtle trowel marks, ancient dark timber framing patina, stylized PBR albedo diffuse map, flat even lighting, no shadows",
            "perspective, furniture, window, strong shadows, text, watermark, blurry",
            True,
        ),
        (
            TEX_DIR / "tex_wood_bark_albedo.png",
            512,
            512,
            31003,
            "seamless tileable game texture of ancient dark pine tree bark, deep vertical ridges, subtle moss accents, stylized dark fantasy PBR albedo diffuse map, flat even lighting, no harsh shadows",
            "leaves, sky, horizon, perspective, strong shadows, text, watermark, blurry",
            True,
        ),
    ]

    for i, (out_path, w, h, seed, pos, neg, make_pbr) in enumerate(jobs):
        print(f"[ComfyUI] Generating {out_path.name} ({w}x{h})...", flush=True)
        existing_pid = None
        if i == 0:
            try:
                with urllib.request.urlopen(f"{COMFY_URL}/queue", timeout=10) as qr:
                    qdata = json.loads(qr.read().decode("utf-8"))
                    if qdata.get("queue_running"):
                        existing_pid = qdata["queue_running"][0][1]
                        print(f"  -> Reusing running prompt {existing_pid}", flush=True)
            except Exception:
                pass
        pid = existing_pid if existing_pid else queue_prompt(pos, neg, w, h, seed, steps=20)
        raw = wait_for_image(pid)
        out_path.write_bytes(raw)
        print(f"  -> Saved {out_path} ({len(raw)} bytes)", flush=True)
        if make_pbr:
            stem = out_path.name.replace("_albedo.png", "")
            derive_normal_and_roughness(
                out_path,
                TEX_DIR / f"{stem}_normal.png",
                TEX_DIR / f"{stem}_roughness.png",
            )
            print(f"  -> Derived {stem}_normal.png & {stem}_roughness.png", flush=True)

    print("ALL_COMFY_ASSETS_GENERATED", flush=True)


if __name__ == "__main__":
    main()
