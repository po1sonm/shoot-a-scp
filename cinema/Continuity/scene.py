"""Build the client take from the real Luau curves and pooled Parts, in studs."""
from pathlib import Path
import bpy,sys,json,math,random,os
from mathutils import Vector,Matrix,Quaternion
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("EXPOSURE_LAB",D.parents[2]/"ContinuityLab"))
sys.path.insert(0,str(Path.home()/".codex/skills/scenario-blender-animation/scripts"))
try:
    import bx_anim as bx
except ImportError:
    # Portable rebuild without the optional staging/graph add-on.
    class bx:
        @staticmethod
        def spline(data):
            if data.animation_data:
                for c in data.animation_data.action.fcurves:
                    for k in c.keyframe_points:
                        k.interpolation='BEZIER'
                        k.handle_left_type=k.handle_right_type='AUTO_CLAMPED'
        @staticmethod
        def staging_report(*args,**kwargs):return {'diagnostics':'addon not installed'}
        @staticmethod
        def format_staging(data):return str(data)
        @staticmethod
        def graph_image(*args,**kwargs):return None
if bpy.app.version<(4,4,0):
    # Pre-slotted action interface, same spline handles in Blender 4.3.
    bx.channelbag=lambda o: o.animation_data.action if o.animation_data else None
bpy.ops.wm.open_mainfile(filepath=str(D.parent/'GoldenFrame'/'Valley.blend'),load_ui=False)
s=bpy.context.scene
for o in bpy.data.objects:
    if o.type=='FONT' and 'A U ' in o.data.body:o.data.body='E H    /    0 6'
bpy.data.objects['Meadow   /   inlaid terrain'].scale.x=1.32
sky=bpy.data.objects['Cerulean / twilight'].data.materials[0]
socket=sky.node_tree.nodes['Principled BSDF'].inputs['Emission Strength']
frames=json.loads((W/'event.json').read_text())['frames']
lead=505
end=lead+frames[-1]['frame']-1
for f,n in [(0,1.05),(30,1.16),(53,.34),(88,.19),(132,.06),(181,.038),(201,.01),(208,.018),(212,1.6),(223,.065),(250,.31),(276,.45),(280,.82),(295,.52),(343,1.06)]:
    socket.default_value=n;socket.keyframe_insert('default_value',frame=f+lead)
s.view_settings.view_transform='Khronos PBR Neutral'
s.frame_start=0;s.frame_end=end;s.render.fps=30
s.render.resolution_x=1280;s.render.resolution_y=720;s.render.resolution_percentage=100
s.render.use_sequencer=False
s.cycles.samples=20;s.cycles.use_denoising=True
for o in list(s.objects):
    if not any(c.name.startswith(('SET ', 'PRINT ')) for c in o.users_collection):
        bpy.data.objects.remove(o,do_unlink=True)
for f,tag in [(0,'Gold overlap'),(35,'Negative mass'),(46,'Shear'),(71,'Capture radius'),(104,'Tidal arcs'),(146,'Photon ring'),(176,'Infall'),(197,'Core collapse'),(202,'Silence'),(209,'Gamma jet'),(223,'Crown'),(264,'Suspended'),(278,'Gravity'),(291,'Secondary contact'),(310,'Caustic'),(339,'Read')]:
    s.timeline_markers.new(tag,frame=f+lead)
def group(name):
    c=bpy.data.collections.new(name);s.collection.children.link(c);return c
def item(name,data,col):
    o=bpy.data.objects.new(name,data);col.objects.link(o);return o
def key(o,path,f,value):
    setattr(o,path,value);o.keyframe_insert(data_path=path,frame=f+lead)
def linear(o):
    if o.animation_data and o.animation_data.action:
        for c in o.animation_data.action.fcurves:
            for k in c.keyframe_points:k.interpolation='LINEAR'
def rgb(h):
    return tuple((v/255)**2.2 for v in bytes.fromhex(h))
def track(o,f,loc,rot,scale):
    if o.rotation_mode!='QUATERNION':o.rotation_mode='QUATERNION'
    if rot.dot(o.rotation_quaternion)<0:rot.negate()
    key(o,'location',f,loc);key(o,'rotation_quaternion',f,rot)
    if scale is not None:key(o,'scale',f,scale)
