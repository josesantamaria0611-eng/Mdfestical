"""Author the Amber Gates shoreline kit, using hand-specified sections and curved foliage."""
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
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
args.output.mkdir(parents=True,exist_ok=True)
randomizer=random.Random(224)
cream=material("Estrato ocre cálido",(.55,.356,.183),.91,.31)
white=material("Estrato marfil erosionado",(.61,.50,.343),.86,.30)
gray=material("Estrato en sombra azul",(.238,.242,.249),.92,.38)
rust=material("Hierro natural en las vetas",(.408,.239,.109),.93,.31)
bark=material("Corteza de árbol salino",(.185,.085,.050),.84,.42)
spruce=material("Follaje verde profundo",(.023,.122,.103),.86,.28)
jade=material("Follaje jade joven",(.072,.281,.183),.85,.30)
lime=material("Brotes verde dorado",(.203,.426,.176),.80,.31)
ember=material("Abanicos anaranjados de costa",(.54,.148,.065),.83,.36)
scarlet=material("Reborde coral rojizo",(.52,.061,.042),.82,.28)


def mesh(name,vertices,faces,materials,coordinates=None,smooth=True):
    data=bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.update()
    for owning in materials:
        data.materials.append(owning)
    tex=data.uv_layers.new()
    for face in data.polygons:
        face.use_smooth=smooth
        normal=face.normal
        drop=max(range(3),key=lambda axis:abs(normal[axis]))
        axes=[axis for axis in range(3) if axis!=drop]
        for index in face.loop_indices:
            vertex=data.loops[index].vertex_index
            point=data.vertices[vertex].co
            tex.data[index].uv=coordinates[vertex] if coordinates else (point[axes[0]]*.62,point[axes[1]]*.53)
    node=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(node)
    return node


