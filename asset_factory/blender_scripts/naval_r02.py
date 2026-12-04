"""Loft four original naval reference assets from longitudinal hull profiles."""
import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from pbr import material

parser = argparse.ArgumentParser()
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
args.output.mkdir(parents=True, exist_ok=True)
oak = material("Roble salino", (.24,.116,.055), .77, .56)
teak = material("Teca oscurecida", (.12,.059,.031), .78, .53)
tar = material("Brea de costuras", (.035,.024,.019), .91)
rail = material("Roble de borda", (.29,.138,.067), .67, .49)
iron = material("Hierro pavonado", (.080,.084,.077), .53)
iron.node_tree.nodes.get("Principled BSDF").inputs["Metallic"].default_value = .76
bronze = material("Bronce de herrajes", (.40,.232,.064), .52)
bronze.node_tree.nodes.get("Principled BSDF").inputs["Metallic"].default_value = .66
canvas = material("Lona marina cruda", (.48,.39,.25), .88, .5)
canvas_dark = material("Lona teñida verde petróleo", (.035,.23,.228), .90, .49)
hemp = material("Cáñamo encerado", (.23,.166,.089), .93, .41)
glass = material("Ojo de buey", (.056,.167,.159), .17)
paint = material("Franja de almagra", (.34,.093,.049), .71, .34)


def mesh(name, points, faces, surface, uvs=None, smooth=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    data.update()
    if surface:
        data.materials.append(surface)
        layout = data.uv_layers.new(name="UVMap")
        for polygon in data.polygons:
            polygon.use_smooth = smooth
            for index in polygon.loop_indices:
                vertex = data.loops[index].vertex_index
                x, y, z = data.vertices[vertex].co
                layout.data[index].uv = uvs[vertex] if uvs else (x+z*.48,y+z*.48)
    node = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(node)
    return node


def strip(name, edge1, edge2, surface, depth=.0):
    points = [tuple(p) for pair in zip(edge1,edge2) for p in pair]
    topology = [(i,i+2,i+3,i+1) for i in range(0,len(points)-2,2)]
    uv = [(i*.031, j*.16) for i in range(len(edge1)) for j in (0,1)]
    node = mesh(name,points,topology,surface,uv,True)
    if depth:
        solidify = node.modifiers.new("Espesor", "SOLIDIFY")
        solidify.thickness = depth
    return node


def tube(name, coordinates, radius, surface, sides=8):
    path = [Vector(point) for point in coordinates]
    points = []
    for index, point in enumerate(path):
        axis = (path[min(index+1,len(path)-1)]-path[max(index-1,0)]).normalized()
        guide = Vector((0,0,1)) if abs(axis.z) < .9 else Vector((1,0,0))
        a = axis.cross(guide).normalized()
        b = axis.cross(a)
        for side in range(sides):
            theta = math.tau*side/sides
            points.append(point+radius*(a*math.cos(theta)+b*math.sin(theta)))
    topology = [tuple(reversed(range(sides)))]
    for row in range(len(path)-1):
        for j in range(sides):
            a = row*sides+j
            b = row*sides+(j+1)%sides
            topology.append((a,b,b+sides,a+sides))
    topology.append(tuple(range(len(points)-sides,len(points))))
    uv = [(i/sides*.3, j/sides) for i in range(len(path)) for j in range(sides)]
    return mesh(name,points,topology,surface,uv,True)


def collider_name(name):
    return f"{name}_{len(bpy.context.collection.objects):03d}-colonly"


def collision(name, x0, x1, y0, y1, z0, z1):
    points = [(x,y,z) for z in (z0,z1) for x,y in ((x0,y0),(x1,y0),(x1,y1),(x0,y1))]
    mesh(collider_name(name),points,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],None)


