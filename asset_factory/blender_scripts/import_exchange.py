"""Normalize declared CC0 or original scene geometry from supported exchange formats."""
import argparse
import json
from pathlib import Path
import sys

import bpy

parser = argparse.ArgumentParser()
parser.add_argument("--input", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
parser.add_argument("--provenance", type=Path, required=True)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
record = json.loads(args.provenance.read_text())
if record.get("license") not in {"CC0-1.0", "Original-MDFESTICAL"} or not record.get("source"):
    raise ValueError("Provide a CC0 or MDFESTICAL provenance record with a source URL or path.")
source = str(args.input.resolve())
suffix = args.input.suffix.lower()
if suffix == ".blend":
    bpy.ops.wm.open_mainfile(filepath=source, use_scripts=False)
else:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    if suffix in {".glb", ".gltf"}:
        bpy.ops.import_scene.gltf(filepath=source)
    elif suffix == ".obj":
        bpy.ops.wm.obj_import(filepath=source)
    else:
        raise ValueError("Exchange formats: BLEND, GLB, GLTF or OBJ.")
scene = bpy.context.scene
meshes = [node for node in scene.objects if node.type == "MESH"]
if not meshes or any(not node.data.uv_layers for node in meshes if not node.name.endswith("-colonly")):
    raise ValueError("Visual meshes need UVs before export.")
args.output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(args.output.resolve()), export_apply=True, export_animations=True)
args.output.with_suffix(".provenance.json").write_text(json.dumps(record, ensure_ascii=False, indent=2)+"\n")
