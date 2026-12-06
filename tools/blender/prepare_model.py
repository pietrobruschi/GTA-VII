"""Optimize a licensed source model and export self-contained desktop GLBs.

Run with Blender, not system Python:
  blender --background --python tools/blender/prepare_model.py -- \
    --source assets_source/raw/<source>.blend --role tree \
    --asset-id <provider-id> --target-height 7.0

Textures are resized to at most 1024px and packed into GLB. Processing is CPU-only.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys
import re

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]


def digest(path: Path) -> str:
    return hashlib.file_digest(path.open("rb"), "sha256").hexdigest()


def triangles(objects) -> int:
    total = 0
    for obj in objects:
        obj.data.calc_loop_triangles()
        total += len(obj.data.loop_triangles)
    return total


def bounds(objects):
    points = [obj.matrix_world @ Vector(corner) for obj in objects for corner in obj.bound_box]
    low = Vector([min(p[axis] for p in points) for axis in range(3)])
    high = Vector([max(p[axis] for p in points) for axis in range(3)])
    return low, high


def load_source(path: Path) -> None:
    if path.suffix.lower() == ".blend":
        bpy.ops.wm.open_mainfile(filepath=str(path))
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if path.suffix.lower() in {".gltf", ".glb"}:
            bpy.ops.import_scene.gltf(filepath=str(path))
        elif path.suffix.lower() == ".obj":
            bpy.ops.wm.obj_import(filepath=str(path))
        elif path.suffix.lower() == ".fbx":
            bpy.ops.import_scene.fbx(filepath=str(path))
        else:
            raise ValueError(f"Unsupported model source format: {path.suffix}")


def image_from_socket(socket, visited=None):
    visited = set() if visited is None else visited
    if socket is None or not socket.is_linked:
        return None
    for link in socket.links:
        node = link.from_node
        if node in visited:
            continue
        visited.add(node)
        if node.type == "TEX_IMAGE" and node.image:
            return node.image
        for source in node.inputs:
            result = image_from_socket(source, visited)
            if result is not None:
                return result
    return None


def principled(material):
    if not material or not material.use_nodes:
        return None
    return next((n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)


def bake_complex_sources(objects, maximum):
    """Bake composed source base-color/opacity into the exported primary UV set.

    Foliage often mixes a bark atlas, green tint, vertex attributes and masks;
    copying its first image destroys that composition. CPU emission baking
    preserves the composed color without baking illumination into albedo.
    """
    materials = {m for obj in objects for m in obj.data.materials if m}
    complex_graph = any(principled(m) and principled(m).inputs["Base Color"].is_linked
                        and principled(m).inputs["Base Color"].links[0].from_node.type not in {"TEX_IMAGE", "REROUTE"}
                        for m in materials)
    if not complex_graph:
        return []
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.render.bake.margin = 8
    scene.render.bake.use_clear = True
    for obj in objects:
        if obj.data.uv_layers:
            obj.data.uv_layers.active_index = 0
            obj.data.uv_layers[0].active_render = True
    saved = []
    for material in materials:
        shader = principled(material)
        if shader is None:
            continue
        nodes, links = material.node_tree.nodes, material.node_tree.links
        output = next(n for n in nodes if n.type == "OUTPUT_MATERIAL")
        original = [(link.from_socket, link.to_socket) for link in list(links) if link.to_node == output and link.to_socket.name == "Surface"]
        emit = nodes.new("ShaderNodeEmission")
        links.new(emit.outputs[0], output.inputs["Surface"])
        target = nodes.new("ShaderNodeTexImage")
        saved.append((material, shader, output, emit, target, original))
    select_only(objects)
    for channel, socket_name in (("base", "Base Color"), ("alpha", "Alpha")):
        for material, shader, output, emit, target, original in saved:
            image = bpy.data.images.new(material.name + f"_{channel}_baked", width=maximum, height=maximum, alpha=False)
            image.colorspace_settings.name = "sRGB" if channel == "base" else "Non-Color"
            target.image = image
            material.node_tree.nodes.active = target
            color = emit.inputs["Color"]
            for link in list(color.links):
                material.node_tree.links.remove(link)
            source = shader.inputs[socket_name]
            if source.is_linked:
                material.node_tree.links.new(source.links[0].from_socket, color)
            elif channel == "base":
                color.default_value = source.default_value
            else:
                color.default_value = (source.default_value,) * 3 + (1.0,)
            if channel == "base" or source.is_linked:
                material[f"_gta_baked_{channel}"] = image.name
        bpy.ops.object.bake(type="EMIT")
    names = []
    for material, shader, output, emit, target, original in saved:
        material.node_tree.nodes.remove(emit)
        material.node_tree.nodes.remove(target)
        for source, destination in original:
            material.node_tree.links.new(source, destination)
        names.append(material.name)
    return names


def standardize_material(material, image_info):
    """Preserve source image assignments in an explicit glTF-compatible PBR graph."""
    node = principled(material)
    old_nodes = list(material.node_tree.nodes) if material.use_nodes else []
    images = [n.image for n in old_nodes if n.type == "TEX_IMAGE" and n.image]
    slots = {}
    for socket_name in ("Base Color", "Roughness", "Metallic", "Normal", "Alpha"):
        slots[socket_name] = image_from_socket(node.inputs.get(socket_name)) if node else None
    patterns = {"Base Color": ("diff", "albedo", "basecolor", "base_color", "color"),
                "Roughness": ("rough",), "Metallic": ("metal",),
                "Normal": ("nor_gl", "normalgl", "normal_gl", "normal", "nor_"),
                "Alpha": ("opacity", "alpha", "mask")}
    # A linked Mix node may expose its mask before its actual color image.
    # Prefer semantic source maps, scoped by the material's image-name tokens.
    context = set(re.findall(r"[a-z]+", material.name.lower() + " " + " ".join(im.name.lower() for im in images)))
    for slot, keys in patterns.items():
        if slot == "Alpha" and slots[slot] is None:
            # Opaque bark must not inherit an unrelated foliage mask.
            continue
        candidates = [im for im in bpy.data.images if any(key in im.name.lower() for key in keys)]
        if candidates:
            candidates.sort(key=lambda im: (len(context.intersection(re.findall(r"[a-z]+", im.name.lower()))), im in images), reverse=True)
            slots[slot] = candidates[0]
    if material.get("_gta_baked_base"):
        slots["Base Color"] = bpy.data.images[material["_gta_baked_base"]]
    if material.get("_gta_baked_alpha"):
        slots["Alpha"] = bpy.data.images[material["_gta_baked_alpha"]]
    base = tuple(node.inputs["Base Color"].default_value) if node else tuple(material.diffuse_color)
    rough = float(node.inputs["Roughness"].default_value) if node else float(material.roughness)
    metal = float(node.inputs["Metallic"].default_value) if node else float(material.metallic)
    # Source alpha can reuse the base-color image; preserve its actual channel.
    alpha = float(node.inputs["Alpha"].default_value) if node else 1.0
    material.use_nodes = True
    material.node_tree.nodes.clear()
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    output = nodes.new("ShaderNodeOutputMaterial")
    shader = nodes.new("ShaderNodeBsdfPrincipled")
    shader.inputs["Base Color"].default_value = base
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Alpha"].default_value = alpha
    links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    for slot, image in slots.items():
        if image is None:
            continue
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = image
        if slot == "Normal":
            image.colorspace_settings.name = "Non-Color"
            normal = nodes.new("ShaderNodeNormalMap")
            links.new(tex.outputs["Color"], normal.inputs["Color"])
            links.new(normal.outputs["Normal"], shader.inputs["Normal"])
        elif slot == "Alpha":
            channel = "Alpha" if image == slots["Base Color"] and image.channels == 4 else "Color"
            links.new(tex.outputs[channel], shader.inputs[slot])
        else:
            if slot in {"Roughness", "Metallic"}:
                image.colorspace_settings.name = "Non-Color"
            links.new(tex.outputs["Color"], shader.inputs[slot])
    has_alpha = slots["Alpha"] is not None or alpha < 0.999
    if has_alpha:
        # glTF exporter writes MASK for alpha threshold. No full-blend foliage.
        if hasattr(material, "surface_render_method"):
            material.surface_render_method = "DITHERED"
        if hasattr(material, "alpha_threshold"):
            material.alpha_threshold = 0.5
        material["gltf_alpha_mode"] = "MASK"
    material.use_backface_culling = False
    image_info[material.name] = {slot: image.name if image else None for slot, image in slots.items()}


def resize_images(objects, output: Path, maximum: int):
    images = set()
    for obj in objects:
        for material in obj.data.materials:
            if material and material.use_nodes:
                images.update(node.image for node in material.node_tree.nodes if node.type == "TEX_IMAGE" and node.image)
    info = []
    output.mkdir(parents=True, exist_ok=True)
    for index, image in enumerate(sorted(images, key=lambda i: i.name)):
        if image.source not in {"FILE", "GENERATED"}:
            raise ValueError(f"Unsupported image source {image.name}: {image.source}")
        if image.packed_file is not None:
            image.unpack(method="REMOVE")
        width, height = image.size[:]
        if width <= 0 or height <= 0:
            raise ValueError(f"Missing/unreadable texture: {image.name}: {image.filepath}")
        before = [width, height]
        if max(width, height) > maximum:
            factor = maximum / max(width, height)
            image.scale(max(1, round(width * factor)), max(1, round(height * factor)))
        # PNG is deterministic and preserves leaf masks; exporter embeds every image.
        filename = output / f"{index:02d}_{Path(image.name).stem}.png"
        image.file_format = "PNG"
        image.filepath_raw = str(filename)
        image.save()
        image.pack()
        info.append({"name": image.name, "source_dimensions": before,
                     "output_dimensions": list(image.size[:]), "packed": True,
                     "colorspace": image.colorspace_settings.name})
    return info


def select_only(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.hide_set(False)
        obj.hide_viewport = False
        obj.hide_render = False
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def decimate(objects, target):
    count = triangles(objects)
    if count <= target:
        return
    ratio = max(0.005, min(1.0, target / count))
    for obj in objects:
        if len(obj.data.polygons) < 20:
            continue
        bpy.context.view_layer.objects.active = obj
        modifier = obj.modifiers.new("DesktopLODBudget", "DECIMATE")
        modifier.ratio = ratio
        modifier.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=modifier.name)


def export_glb(objects, output: Path):
    select_only(objects)
    bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_texcoords=True,
                              export_normals=True, export_tangents=True, export_materials="EXPORT",
                              export_image_format="AUTO", export_animations=False,
                              export_cameras=False, export_lights=False, export_extras=False)
    # Blender 4.2+ uses dithered surface settings for alpha. Its exporter may
    # emit BLEND; these secondary foliage/prop assets use a deterministic mask.
    payload = output.read_bytes()
    cursor = 12
    chunks = []
    while cursor < len(payload):
        size, kind = struct.unpack_from("<I4s", payload, cursor)
        cursor += 8
        chunk = payload[cursor:cursor + size]
        cursor += size
        if kind == b"JSON":
            data = json.loads(chunk.rstrip(b" \x00"))
            for material in data.get("materials", []):
                if material.get("alphaMode") == "BLEND":
                    material["alphaMode"] = "MASK"
                    material["alphaCutoff"] = 0.5
            chunk = json.dumps(data, separators=(",", ":")).encode()
            chunk += b" " * ((-len(chunk)) % 4)
        chunks.append(struct.pack("<I4s", len(chunk), kind) + chunk)
    body = b"".join(chunks)
    output.write_bytes(struct.pack("<4sII", b"glTF", 2, len(body) + 12) + body)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--role", choices=("tree", "urban_prop"), required=True)
    parser.add_argument("--asset-id", required=True)
    parser.add_argument("--target-height", type=float)
    parser.add_argument("--texture-max", type=int, default=1024)
    parser.add_argument("--target-triangles", type=int)
    parser.add_argument("--lod-triangles", type=int)
    parser.add_argument("--output-dir", type=Path, default=ROOT / "game" / "assets" / "models")
    parser.add_argument("--report", type=Path, default=ROOT / "assets_source" / "model_processing.json")
    parser.add_argument("--inspect-only", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    source = args.source.resolve()
    load_source(source)
    if args.inspect_only:
        objects_report = [{"name": obj.name, "type": obj.type, "hidden": obj.hide_render,
                           "polygons": len(obj.data.polygons) if obj.type == "MESH" else None,
                           "modifiers": [[m.name, m.type] for m in obj.modifiers],
                           "particles": [{"name": p.name, "count": p.settings.count, "render_type": p.settings.render_type,
                                          "instance": p.settings.instance_object.name if p.settings.instance_object else None}
                                         for p in obj.particle_systems]}
                          for obj in bpy.context.scene.objects]
        results = []
        for material in bpy.data.materials:
            if not material.use_nodes:
                continue
            nodes = []
            for node in material.node_tree.nodes:
                inputs = {}
                for socket in node.inputs:
                    value = getattr(socket, "default_value", None)
                    if value is not None:
                        try:
                            inputs[socket.name] = list(value)
                        except TypeError:
                            inputs[socket.name] = value if isinstance(value, (str, int, float, bool)) else str(value)
                nodes.append({"name": node.name, "type": node.type, "image": node.image.name if node.type == "TEX_IMAGE" and node.image else None, "inputs": inputs})
            results.append({"material": material.name, "nodes": nodes, "links": [[link.from_node.name, link.from_socket.name, link.to_node.name, link.to_socket.name] for link in material.node_tree.links]})
        output = ROOT / "assets_source/blender_work/source_inspection.json"
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(json.dumps(results, indent=2))
        output.with_name("source_objects.json").write_text(json.dumps(objects_report, indent=2))
        print("Source inspection written:", output)
        return
    for dependency in sorted((source.parent / "textures").glob("*")):
        if dependency.suffix.lower() in {".png", ".jpg", ".jpeg", ".exr"}:
            bpy.data.images.load(str(dependency), check_existing=True)
    objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH" and not obj.hide_render]
    if not objects:
        raise ValueError("Source scene has no visible mesh objects")
    available_variants = len(objects)
    if args.role == "tree" and len(objects) > 1:
        # This source packs three independent variants side by side. Export
        # one whole sapling, with enough geometry to retain its fine needles.
        objects = [max(objects, key=lambda obj: bounds([obj])[1].z - bounds([obj])[0].z)]
    baked = bake_complex_sources(objects, args.texture_max)
    original_count = triangles(objects)
    original_objects = len(objects)
    # Make meshes single-user before destructive cleanup.
    select_only(objects)
    bpy.ops.object.make_single_user(type="SELECTED_OBJECTS", object=True, obdata=True, material=True)
    for obj in objects:
        transform = obj.matrix_world.copy()
        obj.parent = None
        obj.matrix_world = transform
    select_only(objects)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    low, high = bounds(objects)
    source_dimensions = list(high - low)
    source_height = max(0.001, high.z - low.z)
    factor = args.target_height / source_height if args.target_height else 1.0
    origin = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    for obj in objects:
        obj.location = (obj.location - origin) * factor
        obj.scale *= factor
    select_only(objects)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    materials = {m for obj in objects for m in obj.data.materials if m}
    material_slots = {}
    for material in materials:
        standardize_material(material, material_slots)
    work = ROOT / "assets_source" / "blender_work" / args.role
    image_info = resize_images(objects, work, args.texture_max)
    target = args.target_triangles or (60000 if args.role == "tree" else 15000)
    lod_target = args.lod_triangles or (12000 if args.role == "tree" else 3000)
    decimate(objects, target)
    low, high = bounds(objects)
    output_dir = args.output_dir.resolve()
    output_dir.mkdir(parents=True, exist_ok=True)
    output = output_dir / f"{args.role}.glb"
    export_glb(objects, output)
    full_count = triangles(objects)
    decimate(objects, lod_target)
    lod_image_info = resize_images(objects, work / "lod1", min(args.texture_max, 512))
    lod_output = output_dir / f"{args.role}_lod1.glb"
    export_glb(objects, lod_output)
    entry = {"role": args.role, "source_asset_id": args.asset_id,
             "source_path": str(source.relative_to(ROOT)) if source.is_relative_to(ROOT) else str(source), "source_sha256": digest(source),
             "blender_version": bpy.app.version_string, "original_triangles": original_count,
             "original_objects": original_objects, "available_source_variants": available_variants, "source_dimensions_blender_xyz_m": source_dimensions,
             "scale_applied": factor, "output_dimensions_godot_xyz_m": [high.x-low.x, high.z-low.z, high.y-low.y],
             "feet_origin": True, "forward_axis": "-Z in Godot", "texture_max": args.texture_max,
             "images": image_info, "lod1_images": lod_image_info, "lod1_texture_max": min(args.texture_max, 512), "material_slots": material_slots, "cpu_baked_materials": baked,
             "modifications": ["Removed non-mesh scene content", "Applied world transform and metre scale",
                               "Centered horizontal bounds and set feet at ground", "Standardized glTF metallic-roughness materials",
                               "Resized/embedded textures", "CPU decimation for two explicit LODs"],
             "outputs": [{"path": str(output.relative_to(ROOT)) if output.is_relative_to(ROOT) else str(output), "triangles": full_count,
                          "size": output.stat().st_size, "sha256": digest(output)},
                         {"path": str(lod_output.relative_to(ROOT)) if lod_output.is_relative_to(ROOT) else str(lod_output), "triangles": triangles(objects),
                          "size": lod_output.stat().st_size, "sha256": digest(lod_output)}]}
    report = args.report.resolve()
    data = json.loads(report.read_text()) if report.exists() else {"version": 1, "models": []}
    data["models"] = [row for row in data["models"] if row["role"] != args.role] + [entry]
    report.parent.mkdir(parents=True, exist_ok=True)
    report.write_text(json.dumps(data, indent=2) + "\n")
    print("MODEL_PROCESSED " + json.dumps(entry["outputs"]))


if __name__ == "__main__":
    main()
