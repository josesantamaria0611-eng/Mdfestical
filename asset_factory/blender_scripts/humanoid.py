"""Author the Tide Cartographer from original cross-sections, cloth panels and a hand-built rig."""
import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Quaternion, Vector

sys.path.insert(0, str(Path(__file__).parent))
from pbr import material

parser = argparse.ArgumentParser()
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

ochre = material("Pañuelo de azafrán", (.71,.265,.078), .73, .27)
indigo = material("Chaqueta corta de índigo", (.035,.158,.189), .72, .27)
jade = material("Vistas verde mar", (.052,.318,.269), .74, .21)
linen = material("Lino salino", (.38,.40,.31), .86, .33)
leather = material("Cuero de cobre envejecido", (.232,.083,.042), .71, .32)
boot_leather = material("Cuero barnizado de bota", (.087,.041,.029), .64, .27)
bronze = material("Cierres de bronce pulido", (.53,.286,.078), .42)
bronze.node_tree.nodes.get("Principled BSDF").inputs["Metallic"].default_value = .68
trouser = material("Pantalón de lona carbón", (.086,.107,.099), .87, .28)
skin = material("Piel cálida", (.43,.219,.137), .55)
skin_shadow = material("Color de orejas y labios", (.29,.099,.078), .54)
hair = material("Cabello castaño ceniza", (.070,.027,.020), .64)
hair_edge = material("Brillos castaños", (.131,.058,.035), .62)
eye = material("Blanco de los ojos", (.65,.62,.49), .29)
iris = material("Iris verde avellana", (.163,.175,.069), .32)
pupil = material("Pupilas", (.007,.009,.007), .26)

rig = bpy.data.objects.new("Cartógrafa de las Mareas", bpy.data.armatures.new("Anatomía MDFESTICAL"))
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")


def bone(name, head, tail, parent=None, deform=True):
    result = rig.data.edit_bones.new(name)
    result.head = head
    result.tail = tail
    result.use_deform = deform
    if parent:
        result.parent = rig.data.edit_bones[parent]


bone("Root", (0,0,0), (0,0,.18), deform=False)
bone("pelvis",(0,.015,.88),(0,.012,1.024),"Root")
bone("spine_01",(0,.012,1.024),(0,.02,1.142),"pelvis")
bone("spine_02",(0,.02,1.142),(0,.025,1.272),"spine_01")
bone("spine_03",(0,.025,1.272),(0,.023,1.407),"spine_02")
bone("neck_01",(0,.023,1.407),(0,.018,1.542),"spine_03")
bone("head",(0,.018,1.542),(0,.029,1.78),"neck_01")
finger_specs = {}
for direction, side in ((1,"l"),(-1,"r")):
    shoulder=(direction*.184,.012,1.405)
    elbow=(direction*.344,.007,1.187)
    wrist=(direction*.429,-.029,.985)
    palm=(direction*.458,-.046,.922)
    bone("clavicle_"+side,(direction*.027,.022,1.407),shoulder,"spine_03")
    bone("upperarm_"+side,shoulder,elbow,"clavicle_"+side)
    bone("lowerarm_"+side,elbow,wrist,"upperarm_"+side)
    bone("hand_"+side,wrist,palm,"lowerarm_"+side)
    for index, (name, length) in enumerate((("index",.076),("middle",.082),("ring",.073),("pinky",.059),("thumb",.052))):
        root=Vector((direction*(.455+(.008*index if index<4 else -.029)),-.076 + .017*index,.919+(.036 if index==4 else .0)))
        vector=Vector((direction*(.29 if index<4 else -.48),-.18 if index<4 else -.23,-.95)).normalized()
        joints=[root]
        for part in range(3):
            start=root+vector*length*(part/3)
            tip=root+vector*length*((part+1)/3)
            tip.y-=.013*((part+1)/3)**2
            parent="hand_"+side if part==0 else f"{name}_{part:02d}_{side}"
            bone(f"{name}_{part+1:02d}_{side}",start,tip,parent)
            joints.append(tip)
        finger_specs[name,side]=joints
    hip=(direction*.099,.010,.925)
    knee=(direction*.129,-.014,.53)
    ankle=(direction*.137,.009,.157)
    toe=(direction*.142,-.17,.063)
    bone("thigh_"+side,hip,knee,"pelvis")
    bone("calf_"+side,knee,ankle,"thigh_"+side)
    bone("foot_"+side,ankle,toe,"calf_"+side)
    bone("ball_"+side,toe,(direction*.141,-.228,.051),"foot_"+side)
