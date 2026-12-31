from pathlib import Path
import bpy,bmesh,numpy as np,math,json,re,base64,sys
from mathutils import Vector
root=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
coll=bpy.data.collections.new("ASSET")
bpy.context.scene.collection.children.link(coll)
block="--block" in sys.argv
groups={}
def shape(n,x,y,z,w,d,h,t=0,b=.035,cyl=0,top=1):
    m=groups.setdefault(n,bmesh.new())
    old=set(m.faces)
    if cyl:
        vs=bmesh.ops.create_cone(m,cap_ends=True,cap_tris=False,segments=cyl,radius1=.5,radius2=.5*top,depth=1)["verts"]
    else: vs=bmesh.ops.create_cube(m,size=1)["verts"]
    for v in vs:v.co=Vector((x+w*v.co.x,y+d*v.co.y,z+h*v.co.z))
    if b:bmesh.ops.bevel(m,geom=list({e for v in vs for e in v.link_edges}),offset=min(b,min(w,d,h)*.36),segments=1,affect='EDGES')
    for f in m.faces:
        if f not in old:f.material_index=t
def box(*a):shape("Cabinet",*a)
box(0,0,.49,5.94,4.24,.98,1,.14)
box(0,.66,5.1,5.55,2.7,8.48,0,.09)
box(0,-1.31,1.58,5.54,1.36,1.38,0,.065)
box(0,-1.31,7.01,5.54,1.36,4.68,0,.08)
box(-2.51,-1.31,3.47,.5,1.36,2.48,1,.06)
box(2,-1.31,3.47,1.54,1.36,2.48,0,.055)
box(0,0,9.97,5.81,4.21,1.88,1,.29)
box(-.59,-2.059,7.45,3.36,.34,2.87,2,.15)
box(-.59,-2.205,7.45,2.99,.28,2.42,3,.18)
box(-.19,-2.09,5.37,4.63,.32,1.1,1,.1)
box(-.19,-2.29,5.37,4.22,.19,.78,3,.065)
box(0,-2.115,9.97,5.17,.07,1.44,8,.032)
box(-.59,-2.345,7.45,2.77,.04,2.11,9,.012)
box(-.19,-2.388,5.37,3.98,.025,.59,10,.008)
box(0,-2.12,.48,5.48,.06,.57,11,.015)
for a in (-1,1):
    box(a*2.694,-1.98,5.04,.17,.22,8.05,2,.05)
    box(a*2.78,.6,7.27,.1,2.05,2.71,1,.04)
    box(a*2.78,.6,3.35,.1,2.05,4.76,0,.045)
    for k in range(10):box(a*2.84,.6,6.26+k*.214,.064,1.68,.125,3,.016)
    for z in [1.32,5.3,6.18,8.42]:
        for y in [-.27,1.46]:box(a*2.85,y,z,.075,.088,.088,4,.023)
    for z in [9.42,10.52]:box(a*2.41,-2.17,z,.1,.079,.1,4,.026)
for x,z,w,h in [(-.48,1.59,3.29,1.17),(1.96,3.45,1.15,2.25)]:
    box(x,-2.01,z,w,.16,h,1,.06)
    for i in range(5):box(x,-2.11,z-.33+i*.16,w*.73,.07,.092,3,.019)
    for a in [-1,1]:
        for j in [-1,1]:box(x+a*(w*.5-.13),-2.108,z+j*(h*.5-.12),.084,.055,.084,4,.021)
for x in [-2.15,1.03]:
    for z in [6.16,8.72]:box(x,-2.244,z,.094,.069,.094,4,.025)
for x in [-2.33,1.93]:
    for z in [4.97,5.76]:box(x,-2.27,z,.096,.07,.096,4,.028)
box(1.74,-2.02,8.2,.36,.15,.36,2,.05)
box(1.74,-2.11,8.2,.2,.04,.2,5,.013)
box(-.51,-.738,3.46,3.46,.092,2.34,3,.03)
box(-.51,-1.45,2.27,3.49,1.38,.12,4,.035)
for k in range(14): box(-2.01+k*.23,-1.49,2.338,.109,1,.025,3,.006)
for z,w,h,t in [(4.52,1.17,.42,1),(4.19,.28,.26,4),(4,.17,.15,2)]:
    shape("Cabinet",-.53,-1.57,z,w,w,h,t,.024,16)
def cup(n,x,t):
    shape(n,x,-1.57,2.788,.59,.59,.865,12,.008,32,1.31)
    shape(n,x,-1.57,3.22,.805,.805,.055,6,.012,32)
    shape(n,x,-1.57,3.253,.722,.722,.015,t,.003,32)
cup("CupIncome",-.53,13)
cup("CupXP",4.1,14)
cup("CupLuck",5.2,15)
# Original graphite, paper and lettering atlas. Use the actual project glyph masks.
src=root.parent.parent/"src"
font=dict(re.findall(r'\["(.)"\]="([^"]+)"',(src/"SCPFontPreview.client.luau").read_text("utf8")))
seal=re.search(r'LOGO_MASK="([^"]+)"',(src/"CameraTerminal.luau").read_text("utf8"))[1]
def mask(raw,w):
    a=np.frombuffer(base64.b64decode(raw),np.uint8)
    return np.repeat((a>>4)/15,(a&15)+1).reshape(-1,w)
