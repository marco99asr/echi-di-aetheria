"""Generate upgraded sculpted PBR .glb 3D assets for Aetheria map objects (Metin Monoliths, Imperial Chest, Mana Potion)."""
from __future__ import annotations

import json
import math
import struct
from pathlib import Path

MODELS_DIR = Path(__file__).resolve().parent.parent / "game_client" / "assets" / "models"


class MeshBuilder:
    def __init__(self) -> None:
        self.primitives: list[dict] = []

    def add_prim(self, verts: list[tuple[float, float, float]], indices: list[int], color: tuple[float, float, float, float],
                 metallic: float = 0.2, roughness: float = 0.6, emissive: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> None:
        # Compute flat-shaded per-triangle vertices for crisp faceted low-poly AAA look
        pos: list[float] = []
        nrm: list[float] = []
        idx: list[int] = []
        for t in range(0, len(indices), 3):
            a, b, c = verts[indices[t]], verts[indices[t + 1]], verts[indices[t + 2]]
            ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
            vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
            nx = uy * vz - uz * vy
            ny = uz * vx - ux * vz
            nz = ux * vy - uy * vx
            ln = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
            nx, ny, nz = nx / ln, ny / ln, nz / ln
            base = len(pos) // 3
            for p in (a, b, c):
                pos.extend(p)
                nrm.extend((nx, ny, nz))
            idx.extend((base, base + 1, base + 2))
        self.primitives.append({
            "pos": pos, "nrm": nrm, "idx": idx,
            "color": color, "metallic": metallic, "roughness": roughness, "emissive": emissive,
        })

    def add_box(self, cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, color, metallic=0.2, roughness=0.6, emissive=(0.0, 0.0, 0.0)) -> None:
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        v = [
            (cx - hx, cy - hy, cz - hz), (cx + hx, cy - hy, cz - hz),
            (cx + hx, cy + hy, cz - hz), (cx - hx, cy + hy, cz - hz),
            (cx - hx, cy - hy, cz + hz), (cx + hx, cy - hy, cz + hz),
            (cx + hx, cy + hy, cz + hz), (cx - hx, cy + hy, cz + hz),
        ]
        inds = [
            0, 2, 1, 0, 3, 2,  # back
            4, 5, 6, 4, 6, 7,  # front
            0, 4, 7, 0, 7, 3,  # left
            1, 2, 6, 1, 6, 5,  # right
            3, 7, 6, 3, 6, 2,  # top
            0, 1, 5, 0, 5, 4,  # bottom
        ]
        self.add_prim(v, inds, color, metallic, roughness, emissive)

    def add_crystal(self, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, segs: int,
                    color, metallic=0.2, roughness=0.5, emissive=(0.0, 0.0, 0.0), jitter: float = 0.0, seed: int = 1) -> None:
        verts: list[tuple[float, float, float]] = [(cx, cy + ry, cz), (cx, cy - ry * 0.65, cz)]
        for ring_y, ring_s in ((ry * 0.32, 0.88), (-ry * 0.12, 1.0)):
            for i in range(segs):
                ang = (i / segs) * math.tau
                j = 1.0 + jitter * math.sin(i * 3.7 + seed * 2.1 + ring_y * 4.0)
                verts.append((cx + math.cos(ang) * rx * ring_s * j, cy + ring_y, cz + math.sin(ang) * rz * ring_s * j))
        inds: list[int] = []
        r1 = 2
        r2 = 2 + segs
        for i in range(segs):
            ni = (i + 1) % segs
            inds.extend((0, r1 + ni, r1 + i))
            inds.extend((r1 + i, r1 + ni, r2 + ni, r1 + i, r2 + ni, r2 + i))
            inds.extend((1, r2 + i, r2 + ni))
        self.add_prim(verts, inds, color, metallic, roughness, emissive)

    def export_glb(self, out_path: Path) -> None:
        bin_chunks = bytearray()
        buffer_views = []
        accessors = []
        materials = []
        gltf_prims = []

        def add_view(raw: bytes, target: int) -> int:
            while len(bin_chunks) % 4 != 0:
                bin_chunks.append(0)
            offset = len(bin_chunks)
            bin_chunks.extend(raw)
            idx = len(buffer_views)
            buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(raw), "target": target})
            return idx

        for pi, pr in enumerate(self.primitives):
            pos_raw = struct.pack(f"<{len(pr['pos'])}f", *pr["pos"])
            nrm_raw = struct.pack(f"<{len(pr['nrm'])}f", *pr["nrm"])
            idx_raw = struct.pack(f"<{len(pr['idx'])}H", *pr["idx"])

            pv = add_view(pos_raw, 34962)
            nv = add_view(nrm_raw, 34962)
            iv = add_view(idx_raw, 34963)

            xs, ys, zs = pr["pos"][0::3], pr["pos"][1::3], pr["pos"][2::3]
            pos_acc = len(accessors)
            accessors.append({
                "bufferView": pv, "componentType": 5126, "count": len(xs), "type": "VEC3",
                "min": [min(xs), min(ys), min(zs)], "max": [max(xs), max(ys), max(zs)],
            })
            nrm_acc = len(accessors)
            accessors.append({"bufferView": nv, "componentType": 5126, "count": len(xs), "type": "VEC3"})
            idx_acc = len(accessors)
            accessors.append({"bufferView": iv, "componentType": 5123, "count": len(pr["idx"]), "type": "SCALAR"})

            mat_idx = len(materials)
            materials.append({
                "name": f"mat_{pi}",
                "pbrMetallicRoughness": {
                    "baseColorFactor": list(pr["color"]),
                    "metallicFactor": pr["metallic"],
                    "roughnessFactor": pr["roughness"],
                },
                "emissiveFactor": list(pr["emissive"]),
            })
            gltf_prims.append({"attributes": {"POSITION": pos_acc, "NORMAL": nrm_acc}, "indices": idx_acc, "material": mat_idx})

        while len(bin_chunks) % 4 != 0:
            bin_chunks.append(0)

        gltf = {
            "asset": {"version": "2.0", "generator": "Aetheria-Procedural-GLB"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"mesh": 0, "name": out_path.stem}],
            "meshes": [{"primitives": gltf_prims}],
            "materials": materials,
            "accessors": accessors,
            "bufferViews": buffer_views,
            "buffers": [{"byteLength": len(bin_chunks)}],
        }
        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunks)
        header = struct.pack("<III", 0x46546C67, 2, total_len)
        json_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
        bin_chunk = struct.pack("<II", len(bin_chunks), 0x004E4942) + bytes(bin_chunks)
        out_path.write_bytes(header + json_chunk + bin_chunk)


