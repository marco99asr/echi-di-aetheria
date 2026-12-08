"""
3D Asset Pipeline & Binary glTF 2.0 (.glb) Procedural Mesh Compiler (Driven by Artist3DAgent).
Generates real, standards-compliant binary .glb 3D models with PBR materials and multi-part
3D geometry directly into `game_client/assets/models/` for Godot Engine 4, as well as raw
metadata in `assets_raw/3d/`.
"""
import os
import json
import math
import struct
import hashlib
import logging
from typing import Dict, Any, Optional, List, Tuple

logger = logging.getLogger("Model3DPipeline")


class Model3DPipeline:
    def __init__(self, raw_3d_dir: str = None, client_models_dir: str = None):
        project_root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
        self.raw_3d_dir = raw_3d_dir or os.path.join(project_root, "assets_raw", "3d")
        self.client_models_dir = client_models_dir or os.path.join(project_root, "game_client", "assets", "models")
        os.makedirs(self.raw_3d_dir, exist_ok=True)
        os.makedirs(self.client_models_dir, exist_ok=True)

    @staticmethod
    def detect_3d_archetype(name: str, category: str = "item", prompt_visual: str = "", spec_arch: str = "") -> str:
        if spec_arch and spec_arch in (
            "humanoid_warrior", "quadruped_beast", "crystal_monolith", "weapon_blade", "treasure_chest", "relic_crystal"
        ):
            return spec_arch

        combined = f"{name} {category} {prompt_visual}".lower()
        if any(k in combined for k in ("monolito", "metin", "obelisk", "santuario", "totem", "roccia")):
            return "crystal_monolith"
        if any(k in combined for k in ("segugio", "lupo", "orso", "tigre", "cane", "cavallo", "hound", "wolf", "bear", "tiger", "beast", "quadruped")):
            return "quadruped_beast"
        if category in ("monster", "mob", "boss") or any(k in combined for k in ("guardiano", "orco", "demone", "soldato", "guerriero", "spirito", "sentinella", "re ", "boss", "warrior")):
            return "humanoid_warrior"
        if any(k in combined for k in ("spada", "lama", "pugnale", "arco", "weapon", "sword", "blade", "scimitar")):
            return "weapon_blade"
        if any(k in combined for k in ("forziere", "baule", "chest", "corazza", "scudo", "armor")):
            return "treasure_chest"
        return "relic_crystal"

    def generate_3d_model(
        self,
        asset_id: int,
        asset_name: str,
        prompt_visual: str,
        model_filename: str,
        category: str = "item",
        spec_3d: Optional[Dict[str, Any]] = None
    ) -> str:
        """
        Generates a real binary glTF 2.0 (.glb) 3D model in `game_client/assets/models/<model_filename>`
        and records the 3D generation manifest in `assets_raw/3d/`.
        """
        if not model_filename.endswith(".glb"):
            model_filename = f"{model_filename}.glb"

        client_model_path = os.path.join(self.client_models_dir, model_filename)
        spec_arch = spec_3d.get("archetype", "") if isinstance(spec_3d, dict) else ""
        archetype = self.detect_3d_archetype(asset_name, category, prompt_visual, spec_arch)

        # Derive deterministic unique PBR colors and scale variations
        digest = hashlib.sha256(f"{asset_id}:{asset_name}:{prompt_visual}".encode("utf-8")).digest()
        r = round(0.20 + (digest[0] / 255.0) * 0.75, 3)
        g = round(0.20 + (digest[1] / 255.0) * 0.75, 3)
        b = round(0.20 + (digest[2] / 255.0) * 0.75, 3)

        if isinstance(spec_3d, dict) and isinstance(spec_3d.get("base_color_rgb"), list) and len(spec_3d["base_color_rgb"]) == 3:
            c = spec_3d["base_color_rgb"]
            r = round(max(0.1, min(1.0, float(c[0]) / (255.0 if float(c[0]) > 1.0 else 1.0))), 3)
            g = round(max(0.1, min(1.0, float(c[1]) / (255.0 if float(c[1]) > 1.0 else 1.0))), 3)
            b = round(max(0.1, min(1.0, float(c[2]) / (255.0 if float(c[2]) > 1.0 else 1.0))), 3)

        emissive = [round(r * 0.35, 3), round(g * 0.35, 3), round(b * 0.35, 3)]
        scale_factor = 0.90 + ((digest[3] % 35) / 100.0) # 0.90 .. 1.25

        # Build composite 3D geometry (vertices, normals, indices)
        positions, normals, indices = self._build_archetype_geometry(archetype, scale_factor, digest)

        # Compile and write binary .glb
        glb_bytes = self._compile_glb(
            mesh_name=f"{archetype}_{asset_id}",
            positions=positions,
            normals=normals,
            indices=indices,
            base_color=[r, g, b, 1.0],
            emissive_color=emissive,
            metallic=0.65 if archetype in ("weapon_blade", "humanoid_warrior") else 0.25,
            roughness=0.35 if archetype in ("crystal_monolith", "relic_crystal") else 0.55
        )

        os.makedirs(os.path.dirname(client_model_path), exist_ok=True)
        with open(client_model_path, "wb") as f:
            f.write(glb_bytes)

        # Save metadata in assets_raw/3d/
        meta_path = os.path.join(self.raw_3d_dir, f"{model_filename}.meta.json")
        with open(meta_path, "w", encoding="utf-8") as f:
            json.dump({
                "asset_id": asset_id,
                "asset_name": asset_name,
                "category": category,
                "archetype": archetype,
                "model_file": model_filename,
                "client_path": client_model_path,
                "vertex_count": len(positions),
                "triangle_count": len(indices) // 3,
                "base_color": [r, g, b],
                "prompt": prompt_visual,
                "status": "EXPORTED_GLB_READY"
            }, f, indent=2, ensure_ascii=False)

        logger.info(f"Generated 3D .glb model [{archetype}] -> {client_model_path} ({len(glb_bytes)} bytes)")
        return client_model_path

    def request_3d_generation(self, asset_id: int, asset_name: str, prompt_visual: str, service: str = "trellis") -> str:
        """Backward-compatible wrapper that generates the real .glb file."""
        model_filename = f"prop_{asset_id}.glb"
        return self.generate_3d_model(asset_id, asset_name, prompt_visual, model_filename, category="item")

    # =========================================================================
    # PROCEDURAL 3D GEOMETRY BUILDERS
    # =========================================================================

    @staticmethod
    def _add_box(
        positions: List[Tuple[float, float, float]],
        normals: List[Tuple[float, float, float]],
        indices: List[int],
        cx: float, cy: float, cz: float,
        sx: float, sy: float, sz: float,
        taper_top: float = 1.0
    ):
        """Appends a 3D box (or tapered frustum/obelisk) with 24 vertices and 12 triangles."""
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        tx, tz = hx * taper_top, hz * taper_top

        faces = [
            # Front (+Z)
            ([(-hx, -hy, hz), (hx, -hy, hz), (tx, hy, tz), (-tx, hy, tz)], (0.0, 0.0, 1.0)),
            # Back (-Z)
            ([(hx, -hy, -hz), (-hx, -hy, -hz), (-tx, hy, -tz), (tx, hy, -tz)], (0.0, 0.0, -1.0)),
            # Right (+X)
            ([(hx, -hy, hz), (hx, -hy, -hz), (tx, hy, -tz), (tx, hy, tz)], (1.0, 0.0, 0.0)),
            # Left (-X)
            ([(-hx, -hy, -hz), (-hx, -hy, hz), (-tx, hy, tz), (-tx, hy, -tz)], (-1.0, 0.0, 0.0)),
            # Top (+Y)
            ([(-tx, hy, tz), (tx, hy, tz), (tx, hy, -tz), (-tx, hy, -tz)], (0.0, 1.0, 0.0)),
            # Bottom (-Y)
            ([(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)], (0.0, -1.0, 0.0)),
        ]

        for verts, norm in faces:
            base_idx = len(positions)
            for vx, vy, vz in verts:
                positions.append((cx + vx, cy + vy, cz + vz))
                normals.append(norm)
            indices.extend([base_idx, base_idx + 1, base_idx + 2, base_idx, base_idx + 2, base_idx + 3])

    def _build_archetype_geometry(
        self,
        archetype: str,
        scale: float,
        digest: bytes
    ) -> Tuple[List[Tuple[float, float, float]], List[Tuple[float, float, float]], List[int]]:
        positions: List[Tuple[float, float, float]] = []
        normals: List[Tuple[float, float, float]] = []
        indices: List[int] = []

        s = scale
        proportion_var = 0.85 + (digest[4] % 30) / 100.0

        if archetype == "humanoid_warrior":
            # Legs
            self._add_box(positions, normals, indices, -0.22 * s, 0.45 * s, 0.0, 0.22 * s, 0.90 * s, 0.24 * s)
            self._add_box(positions, normals, indices,  0.22 * s, 0.45 * s, 0.0, 0.22 * s, 0.90 * s, 0.24 * s)
            # Torso (armored chest)
            self._add_box(positions, normals, indices, 0.0, 1.25 * s, 0.0, 0.72 * s * proportion_var, 0.75 * s, 0.42 * s, taper_top=1.15)
            # Shoulder Pauldrons
            self._add_box(positions, normals, indices, -0.52 * s, 1.52 * s, 0.0, 0.28 * s, 0.26 * s, 0.34 * s, taper_top=0.7)
            self._add_box(positions, normals, indices,  0.52 * s, 1.52 * s, 0.0, 0.28 * s, 0.26 * s, 0.34 * s, taper_top=0.7)
            # Arms
            self._add_box(positions, normals, indices, -0.52 * s, 1.15 * s, 0.0, 0.20 * s, 0.55 * s, 0.20 * s)
            self._add_box(positions, normals, indices,  0.52 * s, 1.15 * s, 0.15 * s, 0.20 * s, 0.55 * s, 0.20 * s)
            # Head & Horned Crest
            self._add_box(positions, normals, indices, 0.0, 1.82 * s, 0.0, 0.36 * s, 0.38 * s, 0.36 * s)
            self._add_box(positions, normals, indices, 0.0, 2.08 * s, 0.0, 0.50 * s, 0.14 * s, 0.12 * s, taper_top=1.4)
            # Right-hand Weapon Blade
            self._add_box(positions, normals, indices,  0.52 * s, 1.35 * s, 0.65 * s, 0.08 * s, 0.14 * s, 1.10 * s, taper_top=0.3)

        elif archetype == "quadruped_beast":
            # 4 Legs
            for lx in (-0.28 * s, 0.28 * s):
                for lz in (-0.48 * s, 0.48 * s):
                    self._add_box(positions, normals, indices, lx, 0.35 * s, lz, 0.18 * s, 0.70 * s, 0.18 * s)
            # Beast Body
            self._add_box(positions, normals, indices, 0.0, 0.82 * s, 0.0, 0.68 * s * proportion_var, 0.48 * s, 1.25 * s)
            # Neck & Snarling Head
            self._add_box(positions, normals, indices, 0.0, 1.18 * s, 0.62 * s, 0.46 * s, 0.44 * s, 0.48 * s, taper_top=0.8)
            self._add_box(positions, normals, indices, 0.0, 1.12 * s, 0.95 * s, 0.28 * s, 0.24 * s, 0.32 * s, taper_top=0.6)
            # Ears & Tail
            self._add_box(positions, normals, indices, -0.16 * s, 1.46 * s, 0.58 * s, 0.10 * s, 0.18 * s, 0.10 * s, taper_top=0.2)
            self._add_box(positions, normals, indices,  0.16 * s, 1.46 * s, 0.58 * s, 0.10 * s, 0.18 * s, 0.10 * s, taper_top=0.2)
            self._add_box(positions, normals, indices, 0.0, 0.90 * s, -0.78 * s, 0.14 * s, 0.14 * s, 0.45 * s, taper_top=0.3)

        elif archetype == "crystal_monolith":
            # Base Scorched Pedestal
            self._add_box(positions, normals, indices, 0.0, 0.25 * s, 0.0, 2.2 * s, 0.50 * s, 2.2 * s, taper_top=0.8)
            # Central Obsidian Obelisk
            self._add_box(positions, normals, indices, 0.0, 1.85 * s, 0.0, 1.25 * s * proportion_var, 2.90 * s, 1.25 * s * proportion_var, taper_top=0.45)
            self._add_box(positions, normals, indices, 0.0, 3.55 * s, 0.0, 0.56 * s, 0.55 * s, 0.56 * s, taper_top=0.05)
            # 4 Floating Runic Crystal Shards
            for i in range(4):
                ang = (math.pi * 0.5 * i) + (digest[5] * 0.02)
                fx = math.cos(ang) * 1.15 * s
                fz = math.sin(ang) * 1.15 * s
                fy = (1.1 + (i % 2) * 0.45) * s
                self._add_box(positions, normals, indices, fx, fy, fz, 0.28 * s, 0.75 * s, 0.28 * s, taper_top=0.2)

        elif archetype == "weapon_blade":
            # Pommel & Grip
            self._add_box(positions, normals, indices, 0.0, 0.08 * s, 0.0, 0.14 * s, 0.12 * s, 0.14 * s)
            self._add_box(positions, normals, indices, 0.0, 0.28 * s, 0.0, 0.08 * s, 0.32 * s, 0.08 * s)
            # Crossguard
            self._add_box(positions, normals, indices, 0.0, 0.46 * s, 0.0, 0.48 * s * proportion_var, 0.08 * s, 0.12 * s)
            # Blade & Tip
            self._add_box(positions, normals, indices, 0.0, 1.05 * s, 0.0, 0.16 * s, 1.10 * s, 0.04 * s, taper_top=0.65)
            self._add_box(positions, normals, indices, 0.0, 1.72 * s, 0.0, 0.10 * s, 0.26 * s, 0.03 * s, taper_top=0.05)

        elif archetype == "treasure_chest":
            # Chest Base & Lid
            self._add_box(positions, normals, indices, 0.0, 0.25 * s, 0.0, 0.90 * s, 0.50 * s, 0.60 * s)
            self._add_box(positions, normals, indices, 0.0, 0.58 * s, 0.0, 0.92 * s, 0.22 * s, 0.62 * s, taper_top=0.75)
            # Lock Plate
            self._add_box(positions, normals, indices, 0.0, 0.45 * s, 0.32 * s, 0.18 * s, 0.20 * s, 0.06 * s)

        else: # "relic_crystal"
            # Pedestal + Floating Diamond Relic
            self._add_box(positions, normals, indices, 0.0, 0.12 * s, 0.0, 0.55 * s, 0.24 * s, 0.55 * s, taper_top=0.75)
            self._add_box(positions, normals, indices, 0.0, 0.55 * s, 0.0, 0.42 * s * proportion_var, 0.42 * s, 0.42 * s * proportion_var, taper_top=1.35)
            self._add_box(positions, normals, indices, 0.0, 0.92 * s, 0.0, 0.56 * s * proportion_var, 0.36 * s, 0.56 * s * proportion_var, taper_top=0.1)

        return positions, normals, indices

    @staticmethod
    def _compile_glb(
        mesh_name: str,
        positions: List[Tuple[float, float, float]],
        normals: List[Tuple[float, float, float]],
        indices: List[int],
        base_color: List[float],
        emissive_color: List[float],
        metallic: float = 0.4,
        roughness: float = 0.5
    ) -> bytes:
        """Packs vertex buffers and glTF 2.0 JSON into a single binary .glb file."""
        min_x = min(p[0] for p in positions)
        min_y = min(p[1] for p in positions)
        min_z = min(p[2] for p in positions)
        max_x = max(p[0] for p in positions)
        max_y = max(p[1] for p in positions)
        max_z = max(p[2] for p in positions)

        pos_bytes = bytearray()
        for px, py, pz in positions:
            pos_bytes.extend(struct.pack("<fff", px, py, pz))

        norm_bytes = bytearray()
        for nx, ny, nz in normals:
            norm_bytes.extend(struct.pack("<fff", nx, ny, nz))

        idx_bytes = bytearray()
        for idx in indices:
            idx_bytes.extend(struct.pack("<H", idx))
        while len(idx_bytes) % 4 != 0:
            idx_bytes.append(0)

        pos_offset = 0
        pos_len = len(pos_bytes)
        norm_offset = pos_len
        norm_len = len(norm_bytes)
        idx_offset = norm_offset + norm_len
        idx_len = len(idx_bytes)

        bin_chunk = pos_bytes + norm_bytes + idx_bytes
        while len(bin_chunk) % 4 != 0:
            bin_chunk.append(0)

        gltf_dict = {
            "asset": {"version": "2.0", "generator": "TeamAgent Artist3DAgent GLB Compiler"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"name": mesh_name, "mesh": 0}],
            "materials": [{
                "name": f"mat_{mesh_name}",
                "pbrMetallicRoughness": {
                    "baseColorFactor": base_color,
                    "metallicFactor": metallic,
                    "roughnessFactor": roughness
                },
                "emissiveFactor": emissive_color
            }],
            "meshes": [{
                "name": mesh_name,
                "primitives": [{
                    "attributes": {"POSITION": 0, "NORMAL": 1},
                    "indices": 2,
                    "material": 0,
                    "mode": 4
                }]
            }],
            "accessors": [
                {
                    "bufferView": 0,
                    "componentType": 5126, # FLOAT
                    "count": len(positions),
                    "type": "VEC3",
                    "min": [min_x, min_y, min_z],
                    "max": [max_x, max_y, max_z]
                },
                {
                    "bufferView": 1,
                    "componentType": 5126, # FLOAT
                    "count": len(normals),
                    "type": "VEC3"
                },
                {
                    "bufferView": 2,
                    "componentType": 5123, # UNSIGNED_SHORT
                    "count": len(indices),
                    "type": "SCALAR"
                }
            ],
            "bufferViews": [
                {"buffer": 0, "byteOffset": pos_offset, "byteLength": pos_len, "target": 34962},
                {"buffer": 0, "byteOffset": norm_offset, "byteLength": norm_len, "target": 34962},
                {"buffer": 0, "byteOffset": idx_offset, "byteLength": len(indices) * 2, "target": 34963}
            ],
            "buffers": [{"byteLength": len(bin_chunk)}]
        }

        json_bytes = json.dumps(gltf_dict, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunk)
        header = struct.pack("<III", 0x46546C67, 2, total_len)
        json_header = struct.pack("<II", len(json_bytes), 0x4E4F534A)
        bin_header = struct.pack("<II", len(bin_chunk), 0x004E4942)

        return header + json_header + json_bytes + bin_header + bytes(bin_chunk)
