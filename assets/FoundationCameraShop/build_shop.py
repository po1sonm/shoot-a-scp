"""Build the camera shop from the latest reference. X along frontage, -Y front, Z up.
Dimensions are in studs. The asset root is on the ground at the footprint center.
"""
import json
import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parent
ATLAS = {
    key:(i*256+30,30,i*256+226,226)
    for i,key in enumerate(("graphite","shell","edge","steel","dark","panel","navy","black"))
}
ATLAS.update(
    sign=(10,283,1414,554), badge=(1458,280,2023,814),
    monitor=(9,600,694,1002), service=(741,599,1090,771),
    hazard=(1134,595,1334,685), optical=(741,810,1090,1004),
)

def chamfer(width, height, cut):
    x,z=width/2,height/2
    k=min(cut,x*.98,z*.98)
    return [(-x+k,-z),(x-k,-z),(x,-z+k),(x,z-k),
            (x-k,z),(-x+k,z),(-x,z-k),(-x,-z+k)]

class Builder:
    def __init__(self):
        self.verts=[]
        self.faces=[]
        self.tiles=[]
        self.graphics={}

    def append(self, points, faces, tiles):
        start=len(self.verts)
        self.verts.extend(points)
        self.faces.extend(tuple(start+i for i in face) for face in faces)
        self.tiles.extend(tiles)

    def loft(self, loops, tile, bevel_tile=None):
        n=len(loops[0])
        last=(len(loops)-1)*n
        faces=[tuple(reversed(range(n))),tuple(range(last,last+n))]
        tiles=[tile,tile]
        for j in range(len(loops)-1):
            a=j*n
            faces.extend((a+i,a+(i+1)%n,a+n+(i+1)%n,a+n+i) for i in range(n))
            tiles.extend([bevel_tile if bevel_tile and j in (0,len(loops)-2) else tile]*n)
        self.append([p for ring in loops for p in ring],faces,tiles)

    def box(self,x,y,z,w,d,h,cut,tile,bevel=.075, trim=None):
        b=min(bevel,w*.15,d*.15,h*.24)
        rings=[(-h/2,b),(-h/2+b,0),(h/2-b,0),(h/2,b)] if b>.0001 else [(-h/2,0),(h/2,0)]
        self.loft([[(x+i,y+j,z+k) for i,j in chamfer(w-2*t,d-2*t,cut)] for k,t in rings],tile,trim)

    def plate(self,x,y,z,w,h,d,cut,tile, bevel=.05, trim=None, transform=None):
        b=min(bevel,w*.15,h*.15,d*.24)
        rings=[(-d/2,b),(-d/2+b,0),(d/2-b,0),(d/2,b)] if b>.0001 else [(-d/2,0),(d/2,0)]
        points=[[(x+i,y+k,z+j) for i,j in chamfer(w-2*t,h-2*t,cut)] for k,t in rings]
        if transform is not None:
            points=[[tuple(transform@Vector(p)) for p in ring] for ring in points]
        self.loft(points,tile,trim)

    def profile(self,profile,front,back,tile):
        self.loft([[(x,y,z) for x,z in profile] for y in (front,back)],tile)

    def circular(self,x,y,z,inner,outer,depth,tile,n=32):
        points=[]
        if inner==0:
            loops=[]
            for dy in (-depth/2,depth/2):
                loops.append([(x+outer*math.cos(i*math.tau/n),y+dy,z+outer*math.sin(i*math.tau/n))
                              for i in range(n)])
            self.loft(loops,tile)
            return
        for i in range(n):
            angle=i*math.tau/n
            c,s=math.cos(angle),math.sin(angle)
            points.extend((x+r*c,y+dy,z+r*s) for r,dy in (
                (inner,-depth/2),(outer,-depth/2),(outer,depth/2),(inner,depth/2)))
        faces=[]
        for i in range(n):
            a,b=4*i,4*((i+1)%n)
            faces.extend((a+j,b+j,b+(j+1)%4,a+(j+1)%4) for j in range(4))
        self.append(points,faces,[tile]*len(faces))

    def graphic(self,x,y,z,w,h,cut,tile,transform=None,back=False):
        corners=chamfer(w,h,cut)
        points=[(x+i,y,z+j) for i,j in corners]
        if back:
            points=[(x-i,y,z+j) for i,j in corners]
        if transform is not None:
            points=[tuple(transform@Vector(p)) for p in points]
        start=len(self.verts)
        self.graphics[len(self.faces)]={start+k:(i/w+.5,j/h+.5) for k,(i,j) in enumerate(corners)}
        self.append(points,[tuple(range(len(points)))],[tile])

    def make(self,name,group,parent,material,pivot=(0,0,0)):
        v=Vector(pivot)
        mesh=bpy.data.meshes.new(name+"Geometry")
        mesh.from_pydata([tuple(Vector(p)-v) for p in self.verts], [], self.faces)
        mesh.update()
        mesh.materials.append(material)
        uv=mesh.uv_layers.new(name="Atlas")
        for face,tile in zip(mesh.polygons,self.tiles):
            x0,y0,x1,y1=ATLAS[tile] if tile else (60,60,182,182)
            graphic=self.graphics.get(face.index)
            primary=max(range(3),key=lambda j:abs(face.normal[j]))
            axes=[j for j in range(3) if j!=primary]
            for i in face.loop_indices:
                idx=mesh.loops[i].vertex_index
                if graphic is not None:
                    u,w=graphic[idx]
                else:
                    point=mesh.vertices[idx].co
                    # Planar mapping into padded swatches. Face directions stay non-degenerate.
                    u=.5+point[axes[0]]/55
                    w=.5+point[axes[1]]/55
                uv.data[i].uv=((x0+(x1-x0)*u)/2048,1-(y1-(y1-y0)*w)/1024)
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bm.faces.ensure_lookup_table()
        bmesh.ops.recalc_face_normals(bm,faces=[f for f in bm.faces if f.index not in self.graphics])
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj=bpy.data.objects.new(name,mesh)
        group.objects.link(obj)
        obj.parent=parent
        obj.location=v
        return obj