def build_monoliths() -> None:
    specs = [
        ("metin_stone_8001.glb", (1.0, 0.34, 0.08), (0.95, 0.42, 0.12), 11),
        ("metin_stone_8002.glb", (0.20, 0.82, 1.0), (0.22, 0.85, 1.0), 22),
        ("metin_stone_8003.glb", (0.68, 0.24, 1.0), (0.72, 0.28, 1.0), 33),
    ]
    for fname, core_col, emit_col, seed in specs:
        mb = MeshBuilder()
        # Sculpted obsidian crater base + central jagged monolith + glowing Aether core + 4 orbiting shards
        mb.add_crystal(0.0, 0.35, 0.0, 1.15, 0.55, 1.15, 9, (0.11, 0.10, 0.13, 1.0), 0.25, 0.82, jitter=0.18, seed=seed)
        mb.add_crystal(0.0, 1.45, 0.0, 0.88, 1.65, 0.82, 8, (0.09, 0.08, 0.12, 1.0), 0.32, 0.72, jitter=0.22, seed=seed + 5)
        mb.add_crystal(0.0, 1.55, 0.0, 0.52, 1.32, 0.52, 6, (*core_col, 1.0), 0.15, 0.22, emissive=emit_col)
        for i in range(4):
            ang = i * (math.tau / 4.0) + 0.4
            mb.add_crystal(math.cos(ang) * 1.18, 1.35 + (i % 2) * 0.45, math.sin(ang) * 1.18,
                           0.20, 0.48, 0.18, 5, (*core_col, 1.0), 0.2, 0.25, emissive=emit_col, jitter=0.12, seed=seed + i)
        out = MODELS_DIR / fname
        mb.export_glb(out)
        print(f"Upgraded {out.name}: {out.stat().st_size} bytes")


def build_chest() -> None:
    mb = MeshBuilder()
    wood = (0.28, 0.14, 0.08, 1.0)
    gold = (0.94, 0.76, 0.24, 1.0)
    glow = (0.26, 0.86, 1.0, 1.0)
    mb.add_box(0.0, 0.30, 0.0, 1.05, 0.56, 0.68, wood, 0.1, 0.72)
    mb.add_box(0.0, 0.66, 0.0, 1.08, 0.24, 0.70, wood, 0.1, 0.68)
    mb.add_box(0.0, 0.56, 0.0, 1.10, 0.06, 0.72, glow, 0.2, 0.2, emissive=(0.24, 0.84, 1.0))
    for sx in (-0.42, 0.0, 0.42):
        mb.add_box(sx, 0.44, 0.0, 0.10, 0.72, 0.74, gold, 0.9, 0.22, emissive=(0.22, 0.16, 0.04))
    mb.add_box(0.0, 0.52, 0.37, 0.18, 0.22, 0.08, gold, 0.92, 0.20)
    out = MODELS_DIR / "chest_metin.glb"
    mb.export_glb(out)
    print(f"Upgraded {out.name}: {out.stat().st_size} bytes")


def build_potion() -> None:
    mb = MeshBuilder()
    mb.add_crystal(0.0, 0.34, 0.0, 0.26, 0.30, 0.26, 10, (0.14, 0.64, 1.0, 1.0), 0.15, 0.14, emissive=(0.18, 0.72, 1.0))
    mb.add_box(0.0, 0.62, 0.0, 0.14, 0.16, 0.14, (0.72, 0.88, 1.0, 1.0), 0.1, 0.12)
    mb.add_box(0.0, 0.73, 0.0, 0.16, 0.08, 0.16, (0.48, 0.28, 0.14, 1.0), 0.05, 0.82)
    out = MODELS_DIR / "blue_potion.glb"
    mb.export_glb(out)
    print(f"Upgraded {out.name}: {out.stat().st_size} bytes")


if __name__ == "__main__":
    build_monoliths()
    build_chest()
    build_potion()