bpy.ops.object.mode_set(mode="OBJECT")


def model(name, points, faces, surface, weight, uv=None):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],faces)
    mesh.update()
    mesh.materials.append(surface)
    texture=mesh.uv_layers.new()
    for f in mesh.polygons:
        f.use_smooth=True
        for loop in f.loop_indices:
            i=mesh.loops[loop].vertex_index
            x,y,z=mesh.vertices[i].co
            texture.data[loop].uv=uv[i] if uv else (x+z*.4,y+z*.8)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent=rig
    groups={}
    for i, v in enumerate(mesh.vertices):
        for key,value in weight(i,v.co).items():
            if value <= 0:
                continue
            if key not in groups:
                groups[key]=obj.vertex_groups.new(name=key)
            groups[key].add([i],value,"REPLACE")
    skinning=obj.modifiers.new("Esqueleto original","ARMATURE")
    skinning.object=rig
    return obj


def constant(name):
    return lambda i,p:{name:1.0}


def rings(name, profiles, resolution, surface, weights, cap=True, adjust=None):
    points=[]; uv=[]
    for row,(center,first,second,rx,ry) in enumerate(profiles):
        for step in range(resolution):
            a=step*math.tau/resolution
            point=Vector(center)+Vector(first)*rx*math.cos(a)+Vector(second)*ry*math.sin(a)
            if adjust:
                point=adjust(point,a,row)
            points.append(point)
            uv.append((step/resolution,row/max(1,len(profiles)-1)))
    faces=[]
    if cap:
        faces.append(tuple(reversed(range(resolution))))
    for row in range(len(profiles)-1):
        for step in range(resolution):
            a=row*resolution+step
            b=row*resolution+(step+1)%resolution
            faces.append((a,b,b+resolution,a+resolution))
    if cap:
        faces.append(tuple(range(len(points)-resolution,len(points))))
    obj=model(name,points,faces,surface,weights,uv)
    # Use matching U=1 at the seam for baked tangent-space materials.
    for polygon in obj.data.polygons:
        entries=polygon.loop_indices
        parts=[obj.data.uv_layers.active.data[loop].uv.x for loop in entries]
        if max(parts)-min(parts)>.70 and len(parts)==4:
            for loop in entries:
                layer=obj.data.uv_layers.active.data[loop]
                if layer.uv.x<.25:
                    layer.uv.x=1.
    return obj


def upright(specs):
    return [((0,y,z),(1,0,0),(0,1,0),x,ry) for z,y,x,ry in specs]


def tube(name, rows, steps, surface, weight):
    profiles=[]
    for i,(xyz, r1,r2) in enumerate(rows):
        center=Vector(xyz)
        axis=(Vector(rows[min(i+1,len(rows)-1)][0])-Vector(rows[max(i-1,0)][0])).normalized()
        hint=Vector((0,1,0)) if abs(axis.y)<.87 else Vector((0,0,1))
        first=axis.cross(hint).normalized()
        second=axis.cross(first)
        profiles.append((center,first,second,r1,r2))
    return rings(name,profiles,steps,surface,weight)


def trunk_weight(i,p):
    bones=("pelvis","spine_01","spine_02","spine_03")
    blend=max(0,min(2.999,(p.z-.94)/.147))
    stage=int(blend)
    delta=blend-stage
    return {bones[stage]:1-delta,bones[stage+1]:delta}


