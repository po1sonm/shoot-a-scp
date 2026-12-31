from pathlib import Path
import bpy, bmesh, json, math
from mathutils import Vector
root=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
with bpy.data.libraries.load(str(root.parent/"SafeZoneWalls"/"SafeZoneWallV2.blend")) as (src,dst):
    dst.objects=["SupportPier","WallPanel","TopBeam"]
pier,panel,beam=dst.objects
material=pier.data.materials[0]
kit=bpy.data.collections.new("Containment")
scene.collection.children.link(kit)
bounds={}
groups={}
def block(group,x,y,z,w,d,h,cut=.06,tile=1):
    bm=groups.setdefault(group,bmesh.new())
    new=bmesh.ops.create_cube(bm,size=1)["verts"]
    for vert in new:
        vert.co=Vector((x+vert.co.x*w,y+vert.co.y*d,z+vert.co.z*h))
    edges=set(e for v in new for e in v.link_edges)
    if cut:
        bmesh.ops.bevel(bm,geom=list(edges),offset=min(cut,min(w,d,h)*.35),segments=1,affect='EDGES')
    for face in bm.faces:
        if not face.tag:
            face.material_index=tile
            face.tag=True
# Local origin at the front edge of the usable pad. The aisle is negative Y.
for sign in (-1,1):
    x=sign*9.5
    block("Facade",sign*14.75,-.72,10,1.5,1.44,20,.09,2)
    block("Facade",sign*4.55,-.72,10,1.10,1.44,20,.09,2)
    block("Facade",x,-.72,1.0,9.3,1.44,2,.07,1)
    for dx in (-4.65,4.65):
        block("WindowFrames",x+dx,-1.23,11,.66,.97,18.8,.14,4)
        block("WindowFrames",x+dx*.92,-1.35,11,.14,.53,17.64,.04,5)
    for z in (2,20):
        block("WindowFrames",x,-1.23,z,9.85,.97,.72,.14,4)
        block("WindowFrames",x,-1.36,z+(.41 if z==2 else -.41),8.65,.53,.13,.025,5)
    block("Glazing",x,-1,11,8.94,.11,17.75,0,0)
    for k in range(-4,5):
        block("MeshWire",x+k*.92,-1.07,11,.023,.025,17.52,0,5)
    for k in range(-9,10):
        block("MeshWire",x,-1.07,11+k*.92,8.76,.025,.023,0,5)
    block("Facade",sign*4.43,-1.39,5.55,.86,1.34,11.1,.13,3)
    for z in (1.3,9.7):
        block("Facade",sign*4.43,-2.05,z,.61,.11,.21,.03,4)
    for y in (5,19):
        block("Interior",sign*7,y,33.18,7.8,1.65,.34,.11,4)
        block("Diffusers",sign*7,y,32.96,7.25,1.17,.12,.04,5)
for k in range(5):
    block("Facade",(k-2)*6.18,-.71,26.55,6.14,1.42,13.3,.07,1 if k%2 else 6)
block("Facade",0,-.71,15.46,8.2,1.42,8.94,.06,2)
block("Facade",0,-1.45,11.1,9.67,1.30,.9,.13,3)
block("Facade",0,-1.40,.065,8,.95,.13,.04,3)
block("Facade",0,-1.54,23,20.2,.65,3.8,.22,4)
block("Facade",0,-1.89,23,19.5,.18,3.23,.06,7)
block("Facade",0,-1.5,28.22,23,.32,5.72,.10,2)
for i in range(5):
    block("Interior",6.8*(i-2),13,33.62,6.78,29,.63,.04,1)
    for j in range(4):
        block("Floor",6*(i-2),3.25+j*6.5,.046,5.968,6.468,.092,.02,1 if (i+j)%3 else 6)
block("Console",0,0,.24,3.92,2.4,.48,.12,3)
block("Console",0,0,1.8,3.53,1.94,2.94,.18,2)
block("Console",0,-.19,3.76,3.78,1.74,2.83,.24,1)
block("Console",0,-1.06,3.76,3.31,.24,2.26,.10,4)
block("Console",0,-.19,5.45,3.52,1.55,.66,.09,3)
for j in range(5):
    block("Console",0,-.994,.86+.22*j,2.36,.1,.107,.025,7)
