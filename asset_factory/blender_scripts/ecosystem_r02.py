"""Original organic life and stonework for the R02 cove."""
import argparse
import math
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).parent))
from pbr import material
parser=argparse.ArgumentParser()
parser.add_argument("--output",type=Path,required=True)
parser.add_argument("--seed",type=int,default=41)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
args.output.mkdir(parents=True,exist_ok=True)
rng=random.Random(args.seed)
limestone=material("Arenisca ocre estratificada",(.29,.235,.149),.88,.57)
stone_trim=material("Arenisca de talla antigua",(.37,.339,.23),.86,.32)
oxide=material("Pátina mineral",(.105,.168,.136),.96,.54)
warm=material("Pólipos color granate",(.31,.066,.185),.74,.57)
lip=material("Borde de esponja",(.68,.271,.101),.82,.41)
interior=material("Interior sombreado",(.064,.019,.028),.89,.47)
kelp_mat=material("Láminas de alga",(.075,.15,.060),.76,.49)
fish_color=material("Escamas verde y azul",(.028,.193,.23),.38,.4)
fish_belly=material("Escamas ventrales",(.17,.22,.12),.42,.36)
fin=material("Membrana de aleta dorada",(.49,.222,.052),.49,.37)
manta_dark=material("Manto gris azulado",(.042,.076,.10),.48,.40)
manta_light=material("Vientre de mantarraya",(.34,.38,.35),.57,.32)
dark=material("Ojo oscuro",(.009,.013,.010),.18)


def mesh(name,points,faces,materials,uvs=None):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    for surface in materials:
        data.materials.append(surface)
    uv=data.uv_layers.new()
    for polygon in data.polygons:
        polygon.use_smooth=True
        for index in polygon.loop_indices:
            vi=data.loops[index].vertex_index
            x,y,z=data.vertices[vi].co
            uv.data[index].uv=uvs[vi] if uvs else (x+y*.8,z+y*.41)
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return obj


def join():
    bpy.ops.object.select_all(action="DESELECT")
    parts=[obj for obj in bpy.context.collection.objects if obj.type=="MESH"]
    for obj in parts:
        bpy.context.view_layer.objects.active=obj
        obj.select_set(True)
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.context.view_layer.objects.active=parts[0]
    if len(parts)>1:
        bpy.ops.object.join()
    return bpy.context.object


def rings(name,points,sides,materials):
    rows=len(points)//sides
    faces=[(r*sides+i,r*sides+(i+1)%sides,(r+1)*sides+(i+1)%sides,(r+1)*sides+i)
           for r in range(rows-1) for i in range(sides)]
    uv=[(i/sides,j/max(1,rows-1)) for j in range(rows) for i in range(sides)]
    return mesh(name,points,faces,materials,uv)


def sponges():
    for branch in range(14):
        angle=branch*2.39996
        distance=rng.uniform(.08,.62)
        height=rng.uniform(.44,1.48)
        thickness=rng.uniform(.066,.151)
        points=[]
        for t, inside in [(0,False),(.19,False),(.46,False),(.72,False),(.90,False),
                          (.98,False),(1.0,True),(.74,True),(.46,True)]:
            for index in range(18):
                a=index*math.tau/18
                radius=thickness*(.78+.39*t+.09*math.sin(a*5+branch+t*3))
                if inside:
                    radius*=.76
                points.append((distance*math.cos(angle)*(1+t*.3)+radius*math.cos(a)+.09*t*t,
                    distance*math.sin(angle)*(1+t*.3)+radius*math.sin(a),
                    t*height+.023*math.sin(a*3+branch)*t))
        vase=rings("Tubo abierto de esponja",points,18,[warm,lip,interior])
        for polygon in vase.data.polygons:
            band=polygon.index//18
            polygon.material_index=2 if band>=6 else 1 if band>=4 else 0
    join()