def folds(p,angle,row):
    if row in (0,1,2,4,5):
        gain=.0065*math.cos(angle*8+row*.94)+.0042*math.cos(angle*13-row*.51)
        p.x+=p.x*gain*6
        p.y+=(p.y-.018)*gain*9
    return p


jacket=[(.889,.021,.175,.099),(.909,.022,.166,.102),(.945,.024,.153,.092),
        (1.037,.026,.147,.097),(1.143,.025,.157,.112),(1.235,.021,.174,.119),
        (1.333,.022,.191,.114),(1.407,.017,.204,.085),(1.438,.014,.143,.070),
        (1.452,.017,.074,.057)]
rings("Chaqueta entallada de navegación",upright(jacket),48,indigo,trunk_weight,True,folds)
rings("Vuelta inferior de la chaqueta",upright([(.886,.021,.174,.104),(.895,.021,.176,.104),(.910,.022,.170,.101)]),
      48,jade,trunk_weight)
rings("Cinturón de doble vuelta",upright([(.907,.019,.168,.103),(.913,.019,.174,.107),(.952,.019,.167,.107),(.959,.019,.159,.102)]),48,leather,constant("pelvis"))
rings("Cuello anatómico",upright([(1.390,.021,.071,.064),(1.447,.017,.060,.056),
      (1.508,.015,.046,.044),(1.561,.014,.052,.045)]),32,skin,constant("neck_01"))
rings("Cuello envuelto en lino",upright([(1.411,.014,.094,.078),(1.444,.006,.078,.071),
      (1.471,.006,.061,.066),(1.490,.011,.057,.062)]),40,linen,constant("neck_01"),True,folds)


def ribbon(name, spine, width, surface, weigh, wind=0):
    points=[]; uv=[]
    for i, (x,y,z) in enumerate(spine):
        t=i/(len(spine)-1)
        for j in range(9):
            side=j/4-1
            points.append((x+side*width*(.92-.51*t), y-.019*(1-side*side)+math.sin(side*4+t*6)*wind, z))
            uv.append((j/8,t))
    faces=[(k,k+1,k+10,k+9) for k in range(9*(len(spine)-1)) if k%9!=8]
    obj=model(name,points,faces,surface,weigh,uv)
    thickness=obj.modifiers.new("Espesor de confección","SOLIDIFY")
    thickness.thickness=.008


ribbon("Pañuelo de azafrán bordado",[(.045,-.123,1.465),(.077,-.112,1.396),
    (.111,-.089,1.319),(.117,-.073,1.252),(.148,-.046,1.171)],.063,ochre,trunk_weight,.009)
ribbon("Tapeta cosida de la chaqueta",[(.00,-.070,1.449),(.012,-.087,1.37),
    (.007,-.104,1.25),(.031,-.09,1.12),(.039,-.074,.98)],.024,jade,trunk_weight,.003)
for n in range(5):
    z=1.138+n*.052
    tube("Botón bronce", [((.035,-.111,z-.007),.008,.008),((.035,-.114,z),.011,.012),
         ((.035,-.110,z+.009),.008,.008)],10,bronze,trunk_weight)