def surface(name,color,roughness=.45,metallic=.2):
    item=bpy.data.materials.new(name)
    item.diffuse_color=(*color,1)
    item.use_nodes=True
    shader=item.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*color,1)
    shader.inputs["Roughness"].default_value=roughness
    shader.inputs["Metallic"].default_value=metallic
    return item,shader

def materials():
    metal,shader=surface("Graphite • painted alloy",(.09,.15,.21),.48,.3)
    screen,display=surface("Monitor • optical display",(.017,.095,.12),.34,.08)
    packed=bpy.data.images.load(str(ROOT/"textures"/"CameraShop_Atlas.png"))
    packed.pack()
    for material,node in ((metal,shader),(screen,display)):
        tx=material.node_tree.nodes.new("ShaderNodeTexImage")
        tx.image=packed
        material.node_tree.nodes.active=tx
        material.node_tree.links.new(tx.outputs["Color"],node.inputs["Base Color"])
        if material==screen:
            material.node_tree.links.new(tx.outputs["Color"],node.inputs["Emission Color"])
            node.inputs["Emission Strength"].default_value=.31
    teal,glow=surface("Signal • subdued cyan",(.12,.64,.59),.31,.08)
    glow.inputs["Emission Color"].default_value=(.24,.87,.79,1)
    glow.inputs["Emission Strength"].default_value=1.35
    glass,lens=surface("Optics • coated dark glass",(.009,.058,.081),.23,.29)
    lens.inputs["Coat Weight"].default_value=.08
    lens.inputs["Specular IOR Level"].default_value=.17
    return metal,teal,glass,screen

def pillar(cabin,x,y):
    # Suppressed center and broad end sleeves match the armor silhouette.
    cabin.box(x,y,6.49,1.20,1.23,9.3,.24,"shell",.13,"edge")
    cabin.box(x,y,1.96,2.14,2.04,2.32,.40,"shell",.24,"edge")
    cabin.box(x,y,10.90,1.79,1.65,2.65,.45,"shell",.18,"edge")
    cabin.box(x,y,12.12,2.42,2.03,1.04,.28,"edge",.12,"steel")

