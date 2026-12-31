from pathlib import Path
import bpy,math,json,re,base64,numpy as np
from mathutils import Vector
root=Path(__file__).parent
import runpy
runpy.run_path(str(root/'corner.py'))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
modules=bpy.data.collections.new("ASSET")
scene.collection.children.link(modules)
def asset(path,names):
    with bpy.data.libraries.load(str(root.parent/path)) as (src,dst): dst.objects=names
    return dst.objects
panel,pier,beam=asset("SafeZoneWalls/SafeZoneWallV2.blend",["WallPanel","SupportPier","TopBeam"])
deck,=asset("SafeZoneFloor/SafeZoneFloor.blend",["Deck_01_01"])
graphite=panel.data.materials[0]
# The same physical UV scale and profile functions as SafeZoneWallV2.
class Mesh:
    def __init__(self):
        self.vertices, self.faces, self.charts = [], [], []

    def shape(self, vertices, faces, tile, vary=False):
        start = len(self.vertices)
        self.vertices.extend(vertices)
        for number, face in enumerate(faces):
            self.faces.append(tuple(start + i for i in face))
            points = [Vector(vertices[i]) for i in face]
            u = (points[1] - points[0]).normalized()
            n = (points[1] - points[0]).cross(points[2] - points[0]).normalized()
            v = n.cross(u)
            dots = [((p-points[0]).dot(u), (p-points[0]).dot(v)) for p in points]
            center_x = (min(a for a,b in dots)+max(a for a,b in dots))/2
            center_y = (min(b for a,b in dots)+max(b for a,b in dots))/2
            variant = 3 if vary and number in (3,5,7,9) else tile
            row, col = divmod(variant, 4)
            self.charts.append([((col*1024+512+(a-center_x)*34)/4096,
                                 (row*1024+512+(b-center_y)*34)/2048)
                                for a,b in dots])

    def solid(self, x, depth, width, length, levels, tile, vary=False):
        vertices = []
        for z, inset, shift, bevel in levels:
            a,b = x - width/2 + inset, x + width/2 - inset
            c,d = depth - length/2 + inset + shift, depth + length/2 - inset + shift
            cut = min(bevel, (b-a)*.22, (d-c)*.22)
            vertices.extend([(a+cut,c,z),(b-cut,c,z),(b,c+cut,z),(b,d-cut,z),
                             (b-cut,d,z),(a+cut,d,z),(a,d-cut,z),(a,c+cut,z)])
        faces = [tuple(reversed(range(8)))]
        for k in range(len(levels)-1):
            o=k*8
            faces.extend((o+j,o+(j+1)%8,o+8+(j+1)%8,o+8+j) for j in range(8))
        faces.append(tuple(range(len(vertices)-8,len(vertices))))
        self.shape(vertices, faces, tile, vary)

    def box(self, x, depth, low, w, d, h, cut, tile, chamfer=0):
        levels = [(low,0,0,cut),(low+h,0,0,cut)]
        if chamfer:
            levels = [(low,chamfer,0,cut),(low+chamfer,0,0,cut),
                      (low+h-chamfer,0,0,cut),(low+h,chamfer,0,cut)]
        self.solid(x,depth,w,d,levels,tile,True)

    def beam(self, low, high, front, back, cut, tile):
        # The profile is bevelled across its depth. Square ends meet adjacent spans.
        section = [(front+cut,low),(back-cut,low),(back,low+cut),(back,high-cut),
                   (back-cut,high),(front+cut,high),(front,high-cut),(front,low+cut)]
        vertices = [(x,y,z) for x in (-self.width/2,self.width/2) for y,z in section]
        faces = [tuple(reversed(range(8))),tuple(range(8,16))]
        faces.extend((i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8))
        # End n-gon points along X, lateral faces face out.
        self.shape(vertices,faces,tile)

    def output(self, name, location, collection, material):
        data = bpy.data.meshes.new(name)
        data.from_pydata(self.vertices, [], self.faces)
        data.validate(verbose=False)
        data.update()
        data.materials.append(material)
        uv = data.uv_layers.new(name="GraphiteAtlasUV")
        for polygon, chart in zip(data.polygons, self.charts):
            for loop, coords in zip(polygon.loop_indices, chart):
                uv.data[loop].uv=coords
        data.calc_loop_triangles()
        obj = bpy.data.objects.new(name, data)
        obj.location = location
        collection.objects.link(obj)
        return obj, len(data.loop_triangles)



