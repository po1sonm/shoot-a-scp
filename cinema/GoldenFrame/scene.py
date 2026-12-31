"""Build the client take from the real Luau curves and pooled Parts, in studs."""
from pathlib import Path
import bpy,sys,json,math,random,os
from mathutils import Vector,Matrix,Quaternion
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("GOLD_LAB",D.parents[2]/"GoldenLab"))
sys.path.insert(0,str(Path.home()/".codex/skills/scenario-blender-animation/scripts"))
import bx_anim as bx
if bpy.app.version<(4,4,0):
    # Pre-slotted action interface, same spline handles in Blender 4.3.
    bx.channelbag=lambda o: o.animation_data.action if o.animation_data else None
bpy.ops.wm.open_mainfile(filepath=str(D/'Valley.blend'),load_ui=False)
s=bpy.context.scene
sky=bpy.data.objects['Cerulean / twilight'].data.materials[0]
socket=sky.node_tree.nodes['Principled BSDF'].inputs['Emission Strength']
for f,n in [(0,1.05),(25,.62),(55,.15),(59,.8),(67,.31),(85,.32),(110,.6),(114,.8),(168,1.06)]:
    socket.default_value=n;socket.keyframe_insert('default_value',frame=f)
s.frame_start=0;s.frame_end=194;s.render.fps=30
s.render.resolution_x=1280;s.render.resolution_y=720;s.render.resolution_percentage=100
s.render.use_sequencer=False
for o in list(s.objects):
    if not any(c.name.startswith(('SET ', 'PRINT ')) for c in o.users_collection):
        bpy.data.objects.remove(o,do_unlink=True)
for f,tag in [(0,'Steel'),(25,'Induction'),(49,'Pull'),(57,'Blowout'),(75,'Reverse'),(84,'Zenith'),(94,'Gold'),(114,'Stamp'),(131,'Catch'),(174,'Read')]:
    s.timeline_markers.new(tag,frame=f)
def group(name):
    c=bpy.data.collections.new(name);s.collection.children.link(c);return c
def item(name,data,col):
    o=bpy.data.objects.new(name,data);col.objects.link(o);return o
def key(o,path,f,value):
    setattr(o,path,value);o.keyframe_insert(data_path=path,frame=f)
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
body=group('02   /   castings')
dust=group('03   /   vitreous spray')
plumes=group('04   /   pyro')
light=group('05   /   interactive light')
cam=s.camera=item('Crane',bpy.data.cameras.new('Vertical gate'),camgroup)
cam.data.sensor_fit='VERTICAL';cam.data.sensor_height=24;cam.data.clip_end=600
paper=bpy.data.objects['Negative']
Q=Matrix.Rotation(math.pi/2,3,'X')
def cf(t,cam=False):
    m=Q @ Matrix((t[3:6],t[6:9],t[9:12]))
    return Q@Vector(t[:3]),(m if cam else m@Q.transposed()).to_quaternion()
def vec(x,y,z):
    return (x,z,y)
frames=json.loads((W/'gold.json').read_text())['frames']
for f,data in enumerate(frames):
    track(paper,f,*cf(data['cf']),[data['size']*a for a in (1.207,1.21,1.187)])
    track(cam,f,*cf(data['camera'],True),None)
    key(cam.data,'lens',f,12/math.tan(math.radians(data['fov']/2)))
for obj in (cam,cam.data,paper):bx.spline(obj)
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
mats=[stock('Basalt',0,.1,.76),stock('Hammered brass',.76,.18,.22),stock('Hot wire',.14,4.1,.24),stock('Light shaft',0,1.5,.4)]
def cube(bevel,index):
    import bmesh
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
    if bevel:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=2,profile=.5,affect='EDGES')
    d=bpy.data.meshes.new(mats[index].name)
    bm.to_mesh(d);bm.free();d.materials.append(mats[index])
    return d
geo=[cube(.13,0),cube(.057,1),cube(.014,2),cube(0,3)]
parts={}
keep={'Rail','IrisBrass','IrisGold','IrisBurn','IrisTip','IrisRay','IrisSweep','Molten','Assay','Flake','Mitre','Braid','Recess','Collet','Topaz','Chase','Enamel','Score','Die','Face','Amber','Chisel','Pressure','Spall','Basalt','Filament','Tail','DrawnWire','SunBlade','SunEdge'}
for f,data in enumerate(frames):
    counters={}
    for name,t,x,y,z,h,alpha,neon,metal,idx in data['boxes']:
        if name not in keep:continue
        slot=counters[name]=counters.get(name,0)+1
        ident=(name,idx if name=='Rail' else slot)
        i=3 if name in ('SunBlade','IrisRay') else 2 if neon else 1 if metal else 0
        if ident not in parts:
            o=item(name,geo[i],body if metal else dust)
            if neon:o.visible_shadow=False
            parts[ident]=[o,-9,None]
        o,last,col=parts[ident]
        if f-last>1:key(o,'scale',f-1,(0,)*3)
        scale=vec(x,y,z)
        track(o,f,*cf(t),scale)
        k=(*rgb(h),alpha)
        if k!=col:
            if col and f>0:key(o,'color',f-1,col)
            key(o,'color',f,k)
        parts[ident]=o,f,k
        if f<194:key(o,'scale',f+1,(0,)*3)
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
for f,a,b in [(0,1.87,.53),(26,.91,.29),(51,.23,.095),(56,.15,.062),(60,.58,.21),(80,1.24,.33),(110,1.03,.28),(123,1.37,.37),(168,2.04,.58)]:
    key(bpy.data.objects['Long afternoon'].data,'energy',f,a)
    key(env.inputs[1],'default_value',f,b)