def smooth(t):
    t=min(1,max(0,t));return t*t*(3-2*t)
camgroup=group('01   /   lens')
body=group('02   /   eventide')
dust=group('03   /   vitreous spray')
plumes=group('04   /   nebula')
light=group('05   /   interactive light')
cam=s.camera=item('Crane',bpy.data.cameras.new('Vertical gate'),camgroup)
cam.data.sensor_fit='VERTICAL';cam.data.sensor_height=24;cam.data.clip_end=600;cam.data.dof.use_dof=True;cam.data.dof.aperture_blades=7
paper=bpy.data.objects['Negative']
Q=Matrix.Rotation(math.pi/2,3,'X')
def cf(t,cam=False):
    m=Q @ Matrix((t[3:6],t[6:9],t[9:12]))
    return Q@Vector(t[:3]),(m if cam else m@Q.transposed()).to_quaternion()
def vec(x,y,z):
    return (x,z,y)
for f,data in enumerate(frames,274-lead):
    track(paper,f,*cf(data['cf']),[data['size']*a for a in (1.207,1.21,1.187)])
    track(cam,f,*cf(data['camera'],True),None)
    key(cam.data,'lens',f,12/math.tan(math.radians(data['fov']/2)))
    key(cam.data.dof,'focus_distance',f,(cam.location-paper.location).length)
    key(cam.data.dof,'aperture_fstop',f,3.4+3*smooth((f-22)/65))
for obj in (cam,cam.data,paper):linear(obj)
def node(t,typ):return t.nodes.new('ShaderNode'+typ)
def bsdf(m):return m.node_tree.nodes.get('Principled BSDF')
def stock(name,metal,glow,gloss):
    m=bpy.data.materials.new(name);m.use_nodes=True
    t=m.node_tree;shader=bsdf(m)
    info=node(t,'ObjectInfo')
    t.links.new(info.outputs['Color'],shader.inputs['Base Color'])
    t.links.new(info.outputs['Color'],shader.inputs['Emission Color'])
    t.links.new(info.outputs['Alpha'],shader.inputs['Alpha'])
    shader.inputs['Metallic'].default_value=metal
    shader.inputs['Roughness'].default_value=gloss
    shader.inputs['Emission Strength'].default_value=glow
    return m
mats=[stock('Basalt',0,.1,.76),stock('Milled nickel',.84,.12,.19),stock('Arc filament',.14,3.8,.24),stock('Light shaft',0,1.5,.4)]
def cube(bevel,index):
    import bmesh
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
    if bevel:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=2,profile=.5,affect='EDGES')
    d=bpy.data.meshes.new(mats[index].name)
    bm.to_mesh(d);bm.free();d.materials.append(mats[index])
    return d
geo=[cube(.13,0),cube(.057,1),cube(.014,2),cube(0,3)]
parts={}
keep=set("""Rail SunBlade CrownTip Radiance Crown Seal MoltenArc
    Enamel Edge Constellation Shank Bezel Inlay Stone Crest Prong Hairline Highlight Cabochon Star
    Tide Break Echo Lance Pinpoint Comet Ejecta Basalt Lode Filament Stream""".split())
for f,data in enumerate(frames,274-lead):
    counters={}
    for name,t,x,y,z,h,alpha,neon,metal,idx in data['boxes']:
        if name=='Contact':continue
        if f<0 and name in ('Ripple','Filings','Spectrum','Dust','Landing','Prism','Spine','Facet','Rebound','Octave','HotEdge','Flashcube','Press','PressurePad','LockLight','Process'):pass
        elif name not in keep:continue
        slot=counters[name]=counters.get(name,0)+1
        ident=(name,idx if name=='Rail' else slot)
        i=3 if name in ('Hairline','Echo','Break','Tide','Stream','Filament','Lance') else 2 if neon else 1 if metal else 0
        if ident not in parts:
            o=item(name,geo[i],body if metal else dust)
            if neon:o.visible_shadow=False;o.visible_diffuse=False
            parts[ident]=[o,-lead-9,None]
            key(o,'scale',-lead,(0,)*3)
        o,last,col=parts[ident]
        if f-last>1:key(o,'scale',f-1,(0,)*3)
        scale=vec(x,y,z)
        track(o,f,*cf(t),scale)
        k=(*rgb(h),alpha)
        if k!=col:
            if col and f>-lead:key(o,'color',f-1,col)
            key(o,'color',f,k)
        parts[ident]=o,f,k
        if f+lead<end:key(o,'scale',f+1,(0,)*3)