def cloth(name, position, width, height, sail_type):
    cx,cy,cz=position
    points, uv = [], []
    steps = 19
    for row in range(steps):
        v = row/(steps-1)
        for col in range(steps):
            u = col/(steps-1)
            shape = 1.-.17*v if sail_type=="square" else (1.-.77*v)
            x = cx+(u-.5)*width*shape + (.25*width*v if sail_type!="square" else 0)
            y = cy+.20*width*math.sin(math.pi*u)*math.sin(math.pi*(v*.77+.09))
            y += .035*width*math.sin(u*math.pi*9)*math.sin(math.pi*v)
            z = cz+height*v-.16*height*math.sin(math.pi*u)*(1-v)
            points.append((x,y,z))
            uv.append((u,v))
    faces = [(i,i+1,i+steps+1,i+steps) for i in range(steps*(steps-1)) if i%steps != steps-1]
    sail = mesh(name,points,faces,canvas,uv,True)
    sail.data.materials.append(canvas_dark)
    for polygon in sail.data.polygons:
        if polygon.index//(steps-1) in (2,3):
            polygon.material_index = 1
    skin = sail.modifiers.new("Lona", "SOLIDIFY")
    skin.thickness = .012
    for indices in (range(steps),range(0,len(points),steps),range(steps-1,len(points),steps),range(len(points)-steps,len(points))):
        tube("Costura de la vela",[points[i] for i in indices], max(.009,width*.007),hemp,5)


def mast(y, height, beam, square, flags):
    radius = max(.061,beam*.041)
    tube("Palo y mastelero",[(0,y,0),(0,y+.06,height*.7),(0,y+.18,height)],radius,teak,11)
    for fraction in ([.36,.61,.80] if square else [.36]):
        width = beam * (1.04 - fraction*.46)
        lower = height*fraction
        sail_height = height*(.23 if square else .43)
        cloth("Paño cosido",(0,y-.12,lower),width,sail_height,"square" if square else "gaff")
        tube("Verga curva",[(-width*.48,y-.07,lower+sail_height*.91),(0,y,lower+sail_height),
             (width*.48,y-.07,lower+sail_height*.91)],radius*.56,rail,8)
    for orientation in (-1,1):
        for offset in (-.48,.54):
            tube("Obenque",[(orientation*beam*.43,y+offset,.1),
                (orientation*beam*.24,y+offset*.5,height*.33),(0,y+.08,height*.74)],radius*.20,hemp,6)
        for depth in (.13,.25,.37,.49):
            start = (orientation*beam*.38*(1-depth), y-.48*(1-depth),height*depth)
            end = (orientation*beam*.38*(1-depth), y+.54*(1-depth),height*depth)
            tube("Flechaste",[start,end],radius*.09,hemp,5)
    if flags:
        strip("Gallardete",[(0,y+.18,height),(0,y-.54,height-.06),(0,y-1.03,height+.04)],
              [(0,y+.18,height-.26),(0,y-.54,height-.23),(0,y-1.03,height+.04)],paint,.01)