def showcase(g,x,y,z,w,h,style,light,glass):
    if style=="camera":
        g.plate(x,y,z,w,h,1.12,.25,"black",.09,"shell")
        g.profile([(x-.55,z+h/2-.03),(x+.64,z+h/2-.03),(x+.36,z+h/2+.34),
                   (x-.22,z+h/2+.34)],y-.30,y+.50,"shell")
        target=x+.28
        for inner,outer,dd,yy,col in [(0,.75,.49,y-.66,"dark"),(.52,.63,.36,y-.95,"edge"),(.43,.53,.27,y-1.11,"black")]:
            g.circular(target,yy,z,inner,outer,dd,col,24)
        glass.circular(target,y-1.241,z,0,.435,.05,None,24)
        g.plate(x-.79,y-.579,z,.59,h*.75,.10,.10,"shell")
    elif style=="action":
        g.plate(x,y,z,w,h,.77,.24,"shell",.09,"edge")
        g.plate(x,y-.425,z,w-.19,h-.16,.16,.17,"black")
        g.plate(x-.47,y-.522,z+.16,.52,.54,.11,.08,"edge")
        g.plate(x-.47,y-.588,z+.16,.39,.39,.045,.055,"navy")
        g.circular(x+.42,y-.62,z+.14,.29,.444,.22,"edge",20)
        glass.circular(x+.42,y-.741,z+.14,0,.281,.05,None,20)
        g.circular(x-.49,y-.57,z-.41,0,.093,.07,"steel",12)
        g.plate(x+.36,y-.577,z-.44,.27,.11,.08,.041,"shell")
    else:
        g.box(x,y+.22,z,w,1.32,h,.28,"black",.09,"shell")
        g.plate(x+.20,y-.48,z,w-.30,h-.15,.37,.20,"edge")
        g.plate(x+.20,y-.697,z,w-.51,h-.38,.14,.12,"black")
        g.plate(x+.20,y-.783,z,w-.71,h-.55,.09,.08,"navy")
        g.graphic(x+.20,y-.832,z,w-.76,h-.60,.072,"optical")
        g.box(x-.61,y+.23,z+h/2+.11,1.17,.72,.26,.12,"shell",.05)
    if style!="video":
        lensx=x+.28 if style=="camera" else x+.42
        length=1.28 if style=="camera" else .778
        light.plate(lensx+.12,y-length,z+(.18 if style=="camera" else .24),
                    .20,.10,.025,.02,None,.0)