for side, sign in (("l",1),("r",-1)):
    def arm_weight(i,p,side=side):
        blend=max(0,min(1,(1.245-p.z)/.122))
        return {"upperarm_"+side:1-blend,"lowerarm_"+side:blend}
    sleeve=[((sign*.145,.011,1.383),.038,.041),((sign*.186,.015,1.402),.055,.063),
            ((sign*.218,.018,1.362),.069,.068),
            ((sign*.268,.015,1.298),.068,.066),((sign*.311,.016,1.239),.059,.058),
            ((sign*.348,.007,1.184),.054,.049),((sign*.375,-.005,1.137),.049,.048),
            ((sign*.402,-.019,1.079),.038,.038)]
    tube("Manga forrada "+side,sleeve,28,indigo,arm_weight)
    tube("Puño doblado "+side,[
        ((sign*.389,-.011,1.104),.045,.048),((sign*.399,-.017,1.087),.044,.047),
        ((sign*.408,-.022,1.070),.042,.043)],28,jade,constant("lowerarm_"+side))
    tube("Antebrazo "+side,[
        ((sign*.396,-.008,1.104),.036,.035),((sign*.410,-.021,1.056),.034,.030),
        ((sign*.429,-.029,.985),.026,.025)],28,skin,constant("lowerarm_"+side))
    tube("Palma "+side,[
        ((sign*.426,-.029,1.002),.024,.023),((sign*.444,-.040,.965),.032,.027),
        ((sign*.457,-.047,.926),.036,.023),((sign*.461,-.046,.911),.031,.019)],28,skin,constant("hand_"+side))
    for key in ("index","middle","ring","pinky","thumb"):
        joints=finger_specs[key,side]
        radius=.0085 if key!="thumb" else .011
        def linked(i,p,joints=joints,key=key,side=side):
            seg=min(3,i//16+1)
            return {f"{key}_{seg:02d}_{side}":1}
        tube("Dedo "+key+" "+side,[(p,radius*(1-.19*i),radius*(1-.17*i))
             for i,p in enumerate(joints)],16,skin,linked)
    def leg_weight(i,p,side=side):
        factor=max(0,min(1,(.606-p.z)/.135))
        return {"thigh_"+side:1-factor,"calf_"+side:factor}
    pants_rows=[((sign*.092,.011,.917),.108,.100),((sign*.104,.023,.863),.098,.095),
                ((sign*.111,.017,.768),.093,.083),((sign*.118,.009,.67),.080,.079),
                ((sign*.13,-.014,.534),.063,.066),((sign*.133,-.001,.423),.069,.072),
                ((sign*.137,.014,.308),.053,.058),((sign*.137,.009,.211),.047,.047)]
    tube("Pantalón plisado "+side,pants_rows,32,trouser,leg_weight)
    tube("Caña de bota "+side,[((sign*.135,.010,.349),.066,.071),((sign*.136,.016,.308),.060,.066),
         ((sign*.137,.015,.213),.054,.057),((sign*.137,.003,.143),.051,.059)],32,boot_leather,
         constant("calf_"+side))
    tube("Borde de caña "+side,[((sign*.134,.009,.343),.070,.075),((sign*.134,.010,.329),.071,.076),
         ((sign*.135,.013,.309),.063,.069)],32,leather,constant("calf_"+side))
    boot=[]
    for y,width,depth,height in [(.094,.031,.049,.068),(.048,.056,.059,.079),
                               (-.025,.058,.057,.076),(-.107,.066,.053,.051),
                               (-.197,.064,.037,.044),(-.234,.041,.025,.034),(-.249,.012,.013,.031)]:
        boot.append(((sign*.139,y,height),(1,0,0),(0,0,-1),width,depth))
    def sole(p,a,i):
        p.z=max(.018,p.z)
        return p
    rings("Puntera cosida y suela "+side,boot,36,boot_leather,constant("foot_"+side),True,sole)

def satchel():
    rows=[((.161,.066,.868),(1,0,0),(0,1,0),.034,.026),
          ((.180,.068,.827),(1,0,0),(0,1,0),.068,.045),
          ((.180,.071,.773),(1,0,0),(0,1,0),.067,.048),
          ((.173,.07,.733),(1,0,0),(0,1,0),.053,.037)]
    rings("Cartera de bitácora",rows,32,leather,constant("pelvis"))
    ribbon("Solapa de la cartera",[(.177,.026,.841),(.185,.022,.816),(.177,.023,.787)],
           .071,boot_leather,constant("pelvis"),.003)
    tube("Cierre de la cartera", [((.181,.018,.793),.009,.009),((.181,.012,.803),.012,.011)],
         12,bronze,constant("pelvis"))


satchel()

# Face cross-sections preserve the jaw, cheekbones, eye sockets and a distinct brow.
head_specs=[(1.515,.017,.039,.041),(1.537,-.007,.047,.053),(1.558,-.008,.065,.069),
            (1.583,-.003,.079,.086),(1.613,.004,.089,.089),(1.639,.011,.095,.090),
            (1.666,.015,.097,.089),(1.694,.019,.096,.089),(1.724,.023,.092,.080),
            (1.753,.031,.080,.064),(1.778,.039,.050,.047),(1.791,.040,.019,.019),
            (1.795,.039,.004,.004)]
fine_head=[]
for row in range(len(head_specs)-1):
    left=Vector(head_specs[row]); right=Vector(head_specs[row+1])
    for step in range(5):
        fine_head.append(tuple(left.lerp(right,step/5)))
fine_head.append(head_specs[-1])


def face(p,angle,row):
    front=max(0.,-math.sin(angle))**6
    nose=.044*math.exp(-((p.z-1.634)/.024)**2-(p.x/.028)**2)
    bridge=.017*math.exp(-((p.z-1.662)/.030)**2-(p.x/.019)**2)
    orbit=.013*math.exp(-((p.z-1.667)/.018)**2-((abs(p.x)-.044)/.026)**2)
    brow=.012*math.exp(-((p.z-1.694)/.017)**2-((abs(p.x)-.046)/.036)**2)
    cheek=.013*math.exp(-((p.z-1.63)/.025)**2-((abs(p.x)-.063)/.025)**2)
    mouth=.014*math.exp(-((p.z-1.59)/.019)**2-(p.x/.048)**2)
    p.y-=front*(nose+bridge-orbit+brow+cheek+mouth)
    return p


rings("Cabeza esculpida MDFESTICAL",upright(fine_head),96,skin,constant("head"),True,face)


def globe(name, cx, cy, cz, rx, ry, rz, surface):
    rows=[]
    for i in range(21):
        a=math.pi*i/20
        rows.append(((cx,cy,cz-rz*math.cos(a)),(1,0,0),(0,1,0),max(.0005,rx*math.sin(a)),max(.0005,ry*math.sin(a))))
    return rings(name,rows,32,surface,constant("head"))


for sign in (-1,1):
    globe("Oreja modelada",sign*.093,.015,1.634,.021,.018,.038,skin)
    globe("Concha de oreja",sign*.103,.003,1.636,.011,.011,.023,skin_shadow)
    globe("Globo ocular",sign*.042,-.060,1.667,.018,.0155,.0094,eye)
    globe("Iris",sign*.042,-.0745,1.668,.0095,.003,.0077,iris)
    globe("Pupila",sign*.042,-.0770,1.668,.0047,.0019,.0054,pupil)
    for lower in (False,True):
        points=[]
        for i in range(17):
            t=i/16
            z=1.668+(-1 if lower else 1)*.0095*math.sin(t*math.pi)+.003*(t-.5)
            points.append(((sign*.042+(t-.5)*.043,-.068-.010*math.sin(math.pi*t),z),.0018,.0026))
        tube("Párpado tallado",points,10,skin_shadow if lower else hair,constant("head"))
    brow_path=[((sign*(.018+.048*i/14),-.080+.018*(i/14)**2,
               1.692+.007*math.sin(math.pi*i/14)),.0045,.0034) for i in range(15)]
    tube("Ceja curva",brow_path,10,hair,constant("head"))
    globe("Sombra nasal", sign*.012,-.111,1.624,.007,.003,.0035,skin_shadow)
mouth=[(((i/24-.5)*.059,-.095-.010*math.sin(math.pi*i/24),1.586+
          -.0021*math.sin(math.pi*i/24)),.0022,.0020) for i in range(25)]
tube("Línea de labios",mouth,10,skin_shadow,constant("head"))

# Scalp and swept strands are original geometry with individual silhouettes.
def skull_section(height):
    for start,end in zip(head_specs,head_specs[1:]):
        if height <= end[0]:
            blend = (height - start[0]) / (end[0] - start[0])
            return Vector(start).lerp(Vector(end),blend)
    return Vector(head_specs[-1])


scalp=[]
for row in range(38):
    t=row/37
    for i in range(96):
        a=i*math.tau/96
        front=max(0.,-math.sin(a))
        rear=max(0.,math.sin(a))
        hairline=1.672+.060*front-.061*rear+.005*math.cos(a*4)
        height=hairline+(1.795-hairline)*t
        _,center,wide,deep=skull_section(height)
        sweep=math.sin(17*a+5*t+1.5*math.sin(a*2))
        lift=(.009+(.006+.003*sweep)*math.sin(t*math.pi))*(1.-t**14)
        scalp.append(((wide+lift)*math.cos(a),center+(deep+lift)*math.sin(a),height+.014*t))
scalp_faces=[(r*96+i,r*96+(i+1)%96,(r+1)*96+(i+1)%96,(r+1)*96+i) for r in range(37) for i in range(96)]
scalp_faces.append(tuple(range(len(scalp)-96,len(scalp))))
model("Cabello continuo peinado hacia atrás",scalp,scalp_faces,hair,constant("head"))


def consolidate_skin():
    parts=[obj for obj in rig.children if obj.type=="MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        for modifier in list(obj.modifiers):
            if modifier.type=="SOLIDIFY":
                bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    bpy.context.object.name="Cartógrafa · geometría original"


consolidate_skin()
# Keep the original R02 clip contract while posing the authored skeleton.
def around(bone, axis, angle):
    rest = bone.bone.matrix_local.to_quaternion()
    return rest.inverted() @ Quaternion(Vector(axis), angle) @ rest


def aim_bone(bone, direction):
    rest = bone.bone.matrix_local.to_quaternion()
    parent_rest = bone.parent.bone.matrix_local.to_quaternion()
    neutral = bone.parent.matrix.to_quaternion() @ parent_rest.inverted() @ rest
    world = (neutral @ Vector((0,1,0))).rotation_difference(direction.normalized()) @ neutral
    bone.rotation_quaternion = neutral.inverted() @ world


def reach_pair(upper, lower, goal, bend):
    bpy.context.view_layer.update()
    base = upper.head.copy()
    reach = goal - base
    distance = max(abs(upper.length-lower.length)+.003, min(reach.length, upper.length+lower.length-.002))
    axis = reach.normalized()
    bend = (bend-axis*bend.dot(axis)).normalized()
    along = (upper.length**2-lower.length**2+distance**2)/(2*distance)
    joint = base+axis*along+bend*math.sqrt(max(0.,upper.length**2-along**2))
    aim_bone(upper,joint-base)
    bpy.context.view_layer.update()
    aim_bone(lower,base+axis*distance-joint)
    bpy.context.view_layer.update()


def plant_leg(side, y, lift, heel):
    foot = rig.pose.bones["foot_"+side]
    goal = foot.bone.head_local.copy() + Vector((0,y,lift))
    reach_pair(rig.pose.bones["thigh_"+side], rig.pose.bones["calf_"+side], goal, Vector((0,-1,0)))
    direction = Quaternion(Vector((1,0,0)),heel) @ (foot.bone.tail_local-foot.bone.head_local)
    aim_bone(foot,direction)


def reach_hand(side, goal):
    sign = 1 if side=="l" else -1
    reach_pair(rig.pose.bones["upperarm_"+side], rig.pose.bones["lowerarm_"+side],
               Vector(goal), Vector((sign*.35,.15,-1)))


def stroke(p):
    # Reach, catch, sweep and recovery in body coordinates.
    keys=((0.,.075,-.055,1.87),(.19,.25,-.12,1.76),(.40,.45,-.235,1.42),
          (.62,.28,-.34,1.13),(.78,.095,-.32,1.39),(1.,.075,-.055,1.87))
    for a,b in zip(keys,keys[1:]):
        if p <= b[0]:
            t=(p-a[0])/(b[0]-a[0])
            t=t*t*(3-2*t)
            return Vector(a[1:]).lerp(Vector(b[1:]),t)
    return Vector(keys[-1][1:])


def animate(name, length, arm_amplitude=0, leg_amplitude=0, submerged=False, jump=False, helm=False, task=0):
    rig.animation_data.action = None
    for sample in range(17):
        p = sample/16
        phase = math.tau*p
        frame = 1+round(p*length)
        swing = math.sin(phase)
        for bone in rig.pose.bones:
            bone.rotation_mode = "QUATERNION"
            bone.rotation_quaternion = (1,0,0,0)
        gait = name in ("walk", "run")
        pelvis = rig.pose.bones["pelvis"]
        lowering = -.069 if gait else -.023 if helm else 0.
        bob = (.018 if name=="run" else .010)*math.cos(phase*2) if gait else .005*math.sin(phase)
        pelvis.location = pelvis.bone.matrix_local.to_quaternion().inverted() @ Vector((.012*swing if gait else 0,0,lowering+bob))
        for side, direction in (("l",1),("r",-1)):
            arm = rig.pose.bones["upperarm_"+side]
            elbow = rig.pose.bones["lowerarm_"+side]
            thigh = rig.pose.bones["thigh_"+side]
            knee = rig.pose.bones["calf_"+side]
            lift = .34 if submerged else .35 if helm else .43
            front = direction * swing * arm_amplitude
            if submerged:
                front = .60 + direction*swing*.53
            if helm:
                front = .66 + direction * .035 * swing
            if task and side == "r":
                front = task * math.sin(math.pi*p)
            arm.rotation_quaternion = around(arm,(1,0,0), -front) @ around(arm,(0,1,0), direction*lift)
            elbow.rotation_quaternion = around(elbow,(1,0,0), -.22-abs(front)*.32)
            thigh.rotation_quaternion = around(thigh,(1,0,0), direction * swing * leg_amplitude - (.25 if jump else 0))
            knee.rotation_quaternion = around(knee,(1,0,0), max(0., direction*swing)*leg_amplitude*.85 + (.38 if jump else 0))
            for stem in ("index", "middle", "ring", "pinky"):
                finger = rig.pose.bones[stem+"_02_"+side]
                finger.rotation_quaternion = around(finger,(0,0,1), direction*(.36 if helm else .23))
        spine = rig.pose.bones["spine_02"]
        spine.rotation_quaternion = around(spine,(0,0,1), .045*swing)
        if gait:
            stride, height = (.30,.143) if name=="run" else (.20,.074)
            for offset, side in ((0.,"l"),(.5,"r")):
                t=(p+offset)%1.0
                stance = .51 if name=="run" else .63
                if t < stance:
                    plant_leg(side, stride*(2*t/stance-1), 0., .19*math.sin(math.pi*t/stance)*t/stance)
                else:
                    u=(t-stance)/(1-stance)
                    plant_leg(side, stride*math.cos(math.pi*u), height*math.sin(math.pi*u), -.27*math.sin(math.pi*u))
        if submerged:
            for side, sign in (("l",1),("r",-1)):
                path = stroke((p+(0.09 if sign<0 else 0.0))%1.)
                reach_hand(side,(sign*path.x,path.y,path.z))
                thigh = rig.pose.bones["thigh_"+side]
                knee = rig.pose.bones["calf_"+side]
                foot = rig.pose.bones["foot_"+side]
                kick = math.sin(phase*2)*sign
                thigh.rotation_quaternion=around(thigh,(1,0,0),.16*kick)
                knee.rotation_quaternion=around(knee,(1,0,0),.12+.15*max(0,kick))
                foot.rotation_quaternion=around(foot,(1,0,0),.32)
        if helm:
            for side, sign in (("l",1),("r",-1)):
                reach_hand(side,(sign*.207,-.49,1.15+.009*swing))
        pelvis.keyframe_insert(data_path="location",frame=frame,group=pelvis.name)
        for bone in rig.pose.bones:
            bone.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=bone.name)
    action = rig.animation_data.action
    action.name = name
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, action)
    track.mute = True
    rig.animation_data.action = None


rig.animation_data_create()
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
for track in rig.animation_data.nla_tracks:
    track.mute = False
bpy.context.scene.frame_set(1)
args.output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(args.output), export_animation_mode="NLA_TRACKS",
                          export_animations=True, export_all_influences=False)