for o,f,_ in parts.values():linear(o)
print('direct bake',len(parts))
def lamp(name,at,tint,sz,keys,aim=None):
    l=bpy.data.lights.new(name,'AREA' if aim else 'POINT')
    o=item(name,l,light);o.location=at;l.color=rgb(tint)
    if aim:
        l.shape='RECTANGLE';l.size=sz;l.size_y=sz*.19
        o.rotation_euler=(Vector(aim)-o.location).to_track_quat('-Z','Y').to_euler()
    else:l.shadow_soft_size=sz
    for f,p in keys:key(l,'energy',f,p)
    bx.spline(l)
    return o
env=s.world.node_tree.nodes['Background']
for f,a,b in [(0,2.1,.58),(34,1.99,.53),(45,.93,.24),(49,1.66,.35),(81,.56,.14),(140,.07,.032),(178,.082,.043),
 (196,.023,.024),(208,.019,.02),(211,2.49,.77),(220,.43,.09),(244,.72,.15),(267,.88,.25),(278,1.22,.42),(298,1.1,.37),(339,1.86,.55)]:
    key(bpy.data.objects['Long afternoon'].data,'energy',f,a)
    key(env.inputs[1],'default_value',f,b)
for name in ['Polar edge','Polar edge.001']:
    ob=bpy.data.objects.get(name)
    if ob:ob.hide_render=True
lamp('Cream bounce',(-7,-11,11),'FFF1DF',10,[(0,1280),(34,670),(54,550),(105,285),(169,240),(195,12),(208,22),(219,960),(266,1170),(320,1490)],(0,0,6))
lamp('Indigo rim',(6,2,11),'8453FF',7,[(0,390),(38,580),(75,1750),(151,2900),(171,2300),(197,110),(208,104),(218,5400),(253,3250),(280,1250),(335,750)],(0,0,5))
lamp('Quasar',(0,4.9,8.15),'FF974D',2.4,[(0,0),(44,0),(47,2500),(70,920),(142,1850),(182,2500),(196,0),(208,0),(210,42000),(217,14000),(236,1400),(272,0)])
lamp('Footprint',(0,-.8,1),'70B6FF',2.3,[(0,0),(43,0),(47,4200),(62,400),(126,650),(180,740),(197,0),(208,0),(212,8500),(230,820),(272,0),(279,7500),(287,1600),(321,0)])
l=lamp('Aurora',(-11,-9,12),'AADFFF',11,[(0,510),(66,1100),(119,1630),(173,710),(197,0),(209,240),(219,6700),(229,2700),(255,1100),(298,4800),(321,970)],(0,0,6))
for f,x in ((0,-11),(87,11),(148,-7),(204,-14),(219,8),(265,14),(286,15),(307,-14)):
    key(l,'location',f,(x,-9,11))
    key(l,'rotation_euler',f,(Vector((0,0,6))-l.location).to_track_quat('-Z','Y').to_euler())
# Lensed disk. Each patch has a travelled optical depth coordinate, a radial
# velocity gradient and a red-shifted limb. Far-field streams split into a
# primary and inverted image just above and below the occluder.
import bmesh
from math import sin,cos,pi,exp,sqrt
hole=group('06   /   lensing & photon paths')
hub=item("Singularity",None,hole)
frames=frames[lead-274:]
for f,pose in enumerate(frames):
    r=pose['radius']
    track(hub,f,*cf(pose['hub']),[r if f<197 else 0]*3)
linear(hub)
def field(name,verts,faces,material,uvs=None):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    if uvs:
        uv=mesh.uv_layers.new()
        for loop in mesh.loops:uv.data[loop.index].uv=uvs[loop.vertex_index]
    mesh.materials.append(material)
    o=item(name,mesh,hole);o.parent=hub;o.visible_shadow=False;o.visible_diffuse=False
    return o