def aft_cabin(length, beam, decks):
    if decks < 2:
        return
    stern=-length*.433
    fore=-length*.287
    half=beam*.29
    height=1.90 if decks==3 else 1.48
    for side in (-1,1):
        for rung in range(13):
            z0=rung*height/13
            z1=(rung+1)*height/13
            x0=side*half*(1-.09*z0/height)
            x1=side*half*(1-.09*z1/height)
            strip("Costado del alcázar",[(x0,stern,z0),(x0,fore,z0)],
                  [(x1,stern,z1),(x1,fore,z1)],paint if rung in (2,3) else (oak if rung%3 else teak),.067)
        tube("Friso exterior",[(side*half*.96,stern,.19),(side*half*.96,fore,.19)],.052,bronze,7)
        for x in (side*half*.53,side*half*.84):
            tube("Pilastra de cámara",[(x,stern,.12),(x,stern-.016,.84),(x*.98,stern,height*.91)],.078,rail,9)
    for plank in range(21):
        x0=-half+2*half*plank/21
        x1=-half+2*half*(plank+1)/21
        z0=height+.14*(1-(x0/half)**2)
        z1=height+.14*(1-(x1/half)**2)
        strip("Techo curvo del camarote",[(x0,stern-.17,z0),(x0,fore+.14,z0)],
              [(x1,stern-.17,z1),(x1,fore+.14,z1)],teak if plank%4 else rail,.085)
    for plank in range(12):
        z0=plank*height/12
        z1=(plank+1)*height/12
        strip("Espejo de popa",[(-half,stern,z0),(half,stern,z0)],
              [(-half,stern,z1),(half,stern,z1)],paint if plank%4==1 else oak,.073)
    for x in (-half*.61,0,half*.61):
        width=half*.22
        bottom=height*.35
        top=height*.72
        y=stern-.067
        loop=[(x-width,y,bottom),(x+width,y,bottom),(x+width,y,top-.09),
              (x+width*.6,y,top),(x-width*.6,y,top),(x-width,y,top-.09)]
        window=mesh("Cristal de la galería",loop,[tuple(range(6))],glass)
        glass_depth=window.modifiers.new("Vidrio","SOLIDIFY");glass_depth.thickness=.012
        tube("Marco de bronce de galería",loop+[loop[0]],.041,bronze,9)
        tube("Parteluz",[(x,y-.021,bottom),(x,y-.021,top)],.022,rail,7)
    for z in (.16,height*.85):
        tube("Moldura continua de popa",[(-half,stern-.107,z),(0,stern-.18,z),(half,stern-.107,z)],.064,bronze,9)


