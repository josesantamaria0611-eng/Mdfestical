"""Hoja de poses de la cartógrafa: importa el GLB y renderiza clips y vistas con Cycles (CPU).
Uso: blender --background --python asset_factory/review/pose_sheet.py -- --glb ruta.glb --out carpeta [--clips walk:0,0.25 swim:0.5] [--views front,side,back]
"""
import argparse, math, sys
from pathlib import Path
import bpy
from mathutils import Vector

p = argparse.ArgumentParser()
p.add_argument("--glb", type=Path, required=True)
p.add_argument("--out", type=Path, required=True)
p.add_argument("--clips", nargs="*", default=["idle:0"])
p.add_argument("--views", default="side")
p.add_argument("--size", type=int, default=420)
p.add_argument("--focus", default="0,0,0.9")
p.add_argument("--distance", type=float, default=3.4)
a = p.parse_args(sys.argv[sys.argv.index("--") + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(a.glb))
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.cycles.device = "CPU"
scene.render.resolution_x = scene.render.resolution_y = a.size
scene.render.film_transparent = False
world = bpy.data.worlds.new("w"); scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (.55, .68, .72, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.3
sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
sun.data.energy = 3.2
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
scene.collection.objects.link(sun)
bpy.ops.mesh.primitive_plane_add(size=6)
floor = bpy.context.object
m = bpy.data.materials.new("suelo"); m.diffuse_color = (.6, .55, .45, 1)
floor.data.materials.append(m)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.lens = 50
scene.collection.objects.link(cam); scene.camera = cam
rig = next(o for o in scene.objects if o.type == "ARMATURE")
focus = Vector(tuple(float(v) for v in a.focus.split(",")))
# glTF importa el frente del personaje hacia -Y de Blender.
views = {"front": (0, -1, .08), "side": (1, 0, .05), "back": (0, 1, .1), "three": (.8, -.8, .25), "top": (.2, -.3, 1)}
a.out.mkdir(parents=True, exist_ok=True)
for entry in a.clips:
    clip, _, phases = entry.partition(":")
    action = bpy.data.actions.get(clip)
    if action is None:
        print("sin clip", clip); continue
    rig.animation_data_create(); rig.animation_data.action = action
    for track in list(rig.animation_data.nla_tracks):
        track.mute = True
    start, end = action.frame_range
    for phase in (float(x) for x in (phases or "0").split(",")):
        scene.frame_set(int(round(start + (end - start) * phase)))
        for view in a.views.split(","):
            d = Vector(views[view]).normalized()
            cam.location = focus + d * a.distance
            cam.rotation_euler = (focus - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = str(a.out / f"{clip}_{phase:.2f}_{view}.png")
            bpy.ops.render.render(write_still=True)