size=512
rng=np.random.default_rng(294)
pixels=np.ones((2048,2048,4),np.float32)
colors="34363B 25262A 50535A 101115 8A8B89 BFE7E4 E2D8C6 191A1E 26272B 0C2327 17282D 171819 E2D8C6 E6C344 61CBF5 A580F4".split()
def rgb(s):return np.array(list(bytes.fromhex(s)))/255
def paint(img,x,y,w,h,raw,col):
    a=raw[np.ix_(np.arange(h)*raw.shape[0]//h,np.arange(w)*raw.shape[1]//w)][:,:,None]
    sub=img[y:y+h,x:x+w]
    sub[:]=sub*(1-a)+rgb(col)*a
for t,c in enumerate(colors):
    im=pixels[(t//4)*512:(t//4+1)*512,t%4*512:(t%4+1)*512,:3]
    im[:]=rgb(c)
    def line(s,x,y,w,h,col="C6EDE7"):
        a=np.zeros((48,32*len(s)+8))
        for i,k in enumerate(s):
            if k!=' ':a[:,i*32:i*32+40]=np.maximum(a[:,i*32:i*32+40],mask(font[k],40))
        paint(im,x,y,w,h,a,col)
    if t==8:
        paint(im,12,65,136,380,mask(seal,128),"DFDBD1")
        im[50:462,156:159]=rgb("D9D4CA")
        line("SCP−294",178,27,321,197,"DFDBD1")
        line("КОФЕЙНЫЙ АВТОМАТ",174,211,327,119,"DFDBD1")
        im[348:355,188:485]=rgb("CCC7BF")
        line("КЛАСС: ЕВКЛИД",211,376,251,92,"DFDBD1")
    if t==9:
        line("СЛУЧАЙНЫЙ",60,26,392,82)
        line("НАПИТОК",108,106,296,82)
        line("ЭФФЕКТ НЕИЗВЕСТЕН",72,208,368,43)
        line("?",215,259,82,130)
        line("ГОТОВ К ВЫДАЧЕ",83,415,346,56)
        im[::6]*=.66
    if t==10:
        line("ПОЛУЧИТЬ НАПИТОК",31,97,450,318)
        im[25:487,8:11]=im[25:487,501:504]=im[25:487,8:11]*0+.8
        im[26:44,8:504]=im[468:486,8:504]=rgb("93D7D5")
    if t==11:
        y,x=np.indices((512,512));im[((x+y*.078)%84)<40]=rgb("A58B37")
    if t==12:paint(im,202,125,108,265,mask(seal,128),"181A20")
    im+=rng.normal(0,.021,(512,512,1))
    if t<4 or t==8:
        for i in range(310):
            x,y=rng.integers(0,512,2);im[y:y+1,x:x+rng.integers(2,18)]+=.092
atlas=bpy.data.images.new("SCP294_Atlas",2048,2048)
atlas.pixels.foreach_set(np.clip(pixels[::-1],0,1).ravel())
atlas.filepath_raw=str(root/"SCP294_Atlas.png")
atlas.file_format="PNG"
atlas.save();atlas.pack()
mat=bpy.data.materials.new("Graphite and enamel")
mat.use_nodes=True
bs=next(n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
bs.inputs["Roughness"].default_value=.73
tex=mat.node_tree.nodes.new('ShaderNodeTexImage');tex.image=atlas
mat.node_tree.links.new(tex.outputs[0],bs.inputs['Base Color'])
def uvmap(me,n):
    me.materials.append(mat)
    layer=me.uv_layers.new(name="Atlas")
    for f in me.polygons:
        t=f.material_index;f.material_index=0
        axes=sorted(range(3),key=lambda j:abs(f.normal[j]))[:2];axes.sort()
        vertices=[me.vertices[me.loops[l].vertex_index].co for l in f.loop_indices]
        if 8<=t<=11 and f.normal.y>-.99:t=1
        if t==12 and abs(f.normal.z)>.55:t=6
        for l,v in zip(f.loop_indices,vertices):
            if t==12:
                u=.5+math.atan2(v.x,-v.y)/(2*math.pi)
                if u<.01 and f.center.x>0:u=1
                if u>.99 and f.center.x<0:u=0
                a=(u,.5+v.z/.94)
            elif t in (8,9,10,11):
                a=[(v[j]-min(p[j] for p in vertices))/max(.001,max(p[j] for p in vertices)-min(p[j] for p in vertices)) for j in (0,2)]
            else:a=[.5+(v[j]-f.center[j])*.104 for j in axes]
            layer.data[l].uv=((t%4+.009+.982*a[0])/4,1-(t//4+.991-.982*a[1])/4)
centers={}
for n,bm in groups.items():
    bm.normal_update()
    me=bpy.data.meshes.new(n)
    bm.to_mesh(me)
    bm.free()
    coords=np.array([list(v.co) for v in me.vertices])
    center=(coords.min(0)+coords.max(0))/2
    centers[n]=list(center)
    obj=bpy.data.objects.new(n,me)
    coll.objects.link(obj)
    obj.location=center
    for v in me.vertices:v.co-=Vector(center)
    if not block:uvmap(me,n)
    else:
        mat=bpy.data.materials.new("Graphite")
        mat.diffuse_color=(.1,.11,.13,1)
        me.materials.append(mat)
        for f in me.polygons:f.material_index=0
bpy.context.preferences.filepaths.save_version=0
if not block:(root/'centers.json').write_text(json.dumps(centers))
bpy.ops.wm.save_as_mainfile(filepath=str(root/("blockout.blend" if block else "SCP294.blend")),compress=True)

for name in ["SCP294","CupIncome","CupXP","CupLuck"]:
    for o in coll.objects:o.select_set(name=="SCP294" or o.name==name)
    bpy.ops.export_scene.gltf(filepath=str(root/(name+".glb")),use_selection=True,export_animations=False)
