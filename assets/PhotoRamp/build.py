import bpy, numpy as np
from pathlib import Path

root=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=np.random.default_rng(501)
y,x=np.indices((1024,1024),dtype=np.float32)
# One repeat spans eight studs. The lower half is the inclined tread.
grain=rng.normal(0,2.1,x.shape)
base=np.where(y<512,52.,45.)+grain
tread=((x+y)%16<3)&((x-y)%16<8)&(y<512)
base[tread]+=7
base[tread & ((x+y)%16<1)]-=12
color=base[:,:,None]+np.array([0,2,6])
for j in range(220):
    a,b=rng.integers(10,994,2)
    color[a,b:b+int(rng.integers(3,19))]+=rng.uniform(-7,7)
# Upper band faces the shooting field.
stripe=(y>=971)
gold=(x+(y-971)*1.6)%128<64
color[stripe]=np.array([18,19,21])+grain[stripe,None]
color[stripe&gold]=np.array([187,157,58])+grain[stripe&gold,None]*2
for i in [3,508,515,966]:
    color[i:i+2]*=.48
    color[i+2:i+3]*=1.28
for u in (23,1001):
    for v in (23,489,535,940):
        r=np.sqrt((x-u)**2+(y-v)**2)
        color[r<8]*=.42
        color[r<6]+=48
        color[(r<3)&(abs(x-u)<1.5)]*=.4
rgba=np.ones((1024,1024,4),dtype=np.float32)
rgba[:,:,:3]=np.clip(color/255,0,1)
img=bpy.data.images.new("DeckAtlas",1024,1024)
img.pixels.foreach_set(rgba.ravel())
img.filepath_raw=str(root/"DeckAtlas.png")
img.file_format='PNG'
img.save()
img.pack()
mat=bpy.data.materials.new("Graphite • stippled tread")
mat.use_nodes=True
tree=mat.node_tree
tree.nodes.clear()
bsdf=tree.nodes.new("ShaderNodeBsdfPrincipled")
bsdf.inputs["Roughness"].default_value=.88
tex=tree.nodes.new("ShaderNodeTexImage")
tex.image=img
tree.links.new(tex.outputs["Color"],bsdf.inputs["Base Color"])
tree.links.new(bsdf.outputs[0],tree.nodes.new("ShaderNodeOutputMaterial").inputs[0])
verts=[]
faces=[]
uv=[]
def quad(points,rect):
    idx=len(verts)
    verts.extend(points)
    faces.append(tuple(range(idx,idx+4)))
    a,b,c,d=rect
    uv.append([(a,b),(c,b),(c,d),(a,d)])
# Blender +Y points towards the field (-Z in the exported scene).
for i in range(12):
    left=-48+i*8
    for near,far,low,high,t0,t1 in [(-6,-.35,0,2.7,.002,.498),(-.35,6,2.7,2.7,.502,.998)]:
        profile=[(0,-.025),(.035,0),(7.965,0),(8,-.025)]
        for (u,z),(v,w) in zip(profile,profile[1:]):
            quad([(left+u,near,low+z),(left+v,near,low+w),(left+v,far,high+w),(left+u,far,high+z)],(u/8,t0,v/8,t1))
    quad([(left+8,6,-.09),(left,6,-.09),(left,6,2.7),(left+8,6,2.7)],(.03,.56,.97,.89))
    quad([(left,-6,-.09),(left+8,-6,-.09),(left+8,-6,0),(left,-6,0)],(.03,.6,.97,.61))
quad([(-48,6,-.09),(48,6,-.09),(48,-6,-.09),(-48,-6,-.09)],(.01,.58,.99,.85))
for end in (-48,48):
    for a,b,h,k in [(-6,-.35,0,2.675),(-.35,6,2.675,2.675)]:
        pts=[(end,a,-.09),(end,b,-.09),(end,b,k),(end,a,h)]
        quad(pts if end>0 else pts[::-1],(.04,.57,.96,.91))
data=bpy.data.meshes.new("PhotoRamp")
data.from_pydata(verts,[],faces)
data.update()
layer=data.uv_layers.new(name="PanelUV")
for p,chart in zip(data.polygons,uv):
    for j,pt in zip(p.loop_indices,chart):
        layer.data[j].uv=pt
data.materials.append(mat)
obj=bpy.data.objects.new("PhotoRamp",data)
bpy.context.scene.collection.objects.link(obj)
obj.select_set(True)
bpy.context.view_layer.objects.active=obj
bpy.ops.wm.save_as_mainfile(filepath=str(root/"PhotoRamp.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/"PhotoRamp.glb"),use_selection=True,export_yup=True)