def rock_strata(center,height,width,depth,twist):
    n=31
    shaped=[(0.,1.23),(.051,1.19),(.14,1.10),(.196,.96),(.226,1.07),(.28,1.09),
         (.334,.94),(.38,.88),(.44,.95),(.47,.89),(.511,.78),(.58,.74),
         (.624,.90),(.65,.82),(.691,.65),(.752,.71),(.781,.64),(.88,.59),
         (.925,.52),(.951,.43),(1.,.17)]
    verts=[]
    outline=[.89+.15*math.sin(i*math.tau*5/n+twist)+.06*math.cos(i*math.tau*9/n) for i in range(n)]
    for r,(a,radius) in enumerate(shaped):
        for j in range(n):
            angle=j*math.tau/n+twist+.20*a
            cracked=.06*math.sin(7*angle+r*1.18)+.024*math.cos(r*2.1+j*.8)
            x=(radius*outline[j]+cracked)*math.cos(angle)*width
            y=(radius*outline[j]+cracked)*math.sin(angle)*depth
            z=height*a+.19*math.cos(angle*3+a*9)+.08*math.sin(angle*7+r*.77)
            verts.append((center[0]+x+(.48*a+.31*math.sin(a*3))*width,
                          center[1]+y+.27*math.sin(a*4)*depth,center[2]+z))
    faces=[tuple(reversed(range(n)))]
    for r in range(len(shaped)-1):
        for j in range(n):
            idx=r*n+j
            end=r*n+(j+1)%n
            faces.extend([(idx,end,end+n),(idx,end+n,idx+n)])
    faces.append(tuple(range((len(shaped)-1)*n,len(shaped)*n)))
    rock=mesh("Farallón de arenisca tallado por la marea",verts,faces,[cream,white,gray,rust])
    for face in rock.data.polygons:
        band=max(0,(face.index-1)//(2*n))
        face.material_index=2 if band in (1,5,13,16) else 3 if band in (3,8,11) else 1 if band in (4,10,14,15,18,19) else 0
        face.use_smooth=band not in (1,3,5,8,10,11,14,16,18)


def stacks():
    rock_strata((0,0,-.32),8.4,2.64,2.11,.10)
    rock_strata((-1.45,-1.83,-.12),4.8,1.94,1.54,.47)
    rock_strata((1.85,.94,-.22),6.31,1.57,1.48,.93)
    rock_strata((-.24,1.5,-.08),3.34,2.20,1.84,.72)


def tube(name,centers,radii,material_index,sides=13):
    verts=[]
    for r, coord in enumerate(centers):
        point=Vector(coord)
        axis=(Vector(centers[min(r+1,len(centers)-1)])-Vector(centers[max(0,r-1)])).normalized()
        guide=Vector((0,1,0)) if abs(axis.y)<.87 else Vector((0,0,1))
        first=axis.cross(guide).normalized()
        second=axis.cross(first)
        for index in range(sides):
            a=index*math.tau/sides
            radius=radii[r]*(1+.11*math.cos(a*5+r*.45))
            verts.append(point+radius*(first*math.cos(a)+second*math.sin(a)))
    faces=[tuple(reversed(range(sides)))]
    for r in range(len(centers)-1):
        for index in range(sides):
            a=r*sides+index
            b=r*sides+(index+1)%sides
            faces.append((a,b,b+sides,a+sides))
    faces.append(tuple(range(len(verts)-sides,len(verts))))
    mesh(name,verts,faces,[material_index])


def frond(origin,heading,length,pitch,surface):
    u=Vector((math.cos(heading),math.sin(heading),pitch)).normalized()
    tangent=Vector((-u.y,u.x,0)).normalized()
    verts=[];uv=[]
    for row in range(18):
        t=row/17
        for col in range(5):
            side=col/2-1
            half=length*.224*math.sin(math.pi*(.025+.96*t))*(1+.11*math.sin(row*2.52))
            apex=Vector(origin)+u*length*t+tangent*side*half
            apex.z+=length*(.19*math.sin(math.pi*t)-.107*t*t)-abs(half*side)*.47
            verts.append(apex)
            uv.append((col/4,t))
    faces=[(i,i+1,i+6,i+5) for i in range(85) if i%5!=4]
    leaf=mesh("Hoja coriácea acanalada",verts,faces,[surface],uv)
    mod=leaf.modifiers.new("Espesor de hoja","SOLIDIFY");mod.thickness=.009


def canopy():
    tube("Tronco dividido con raíces",[(0,0,-.08),(.11,-.02,.39),(.24,.07,1.35),
        (.37,.12,2.30),(.47,.09,3.06),(.53,-.06,3.42)],[.27,.21,.16,.12,.078,.032],bark)
    for i in range(8):
        angle=i*math.tau/8
        dx,dy=math.cos(angle),math.sin(angle)
        tube("Raíz de afloramiento",[(dx*1.04,dy*.72,-.08),(dx*.56,dy*.46,.04),(.13+dx*.23,dy*.18,.65)],
             [.027,.076,.126],bark,9)
    for i in range(10):
        angle=i*2.39996
        width=randomizer.uniform(.99,1.96)
        end=(.41+math.cos(angle)*width,.12+math.sin(angle)*width,2.65+i*.095)
        tube("Rama torcida",[(.29,.10,1.86+i*.104),(.47+.55*width*math.cos(angle),.24+.59*width*math.sin(angle),2.28+i*.09),
            end],[.083,.049,.018],bark,9)
        for leaf in range(14):
            offset=leaf*2.39996
            contact=(end[0]+.11*math.cos(offset),end[1]+.11*math.sin(offset),end[2]+.044*leaf)
            frond(contact,offset,randomizer.uniform(.55,.96),randomizer.uniform(-.40,.46),
                  [spruce,jade,jade,lime][(i+leaf)%4])


def scrub():
    for i in range(24):
        angle=i*2.39996
        origin=(.17*math.cos(angle)*i/24,.17*math.sin(angle)*i/24,.014+i*.011)
        frond(origin,angle,randomizer.uniform(.28,.88),randomizer.uniform(.12,.74),
              [spruce,jade,lime][i%3])


def coral_ledges():
    for n in range(15):
        yaw=n*2.39996
        center=Vector((.46*math.cos(yaw),.35*math.sin(yaw),.21+n*.062))
        radius=randomizer.uniform(.21,.66)
        rim=[]
        for coast in range(43):
            a=coast*math.tau/42
            irregular=1.+.11*math.sin(a*6+n)+.066*math.cos(a*11)
            rim.append(center+Vector((radius*math.cos(a)*irregular,radius*math.sin(a)*.69*irregular,
                radius*(.135*math.sin(a*4)+.071*math.cos(a*9)+.22))))
        points=[center]+rim[:-1]
        faces=[(0,1+i,1+(i+1)%42) for i in range(42)]
        shelf=mesh("Repisa de coral anaranjada",points,faces,[ember])
        mod=shelf.modifiers.new("Estrato poroso","SOLIDIFY");mod.thickness=.061
        tube("Borde lobulado",rim,[.022+radius*.033]*len(rim),scarlet,8)


def join(name):
    bpy.ops.object.select_all(action="DESELECT")
    objects=list(bpy.context.collection.objects)
    for obj in objects:
        bpy.context.view_layer.objects.active=obj
        obj.select_set(True)
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.context.view_layer.objects.active=objects[0]
    if len(objects)>1:
        bpy.ops.object.join()
    bpy.context.object.name=name


for name,build in {"amber_stacks_r02":stacks,"saltwind_tree_r02":canopy,"jade_scrub_r02":scrub,
                   "ember_ledge_r02":coral_ledges}.items():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    build()
    join(name)
    bpy.ops.export_scene.gltf(filepath=str(args.output/(name+".glb")),export_apply=True,export_animations=False)