def model(final):
    scene=bpy.context.scene
    asset=bpy.data.collections.new("ASSET")
    scene.collection.children.link(asset)
    root=bpy.data.objects.new("FoundationCameraShop",None)
    root.empty_display_size=.6
    root["scale"]="1 unit = 1 stud"
    root["forward"]="Blender -Y"
    asset.objects.link(root)
    metal,teal,glass,display=materials()
    base,cabin,counter,roof,sign,crown,light,optics=(Builder() for _ in range(8))

    # Layered plinth and the three visible approach steps.
    base.box(0,.27,.44,18.9,8.52,.88,.66,"graphite",.18,"edge")
    base.box(0,.18,.99,18.35,7.89,.32,.49,"shell",.10,"steel")
    for y,z,d in [(-5.83,.16,1.22),(-5.35,.44,1.32),(-4.83,.73,1.37)]:
        base.box(0,y,z,13.50,d,z*2,.24,"shell",.065,"edge")
        if final:
            base.box(0,y-d/2+.084,z*2+.014,13.22,.13,.056,.055,"steel",.02)
    for s in (-1,1):
        x=s*7.42
        base.box(x,-4.98,.70,1.70,2.81,1.40,.27,"graphite",.23,"edge")
        base.profile([(x-.76,.52),(x+.76,.52),(x+.68,1.35),(x-.68,1.35)],
                     -5.15,-3.35,"shell")
        if final:
            base.plate(x,-6.34,.32,1.19,.43,.13,.077,"black",.03)
            base.graphic(x,-6.411,.32,1.07,.32,.06,"hazard")
    cabin.box(0,3.98,6.52,16.75,.65,12.08,.24,"graphite",.12,"edge")
    cabin.box(0,3.60,6.58,14.95,.19,11.17,.26,"panel",.055)
    for s in (-1,1):
        x=7.65*s
        cabin.box(x,.32,6.32,.68,7.88,11.54,.20,"graphite",.14,"edge")
        cabin.box(x+.32*s,.37,6.21,.17,6.81,9.45,.085,"dark",.05)
        pillar(cabin,s*7.52,-3.32)
        cabin.box(s*7.73,3.64,6.55,1.07,1.24,10.41,.25,"shell",.09,"edge")

    counter.plate(0,-3.31,2.86,14.37,2.90,1.08,.37,"graphite",.11,"edge")
    counter.box(0,-3.15,4.355,14.92,2.39,.51,.42,"shell",.095,"steel")
    counter.box(0,-2.16,4.48,13.63,.19,.12,.07,"dark",.027)
    back_shelf=8.24
    cabin.box(0,1.95,back_shelf,12.72,2.74,.38,.27,"shell",.073,"steel")
    # Roof ledges continue around the visible sides.
    roof.box(0,.08,12.62,18.35,9.39,.98,.95,"dark",.16,"shell")
    roof.box(0,-.05,13.55,20.05,10.27,1.61,1.04,"shell",.29,"edge")
    roof.box(0,.30,14.42,18.03,8.15,1.53,1.20,"graphite",.25,"edge")
    sign.plate(0,-4.95,14.62,15.43,3.16,.60,.59,"edge",.1,"steel")
    sign.plate(0,-5.31,14.62,14.91,2.77,.27,.47,"dark",.08,"shell")

    # Crown camera machined silhouette and stepped lens rings.
    crown_outline=[(-4.31,15.03),(4.31,15.03),(4.31,17.39),(3.68,18.07),
                   (2.12,18.24),(1.22,19.41),(-.66,19.41),(-1.77,18.41),
                   (-3.22,18.41),(-4.31,17.61)]
    crown.profile(crown_outline,-3.30,-.83,"shell")
    inset=[(x*.954,16.91+(z-16.91)*.924) for x,z in crown_outline]
    crown.profile(inset,-3.48,-3.32,"graphite")
    for radius,y,depth,tile in [(1.73,-3.59,.34,"black"),(1.63,-3.88,.42,"shell"),(1.49,-4.16,.46,"steel")]:
        crown.circular(.45,y,17.33,1.18 if tile=="steel" else 0,radius,depth,tile,40)
    crown.circular(.45,-4.385,17.33,1.03,1.23,.13,"black",40)
    optics.circular(.45,-4.422,17.33,0,1.044,.17,None,40)
    monitor_pivot=(-4.60,-3.19,4.60)
    monitor,screen=Builder(),Builder()
    tilt=Matrix.Translation(Vector((0,-.14,.91)))@Matrix.Rotation(math.radians(-18),4,"X")
    monitor.box(0,.12,.047,1.58,.91,.094,.12,"black",.035,"edge")
    monitor.plate(0,.13,.30,.87,.45,.50,.13,"shell",.075)
    monitor.plate(0,0,0,2.49,1.66,.35,.23,"graphite",.086,"edge",tilt)
    monitor.plate(0,-.197,0,2.20,1.41,.11,.145,"black",.025,transform=tilt)
    screen.graphic(0,-.257,0,2.10,1.30,.111,"monitor",transform=tilt)

    products=[]
    if final:
        sign.graphic(0,-5.453,14.62,14.21,2.46,.36,"sign")
        for s in (-1,1):
            for z in (13.58,15.66):
                sign.circular(s*7.05,-5.47,z,0,.115,.11,"steel",12)
            crown.circular(s*3.48,-3.55,17.29,0,.16,.16,"steel",16)
        light.profile([(.63,17.95),(1.02,17.85),(1.05,17.43),(.63,17.54)],-4.514,-4.49,None)
        for x in (-5.35,0,5.35):
            roof.box(x,-4.60,12.16,2.69,.99,.24,.14,"black",.06,"shell")
            light.box(x,-4.60,12.025,2.25,.67,.075,.097,None,.018)
        roof.box(0,1.36,12.09,12.20,.85,.25,.13,"dark",.05,"edge")
        light.box(0,1.36,11.948,11.3,.40,.073,.11,None,.015)
        for x in (-3.29,3.29):
            cabin.box(x,2.79,7.971,5.55,.59,.22,.11,"black",.034,"shell")
            light.box(x,2.79,7.846,5.13,.34,.058,.09,None,.012)
        for x in (-5.60,5.60):
            cabin.profile([(x-.16,7.28),(x+.16,7.28),(x+.16,8.14),(x-.16,8.14)],
                          2.92,3.58,"steel")
        for s in (-1,1):
            cabin.box(s*7.22,3.40,6.79,.31,.31,9.99,.11,"edge",.055)
            cabin.box(s*6.11,3.40,6.62,.12,.13,9.16,.05,"shell",.031)
            cabin.box(s*6.06,1.58,4.96,.28,4.10,.28,.082,"shell",.039)
            # Side badge and twin indicators, in a plane rotated to face outward.
            shift=Matrix.Translation(Vector((s*8.15,.04,5.47)))@Matrix.Rotation(math.radians(90*s),4,"Z")
            cabin.plate(0,0,0,4.05,4.54,.34,.40,"edge",.088,"steel",shift)
            cabin.plate(0,-.20,0,3.79,4.28,.14,.38,"graphite",.045,transform=shift)
            sign.graphic(0,-.28,0,3.64,4.10,.36,"badge",transform=shift)
            cabin.plate(0,-.12,3.43,3.50,1.40,.29,.25,"black",.066,transform=shift)
            for z in (3.15,3.65):
                light.plate(0,-.285,z,2.86,.24,.080,.067,None,.016,transform=shift)
        for z in (3.07,9.22):
            cabin.box(0,3.47,z,13.60,.14,.22,.058,"shell",.032)
        cabin.plate(0,4.33,6.19,8.53,5.42,.34,.53,"shell",.091,"edge")
        sign.graphic(0,4.515,7.50,3.47,1.30,.19,"service",back=True)
        for i in range(5):
            cabin.box(0,4.54,5.26+i*.29,4.47,.15,.105,.043,"black",.024)

        counter.profile([(-5.86,3.58),(5.86,3.58),(4.86,2.29),(-4.86,2.29)],
                        -3.887,-3.74,"edge")
        counter.profile([(-5.48,3.45),(5.48,3.45),(4.61,2.47),(-4.61,2.47)],
                        -3.96,-3.88,"shell")
        for x in (-4.65,4.65):
            counter.circular(x,-4.02,2.62,0,.13,.104,"steel",14)
        counter.box(4.54,-2.94,4.88,2.13,1.35,.58,.22,"black",.055,"shell")
        counter.box(4.54,-2.94,5.19,2.17,1.39,.21,.23,"edge",.047,"steel")
        for x,name,w,h,style in [(-4.05,"Shelf_DSLR",2.5,1.37,"camera"),
                                 (0,"Shelf_ActionCam",2.18,1.42,"action"),
                                 (4.05,"Shelf_Camcorder",2.75,1.29,"video")]:
            camera=Builder()
            showcase(camera,x,1.13,back_shelf+.20+h/2,w,h,style,light,optics)
            products.append((name,camera,(x,1.13,back_shelf+.2)))
    else:
        for x in (-4.30,0,4.24):
            cabin.box(x,2.19,9.14,2.42,1.24,1.42,.19,"shell",.1)

    meshes=[]
    for name,bld,mat,pivot in [
        ("PlinthAndSteps",base,metal,(0,0,0)),("Cabin",cabin,metal,(0,0,0)),
        ("Counter",counter,metal,(0,-3.1,0)),("Roof",roof,metal,(0,0,12.06)),
        ("CrownCamera",crown,metal,(0,-2.4,15.03)),("Signage",sign,metal,(0,-5.25,14.62)),
        ("Optics",optics,glass,(0,0,0)),
        *[(name,bld,metal,pivot) for name,bld,pivot in products],
    ]:
        meshes.append(bld.make(name,asset,root,mat,pivot))
    if final:
        meshes.append(light.make("Lights",asset,root,teal))
    monitor_obj=monitor.make("Monitor",asset,root,metal)
    monitor_obj.location=monitor_pivot
    screen_obj=screen.make("MonitorScreen",asset,monitor_obj,display)
    meshes.extend([monitor_obj,screen_obj])
    monitor_obj["purpose"]="Move this housing and its child display as one unit"
    screen_obj["purpose"]="Separate front-facing UI surface"
    return root,meshes