def tall_kelp():
    for index in range(12):
        angle=index*2.39996
        height=rng.uniform(.82,2.45)
        points=[]; uv=[]
        for row in range(24):
            t=row/23
            center=.16*t+.37*t*t+.15*math.sin(t*7.1)*t
            width=.14*math.sin(math.pi*(.02+.97*t))*(.78+.19*math.sin(t*18))
            for side in range(5):
                u=side/4
                edge=(u-.5)*2
                points.append((center*math.cos(angle)+width*edge*math.sin(angle),
                               center*math.sin(angle)-width*edge*math.cos(angle),
                               height*t+edge*width*.29-.05*math.sin(t*14)*edge*edge))
                uv.append((u,t))
        faces=[(i,i+1,i+6,i+5) for i in range(115) if i%5!=4]
        blade=mesh("Lámina ondulada",points,faces,[kelp_mat],uv)
        mod=blade.modifiers.new("Fibra","SOLIDIFY");mod.thickness=.006
    join()


def tide_blooms():
    leaf=material("Hojas jade anchas",(.035,.255,.144),.81,.36)
    rose=material("Pétalos de coral",(.63,.182,.209),.69,.39)
    amber=material("Pétalos de ámbar",(.70,.388,.083),.72,.33)
    veined=material("Nervaduras de esmeralda",(.094,.345,.182),.77,.26)
    for stalk in range(5):
        angle = stalk * 2.39996
        stem_height=rng.uniform(.51,1.05)
        reach=rng.uniform(.17,.39)
        end=Vector((reach*math.cos(angle),reach*math.sin(angle),stem_height))
        rings("Tallo flexionado",
            [tuple(end*t+Vector((.022*(1-t*.42)*math.cos(a),.022*(1-t*.42)*math.sin(a),0)))
             for t in (0,.27,.55,.82,1) for a in (i*math.tau/10 for i in range(10))],10,[veined])
        for blade in range(7):
            direction=angle+blade*math.tau/7
            forward=Vector((math.cos(direction),math.sin(direction),0))
            tangent=Vector((-forward.y,forward.x,0))
            length=rng.uniform(.28,.53) if blade<5 else rng.uniform(.22,.4)
            points=[];uv=[]
            for i in range(16):
                t=i/15
                for j in range(7):
                    u=j/3-1.
                    width=length*.28*math.sin(math.pi*(.016+.978*t))
                    point=end+forward*length*t+tangent*width*u
                    point.z+=t*.16-1.5*width*u*u+.065*math.sin(t*math.pi)
                    points.append(point)
                    uv.append((float(j)/6,t))
            faces=[(k,k+1,k+8,k+7) for k in range(105) if k%7!=6]
            petal=mesh("Flor de marea de lámina curvada",points,faces,[amber if (blade+stalk)%4==0 else rose],uv)
            shell=petal.modifiers.new("Espesor del pétalo","SOLIDIFY");shell.thickness=.012
        for wing in (-1,1):
            arm=Vector((math.cos(angle+wing*1.68),math.sin(angle+wing*1.68),0))
            tangent=Vector((-arm.y,arm.x,0))
            base=end*.42
            points=[base+arm*.51*t+tangent*u*.15*math.sin(math.pi*t)+
                    Vector((0,0,.31*t-.20*t*t-abs(u)*.08)) for t in [i/14 for i in range(15)] for u in (-1,0,1)]
            layout=[(k,k+1,k+4,k+3) for k in range(42) if k%3!=2]
            foliage=mesh("Hoja jade acanalada",points,layout,[leaf])
            shell=foliage.modifiers.new("Espesor de la hoja","SOLIDIFY");shell.thickness=.011
    join()


