"""Build an original clothed mariner on the pinned CC0 MakeHuman topology."""
import argparse
from collections import defaultdict
import math
from pathlib import Path
import sys
import json

import bpy
from mathutils import Quaternion, Vector
sys.path.insert(0, str(Path(__file__).parent))
from pbr import material

parser = argparse.ArgumentParser()
parser.add_argument("--source", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
vertices, uv = [], []
groups = defaultdict(list)
for line in (args.source / "base.obj").open():
    words = line.split()
    if not words:
        continue
    if words[0] == "v":
        x, y, z = map(float, words[1:4])
        vertices.append(Vector((x * .109, -z * .109, (y + 8.168) * .109)))
    elif words[0] == "vt":
        uv.append(tuple(map(float, words[1:3])))
    elif words[0] == "g":
        group = words[1]
    elif words[0] == "f":
        indices = [word.split("/") for word in words[1:]]
        groups[group].append([(int(pair[0]) - 1, int(pair[1]) - 1) for pair in indices])

rig_data = json.loads((args.source / "rig.game_engine.json").read_text())
weights = json.loads((args.source / "weights.game_engine.json").read_text())["weights"]
skeleton = bpy.data.objects.new("Marinero", bpy.data.armatures.new("Esqueleto humano"))
bpy.context.collection.objects.link(skeleton)
bpy.context.view_layer.objects.active = skeleton
skeleton.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")


def joint(spec):
    ids = spec.get("vertex_indices")
    if ids is None:
        ids = {index for face in groups[spec["cube_name"]] for index, _ in face}
    return sum((vertices[index] for index in ids), Vector()) / len(ids)


for name, definition in rig_data.items():
    bone = skeleton.data.edit_bones.new(name)
    bone.head = joint(definition["head"])
    bone.tail = joint(definition["tail"])
    bone.roll = definition["roll"]
for name, definition in rig_data.items():
    if definition["parent"]:
        skeleton.data.edit_bones[name].parent = skeleton.data.edit_bones[definition["parent"]]
bpy.ops.object.mode_set(mode="OBJECT")




skin = material("Piel curtida", (.39,.192,.108), .48, .16)
linen = material("Lino índigo", (.042,.235,.247), .81, .47)
pants = material("Paño de vela oscuro", (.105,.075,.057), .88, .5)
leather = material("Cuero encerado", (.069,.039,.024), .6, .55)
lining = material("Bordes de cuero", (.232,.135,.047), .66, .28)
hair = material("Cabello castaño", (.060,.040,.025), .64, .39)
sclera = material("Marfil ocular", (.59,.55,.43), .28)
iris = material("Iris marrón", (.085,.045,.018), .28)
pupil = material("Pupila", (.008,.010,.009), .20)


def skin_mesh(name, source_faces, materials, classify, inflate=0, override_bone=None):
    indices = list(dict.fromkeys(index for face in source_faces for index, _ in face))
    local = {index: order for order, index in enumerate(indices)}
    data = bpy.data.meshes.new(name)
    data.from_pydata([vertices[i] for i in indices], [],
                     [[local[index] for index, _ in face] for face in source_faces])
    data.update()
    for surface in materials:
        data.materials.append(surface)
    layout = data.uv_layers.new()
    for polygon, face in zip(data.polygons, source_faces):
        polygon.material_index = classify(polygon.center)
        polygon.use_smooth = True
        for loop_index, (_, uv_index) in zip(polygon.loop_indices, face):
            layout.data[loop_index].uv = uv[uv_index]
    if inflate:
        for vertex in data.vertices:
            vertex.co = vertex.co + vertex.normal * inflate
    node = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(node)
    if override_bone:
        node.vertex_groups.new(name=override_bone).add(list(range(len(indices))), 1, "REPLACE")
    else:
        influenced = set()
        for bone, entries in weights.items():
            group = node.vertex_groups.new(name=bone)
            for source, value in entries:
                if source in local and value > .001:
                    group.add([local[source]], value, "REPLACE")
                    influenced.add(source)
        missing = [local[source] for source in indices if source not in influenced]
        if missing:
            node.vertex_groups["head"].add(missing, 1, "REPLACE")
    modifier = node.modifiers.new("Piel articulada", "ARMATURE")
    modifier.object = skeleton
    node.parent = skeleton
    return node


def apparel(point):
    x, y, z = point
    if z < .31:
        return 3 if z < .22 or z > .285 else 4
    if z < .87:
        return 2
    if z < .96 and abs(x) < .24:
        return 3
    if z > 1.58 or (z > 1.49 and abs(x) < .071) or abs(x) > .456:
        return 0
    if abs(x) > .430 or (y < -.071 and abs(x) < .013 and 1.16 < z < 1.50):
        return 4
    return 1


body_faces=[f for f in groups["body"] if max(vertices[index].z for index,_ in f) > .093]
skin_mesh("Indumentaria de lino y anatomía visible", body_faces,
          [skin, linen, pants, leather, lining], apparel)
scalp = [face for face in groups["body"] if all(vertices[i].z > 1.735 or
         (vertices[i].z > 1.626 and vertices[i].y > .026) for i, _ in face)]
skin_mesh("Cabello corto peinado hacia atrás", scalp, [hair], lambda p: 0, .009, "head")
for side in ("l", "r"):
    eye = groups[f"helper-{side}-eye"]
    front = min(vertices[index].y for face in eye for index, _ in face)
    skin_mesh("Ojo "+side, eye, [sclera, iris, pupil],
              lambda p: 2 if p.y < front + .0009 else 1 if p.y < front+.004 else 0,
              override_bone="head")


def accessory(name, points, faces, surface, bone="pelvis"):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    data.materials.append(surface)
    coords=data.uv_layers.new()
    for polygon in data.polygons:
        polygon.use_smooth = True
        for index in polygon.loop_indices:
            x,y,z=data.vertices[data.loops[index].vertex_index].co
            coords.data[index].uv=(x+y,z)
    node=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(node)
    node.parent=skeleton
    node.vertex_groups.new(name=bone).add(list(range(len(points))),1,"REPLACE")
    skinning=node.modifiers.new("Unión a la cadera","ARMATURE")
    skinning.object=skeleton


rows=[]
for level,scale in ((.886,.978),(.898,1.),(.942,1.),(.954,.984)):
    for index in range(64):
        a=index*math.tau/64
        rows.append((.193*scale*math.cos(a),.107*scale*math.sin(a)+.006,level+.008*math.sin(a)))
faces=[(r*64+i,r*64+(i+1)%64,(r+1)*64+(i+1)%64,(r+1)*64+i) for r in range(3) for i in range(64)]
accessory("Cinturón de cuero ancho",rows,faces,leather)
brass=material("Latón pulido en los cantos",(.36,.205,.057),.49)
brass.node_tree.nodes.get("Principled BSDF").inputs["Metallic"].default_value=.73
frame=[]
for radius in (1,.75):
    for i in range(28):
        a=i*math.tau/28
        frame.append((.043*radius*math.cos(a),-.115,.921+.028*radius*math.sin(a)))
accessory("Hebilla oval de latón",frame,[(i,(i+1)%28,(i+1)%28+28,i+28) for i in range(28)],brass)


for side, bone in ((1,"foot_l"),(-1,"foot_r")):
    points=[]
    stations=[(.096,.033,.051),(.057,.056,.065),(-.02,.060,.070),
         (-.118,.068,.065),(-.213,.077,.050),(-.278,.066,.042),(-.314,.045,.031),(-.328,.012,.022)]
    for y,width,rise in stations:
        for index in range(32):
            a=index*math.tau/32
            x=side*(.177-.021*min(0,y)/.31)+width*math.cos(a)
            z=max(.016,.047+rise*math.sin(a))
            points.append((x,y,z))
    leather_faces=[(r*32+i,r*32+(i+1)%32,(r+1)*32+(i+1)%32,(r+1)*32+i)
                   for r in range(len(stations)-1) for i in range(32)]
    leather_faces += [tuple(range(32)),tuple(reversed(range(len(points)-32,len(points))))]
    accessory("Bota con puntera reforzada "+bone,points,leather_faces,leather,bone)


def around(bone, axis, angle):
    rest = bone.bone.matrix_local.to_quaternion()
    return rest.inverted() @ Quaternion(Vector(axis), angle) @ rest


def animate(name, length, arm_amplitude=0, leg_amplitude=0, submerged=False, jump=False, helm=False, task=0):
    skeleton.animation_data.action = None
    for sample in range(9):
        p = sample/8
        phase = math.tau*p
        frame = 1+round(p*length)
        swing = math.sin(phase)
        for bone in skeleton.pose.bones:
            bone.rotation_mode = "QUATERNION"
            bone.rotation_quaternion = (1,0,0,0)
        for side, direction in (("l",1),("r",-1)):
            arm = skeleton.pose.bones["upperarm_"+side]
            elbow = skeleton.pose.bones["lowerarm_"+side]
            thigh = skeleton.pose.bones["thigh_"+side]
            knee = skeleton.pose.bones["calf_"+side]
            lift = .83 if submerged else .78
            front = direction * swing * arm_amplitude
            if submerged:
                front = .60 + direction*swing*.53
            if helm:
                front = .81 + direction * .09 * swing
            if task and side == "r":
                front = task * math.sin(math.pi*p)
            arm.rotation_quaternion = around(arm,(1,0,0), -front) @ around(arm,(0,1,0), direction*lift)
            elbow.rotation_quaternion = around(elbow,(1,0,0), -.22-abs(front)*.32)
            thigh.rotation_quaternion = around(thigh,(1,0,0), direction * swing * leg_amplitude - (.25 if jump else 0))
            knee.rotation_quaternion = around(knee,(1,0,0), max(0., direction*swing)*leg_amplitude*.85 + (.38 if jump else 0))
            for stem in ("index", "middle", "ring", "pinky"):
                finger = skeleton.pose.bones[stem+"_02_"+side]
                finger.rotation_quaternion = around(finger,(0,0,1), direction*(.30 if helm else .13))
        spine = skeleton.pose.bones["spine_02"]
        spine.rotation_quaternion = around(spine,(0,0,1), .045*swing)
        for bone in skeleton.pose.bones:
            bone.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=bone.name)
    action = skeleton.animation_data.action
    action.name = name
    track = skeleton.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, action)
    track.mute = True
    skeleton.animation_data.action = None


skeleton.animation_data_create()
bpy.context.scene.render.fps = 30
for name, length, arm, leg in (("idle",72,.025,0),("walk",32,.37,.58),("run",23,.65,.89)):
    animate(name,length,arm,leg)
animate("jump",25,.21,.18,jump=True)
animate("swim",36,.66,.29,submerged=True)
animate("dive",26,.45,.21,submerged=True)
animate("helm",58,helm=True)
animate("interact",32,task=.95)
animate("climb",36,.99,.61)
animate("combat",28,task=1.34)
for track in skeleton.animation_data.nla_tracks:
    track.mute = False
bpy.context.scene.frame_set(1)
args.output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(args.output), export_animation_mode="NLA_TRACKS",
                          export_animations=True, export_all_influences=False)