def setup():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.unit_settings.system="NONE"
    s.render.engine="CYCLES"
    s.cycles.samples=22
    s.cycles.use_denoising=True
    s.render.resolution_x=960
    s.render.resolution_y=920
    s.render.image_settings.file_format="PNG"
    s.view_settings.view_transform="AgX"
    s.world=bpy.data.worlds.new("Review World")
    s.world.use_nodes=True
    env=s.world.node_tree.nodes["Background"]
    env.inputs[0].default_value=(.12,.16,.21,1)
    env.inputs[1].default_value=.45
    bpy.context.preferences.filepaths.save_version=0

def lighting():
    scene=bpy.context.scene
    studio=bpy.data.collections.new("REVIEW")
    scene.collection.children.link(studio)
    def track(obj,value):
        obj.rotation_euler=(Vector(value)-obj.location).to_track_quat("-Z","Y").to_euler()
    data=bpy.data.cameras.new("ProductCamera")
    camera=bpy.data.objects.new("ProductCamera",data)
    studio.objects.link(camera)
    scene.camera=camera
    data.type="ORTHO"
    data.ortho_scale=25.2
    def area(name,pos,target,color,power,size,rect=None):
        d=bpy.data.lights.new(name,"AREA")
        d.color=color
        d.energy=power
        d.shape="RECTANGLE" if rect else "DISK"
        d.size=size
        if rect:
            d.size_y=rect
        o=bpy.data.objects.new(name,d)
        studio.objects.link(o)
        o.location=pos
        track(o,target)
    area("Key",(-13,-20,31),(0,0,9),(.86,.95,1),10000,18)
    area("Soft front",(13,-16,10),(0,0,8),(.74,.90,1),5500,14)
    area("Steel rim",(10,12,24),(0,0,9),(.54,.77,1),10800,13)
    area("Inside top",(0,2.5,11.85),(0,2.95,8.25),(.22,.88,.80),540,10,1)
    area("Inside counter",(0,2.58,7.77),(0,2.85,4.48),(.18,.78,.76),200,9,.62)
    bpy.ops.mesh.primitive_plane_add(size=1000,location=(0,0,-.023))
    floor=bpy.context.object
    floor.name="ReviewFloor"
    studio.objects.link(floor)
    scene.collection.objects.unlink(floor)
    floor.data.materials.append(surface("Review floor",(.105,.142,.182),.88,0)[0])
    return camera,track