def column():
    points=[]
    profile=[(0,.44),(.13,.44),(.16,.39),(.24,.33),(.36,.29),(.52,.27),(.80,.26),(1.05,.255),
             (1.30,.247),(1.62,.235),(1.86,.228),(2.02,.22),(2.07,.25),(2.13,.276),
             (2.21,.28),(2.28,.33),(2.39,.38),(2.51,.38),(2.55,.35)]
    for j,(z,radius) in enumerate(profile):
        for i in range(56):
            a=i*math.tau/56
            groove=(.009+.019*(4<j<12))*math.cos(a*14)
            r=radius+groove+.008*math.sin(a*3+j*2.12)
            points.append((r*math.cos(a)+.013*math.sin(z*3),r*math.sin(a),z+.007*math.sin(a*5+j)))
    obj=rings("Columna monolítica con acanaladuras",points,56,[limestone,stone_trim,oxide])
    for face in obj.data.polygons:
        course=face.index//56
        face.material_index=1 if course in (2,3,12,14,15,16) else 2 if course in (0,8) and face.index%6<2 else 0


def relief():
    points=[]; faces=[]; uv=[]
    rows,cols=67,93
    for j in range(rows):
        v=j/(rows-1)
        z=2.45*v
        for i in range(cols):
            u=i/(cols-1)
            x=(u-.5)*2.23
            d=math.hypot(x,(z-1.23))
            braided=math.exp(-((d-.69)*38)**2)*.040+math.exp(-((d-.83)*34)**2)*.026
            angle=math.atan2(z-1.23,x)
            petal=math.exp(-((d-(.37+.17*math.cos(angle*8)))*35)**2)*.055
            edges=max(.0,.060-abs(abs(x)-1.03))*.39 + max(.0,.057-abs(abs(z-1.225)-1.14))*.39
            damage=.009*math.sin(x*29.1+math.sin(z*13))*.35+.004*math.sin(z*43+x*53)
            points.append((x,-.045-braided-petal-edges+damage,z));uv.append((u,v))
    for j in range(rows-1):
        for i in range(cols-1):
            a=j*cols+i
            faces.append((a,a+1,a+cols+1,a+cols))
    artifact=mesh("Relieve tallado con círculo de mareas",points,faces,[limestone,stone_trim,oxide],uv)
    for f in artifact.data.polygons:
        depth=-f.center.y
        f.material_index=1 if depth>.076 else 2 if depth<.046 and math.sin(f.center.x*31+f.center.z*11)>.84 else 0
    shell=artifact.modifiers.new("Laja","SOLIDIFY")
    shell.thickness=.065


def build_fish():
    points=[]
    shape=[(-.82,.012,.018),(-.60,.035,.044),(-.38,.084,.133),(-.16,.133,.239),
           (.06,.146,.26),(.27,.108,.199),(.43,.068,.103),(.51,.035,.035),(.54,.016,.013)]
    for y,w,h in shape:
        for side in range(36):
            t=side*math.tau/36
            points.append((w*math.cos(t)*(1.+.045*math.sin(4*t+y*19)),y,h*math.sin(t)))
    body=rings("Cuerpo fusiforme con pedúnculo",points,36,[fish_color,fish_belly,fin])
    for f in body.data.polygons:
        theta=(f.index%36)/36*math.tau
        f.material_index=1 if math.sin(theta)<-.25 else 2 if .16<math.sin(theta)<.26 else 0
    outline=[(0,-.67,0),(0,-.99,.28),(0,-.88,.032),(0,-1.04,-.22),(0,-.77,-.14)]
    dorsal=[(0,-.63,.035),(0,-.36,.26),(0,-.14,.34),(0,.18,.21)]
    for name,coords in [("Caudal ahorquillada",outline),("Dorsal",dorsal),
                         ("Aleta pectoral izquierda",[(.105,.2,-.03),(.29,-.2,-.17),(.122,-.26,-.11)]),
                         ("Aleta pectoral derecha",[(-.105,.2,-.03),(-.29,-.2,-.17),(-.122,-.26,-.11)])]:
        node=mesh(name,coords,[tuple(range(len(coords)))],[fin])
        shell=node.modifiers.new("Membrana","SOLIDIFY");shell.thickness=.014
    for side in (-1,1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=.025,location=(side*.065,.418,.045))
        bpy.context.object.data.materials.append(dark)
    actor=join()
    rig(actor,"tail", -0.18, -0.9)


