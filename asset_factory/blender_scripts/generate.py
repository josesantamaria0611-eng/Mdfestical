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


def sea_fan():
    base = material("Coral cobre", (.54, .16, .23))
    young = material("Puntas anaranjadas", (.85, .34, .27))
    for index in range(-4, 5):
        lean = index * .19
        stem_height = 1.38 - abs(index) * .11
        sway = randomizer.uniform(-.12, .12)
        branch("Eje del abanico", [(lean*t*t, sway*t, stem_height*t)
                                   for t in (0, .35, .65, .85, 1)],
               [.09, .063, .046, .026, .015], 6, base)
        for tier in (0.38, 0.56, 0.74):
            for side in (-1, 1):
                x = lean*tier*tier
                z = stem_height*tier
                length = randomizer.uniform(.19, .32)
                branch("Rama de pólipos", [(x, sway*tier, z),
                       (x+side*length*.6, sway*tier+.025, z+.09),
                       (x+side*length, sway*tier+.01, z+.20)],
                       [.035, .022, .012], 5, young if tier > .7 else base)


def kelp():
    surfaces = [material("Alga %s" % index, (.07+index*.028, .23+index*.049, .095)) for index in range(3)]
    for blade in range(9):
        angle = blade*2.39996
        height = randomizer.uniform(.7, 2.4)
        curve = randomizer.uniform(.19, .77)
        vertices = []
        for step in range(17):
            t = step / 16
            width = .14 * math.sin(math.pi*(.01+.985*t)) * (1+.15*math.sin(t*35))
            bend = t*t*curve + .088*math.sin(t*10)*t
            for edge in (-1, 0, 1):
                vertices.append((bend*math.cos(angle)+edge*width*math.sin(angle),
                                 bend*math.sin(angle)-edge*width*math.cos(angle),
                                 t*height-abs(edge)*width*.46))
        faces = [(index,index+3,index+4,index+1) for index in range(47) if index%3 != 2]
        ribbon = mesh("Fronda de laminariales", vertices, faces, surfaces[blade%3])
        thickness = ribbon.modifiers.new("Nervio de fronda", "SOLIDIFY")
        thickness.thickness = .012


def shoreline_rock():
    stone = [material("Caliza %d" % i, (.28+i*.055, .32+i*.052, .31+i*.047)) for i in range(4)]
    vertices = []
    sides = 13
    radii = [1.07,1.32,1.29,1.03,.74,.36]
    for row, radius in enumerate(radii):
        for index in range(sides):
            angle = math.tau*index/sides + (row%2)*.14
            offset = radius*randomizer.uniform(.88,1.12)
            vertices.append((offset*math.cos(angle)+row*.08,
                             offset*.77*math.sin(angle),
                             -.17+row*.36+randomizer.uniform(-.12,.13)))
    faces = [tuple(reversed(range(sides)))]
    for row in range(5):
        for i in range(sides):
            a = row*sides+i
            b = row*sides+(i+1)%sides
            faces.extend([(a,b,b+sides),(a,b+sides,a+sides)])
    faces.append(tuple(range(5*sides,6*sides)))
    boulder = mesh("Caliza erosionada", vertices, faces, stone[0])
    for variant in stone[1:]:
        boulder.data.materials.append(variant)
    for face in boulder.data.polygons:
        face.material_index = min(3, max(0, int(face.center.z * 1.9 + randomizer.uniform(-.35,.38))))
        face.use_smooth = True


def stone_arch():
    stone = [material("Piedra tallada %d" % i, (.28+i*.038,.37+i*.036,.35+i*.031)) for i in range(3)]
    for piece in range(13):
        start = math.pi * piece/13 + .014
        end = math.pi * (piece+1)/13 - .014
        profile = [(1.28*math.cos(start),1.28*math.sin(start)),
                   (1.29*math.cos(end),1.29*math.sin(end)),
                   (1.66*math.cos(end),1.66*math.sin(end)),
                   (1.67*math.cos(start),1.67*math.sin(start))]
        vertices = [(x,y,z+1.23) for y in (-.26,.26) for x,z in profile]
        block = mesh("Dovela tallada", vertices, [(3,2,1,0),(4,5,6,7),(0,1,5,4),
                     (1,2,6,5),(2,3,7,6),(3,0,4,7)], stone[piece%3])
        bevel = block.modifiers.new("Aristas erosionadas", "BEVEL")
        bevel.width = .033
        bevel.segments = 2
    for side in (-1,1):
        for level in range(4):
            height = level*.32
            branch("Pilastra en hiladas", [(side*1.47,0,height),(side*1.47,0,height+.30)],
                   [.29,.27], 8, stone[(level+1)%3])