centers={}
def output(m,n,location,mat=graphite):
    o,_=m.output(n,location,modules,mat)
    return o
def span(w):
    m=Mesh()
    m.width=w
    return m
# Match native profiles. Only end infill and base courses are newly generated.
for w,name in [(6,'Half')]:
    a=span(w)
    a.beam(0,17.25,.085,1.75,.005,2)
    a.beam(17.25,33.02,.085,1.75,.005,2)
    a.box(0,.13,1.27,w-.13,.37,11.46,.11,1,.035)
    a.box(0,.115,13.71,w-.13,.36,18.86,.13,0,.036)
    a.beam(.025,1.16,-.31,1.76,.11,3)
    a.beam(12.88,13.59,-.34,1.77,.074,3)
    a.beam(32.72,33.05,-.36,1.73,.065,7)
    output(a,name+'Panel',(-12,0,5.96))
    a=span(6)
    a.beam(33.05,35,-.56,1.86,.16,3)
    output(a,name+'Beam',(-12,0,5.96))
for w,n in [(12,'Base12'),(6,'Base6')]:
    a=span(w)
    a.beam(0,5.96,.085,1.75,.008,2)
    a.beam(0,.62,-.31,1.76,.055,3)
    for k in range(2 if w==12 else 1):
        a.box((k-.5)*6 if w==12 else 0,.13,.69,min(6,w)-.13,.37,5.22,.11,1,.035)
    output(a,n,({'Base12':-21,'Base6':-12}[n],0,0))
foot=Mesh()
foot.solid(0,-.44,3.55,2.50,[(0,.02,0,.24),(.2,0,0,.26),(.86,0,0,.26),(1,.05,0,.24),(5.90,.05,0,.24),(5.96,.055,0,.24)],3)
output(foot,'Foot',(-17,-.1,0))
a=span(18)
a.beam(18.84,23.21,.085,1.75,.005,2)
a.beam(23.21,38.98,.085,1.75,.005,2)
for i in [-6,0,6]:a.box(i,.115,19.67,5.87,.36,18.86,.13,1 if i else 0,.036)
a.beam(18.84,19.55,-.34,1.77,.074,3)
a.beam(38.68,39.01,-.36,1.73,.065,7)
output(a,"Lintel",(0,0,0))
a=Mesh()
for s in [-1,1]:
    a.box(s*8.15,.42,0,1.7,2.40,18.84,.13,2,.08)
    a.box(s*7.68,-1.13,0,.93,.67,17.34,.10,4,.065)
    a.box(s*7.35,-1.34,.24,.14,.4,16.58,.04,5,.026)
    a.box(s*8.21,-1.02,15.92,1.56,1.14,2.7,.16,3,.12)
    a.box(s*8.18,-1.616,16.44,.95,.08,1.58,.04,4,.025)
    a.box(s*7.8,-1.487,5.06,.48,.12,1.75,.05,2,.035)
    for h in [16.67,17.72]:
        for dx in [-.29,.29]:a.box(s*8.18+dx,-1.68,h,.12,.08,.12,.04,5,.025)
a.box(0,.57,0,14.6,.68,18.84,.04,7)
a.box(0,-.28,16.52,14.68,1.50,2.32,.08,2,.045)
for h,t,d in [(16.65,4,.4),(17.12,3,.56),(17.76,5,.19),(18.07,4,.37)]:
    a.box(0,-1.18,h,14.96,.57,d,.06,t,.048)
output(a,'RailFrame',(0,0,0))
# Project insignia and approved worn numerals, split along the moving seam.
src=root.parent.parent/'src'
font=dict(re.findall(r'\["(.)"\]="([^"]+)"',(src/'SCPFontPreview.client.luau').read_text('utf8')))
seal=re.search(r'LOGO_MASK="([^"]+)"',(src/'CameraTerminal.luau').read_text('utf8'))[1]
def mask(s):
    v=np.frombuffer(base64.b64decode(s),np.uint8)
    return np.repeat((v>>4)/15,(v&15)+1)