def build_manta():
    points=[];uv=[]
    for j in range(31):
        t=j/30
        for i in range(49):
            u=i/24-1
            x=u*(1.83-.60*t)
            y=.62-1.48*t-.32*abs(u)**1.55
            z=.115 +.18*math.sin(math.pi*t)*math.exp(-3.1*u*u)-.15*abs(u)**2
            points.append((x,y,z));uv.append(((u+1)*.5,t))
    faces=[(j*49+i,j*49+i+1,(j+1)*49+i+1,(j+1)*49+i) for j in range(30) for i in range(48)]
    skin=mesh("Disco de mantarraya",points,faces,[manta_dark,manta_light],uv)
    skin.modifiers.new("Cara ventral","SOLIDIFY").thickness=.075
    skin.modifiers[-1].material_offset=1
    points=[]
    for row in range(18):
        t=row/17
        for side in range(11):
            a=side*math.tau/11
            r=.033*(1-.82*t)
            points.append((r*math.cos(a)+.12*t*t,-.78-t*1.48,r*math.sin(a)-.03*t))
    rings("Cola de mantarraya",points,11,[manta_dark])
    actor=join()
    rig(actor,"wings", -.4,-1.95)


def rig(actor, style, start, end):
    arm=bpy.data.objects.new("Esqueleto acuático",bpy.data.armatures.new(style))
    bpy.context.collection.objects.link(arm)
    bpy.ops.object.select_all(action="DESELECT");arm.select_set(True)
    bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode="EDIT")
    root=arm.data.edit_bones.new("body");root.head=(0,0,0);root.tail=(0,.45,0)
    if style=="wings":
        definitions={"left":((.32,0,0),(1.75,0,0)),"right":((-.32,0,0),(-1.75,0,0))}
    else:
        definitions={"tail":((0,start,0),(0,end,0))}
    for name,(head,tail) in definitions.items():
        b=arm.data.edit_bones.new(name); b.head=head; b.tail=tail; b.parent=root
    bpy.ops.object.mode_set(mode="OBJECT")
    torso=actor.vertex_groups.new(name="body")
    groups={name:actor.vertex_groups.new(name=name) for name in definitions}
    for v in actor.data.vertices:
        x,y,z=actor.matrix_world @ v.co
        name=("left" if x>=0 else "right") if style=="wings" else "tail"
        influence=min(1.,max(0.,(abs(x)-.30)/1.10 if style=="wings" else (start-y)/.55))
        if influence:
            groups[name].add([v.index],influence,"REPLACE")
        if influence<1:
            torso.add([v.index],1-influence,"REPLACE")
    actor.parent=arm
    m=actor.modifiers.new("Deformación","ARMATURE");m.object=arm
    for frame in range(1,38,4):
        phase=(frame-1)/36*math.tau
        for name in definitions:
            bone=arm.pose.bones[name]
            bone.rotation_mode="XYZ"
            if style=="wings":
                bone.rotation_euler.y=(1 if name=="left" else -1)*.28*math.sin(phase)
                bone.rotation_euler.z=.10*math.sin(phase+.65)
            else:
                bone.rotation_euler.z=.57*math.sin(phase)
            bone.keyframe_insert(data_path="rotation_euler", frame=frame, group=name)
    arm.animation_data.action.name="swim"


for name,build in {"tube_sponge_r02":sponges,"kelp_r02":tall_kelp,"temple_column_r02":column,
                   "temple_relief_r02":relief,"tide_bloom_r02":tide_blooms,"tropical_fish_r02":build_fish,"manta_r02":build_manta}.items():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    build()
    bpy.ops.export_scene.gltf(filepath=str(args.output/(name+".glb")),export_apply=True,
                             export_animations=True)