def glow(name,color,power):
    m=bpy.data.materials.new(name);m.use_nodes=True;t=m.node_tree;t.nodes.clear()
    out=t.nodes.new('ShaderNodeOutputMaterial')
    e=node(t,'Emission');e.inputs[0].default_value=(*rgb(color),1);e.inputs[1].default_value=power
    t.links.new(e.outputs[0],out.inputs[0])
    return m
bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=5,radius=1)
me=bpy.data.meshes.new("Shadow");bm.to_mesh(me);bm.free()
me.materials.append(glow('No return','03011A',.66))
o=item("Kerr shadow",me,hole);o.parent=hub;o.visible_shadow=False
def plasma(name,speed,mode):
    m=glow(name,'FFBE67',1)
    t=m.node_tree
    def link(a,b):t.links.new(a,b)
    out=next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL')
    e=next(n for n in t.nodes if n.type=='EMISSION')
    mix=node(t,'MixShader');trans=node(t,'BsdfTransparent')
    link(trans.outputs[0],mix.inputs[1]);link(e.outputs[0],mix.inputs[2]);link(mix.outputs[0],out.inputs[0])
    sep=node(t,'SeparateXYZ');link(node(t,'TexCoord').outputs['UV'],sep.inputs[0])
    u,v=sep.outputs[:2]
    def mathop(op,a,b):
        n=node(t,'Math');n.operation=op
        for slot,arg in enumerate([a,b]):
            if isinstance(arg,(int,float)):n.inputs[slot].default_value=arg
            else:link(arg,n.inputs[slot])
        return n.outputs[0]
    def add(a,b):return mathop("ADD",a,b)
    def mul(a,b):return mathop("MULTIPLY",a,b)
    spin=node(t,'Value')
    for f in range(32,199,2):
        key(spin.outputs[0],'default_value',f,frames[f]['spin']*speed)
    a=add(mul(u,2*pi),mul(spin.outputs[0],add(.95,mul(v,-.26))))
    axis=node(t,'CombineXYZ')
    link(mathop('COSINE',a,0),axis.inputs[0]);link(mathop('SINE',a,0),axis.inputs[1]);link(mul(v,19),axis.inputs[2])
    noise=node(t,'TexNoise');link(axis.outputs[0],noise.inputs[0]);noise.inputs['Scale'].default_value=3.3;noise.inputs['Detail'].default_value=4.3
    grain=noise.outputs[0]
    density=mul(mathop('POWER',grain,3.8),10)
    right=mathop('COSINE',mul(u,2*pi),0)
    color=node(t,'ValToRGB')
    link(add(add(.5,mul(right,.24)),add(mul(v,-.73),mul(grain,.62))),color.inputs[0])
    ramp=color.color_ramp;ramp.elements.remove(ramp.elements[1])
    for i,(stop,tone) in enumerate([(0,'5344FF'),(.21,'AF36F2'),(.5,'FF6662'),(.68,'FFAC49'),(.84,'FFE99A'),(1,'FFFEF1')]):
        el=ramp.elements.new(stop) if i else ramp.elements[0];el.color=(*rgb(tone),1)
    link(color.outputs[0],e.inputs[0])
    alpha=mul(mathop('POWER',add(1,mul(v,-1)),1.34),add(.19,mul(density,1.53)))
    link(mul(density,add(2.4,mul(right,1.14))),e.inputs[1]);link(mul(alpha,mode),mix.inputs[0])
    return m