def validate(root,meshes):
    stats={}
    verts=[]
    for o in meshes:
        mesh=o.data
        mesh.calc_loop_triangles()
        assert tuple(o.scale)==(1,1,1) and not any(o.rotation_euler)
        assert mesh.uv_layers.active and mesh.validate(verbose=True)==False
        assert all(p.area>1e-8 for p in mesh.polygons)
        assert all(0<=c<=1 for uv in mesh.uv_layers.active.data for c in uv.uv)
        verts.extend(o.matrix_world@v.co for v in mesh.vertices)
        stats[o.name]=len(mesh.loop_triangles)
    bounds=[[min(v[i] for v in verts) for i in range(3)],[max(v[i] for v in verts) for i in range(3)]]
    span=[round(hi-lo,4) for lo,hi in zip(*bounds)]
    assert 18<=span[0]<=21 and 18<=span[2]<=20.5 and abs(bounds[0][2])<1e-5
    assert bpy.data.objects["MonitorScreen"].parent==bpy.data.objects["Monitor"]
    assert sum(stats.values())<12000
    (ROOT/"validation.json").write_text(json.dumps({
        "sizeStudsWidthDepthHeight":span,"origin":"ground center / Blender Z up, -Y front",
        "triangles":stats,"totalTriangles":sum(stats.values()),"atlas":"2048 x 1024 sRGB",
        "verified":["UV in bounds","mesh validation","non-degenerate faces","identity scale and rotation",
                    "ground elevation","independent monitor and display hierarchy"],
    },indent=2)+"\n",encoding="utf-8")

def main():
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    final="--blockout" not in args
    setup()
    root,meshes=model(final)
    camera,track=lighting()
    scene=bpy.context.scene
    camera.location=(-20,-48,19.5)
    track(camera,(0,-.24,9.2))
    bpy.context.view_layer.update()
    if final:
        validate(root,meshes)
    scene.render.filepath="//previews/"
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    bpy.context.view_layer.objects.active=root
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=="VIEW_3D":
                area.spaces.active.region_3d.view_perspective="CAMERA"
                area.spaces.active.shading.color_type="TEXTURE"
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/("FoundationCameraShop.blend" if final else "Blockout.blend")),compress=True)
    if final:
        bpy.ops.object.select_all(action="DESELECT")
        for o in [root,*meshes]:
            o.select_set(True)
        bpy.context.view_layer.objects.active=root
        bpy.ops.export_scene.gltf(filepath=str(ROOT/"FoundationCameraShop.glb"),
                                 use_selection=True,export_yup=True,export_animations=False)
        bpy.ops.export_scene.fbx(filepath=str(ROOT/"FoundationCameraShop.fbx"),
                                use_selection=True,bake_anim=False,path_mode="COPY",embed_textures=True,
                                axis_forward="-Z",axis_up="Y")
    views={"three-quarter":(-20,-48,19.5),"front":(0,-55,13),"side":(-52,-1,13),"rear":(25,41,20)}
    if not final:
        views={key:views[key] for key in ("three-quarter","front")}
        scene.render.resolution_percentage=52
        scene.cycles.samples=9
    for name,position in views.items():
        camera.location=position
        track(camera,(0,-.24,9.2))
        scene.render.filepath=str(ROOT/"previews"/f'{name if final else "blockout-"+name}.png')
        bpy.ops.render.render(write_still=True)

if __name__=="__main__":
    main()
