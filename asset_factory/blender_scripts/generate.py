"""Generate original R01 meshes and optional five-view review renders."""
import argparse
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

parser = argparse.ArgumentParser()
parser.add_argument("--output", type=Path, required=True)
parser.add_argument("--seed", type=int, default=41)
parser.add_argument("--previews", type=Path)
options = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
options.output.mkdir(parents=True, exist_ok=True)
randomizer = random.Random(options.seed)


def material(name, color):
    result = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    result.use_nodes = True
    result.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color, 1)
    result.diffuse_color = (*color, 1)
    return result


def mesh(name, vertices, faces, surface):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    uv = data.uv_layers.new()
    for polygon in data.polygons:
        normal_axis = max(range(3), key=lambda axis: abs(polygon.normal[axis]))
        axes = [axis for axis in range(3) if axis != normal_axis]
        for loop in polygon.loop_indices:
            vertex = data.vertices[data.loops[loop].vertex_index].co
            uv.data[loop].uv = (vertex[axes[0]], vertex[axes[1]])
    node = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(node)
    node.data.materials.append(surface)
    return node


def branch(name, centers, radii, sides, surface):
    vertices = []
    for center, radius in zip(centers, radii):
        for side in range(sides):
            angle = math.tau * side / sides
            vertices.append((center[0] + radius * math.cos(angle), center[1] + radius * math.sin(angle), center[2]))
    faces = [tuple(reversed(range(sides)))]
    for row in range(len(centers) - 1):
        for side in range(sides):
            a = row * sides + side
            b = row * sides + (side + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(range(len(vertices) - sides, len(vertices))))
    return mesh(name, vertices, faces, surface)


def palm():
    bark = material("Corteza salina", (.29, .17, .08))
    leaves = [material("Fronda %d" % i, (.10 + i * .025, .30 + i * .055, .12)) for i in range(3)]
    branch("Tronco curvo", [(i*i*.004, 0, i*.27) for i in range(16)], [.24 - i*.009 + .022*(i%2) for i in range(16)], 10, bark)
    for index in range(10):
        angle = index * 2.39996
        length = randomizer.uniform(1.55, 2.7)
        vertices = []
        for step in range(13):
            t = step / 12
            width = .31 * math.sin(math.pi * (.025 + .95 * t)) * (1 if step % 2 else .52)
            for lateral in (-width, 0, width):
                vertices.append((.9 + math.cos(angle)*t*length - math.sin(angle)*lateral,
                                 math.sin(angle)*t*length + math.cos(angle)*lateral,
                                 4.04 + 2.6*t - 3.3*t*t - abs(lateral)*.36))
        faces = [(i, i+3, i+4, i+1) for i in range(35) if i%3 != 2]
        leaf = mesh("Fronda dentada", vertices, faces, leaves[index%3])
        modifier = leaf.modifiers.new("Espesor", "SOLIDIFY")
        modifier.thickness = .018


def coral():
    for i in range(13):
        angle = i*2.39996
        length = randomizer.uniform(.4, 1.4)
        flare = randomizer.uniform(.3, .95)
        surface = material("Pólipo %d" % (i%3), (.49 + .13*(i%3), .14 + .035*(i%3), .24))
        branch("Colonia ramificada", [(math.cos(angle)*flare*t*t, math.sin(angle)*flare*t*t, length*t)
                                     for t in (0, .35, .65, .85, 1)],
               [.14, .12, .095, .073, .045], 7, surface)


def plank():
    for i in range(5):
        surface = material("Cedro %d" % i, (.29 + .027*i, .14 + .016*i, .062 + .007*i))
        x = (i-2)*.393
        outline = [(-.18, -.92), (.16, -.96), (.19, -.87), (.186, .87),
                   (.14, .96), (-.165, .94), (-.19, .85), (-.188, -.84)]
        vertices = [(x+u, v, z) for z in (-.125, .125) for u, v in outline]
        faces = [tuple(reversed(range(8))), tuple(range(8,16))]
        faces += [(j,(j+1)%8,(j+1)%8+8,j+8) for j in range(8)]
        beam = mesh("Tablón biselado", vertices, faces, surface)
        bevel = beam.modifiers.new("Cantos gastados", "BEVEL")
        bevel.width = .038
        bevel.segments = 2


def explorer():
    coat = material("Abrigo de mareas", (.055, .24, .23))
    boots = material("Cuero encerado", (.085, .046, .029))
    scarf = material("Pañuelo azafrán", (.83, .36, .075))
    skin = material("Rostro", (.42, .23, .14))
    body = branch("Abrigo", [(0,0,z) for z in (.73,.9,1.2,1.4,1.49)],
                  [.29,.26,.275,.34,.18], 12, coat)
    body.scale.y = .62
    for side in (-1, 1):
        branch("Bota", [(side*.145,-.06,.02),(side*.14,-.05,.16),(side*.15,0,.38),
                        (side*.15,0,.77)], [.11,.115,.086,.133], 10, boots)
        branch("Manga", [(side*.39,0,.89),(side*.40,0,1.06),(side*.35,0,1.33),
                         (side*.29,0,1.42)], [.076,.088,.104,.125], 10, coat)
    branch("Pañuelo", [(0,0,1.45),(0,0,1.54),(0,0,1.59)], [.19,.17,.13], 12, scarf)
    branch("Rostro", [(0,0,1.54),(0,-.02,1.62),(0,-.02,1.74),(0,0,1.81)],
           [.075,.112,.124,.095], 12, skin)
    branch("Sombrero", [(0,0,1.75),(0,0,1.79),(0,0,1.82),(0,.015,1.94)],
           [.24,.25,.134,.099], 14, boots)


def render_views(name):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = 400
    scene.world.color = (.35, .35, .35)
    bpy.ops.object.light_add(type="AREA", location=(3, -4, 8))
    bpy.context.object.data.energy = 1400
    bpy.context.object.data.shape = "DISK"
    bpy.context.object.data.size = 5
    bpy.ops.object.camera_add()
    camera = bpy.context.object
    scene.camera = camera
    center = Vector((0, 0, {"palm": 2.1, "explorer": .96}.get(name, .5)))
    for label, offset in {"front": (0,-8,0), "back": (0,8,0), "side": (8,0,0),
                          "top": (0,0,8), "perspective": (6,-8,4)}.items():
        camera.location = center + Vector(offset)
        camera.rotation_euler = (center-camera.location).to_track_quat("-Z", "Y").to_euler()
        camera.data.type = "PERSP" if label == "perspective" else "ORTHO"
        camera.data.ortho_scale = 6.5 if name == "palm" else 3.3
        scene.render.filepath = str(options.previews / f"{name}_{label}.png")
        bpy.ops.render.render(write_still=True)


for generator in (palm, coral, plank, explorer):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    generator()
    bpy.ops.export_scene.gltf(filepath=str(options.output / f"{generator.__name__}.glb"), export_apply=True)
    if options.previews:
        options.previews.mkdir(parents=True, exist_ok=True)
        render_views(generator.__name__)