lamp('Fill',(-8,-9,12),'FFF2CB',9,[(0,830),(51,115),(65,570),(102,1110),(122,1500),(174,1150)],(0,0,6))
lamp('Blade kicker',(9,3,14),'82C7FF',8,[(0,1250),(53,750),(82,2620),(138,1070)],(0,0,8))
lamp('Hot press',(0,-1.47,1.34),'FF9D29',1.8,[(0,0),(26,220),(52,850),(55,44),(57,7200),(63,3200),(78,8),(110,55),(114,5500),(121,1280),(139,120),(156,0)])
for side in [-1,1]:
    lamp('Crown',(side*6,1.8,5.3),'FF650C',2,[(53,0),(58,4600),(67,9100),(88,3100),(112,0),(115,3700),(126,1400),(142,830),(162,0)])
l=lamp('Traveling softbox',(-13,-9,8),'FFDF8D',10,[(0,20),(91,1100),(114,550),(131,2100),(159,920)],(0,0,6))
for f,x in ((111,-13),(145,11),(174,15)):
    key(l,'location',f,(x,-9,10))
    key(l,'rotation_euler',f,(Vector((0,0,6))-l.location).to_track_quat('-Z','Y').to_euler())
# Camera-facing particles are at world positions. Occlusion, falloff, movement
# and lighting remain in the scene. The sheet is the same one as in the client.
image=bpy.data.images.load(str(D/'Crucible.flipbook.png'));image.pack()
def particle(start,n,pos,vel,r,roll,smoke=False):
    m=bpy.data.materials.new('Afterburn' if smoke else 'Coronal jet');m.use_nodes=True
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
    o=item('Rolling smoke' if smoke else 'Fire',mesh,plumes)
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
        key(emission.inputs[1],'default_value',f,(.56-.27*u if smoke else .78+2.2*(1-u)**2))
        key(opa.inputs[1],'default_value',f,(.88 if smoke else 1)*(1-smooth((u-.61)/.39))*smooth(u/.04))
    key(o,'scale',start+n+1,(0,)*3)
    linear(o);linear(t)
for side in [-1,1]:
    for j,(f,r,dx,dy,dz) in enumerate([(57,15.6,8,-.4,1.8),(59,18.3,6,2,5),(61,17,3.8,4,10.3),(62,11,11,2,4.7)]):
        particle(f+(side==1),42+j*3,(side*1,1,.65),(dx*side,dy,dz),r,side*(.8+.41*j))
    for j in range(3):
        particle(66+j*5,62,(side*(4+j*.4),2+j,1+j*.94),(side*(7.4-j),.51,2.4+j*2),17+2*j,side*.83,True)
    for j in range(2):
        particle(114+2*j,34,(side*2,0,.4),(side*(8-j*2.7),.3+j*1.1,.3+j*.58),6.2,side*1.5,True)
particle(56,24,(0,1,1.2),(0,.3,1),15,.32)
# Radial spark fragmentation and scattered cooling cinders. Build a single
# mesh cache per frame rather than hundreds of animated emissive materials.
rng=random.Random(137)
flecks=[]
for count,when,spread in [(185,57,9),(72,114,5)]:
    for _ in range(count):
        a=rng.uniform(-math.pi,math.pi)
        time=when+rng.random()*spread
        side=rng.choice((-1,1))
        v=Vector((side*rng.uniform(6,28),rng.uniform(-8,12),rng.uniform(4,26 if when==57 else 10)))
        origin=Vector((side*.7,rng.uniform(-1,1),rng.uniform(.23,2.4)))
        flecks.append((time,origin,v,rng.uniform(.36,2.52),rng.uniform(.009,.051),rng.uniform(.005,.046)))
def spray(f):
    verts=[];faces=[]
    for start,origin,v,dur,r,length in flecks:
        t=(f-start)/30
        if t<0 or t>dur:continue
        pos=origin+v*((1-math.exp(-1.3*t))/1.3)-Vector((0,0,7*t*t))
        if pos.z<=.02:continue
        ori=(v*math.exp(-1.3*t)-Vector((0,0,14*t))).to_track_quat('Z','Y')
        length=max(r*2,v.length*length*math.exp(-t*3));r*=1-t/dur
        idx=len(verts)
        for xyz in [(0,0,length),(r,0,0),(0,r,0),(-r,0,0),(0,-r,0),(0,0,-length*.5)]:
            verts.append(pos+ori@Vector(xyz))
        for j in range(4):
            q=idx+1+j;b=idx+1+(j+1)%4
            faces.extend([(idx,q,b),(idx+5,b,q)])
    if not verts:return
    g=bpy.data.meshes.new('incandescence');g.from_pydata(verts,[],faces);g.materials.append(mats[2])
    o=item('Flecks %03d'%f,g,dust);o.visible_shadow=False;o.color=(1,.38,.023,1)
    for n,val in [(f-1,True),(f,False),(f+1,True)]:
        key(o,'hide_render',n,val);key(o,'hide_viewport',n,val)
for f in range(57,182):spray(f)
s.name='Goldstrike'
s.frame_set(154)
sc=bpy.data.objects['Cotton rag']
report=bx.staging_report([sc],list(range(0,195,3)),camera=cam,res=(1280,720))
(W/'coverage.json').write_text(json.dumps(report,default=str))
print('coverage',bx.format_staging(report)[:390])
bx.graph_image(str(W/'flight.png'),paper,data_paths=['location'],frames=(0,194))
bpy.ops.wm.save_as_mainfile(filepath=str(W/'Goldstrike.blend'),compress=True)