for name,bm in groups.items():
    data=bpy.data.meshes.new(name)
    bm.to_mesh(data)
    bm.free()
    data.materials.append(material)
    uv=data.uv_layers.new(name="GraphiteAtlasUV")
    for face in data.polygons:
        t=face.material_index
        face.material_index=0
        axis=max(range(3),key=lambda a:abs(face.normal[a]))
        axes=[i for i in range(3) if i!=axis]
        for loop in face.loop_indices:
            p=data.vertices[data.loops[loop].vertex_index].co-face.center
            uv.data[loop].uv=((1024*(t%4)+512+27*p[axes[0]])/4096,
                              (1024*(t//4)+512+27*p[axes[1]])/2048)
    obj=bpy.data.objects.new(name,data)
    kit.objects.link(obj)
    limits=[(min(v.co[i] for v in data.vertices),max(v.co[i] for v in data.vertices)) for i in range(3)]
    bounds[name]=[(lo+hi)/2 for lo,hi in limits]
    if name=="Console": obj.location=(9.5,-3,0)
    obj.select_set(True)
(root/"centers.json").write_text(json.dumps(bounds,indent=2))
bpy.ops.export_scene.gltf(filepath=str(root/"Chamber.glb"),use_selection=True,export_yup=True,export_animations=False)
for obj,loc in [(pier,(-17,-1,0)),(pier.copy(),(17,-1,0))]:
    kit.objects.link(obj)
    obj.location=loc
for i in range(3):
    p=panel.copy()
    kit.objects.link(p)
    p.location=((i-1)*11.34,26.4,0)
    p.scale.x=11.34/12
    b=beam.copy()
    kit.objects.link(b)
    b.location=((i-1)*11.34,-1.3,0)
    b.scale.x=11.34/12
for sign in (-1,1):
    for j in range(2):
        p=panel.copy()
        kit.objects.link(p)
        p.rotation_euler.z=-sign*math.pi/2
        p.location=(sign*15.65,6.5+j*13,0)
        p.scale.x=13/12
def flat(name,color,alpha=1):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    shader=next(n for n in m.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value=(*color,1)
    shader.inputs["Alpha"].default_value=alpha
    m.diffuse_color=(*color,alpha)
    return m
kit.objects["Glazing"].data.materials[0]=flat("Reinforced glass",(.18,.31,.34),.18)
kit.objects["Diffusers"].data.materials[0]=flat("Opal",(.95,.97,1))
# Studio reuses the same console on both sides. These mock screens are render-only.
import re,base64,numpy as np
console=kit.objects["Console"].copy()
console.location.x=-9.5
console.name="TrainingConsole"
kit.objects.link(console)
src=root.parent.parent/"src"
font=dict(re.findall(r'\["(.)"\]="([^"]+)"',(src/"SCPFontPreview.client.luau").read_text("utf8")))
seal=re.search(r'LOGO_MASK="([^"]+)"',(src/"CameraTerminal.luau").read_text("utf8"))[1]
def mask(encoded,width):
    arr=np.frombuffer(base64.b64decode(encoded),np.uint8)
    return np.repeat((arr>>4)/15,(arr&15)+1).reshape(-1,width)
def screen(name,x,y,z,w,h,lines,logo=False):
    a=np.zeros((len(lines)*56, max(len(l) for l in lines)*32+(140 if logo else 24)),np.float32)
    if logo:
        a[8:104,8:104]=mask(seal,128)[::1,::1][np.ix_(np.arange(96)*4//3,np.arange(96)*4//3)]
        a[8:104,116:118]=1
    for j,line in enumerate(lines):
        for i,c in enumerate(line):
            if c==' ': continue
            u=(128 if logo else (a.shape[1]-len(line)*32)//2)+i*32
            v=4+j*56
            a[v:v+48,u:u+40]=np.maximum(a[v:v+48,u:u+40],mask(font[c],40))
    img=bpy.data.images.new(name,a.shape[1],a.shape[0])
    pix=np.ones((*a.shape,4),np.float32)
    pix[:,:,:3]=np.array([.136,.151,.166] if logo else [.023,.055,.061])+a[::-1,:,None]*np.array([.73,.8,.82])
    img.pixels.foreach_set(pix.ravel())
    img.pack()
    m=flat(name,(0,0,0))
    node=m.node_tree.nodes.new('ShaderNodeTexImage')
    node.image=img
    bs=next(n for n in m.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    m.node_tree.links.new(node.outputs[0],bs.inputs['Base Color'])
    m.node_tree.links.new(node.outputs[0],bs.inputs['Emission Color'])
    bs.inputs['Emission Strength'].default_value=.7
    bpy.ops.mesh.primitive_plane_add(size=1,location=(x,y,z),rotation=(math.pi/2,0,0))
    q=bpy.context.object
    q.name=name
    q.scale=(w,h,1)
    q.data.materials.append(m)
screen("Heading",0,-1.69,28.22,22.6,5.25,["КАМЕРА","СОДЕРЖАНИЯ 01"],True)
screen("Status",0,-2.015,23,19.2,3.15,["СВОБОДНО","ДОХОД  +$0/С"])
for x,n in [(-9.5,"КАМЕРА"),(9.5,"МАНЕКЕН")]:
    screen(n,x,-4.21,3.76,3.08,1.98,[n,"СВОБОДНО"])
for x in (-17,17):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,-2.42,12))
    q=bpy.context.object
    q.scale=(.53,.1,3.76)
    lens=flat("White diffuser",(.85,.89,.95))
    next(n for n in lens.node_tree.nodes if n.type=="BSDF_PRINCIPLED").inputs["Emission Color"].default_value=(.85,.89,.95,1)
    next(n for n in lens.node_tree.nodes if n.type=="BSDF_PRINCIPLED").inputs["Emission Strength"].default_value=2
    q.data.materials.append(lens)
bpy.context.preferences.filepaths.save_version=0
def aim(obj,at):
    obj.rotation_euler=(Vector(at)-obj.location).to_track_quat('-Z','Y').to_euler()
for xyz,energy in [((-16,-21,26),9000),((11,10,26),6000),((18,-8,12),3500)]:
    bpy.ops.object.light_add(type='AREA',location=xyz)
    lamp=bpy.context.object
    lamp.data.energy=energy
    lamp.data.size=14
    aim(lamp,(0,3,12))
bpy.ops.object.camera_add(location=(22,-62,17))
scene.camera=bpy.context.object
scene.camera.data.lens=40
aim(scene.camera,(0,2,16))
scene.world=bpy.data.worlds.new("Studio")
scene.world.color=(.15,.18,.22)
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.render.resolution_x=1000
scene.render.resolution_y=820
scene.render.resolution_percentage=100
scene.render.filepath=str(root/"Blender.png")
bpy.ops.wm.save_as_mainfile(filepath=str(root/"Chamber.blend"),compress=True)
bpy.ops.render.render(write_still=True)