def loft(length, beam, depth, decks, masts):
    count = 49
    stations = [i/(count-1) for i in range(count)]
    def profile(t,q,side=1):
        width = beam*.5*(.055+.945*math.sin(math.pi*t)**.54)*(1.+.14*math.sin(math.pi*2*t))
        sheer = .055*length*abs(2*t-1)**3.1
        z = -depth*max(0.,1-q)**1.18 + sheer*q*q
        shape = max(.0,math.sin(q*math.pi*.5))**.83
        y = (t-.50)*length - .12*length*(t-.5)*max(0.,1-q)**2
        return (side*width*shape,y,z)
    for side in (-1,1):
        for row in range(14):
            material_index = paint if row == 11 else tar if row == 0 else (oak if row%3 else teak)
            edge1=[profile(t,row/14-.0015,side) for t in stations]
            edge2=[profile(t,(row+1)/14+.0015,side) for t in stations]
            if side<0:
                edge1,edge2=edge2,edge1
            strip("Traca curva de casco",edge1,edge2,material_index,.055)
        shape = [profile(t,q,side) for q in (0.,.17,.36,.54,.73,.90,1.) for t in stations]
        faces = [(r*count+k,r*count+k+1,(r+1)*count+k+1,(r+1)*count+k)
                 for r in range(6) for k in range(count-1)]
        if side<0:
            faces=[face[::-1] for face in faces]
        mesh(collider_name("Interior casco"),shape,faces,None)
        rail_path = [profile(t,1,side) for t in stations]
        tube("Regala continua",rail_path,.053+beam*.014,rail)
        for q in (.72,.89):
            tube("Cintón longitudinal",[profile(t,q,side) for t in stations],.037+beam*.008,teak)
        for at in range(3, len(stations)-3, 3):
            t = stations[at]
            x,y,z = profile(t,1,side)
            tube("Balaustre tallado",[(x*.97,y,z),(x*.973,y,z+.34),(x*.99,y,z+.66)],.036,rail,7)
        tube("Pasamanos",[(x*.99,y,z+.66) for x,y,z in rail_path],.044,rail)
        for t in (.14,.22,.31,.39,.55,.64,.73,.82,.89):
            rib = [profile(t,q/10,side) for q in range(2,10)]
            tube("Cuaderna interior",[(x*.94,y,z+.045) for x,y,z in rib],.045+beam*.009,teak)
    tube("Quilla labrada",[profile(t,0) for t in stations],.060+beam*.018,teak)
    for terminus in (.018,.982):
        center = [profile(terminus,q/16) for q in range(17)]
        tube("Roda o codaste",[tuple((0,y,z)) for _,y,z in center],.056+beam*.019,rail)
    hatch = decks > 0
    for y0,y1,xgap in [(-length*.43,-length*.16,0),(-length*.16,length*.21,.63 if hatch else 0),
                       (length*.21,length*.43,0)]:
        for side in (-1,1):
            for index in range(12):
                f0, f1 = index/12, (index+1)/12
                left,right=[],[]
                for index_z in range(17):
                    y=y0+(y1-y0)*index_z/16
                    x,_,_=profile(y/length+.50,.98)
                    avail = max(.03, x-xgap)
                    left.append((side*(xgap+avail*f0),y,.035))
                    right.append((side*(xgap+avail*f1-.004),y,.035))
                strip("Entablado de cubierta",left,right,oak if index%3 else rail,.078)
        # Contiguous traversable center paths around the hatch.
        width=beam*(.23 if xgap else .34)
        if xgap:
            for sign in (-1,1):
                a,b=sorted((sign*xgap,sign*(xgap+width)))
                collision("Senda cubierta",a,b,y0,y1,-.06,.036)
        else:
            collision("Senda cubierta",-width,width,y0,y1,-.06,.036)
    for level in range(decks):
        z = -1.94 * (level + 1)
        half = beam*.29
        aft,fore=-length*(.38-level*.035), length*(.31-level*.025)
        for index in range(16):
            x0 = -half + 2*half*index/16
            x1 = -half + 2*half*(index+1)/16-.007
            strip("Piso de bodega",[(x0,aft,z),(x0,fore,z)],[(x1,aft,z),(x1,fore,z)],teak if index%3 else oak,.069)
        collision("Piso bodega",-half,half,aft,fore,z-.12,z)
        step_count=16
        for step in range(step_count):
            yy = -.11*length + step*.15 + level*.68
            elevation = z + step*.121
            strip("Peldaño tallado",[(-.55,yy,elevation),(-.55,yy+.145,elevation)],
                [(.55,yy,elevation),(.55,yy+.145,elevation)], rail,.055)
        lower_y=-.11*length+level*.68
        run=step_count*.15
        grade=[(-.57,lower_y,z),(.57,lower_y,z),(.57,lower_y+run,z+1.94),
               (-.57,lower_y+run,z+1.94)]
        ramp=mesh(collider_name("Rampa sobre escalones"),grade,[(0,1,2,3)],None)
        margin=ramp.modifiers.new("Colisión de ambas caras","SOLIDIFY")
        margin.thickness=.035
        bpy.context.view_layer.objects.active=ramp
        bpy.ops.object.modifier_apply(modifier=margin.name)
    for index in range(masts):
        y = length*(.28-(index+1)/(masts+1)*.57)
        mast(y, beam*(1.48-index*.11)+.90,beam, masts>1,True)
    aft_cabin(length,beam,decks)
    rear = -length*.41
    for side in (-1,1):
        for index in range(3 if decks else 1):
            x=side*(.18+index*beam*.12)
            points=[(x+.133*math.cos(i*math.tau/24),rear,-.36+.15*math.sin(i*math.tau/24)) for i in range(25)]
            tube("Marco de bronce",points,.027,bronze,7)
            mesh("Ventana de popa",points[:-1],[tuple(range(24))],glass)
    tube("Ornamento de proa",[(0,length*.476,.31),(0,length*.51,.54),(.18,length*.55,.58),
         (.23,length*.56,.45),(.15,length*.546,.39)],.038,bronze,8)


