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