def paint(im,x,y,w,h,raw):
    alpha=raw[np.ix_(np.arange(h)*raw.shape[0]//h,np.arange(w)*raw.shape[1]//w)][:,:,None]
    im[y:y+h,x:x+w,:3]+=alpha*np.array([.62,.61,.59])
rng=np.random.default_rng(216)
pixels=np.ones((2048,4096,4),np.float32)
for i in range(8):
    im=pixels[i//4*1024:i//4*1024+1024,i%4*1024:i%4*1024+1024]
    im[:,:,:3]=np.array([.114,.119,.133])+rng.normal(0,.01,(1024,1024,1))
    paint(im,360,382,304,266,mask(seal).reshape(128,128))
    for j,c in enumerate(f'{i+1:03}'):paint(im,355+104*j,140,109,141,mask(font[c]).reshape(48,40))
    im[[64,65,880,881],:,:3]*=.54
img=bpy.data.images.new('Sector markings',4096,2048)
img.pixels.foreach_set(pixels[::-1].ravel())
img.filepath_raw=str(root/'Markings.png')
img.file_format='PNG';img.save();img.pack()
mat=graphite.copy();mat.name='Blackened steel'
next(n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE').image=img
for i in range(8):
    for s,k in [(-1,'L'),(1,'R')]:
        m=Mesh()
        m.box(0,0,0,7.26,.55,16.51,.115,0,.09)
        m.box(s*3.48,-.31,.16,.17,.1,16.16,.025,1,.02)
        m.box(-s*3.555,-.307,.09,.078,.073,16.32,.016,1,.015)
        m.box(0,-.31,.07,6.93,.112,.29,.03,1,.025)
        o=output(m,'Leaf'+str(i+1)+k,(s*3.65,i*5-.65,0),mat)
        uv=o.data.uv_layers.active.data
        for f in o.data.polygons:
            for loop in f.loop_indices:
                v=o.data.vertices[o.data.loops[loop].vertex_index].co
                u=(v.x+s*3.65+7.3)/14.6 if f.normal.y<-.99 and f.area>70 else .05+v.x*.005
                uv[loop].uv=((i%4+.005+.99*u)/4,1-(i//4+.995-.99*v.z/16.51)/2)
# Reuse native 12 x 14 plates, preserving UV coordinates even at the last cut.
for name,nx,height in [('Deck24',2,14),('DeckEnd',8,6)]:
    m=Mesh()
    for i in range(nx):
        for j in range(3 if height==14 else 1):
            start=16*((i%3)*3+j)
            offset=len(m.vertices)
            for v in list(deck.data.vertices)[start:start+16]:
                x,y,z=v.co
                x=x+18-(i%3)*12+i*12-nx*6
                y=y+21-j*14
                if height==6 and y>7:y-=8
                m.vertices.append((x,y+j*height,z))
            for f in deck.data.polygons:
                if min(f.vertices)<start or max(f.vertices)>=start+16:continue
                m.faces.append(tuple(offset+k-start for k in f.vertices))
                coords=[tuple(deck.data.uv_layers.active.data[l].uv) for l in f.loop_indices]
                if height==6:
                    mid=sum(v for u,v in coords)/len(coords)
                    coords=[(u,mid+(v-mid)*6/14) for u,v in coords]
                m.charts.append(coords)
    output(m,name,(0,55 if height==14 else 100,0),deck.data.materials[0])
# Connector coordinates (X,depth,height), referenced to the clear width line.
elbow,=asset("SectorOne/Corner.blend",["CornerConnector"])
modules.objects.link(elbow)
elbow.location=(30,0,0)
for o in modules.objects:
    o.select_set(True)
    centers[o.name]=[(max(v.co[i] for v in o.data.vertices)+min(v.co[i] for v in o.data.vertices))/2 for i in range(3)]
(root/'centers.json').write_text(json.dumps(centers,indent=2))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'SectorOne.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'SectorOne.glb'),use_selection=True,export_yup=True,export_animations=False)