def raft():
    for side in (-1,1):
        x=side*.66
        tube("Patín curvado",[(x, -1.95,-.05),(x,-1.0,-.26),(x,1.35,-.24),(x,2.0,-.045)],.177,teak,12)
    for index in range(15):
        x=(index-7)*.13
        drift=(1.-abs(index-7)/16)*.29
        strip("Entarimado",[(x-.062,-1.65-drift,.02),(x-.062,1.65+drift,.02)],
              [(x+.060,-1.65-drift,.02),(x+.060,1.65+drift,.02)],oak if index%4 else rail,.12)
    for y in (-1.35,-.70,.83,1.42):
        tube("Traviesa", [(-.86,y,-.14),(.86,y,-.14)],.097,teak,11)
        for x in (-.66,.66):
            wraps=[(x+.13*math.cos(i*math.pi/9),y-.056+.105*i/36,-.12+.115*math.sin(i*math.pi/9)) for i in range(37)]
            tube("Amarre de cruce",wraps,.017,hemp,6)
    mast(.12,3.45,1.88,False,True)
    collision("Cubierta de balsa",-.89,.89,-1.78,1.78,-.10,.03)


def finish(name):
    visuals = [node for node in bpy.context.collection.objects if not node.name.endswith("-colonly")]
    bpy.ops.object.select_all(action="DESELECT")
    for node in visuals:
        bpy.context.view_layer.objects.active = node
        node.select_set(True)
        for modifier in list(node.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.context.view_layer.objects.active = visuals[0]
    bpy.ops.object.join()
    bpy.context.object.name = name
    bpy.ops.export_scene.gltf(filepath=str(args.output/(name+".glb")),export_apply=True,
                             export_animations=False)


for name,dimensions in {"raft_ref_r02":None,"sloop_r02":(9.8,3.1,2.52,1,1),
                        "frigate_r02":(16.4,4.35,4.75,2,2),"galleon_r02":(21.6,6.1,6.67,3,3)}.items():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    if dimensions:
        loft(*dimensions)
    else:
        raft()
    finish(name)


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
mast(.21,3.12,1.51,False,True)
for node in bpy.context.collection.objects:
    for vertex in node.data.vertices:
        vertex.co.x += .48
for side in (-1,1):
    x=side*.66
    tube("Patín curvado", [(x,-.95,-.06),(x,-.72,-.23),(x,.76,-.22),(x,.96,-.05)],.147,teak,11)
    for y in (-.72,.66):
        wraps=[(x+.14*math.cos(i*math.pi/8),y-.052+.104*i/32,-.116+.13*math.sin(i*math.pi/8)) for i in range(33)]
        tube("Trinca de quilla",wraps,.018,hemp,6)
finish("rig_live_r02")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for index in range(8):
    x=(index-3.5)*.231
    lower=[];upper=[]
    for row in range(22):
        t=row/21
        y=(t-.5)*1.91
        wriggle=.010*math.sin(t*8+index*1.4)
        curl=.032*(abs(2*t-1)**3)+.011*math.sin(t*8.1+index)
        width=.112*(.88+.12*math.sin(math.pi*t))
        lower.append((x-width+wriggle,y,.12+curl))
        upper.append((x+width+wriggle,y,.12+curl-.004))
    board=strip("Tabla de teca cortada a mano",lower,upper,rail if index in (0,4,7) else oak,.192)
    bevel=board.modifiers.new("Redondeo de canto","BEVEL")
    bevel.width=.027
    bevel.segments=3
    if index%3==0:
        for y in (-.72,.69):
            tube("Espiga visible",[(x,y,.129),(x+.001,y,.157)],.016,teak,9)
finish("deck_live_r02")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for course in range(4):
    outer=[];inner=[]
    for j in range(29):
        t=j/28
        extremity=abs(2*t-1)
        y=(t-.5)*1.96
        z=-.422+course*.126+.049*extremity**3.2
        x=.683+.094*course+.083*math.sin(math.pi*t)
        outer.append((x,y,z))
        inner.append((x+.075,y,z+.123))
    strip("Traca orgánica de ceñida",outer,inner,
          [teak,oak,paint,rail][course],.045)
tube("Regala de media caña",[(.951+.070*math.sin((i/28)*math.pi),(i/28-.5)*1.96,
     .132+.044*abs(2*i/28-1)**3) for i in range(29)],.043,rail,10)
for y in (-.67,.70):
    arc=[(.982+.052*math.cos(i*math.tau/22),y + i*.0032,-.075+.135*math.sin(i*math.tau/22))
         for i in range(45)]
    tube("Ligadura de fibra sobre la borda",arc,.016,hemp,7)
finish("hull_edge_r02")

# Independently installed fittings, built to the same keel and cell pivots.
azure = material("Esmalte de la marea", (.028,.285,.299), .48, .27)
vermilion = material("Paño rojo de tormenta", (.43,.066,.037), .78, .32)
violet = material("Vidrio violeta de bruma", (.22,.044,.39), .32)
violet.node_tree.nodes.get("Principled BSDF").inputs["Emission Color"].default_value=(.31,.045,.74,1)
violet.node_tree.nodes.get("Principled BSDF").inputs["Emission Strength"].default_value=1.15


def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def upgrade_sail(level):
    mast(.12,3.65 if level==1 else 4.05,1.89 if level==1 else 2.20,False,True)
    if level==2:
        cloth("Foquilla de brisa",(-.45,.83,1.19),.93,1.25,"gaff")
        tube("Botalón de proa",[(0,.05,.18),(0,1.1,.37),(0,1.58,.59)],.062,rail,10)
        tube("Estay de foquilla",[(0,1.58,.59),(0,.85,1.6),(0,.29,3.82)],.018,hemp,6)
    for node in bpy.context.collection.objects:
        for vertex in node.data.vertices:
            vertex.co.x+=.43
        if "Paño" in node.name or "Foquilla" in node.name:
            node.data.materials[0]=canvas_dark if level==1 else vermilion
            if len(node.data.materials)>1:
                node.data.materials[1]=canvas
    for side in (-1,1):
        x=side*.65
        tube("Patín de quilla",[(x,-.93,-.11),(x,-.68,-.29),(x,.66,-.28),(x,.97,-.05)],
             .137,teak,11)


def reinforced_edge(level):
    for course in range(6):
        lower=[];upper=[]
        for index in range(36):
            t=index/35
            y=(t-.5)*1.96
            z=-.524+course*.117+.054*abs(2*t-1)**3
            x=.64+.066*course+.13*math.sin(math.pi*t)**.7
            lower.append((x,y,z))
            upper.append((x+.068,y,z+.116))
        colors=([tar,teak,oak,azure,teak,rail] if level==1 else [tar,iron,teak,paint,iron,rail])
        strip("Traca reforzada de perfil curvo",lower,upper,colors[course],.064)
    for z,radius in ((.178,.045),(-.19,.025)):
        tube("Moldura brillante",[(.976+.085*math.sin(i*math.pi/35),(i/35-.5)*1.96,
             z+.038*abs(2*i/35-1)**2) for i in range(36)],radius,bronze if z<0 else teak,10)
    for index in range(11):
        y=(index-5)*.162
        x=.965+.081*math.cos(y*1.58)
        tube("Botón remachado",[(x-.020,y,-.071),(x+.010,y,-.071)], .019,bronze,8)
    if level==2:
        for y in (-.54,0,.54):
            loop=[(.994+.093*math.cos(math.pi*i/16),y+.077*math.cos(math.tau*i/32),
                   -.131+.074*math.sin(math.tau*i/32)) for i in range(33)]
            tube("Escudete de bronce",loop,.016,bronze,7)


def haze_caster(level):
    # A fantasy emitter. Its axial ornaments are decorative, with no real mechanism.
    x=-.53
    for rail_x in (x-.16,x+.16):
        tube("Trineo del emisor",[(rail_x,.37,.17),(rail_x,.70,.143),(rail_x,1.08,.18)],
             .068,teak,10)
    for axis_y in (.44,.81):
        tube("Soporte de bronce",[(x-.23,axis_y,.21),(x-.13,axis_y,.39),(x,axis_y,.48),
             (x+.13,axis_y,.39),(x+.23,axis_y,.21)],.062,bronze,10)
    length=1.26 if level==1 else 1.45
    tube("Columna de cuarzo astral",[(x,.46,.46),(x,.68,.51),(x,.96,.58),(x,length,.63)],
          .091 if level==1 else .101,azure if level==1 else violet,14)
    for center,scale in ((.53,.104),(.81,.124),(length-.066,.149),(length,.161)):
        path=[(x+scale*math.cos(i*math.tau/32),center+.02*math.cos(i*math.tau/32),
               .49+(center-.52)*.17+scale*math.sin(i*math.tau/32)) for i in range(33)]
        tube("Aro filamentado de bruma",path,.022 if level==1 else .031,bronze,10)
    for sign in (-1,1):
        tube("Contrafuerte ornamental",[(x+sign*.087,.63,.52),(x+sign*.21,.81,.68),
             (x+sign*.17,1.01,.66),(x+sign*.119,length,.60)],.034,iron,9)


def sparring_buoy():
    stem=[(0,0,-.24),(0,0,-.13),(0,0,.30),(0,0,.41)]
    tube("Boyarín de cedro",stem,.155,teak,18)
    tube("Pértiga de blancos",[(0,0,.24),(0,0,.63),(0,0,1.06)],.043,rail,10)
    for radius,mat in ((.40,rail),(.294,vermilion),(.172,canvas),(.067,azure)):
        curve=[(radius*math.cos(i*math.tau/48),.022,.91+radius*math.sin(i*math.tau/48)) for i in range(49)]
        tube("Aro estable del blanco",curve,.035 if radius>.10 else .027,mat,9)
    tube("Couce de boya",[(.11,.03,-.142),(.14,-.02,-.33),(.01,.02,-.48)],.029,iron,7)


def dock_pavilion():
    for x in (-1.7,-.58,.58,1.7):
        for y in (-2.20,.22,2.46):
            tube("Pilote de marea",[(x,y,-2.0),(x+.018,y,.02),(x+.011,y,.31)],.132,teak,12)
            helix=[(x+.163*math.cos(i*math.tau/22),y+.157*math.sin(i*math.tau/22),-.22+.009*i)
                   for i in range(34)]
            tube("Amarre del muelle",helix,.016,hemp,7)
    for i in range(21):
        x=(i-10)*.164
        strips=[(x-.079,-2.33,.091),(x-.074,-.34,.105),(x-.077,2.72,.126)]
        far=[(p+.156,q,z+.009) for p,q,z in strips]
        strip("Tabla del muelle",strips,far,rail if i%5==0 else oak,.168)
    for side in (-1,1):
        for y in (-.39,2.2):
            tube("Pórtico de ligaduras",[(side*1.54,y,.1),(side*1.53,y,1.88),
                 (side*1.47,y,2.59)],.105,teak,12)
            tube("Riostra escuadrada",[(side*1.51,y,1.67),(side*1.10,y,2.49)],
                 .077,rail,9)
        tube("Alero longitudinal",[(side*1.83,-.63,2.47),(side*1.82,.67,2.62),
            (side*1.80,2.45,2.49)],.142,teak,10)
        for index in range(9):
            t=index/9
            left=[(side*(1.87*t),y,3.42-.88*(t**.78)) for y in (-.68,.41,1.58,2.54)]
            t=(index+1)/9
            right=[(side*(1.87*t),y,3.42-.88*(t**.78)) for y in (-.68,.41,1.58,2.54)]
            strip("Tejado de lona cosida",left,right,canvas if index%4 else canvas_dark,.031)
    tube("Cumbrera curva",[(0,-.74,3.37),(0,.66,3.56),(0,2.56,3.37)],.103,rail,12)
    for side in (-1,1):
        for y in (-1.85,-1.24,-.56):
            tube("Pasamano",[(side*1.62,y,.08),(side*1.65,y,.76)],.052,teak,8)
    collision("Pasarela del astillero",-1.75,1.75,-2.34,2.64,-.04,.107)


for name, build in {
    "fitting_sail_1":lambda:upgrade_sail(1),"fitting_sail_2":lambda:upgrade_sail(2),
    "fitting_hull_1":lambda:reinforced_edge(1),"fitting_hull_2":lambda:reinforced_edge(2),
    "fitting_cannon_1":lambda:haze_caster(1),"fitting_cannon_2":lambda:haze_caster(2),
    "range_buoy_r02":sparring_buoy,"dock_pavilion_r02":dock_pavilion,
}.items():
    reset()
    build()
    finish(name)

# Cutwater fitted to the exposed forward end of the centerline.
reset()
for side in (-1,1):
    for course in range(5):
        keel=[]; lip=[]
        for row in range(27):
            t=row/26
            lateral=.055+.91*(1-t)**.83
            z=-.36+.117*course+.22*t*t
            x=side*lateral*(.66+course*.075)
            keel.append((x,.67+.79*t,z))
            lip.append((x*(1.08+.02*t),.67+.79*t,z+.12))
        if side<0:
            keel,lip=lip,keel
        strip("Roda de doble curvatura",keel,lip,[teak,oak,teak,paint,rail][course],.05)
    tube("Cintón de la roda",[(side*(.05+.92*(1-i/26)**.83),.67+.81*i/26,
        .21+.22*(i/26)**2) for i in range(27)],.029,bronze,10)
    for n in range(5):
        t=.11+n*.14
        width=.05+.92*(1-t)**.83
        tube("Espiga de latón",[(side*width,.67+.81*t,.13+.22*t*t),
            (side*(width+.017),.67+.81*t,.13+.22*t*t)],.016,bronze,8)
for beam_index in range(9):
    y=.67+.77*beam_index/9
    t=(y-.67)/.81
    width=.055+.91*(1-t)**.83
    strip("Cubierta de proa", [(-width,y,.215+.18*t*t),(-width*.95,y+.091,.216+.18*t*t)],
          [(width,y,.215+.18*t*t),(width*.95,y+.091,.216+.18*t*t)],oak,.065)
tube("Remate de proa",[(0,1.34,.33),(0,1.54,.48),(.016,1.57,.60),(0,1.48,.633)],.048,bronze,11)
finish("prow_r02")

reset()
tube("Columna tallada de gobierno",[(0,.52,.125),(0,.54,.49),(0,.56,.92),(0,.54,1.21)],.10,teak,14)
for z in (.23,.91,1.13):
    ring=[(.108*math.cos(i*math.tau/32),.54+.108*math.sin(i*math.tau/32),z) for i in range(33)]
    tube("Collar de latón",ring,.025,bronze,9)
finish("helm_pedestal_r02")

reset()
for radius,thickness,surface in ((.267,.031,rail),(.251,.014,bronze)):
    ring=[(radius*math.cos(i*math.tau/48),0., radius*math.sin(i*math.tau/48)) for i in range(49)]
    tube("Aro de gobierno",ring,thickness,surface,11)
for spoke in range(8):
    a=spoke*math.tau/8
    points=[(radius*math.cos(a),0.,radius*math.sin(a)) for radius in (.04,.144,.22,.31)]
    tube("Radio y empuñadura",points,.022,teak,10)
tube("Buje",[(0,-.078,0),(0,.084,0)],.075,bronze,16)
finish("helm_wheel_r02")