def voyager_rig():
    wood = material("Mástil de teca", (.19,.09,.045))
    log_wood = material("Travesaño con brea", (.105,.060,.052))
    rope = material("Soga de cáñamo", (.39,.29,.15))
    canvas = material("Lona cruda", (.69,.60,.42))
    patch = material("Lona teñida de marea", (.13,.30,.29))

    def cord(name, points, radius, surface):
        data = bpy.data.curves.new(name, "CURVE")
        data.dimensions = "3D"
        data.bevel_depth = radius
        data.bevel_resolution = 1
        data.use_fill_caps = True
        spline = data.splines.new("POLY")
        spline.points.add(len(points)-1)
        for point, (x,y,z) in zip(spline.points, points):
            point.co = (x,y,z,1)
        data.materials.append(surface)
        obj = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.ops.object.convert(target="MESH")
        uv = obj.data.uv_layers.new()
        for polygon in obj.data.polygons:
            for index in polygon.loop_indices:
                point = obj.data.vertices[obj.data.loops[index].vertex_index].co
                uv.data[index].uv = (point.x+point.y, point.z)

    branch("Mástil ahusado", [(.61,.50,z) for z in (.06,.8,1.6,2.6,3.22)],
           [.10,.082,.072,.057,.038], 11, wood)
    cord("Botavara", [(-.93,.64,1.62),(.65,.50,1.57)], .054, wood)
    cord("Pico de vela", [(-.76,.66,2.44),(.64,.50,3.09)], .043, wood)
    for anchor in ((-.89,.88,.13),(.88,.9,.13),(.78,-.87,.13)):
        middle = tuple((a+b)*.5 for a,b in zip(anchor,(.61,.5,3.02)))
        cord("Obenque", [anchor,(middle[0],middle[1]+.046,middle[2]-.05),(.61,.50,3.02)], .018, rope)
    vertices = []
    for row in range(13):
        v = row/12
        for column in range(15):
            u = column/14
            x = -.90 + 1.51*u + .125*v*(1-u)
            z = 1.62-.11*math.sin(math.pi*u) + v*(.84+.62*u)
            y = .62-.11*u + .33*math.sin(math.pi*u)*math.sin(math.pi*v*.88)
            vertices.append((x,y,z))
    faces = [(a,a+1,a+16,a+15) for a in range(179) if a%15 != 14]
    sail = mesh("Vela de lona abombada", vertices, faces, canvas)
    sail.data.materials.append(patch)
    for polygon in sail.data.polygons:
        if polygon.index//14 in (2,3) or (polygon.index//14 == 7 and polygon.index%14 < 3):
            polygon.material_index = 1
    thickness = sail.modifiers.new("Lona de doble cara", "SOLIDIFY")
    thickness.thickness = .014
    for side in (-1,1):
        cord("Patín de flotación", [(side*.66,-.98,-.06),(side*.78,-.70,-.27),
             (side*.78,.69,-.28),(side*.65,.98,-.06)], .15, log_wood)


def limestone_bridge():
    stone = [material("Sedimento de marea %d" % i, (.28+i*.060, .31+i*.054, .30+i*.043))
             for i in range(5)]
    vertices = []
    sides = 14
    segments = 25
    for row in range(segments):
        t = math.pi*row/(segments-1)
        x = 2.3*math.cos(t)+.23*math.sin(t*2)
        z = .08+2.8*math.sin(t)+.17*math.sin(t*3)
        width = .61 + .13*math.cos(t*5) + .25*abs(math.cos(t))**5
        for side in range(sides):
            angle = math.tau*side/sides
            radius = width*randomizer.uniform(.86,1.14)
            vertices.append((x+math.cos(t)*radius*math.cos(angle),
                 radius*1.05*math.sin(angle)+.22*math.sin(t*2),
                 z+math.sin(t)*radius*math.cos(angle)))
    faces = [tuple(reversed(range(sides)))]
    for row in range(segments-1):
        for side in range(sides):
            a = row*sides+side
            b = row*sides+(side+1)%sides
            faces.extend([(a,b,b+sides),(a,b+sides,a+sides)])
    faces.append(tuple(range((segments-1)*sides,segments*sides)))
    rock = mesh("Puente calizo socavado por el oleaje", vertices, faces, stone[0])
    for surface in stone[1:]:
        rock.data.materials.append(surface)
    for face in rock.data.polygons:
        face.material_index = min(4, max(0, int(1.30*face.center.z +
                   .39*math.sin(face.center.x*3+face.center.z*9) + randomizer.uniform(-.35,.35))))
        face.use_smooth = True