for j in range(3):
    verts=[];faces=[];uvs=[]
    nx=132;ny=24
    for i in range(nx+1):
        a=i*2*pi/nx
        for k in range(ny+1):
            u=k/ny;r=1.47+2.39*u
            x=cos(a)*r;z=sin(a)
            y=-.154*r*z+.023*cos(a*3+u*5)
            if j:
                x*=.94
                y+=((1.13+.44*u) if j==1 else (-1.48-.89*u))*exp(-.37*x*x)*min(1,max(-z*3,0))
            verts.append((x,-z*(.52*r+.73),y+(j-1)*.063))
            uvs.append((i/nx,u))
            if i and k and (j!=2 or i>nx//2):
                v=len(verts)-1
                faces.append((v-ny-2,v-1,v,v-ny-1))
    field(('Inner dust','Einstein bow','Inverted limb')[j],verts,faces,plasma('Light cone %d'%j,.89-.091*j,[1,.84,.59][j]),uvs)
for j,(width,tint,strength) in enumerate([(.018,'FFDE99',11),(.008,'FFF2C8',7),(.004,'CE79FF',6)]):
    verts=[];faces=[]
    for i in range(160):
        a=i*2*pi/160;r=1.012+j*.057+.007*sin(a*7+j)*j
        for k in [-1,1]:verts.append((cos(a)*(r+k*width),0,sin(a)*(r+k*width)))
        v=2*i;b=(v+2)%320;faces.append((v,v+1,b+1,b))
    field('Photon shell',verts,faces,glow('Captured light',tint,strength))
# Absolute time in the baked scene drives the same rotating streams as the client.
image=bpy.data.images.load(str(D.parent/'EventHorizon'/'Quasar.flipbook.png'));image.pack()
def particle(start,n,pos,vel,r,roll,smoke=False):
    m=bpy.data.materials.new('Condensation' if smoke else 'Cold jet');m.use_nodes=True
    t=m.node_tree;t.nodes.clear()
    out=t.nodes.new('ShaderNodeOutputMaterial')
    coord=node(t,'TexCoord');mul=node(t,'VectorMath');mul.operation='MULTIPLY'
    mul.inputs[1].default_value=(.125,.125,0)
    add=node(t,'VectorMath');add.operation='ADD'
    tex=node(t,'TexImage');tex.image=image
    t.links.new(coord.outputs['Generated'],mul.inputs[0]);t.links.new(mul.outputs[0],add.inputs[0]);t.links.new(add.outputs[0],tex.inputs[0])
    emission=node(t,'Emission')
    t.links.new(tex.outputs['Color'],emission.inputs[0])
    trans=node(t,'BsdfTransparent');mix=node(t,'MixShader');opa=node(t,'Math');opa.operation='MULTIPLY'
    t.links.new(tex.outputs['Alpha'],opa.inputs[0]);t.links.new(opa.outputs[0],mix.inputs[0])
    t.links.new(trans.outputs[0],mix.inputs[1]);t.links.new(emission.outputs[0],mix.inputs[2])
    t.links.new(mix.outputs[0],out.inputs[0])
    mesh=bpy.data.meshes.new('ash');mesh.from_pydata([(-.5,-.5,0),(.5,-.5,0),(.5,.5,0),(-.5,.5,0)],[],[(0,1,2,3)])
    mesh.materials.append(m)
    o=item('Rolling smoke' if smoke else 'Plasma',mesh,plumes)
    o.visible_shadow=False;o.visible_diffuse=False
    key(o,'scale',start-1,(0,)*3)
    for j in range(n+1):
        u=j/n;f=start+j
        part=math.floor(39+24*u if smoke else 63*u)
        key(add.inputs[1],'default_value',f,((part%8)/8,(7-part//8)/8,0))
        v=1-(1-u)**2.1
        b=Vector(pos)+Vector(vel)*v+Vector((0,0,(3 if not smoke else 1.7)*u*u))
        c=cf(frames[f]['camera'],True)[0]
        q=(c-b).to_track_quat('Z','Y') @ Quaternion((0,0,1),roll*(u+.3))
        size=r*(.18+.8*(1-(1-u)**3)+u*.12)
        track(o,f,b,q,(size,)*3)
        key(emission.inputs[1],'default_value',f,(.83-.24*u if smoke else .48+1.25*(1-u)**2))
        key(opa.inputs[1],'default_value',f,(.53 if smoke else .88)*(1-smooth((u-.61)/.39))*smooth(u/.04))
    key(o,'scale',start+n+1,(0,)*3)
    linear(o);linear(t)
# FX assets are PNG image data only. Pack the CC0 particle masks for editing.
textures={name:bpy.data.images.load(str(D.parent/'MetallicFrame'/(name+'.png'))) for name in ('smoke_05','spark_04','slash_02')}
for tex in textures.values(): tex.pack()
def card(name,start,n,origin,delta,diameter,angle,spin,tint,glow,strength,wide=1,fadeIn=.12):
    mat=bpy.data.materials.new(name);mat.use_nodes=True
    t=mat.node_tree;t.nodes.clear()
    mask=node(t,'TexImage');mask.image=textures[name]
    coord=node(t,'TexCoord');t.links.new(coord.outputs['Generated'],mask.inputs['Vector'])
    em=node(t,'Emission');em.inputs[0].default_value=(*rgb(tint),1);em.inputs[1].default_value=glow
    shade=node(t,'BsdfTransparent')
    mix=node(t,'MixShader');opa=node(t,'Math');opa.operation='MULTIPLY'
    t.links.new(mask.outputs['Alpha'],opa.inputs[0]);t.links.new(opa.outputs[0],mix.inputs[0])
    t.links.new(shade.outputs[0],mix.inputs[1]);t.links.new(em.outputs[0],mix.inputs[2])
    t.links.new(mix.outputs[0],t.nodes.new('ShaderNodeOutputMaterial').inputs[0])
    mesh=bpy.data.meshes.new('Vapour');mesh.from_pydata([(-.5,-.5,0),(.5,-.5,0),(.5,.5,0),(-.5,.5,0)],[],[(0,1,2,3)])
    mesh.materials.append(mat)
    o=item(name,mesh,plumes);o.visible_shadow=False;o.visible_diffuse=False
    key(o,'scale',start-1,(0,)*3)
    for k in range(n+1):
        f=start+k;u=k/n
        travel=1-(1-u)**2.1
        pos=Vector(origin)+Vector(delta)*travel
        camPos=cf(frames[f]['camera'],True)[0]
        q=(camPos-pos).to_track_quat('Z','Y') @ Quaternion((0,0,1),angle+spin*travel)
        r=diameter*(.22+.78*travel)
        track(o,f,pos,q,(r*wide,r,.1))
        key(opa.inputs[1],'default_value',f,strength*smooth((u+.014)/fadeIn)*(1-smooth((u-.22)/.78)))
    key(o,'scale',start+n+1,(0,)*3)
    linear(o);linear(t)

rng=random.Random(616)
for side in [-1,1]:
    card('smoke_05',46,33,(side*1,.49,.5),(side*8,1,1),6,.7,1.3,'B78CFF',1.3,1,1.7)
    for k in range(4):
        card('smoke_05',278+k,39+k*3,(side*(3+k*.64),.25,.25),(side*(4+k*1.6),.5-k,1.5),6,.12*k,side,'A0B1DE',1.22,1.24,1.32)
    card('slash_02',208,20,(0,5,8.35),(side*1.6,.01,1),32,side*1.57,-1.7,'DEB9FF',6,1.08)
    card('spark_04',278,14,(side*4.4,-.14,.3),(side,.1,.4),7,1.3,.52,'FFF3BD',6,1.16,1.76)
card('spark_04',194,16,(0,6.83,8.12),(0,0,0),1.45,0,.32,'FFECBB',10,1.48,2.6)
card('spark_04',209,19,(0,6.1,8.12),(0,0,.03),23,0,.13,'FFDB89',12,1.7,2.2,.04)
for j in range(21):
    a=j*2*pi/21
    particle(209+j%4,39+j%6,(2*cos(a),6.2,8.1+2*sin(a)),((10+j%6)*cos(a),rng.uniform(-2,4),(7+j%5)*sin(a)),10+j%5,rng.uniform(-2,2))
for j in range(10):
    side=(-1)**j
    card('smoke_05',208+j,61,(side*4,4,.65),(side*rng.uniform(6,17),-1,2),8,.13*j,side*.73,'7155E4',.82,1.52,1.37)
# Lensed starfield on the other side of the emitter. Freeze the plate itself,
# let only the light paths bend. Every glimmer is an octahedron.
stars=group('07   /   star tunnel')
for k in range(3):
    verts=[];faces=[]
    for j in range(184):
        x=rng.uniform(-38,38);z=rng.uniform(5,34);y=rng.uniform(13,25)
        r=.012+.067*rng.random()**3
        idx=len(verts)
        for dx,dy,dz in ((0,0,1.5),(-1,0,0),(0,1,0),(1,0,0),(0,-1,0),(0,0,-1.5)):
            verts.append((x+dx*r,y+dy*r,z+dz*r))
        for i in range(4):
            q=idx+1+i;b=idx+1+(i+1)%4;faces.extend([(idx,q,b),(idx+5,b,q)])
    g=bpy.data.meshes.new('Vacuum');g.from_pydata(verts,[],faces)
    m=glow('Distant stars',('9CD6FF','FFE6CA','BAA4FF')[k],1)
    g.materials.append(m)
    e=next(n for n in m.node_tree.nodes if n.type=='EMISSION')
    ob=item('Sidereal %d'%k,g,stars);ob.visible_shadow=False;ob.visible_diffuse=False
    for f,intensity in [(0,0),(40,0),(82,5),(132,12),(180,21),(198,0),(209,0),(219,21),(250,8),(302,0),(359,0)]:
        key(e.inputs[1],'default_value',f,intensity*(1+k*.34))
        key(ob,'hide_render',f,not intensity and f in (0,198,302,359))
        if f in (40,209):key(ob,'hide_render',f,False)
    key(ob,'rotation_euler',0,(0,0,0));key(ob,'rotation_euler',330,(0,.14+k*.046,0))
frames=json.loads((W/'event.json').read_text())['frames']

# Match the SilverPrint field reporter and optical drawing to the same prime.
with bpy.data.libraries.load(str(D/'Reporter.blend'),link=False) as (src,dst):
    dst.collections=[name for name in src.collections if name.startswith(('LENS ','FX 01','FX 02','FX 03'))]
for coll in dst.collections:
    s.collection.children.link(coll)
    for ob in coll.objects:
        key(ob,'hide_render',295-lead,False)
        key(ob,'hide_render',296-lead,True)
for f,tag in [(0,'Recorder'),(58,'Release'),(87,'Catch'),(129,'First curtain'),(142,'Throw'),(190,'Contacts'),(211,'Expose'),(244,'Light strike'),(274,'Gelatin'),(300,'Set'),(323,'Release'),(382,'Spectral fan'),(423,'Feeder'),(490,'Assay')]:
    s.timeline_markers.new(tag,frame=f)
sys.path.insert(0,str(D))
import portrait
specimen=portrait.cast(4)
root=specimen.parent
if root:
    orig=specimen.matrix_world.copy()
    specimen.parent=None;specimen.matrix_world=orig
    for mod in list(specimen.modifiers):
        if mod.type=='ARMATURE':specimen.modifiers.remove(mod)
    bpy.data.objects.remove(root,do_unlink=True)
bpy.context.view_layer.update()
verts=[specimen.matrix_world@v.co for v in specimen.data.vertices]
mid=Vector((max(v)+min(v))/2 for v in zip(*verts))
span=max(p.z for p in verts)-min(p.z for p in verts)
actor=item('999  /  travelling to contact',None,body)
specimen.parent=actor;specimen.location-=mid
lamp('Soft match',(1,-4,6),'FFF1CB',4,[(0-lead,220),(244-lead,550),(263-lead,52),(287-lead,0)])
for f in range(293):
    def e(a,b):return smooth((f-a)/(b-a))
    age=max(0,(f-244)/30)
    knee=math.sin(19*age)*math.exp(-6.2*age)
    fold=e(274,284)
    loc=Vector((-2.85*(1-e(169,244)),.26*(1-e(181,244))+.42*knee,1.44+.08*math.sin(f*.16)*(1-e(205,244))+.22*abs(knee)))
    if f>=274:loc=loc.lerp(cf(frames[f-274]['cf'])[0],fold)
    size=(1-.17*e(244,252)+.17*e(252,266))*(1-fold)*2.79/span
    track(actor,f-lead,loc,Quaternion((0,0,1),.12+.13*math.sin(.08*f)+.31*knee)@Quaternion((1,0,0),-.38*knee),(size,size*(1+fold*.18),size))
linear(actor)
# Flat emulsion on the original laminate. Use generated coordinates (X/Z).
sc=bpy.data.objects['Exposed image']
m=bpy.data.materials.new('Gelatin  /  999')
m.use_nodes=True;sc.data.materials.clear();sc.data.materials.append(m)
t=m.node_tree
sh=bsdf(m)
def link(src,dst):t.links.new(src,dst)
uv=node(t,'TexCoord');sep=node(t,'SeparateXYZ');join=node(t,'CombineXYZ')
link(uv.outputs['Generated'],sep.inputs[0])
link(sep.outputs['X'],join.inputs['X']);link(sep.outputs['Z'],join.inputs['Y'])
tex=node(t,'TexImage');tex.image=bpy.data.images.load(str(W/'plate04.png'));tex.image.pack()
link(join.outputs[0],tex.inputs[0])
skyline=node(t,'ValToRGB');ramp=skyline.color_ramp
ramp.elements[0].color=(.013,.025,.12,1);ramp.elements[1].color=(.08,.19,.63,1)
ramp.elements.new(.39).color=(.36,.74,.94,1)
link(sep.outputs['Z'],skyline.inputs[0])
over=node(t,'MixRGB')
link(tex.outputs[1],over.inputs[0]);link(skyline.outputs[0],over.inputs[1]);link(tex.outputs[0],over.inputs[2])
dev=node(t,'MixRGB');dev.inputs[1].default_value=(.025,.045,.09,1)
for f,v in ((274,0),(283,.06),(294,.68),(309,1)):key(dev.inputs[0],'default_value',f-lead,v)
link(over.outputs[0],dev.inputs[2]);link(dev.outputs[0],sh.inputs['Base Color']);link(dev.outputs[0],sh.inputs['Emission Color'])
sh.inputs['Emission Strength'].default_value=.54;sh.inputs['Roughness'].default_value=.32
bpy.data.objects['SCP-131  /  A'].data.body='SCP-999'
bpy.data.objects['S I L V E R    •    0 1'].data.body='S I L V E R   /   0 6'
# The card develops at beam contact. No residual print before the fold.
key(paper,'scale',273-lead,(0,)*3)
for f in range(274,285):
    k=frames[f-274]
    key(paper,'scale',f-lead,Vector((1.207,1.21,1.187))*k['size']*max(.001,k['fold'])**.52)
linear(paper)
# Gentle orbit of the hand. Track laterally with the travelling light.
firstEye,_=cf(frames[0]['camera'],True)
firstLook,_=cf(frames[0]['cf'])
for f in range(274):
    h=f-lead
    launch=e(170,211)
    a=1.10-.57*e(0,118)+1.42*launch
    reach=e(49,72)*(1-e(72,94))
    r=5.48+.43*e(0,145)+.16*launch
    flight=e(211,244)
    tilt=.09+.046*e(11,111)
    rad=a+(math.pi-.315-a)*flight
    pos=Vector((math.sin(rad)*math.cos(tilt),math.cos(rad)*math.cos(tilt),math.sin(tilt)))*r
    pos+=Vector((0,-16.18*(1-flight),3.92-2.47*flight))
    aim=Vector((.55*(1-e(0,58)),-16.42,3.36+2.41*reach+.4*e(87,123)))
    aim.y+=4.03*launch
    aim.z-=.65*launch
    aim=aim.lerp(Vector((0,0,1.45)),flight)
    pos=pos.lerp(firstEye,e(244,274));aim=aim.lerp(firstLook,e(244,274))
    track(cam,h,pos,(aim-pos).to_track_quat('-Z','Y'),None)
    key(cam.data,'lens',h,12/math.tan(math.radians(34)))
    key(cam.data.dof,'focus_distance',h,(aim-pos).length)
    key(cam.data.dof,'aperture_fstop',h,5.6)
linear(cam);linear(cam.data)
exec((D/'dice.py').read_text('utf8'))
for o in bpy.data.images:
    if o.source=='FILE' and not o.packed_file and o.size[0]:o.pack()
s.name='Continuous Exposure'

s.frame_set(lead+150)
sc=bpy.data.objects['Cotton rag']
report=bx.staging_report([sc],list(range(285,end+1,6)),camera=cam,res=(1280,720))
(W/'coverage.json').write_text(json.dumps(report,default=str))
print('coverage',bx.format_staging(report)[:390])
bx.graph_image(str(W/'flight.png'),paper,data_paths=['location'],frames=(0,end))
bpy.ops.wm.save_as_mainfile(filepath=str(W/'Continuity.blend'),compress=True)