def reef_fish():
    teal = material("Escama esmeralda", (.049, .25, .26))
    gold = material("Aleta de ámbar", (.60, .34, .067))
    eye = material("Pupila", (.031,.043,.039))
    vertices = []
    profile = [(-.43,.030,.045),(-.32,.058,.13),(-.11,.094,.18),
               (.12,.10,.18),(.30,.073,.128),(.42,.031,.058),(.46,.016,.026)]
    for y, lateral, height in profile:
        for side in range(12):
            angle = math.tau*side/12
            vertices.append((lateral*math.cos(angle), y, height*math.sin(angle)))
    faces = [tuple(reversed(range(12)))]
    for row in range(len(profile)-1):
        for side in range(12):
            a = row*12+side
            b = row*12+(side+1)%12
            faces.append((a,a+12,b+12,b))
    faces.append(tuple(range(len(vertices)-12,len(vertices))))
    body = mesh("Cuerpo fusiforme", vertices, faces, teal)
    for face in body.data.polygons:
        face.use_smooth = True
    for name, points in [
          ("Caudal", [(0,-.39,0),(0,-.67,.145),(0,-.58,0),(0,-.68,-.12)]),
          ("Dorsal", [(0,-.27,.13),(0,-.11,.29),(0,.16,.175)]),
          ("Pectoral izquierda", [(.069,.13,-.035),(.18,-.10,-.09),(.087,-.125,-.085)]),
          ("Pectoral derecha", [(-.069,.13,-.035),(-.18,-.10,-.09),(-.087,-.125,-.085)]),
    ]:
        fin = mesh(name, points, [tuple(range(len(points)))], gold)
        thickness = fin.modifiers.new("Espesor de aleta", "SOLIDIFY")
        thickness.thickness = .008
    for side in (-1,1):
        branch("Ojo", [(side*.058,.325,.049),(side*.058,.325,.086)],
               [.021,.014], 8, eye)


def join_visual(name):
    objects = [obj for obj in bpy.context.collection.objects if obj.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = name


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
    center = Vector((0, 0, {"palm": 2.1, "explorer": .96, "stone_arch": 1.4, "voyager_rig": 1.4, "kelp": 1.0, "shoreline_rock": .8, "limestone_bridge": 1.5, "reef_fish": 0}.get(name, .5)))
    for label, offset in {"front": (0,-8,0), "back": (0,8,0), "side": (8,0,0),
                          "top": (0,0,8), "perspective": (6,-8,4)}.items():
        camera.location = center + Vector(offset) * (.33 if name == "reef_fish" else 1.0)
        camera.rotation_euler = (center-camera.location).to_track_quat("-Z", "Y").to_euler()
        camera.data.type = "PERSP" if label == "perspective" else "ORTHO"
        camera.data.ortho_scale = {"palm": 6.5, "voyager_rig": 4.4, "stone_arch": 4.1, "limestone_bridge": 7.7, "reef_fish": 1.4}.get(name, 3.3)
        camera.data.lens = 44 if name in ("palm", "limestone_bridge") else 63
        scene.render.filepath = str(options.previews / f"{name}_{label}.png")
        bpy.ops.render.render(write_still=True)


for generator in (palm, coral, plank, explorer, sea_fan, kelp, shoreline_rock, stone_arch, voyager_rig, limestone_bridge, reef_fish):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    generator()
    if generator in (sea_fan, kelp, shoreline_rock, stone_arch, voyager_rig, limestone_bridge, reef_fish):
        join_visual(generator.__name__)
    bpy.ops.export_scene.gltf(filepath=str(options.output / f"{generator.__name__}.glb"), export_apply=True)
    if options.previews:
        options.previews.mkdir(parents=True, exist_ok=True)
        render_views(generator.__name__)
