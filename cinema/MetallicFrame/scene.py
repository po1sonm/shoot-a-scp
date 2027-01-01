"""Build the client take from the real Luau curves and pooled Parts, in studs."""
from pathlib import Path
import bpy,sys,json,math,random,os
from mathutils import Vector,Matrix,Quaternion
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("METAL_LAB",D.parents[2]/"MetalLab"))
sys.path.insert(0,str(Path.home()/".codex/skills/scenario-blender-animation/scripts"))
import bx_anim as bx
if bpy.app.version<(4,4,0):
    # Pre-slotted action interface, same spline handles in Blender 4.3.
    bx.channelbag=lambda o: o.animation_data.action if o.animation_data else None
bpy.ops.wm.open_mainfile(filepath=str(D.parent/'GoldenFrame'/'Valley.blend'),load_ui=False)
s=bpy.context.scene
for o in bpy.data.objects:
    if o.type=='FONT' and 'A U ' in o.data.body:o.data.body='F E    /    0 4'
sky=bpy.data.objects['Cerulean / twilight'].data.materials[0]
socket=sky.node_tree.nodes['Principled BSDF'].inputs['Emission Strength']
frames=json.loads((W/'metal.json').read_text())['frames']
lead=1-frames[0]['frame']
end=len(frames)-1
for f,n in [(0,1.14),(34,1.16),(53,1.04),(70,.77),(80,.29),(84,1.21),(96,.88),(113,1.12),(132,1.02),(155,1.12)]:
    socket.default_value=n;socket.keyframe_insert('default_value',frame=f+lead)
s.view_settings.view_transform='Khronos PBR Neutral'
s.frame_start=0;s.frame_end=end;s.render.fps=30
s.render.resolution_x=1280;s.render.resolution_y=720;s.render.resolution_percentage=100
s.render.use_sequencer=False
s.cycles.samples=20;s.cycles.use_denoising=True
for o in list(s.objects):
    if not any(c.name.startswith(('SET ', 'PRINT ')) for c in o.users_collection):
        bpy.data.objects.remove(o,do_unlink=True)
for f,tag in [(0,'Epic overlap'),(7,'R1'),(20,'R2'),(33,'R3'),(41,'Die carriage'),(54,'R4'),(57,'Intake'),(70,'Pins'),(80,'Vacuum'),(82,'Shear'),(96,'Apex'),(112,'Floor'),(122,'Return'),(134,'Seal'),(155,'Read')]:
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
body=group('02   /   castings')
dust=group('03   /   vitreous spray')
plumes=group('04   /   coolant')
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
for f,data in enumerate(frames,-lead):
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
mats=[stock('Basalt',0,.1,.76),stock('Milled nickel',.78,.21,.23),stock('Arc filament',.14,4.1,.24),stock('Light shaft',0,1.5,.4)]
def cube(bevel,index):
    import bmesh
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
    if bevel:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=2,profile=.5,affect='EDGES')
    d=bpy.data.meshes.new(mats[index].name)
    bm.to_mesh(d);bm.free();d.materials.append(mats[index])
    return d
geo=[cube(.13,0),cube(.057,1),cube(.014,2),cube(0,3)]
parts={}
keep=set(('Damask BrightCut Ribbon Milling Boss Seal Rail Press PressurePad LockLight Filings Dust Socket Rim PrismLock RayLock '
          'Wake Scale Shard Spark Glide Bead Star Whisker Tracery Grain Die Facing Gasket Coolant Yoke '
          'Piston Strip Sleeve Cap SocketPin Thumb Groove Diode Fork ForkEdge').split())
for f,data in enumerate(frames,-lead):
    counters={}
    for name,t,x,y,z,h,alpha,neon,metal,idx in data['boxes']:
        if name=='Contact':continue
        if name not in keep:continue
        slot=counters[name]=counters.get(name,0)+1
        ident=(name,idx if name=='Rail' else slot)
        i=3 if name in ('Tracery','Whisker','Wake') else 2 if neon else 1 if metal else 0
        if ident not in parts:
            o=item(name,geo[i],body if metal else dust)
            if neon:o.visible_shadow=False
            parts[ident]=[o,-lead-9,None]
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
for f,a,b in [(0,2.25,.62),(30,2.15,.59),(51,1.98,.54),(70,1.38,.35),(81,.56,.11),(84,2.04,.55),(95,1.27,.39),(113,1.82,.57),(155,2.21,.62)]:
    key(bpy.data.objects['Long afternoon'].data,'energy',f,a)
    key(env.inputs[1],'default_value',f,b)
lamp('Fill',(-8,-9,12),'FFF2CB',9,[(0,930),(31,990),(69,1280),(81,670),(86,1620),(112,1010),(155,1160)],(0,0,6))
lamp('Blade kicker',(9,3,14),'82C7FF',8,[(0,1250),(39,2510),(74,1200),(83,4200),(120,1730)],(0,0,8))
lamp('Quench',(0,-.8,1.45),'79DBFF',2.24,[(0,0),(54,230),(69,880),(80,140),(82,7100),(92,1980),(108,240),(112,2150),(121,180),(129,0)])
for side in [-1,1]:
    lamp('Friction',(side*4.4,-1.7,4.7),'6DCCFF',1.8,[(0,0),(46,650),(56,2100),(68,1350),(70,4100),(77,2100),(81,320),(83,8160),(94,3120),(109,610),(113,1570),(130,0)])
l=lamp('Nickel bounce',(-13,-9,8),'B0EAFF',9,[(0,20),(46,1480),(72,1870),(81,360),(84,3450),(101,1840),(129,3070),(145,880)],(0,0,6))
for f,x in ((0,-13),(43,9),(72,-9),(96,9),(113,-10),(131,14)):
    key(l,'location',f,(x,-8,10))
    key(l,'rotation_euler',f,(Vector((0,0,6))-l.location).to_track_quat('-Z','Y').to_euler())
# Camera-facing particles are at world positions. Occlusion, falloff, movement
# and lighting remain in the scene. The sheet is the same one as in the client.
image=bpy.data.images.load(str(D/'Rime.flipbook.png'));image.pack()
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
        c=cf(frames[f+lead]['camera'],True)[0]
        q=(c-b).to_track_quat('Z','Y') @ Quaternion((0,0,1),roll*(u+.3))
        size=r*(.18+.8*(1-(1-u)**3)+u*.12)
        track(o,f,b,q,(size,)*3)
        key(emission.inputs[1],'default_value',f,(.83-.24*u if smoke else .68+1.23*(1-u)**2))
        key(opa.inputs[1],'default_value',f,(.53 if smoke else .88)*(1-smooth((u-.61)/.39))*smooth(u/.04))
    key(o,'scale',start+n+1,(0,)*3)
    linear(o);linear(t)
for side in [-1,1]:
    particle(70,13,(side*2.85,-.22,.42),(side*3,.27,.25),3.7,side*1.12,True)
    for j,(delay,r,dx,dy,dz) in enumerate([(0,14.1,9,.2,1.8),(1,15.2,7.7,2,5.6),(3,13.2,3.8,4,10.9),(2,9,13,2,4.7)]):
        particle(82+delay+(side==1),34+j*3,(side*1.9,1.7,.76),(dx*side,dy,dz),r,side*(.8+.41*j))
    for j in range(3):
        particle(87+j*4,51,(side*(4+j*.4),2+j,1+j*.94),(side*(7.4-j),.51,2.4+j*2),14+2*j,side*.83,True)
    for j in range(2):
        particle(112+2*j,30,(side*2,.1,.4),(side*(9-j*2.7),.3+j*1.1,.3+j*.58),6.2,side*1.5,True)
    particle(112,22,(side*3,-.25,.18),(side*5.2,-2.14,.33),5.2,side*1.5,True)
particle(82,20,(0,1.2,1.3),(0,.3,1),12,.42)
# Radial spark fragmentation and scattered cooling cinders. Build a single
# mesh cache per frame rather than hundreds of animated emissive materials.
rng=random.Random(137)
flecks=[]
for count,when,spread in [(24,54,4),(48,70,3),(216,82,6),(80,112,3)]:
    for _ in range(count):
        a=rng.uniform(-math.pi,math.pi)
        time=when+rng.random()*spread
        side=rng.choice((-1,1))
        v=Vector((side*rng.uniform(6,28),rng.uniform(-8,12),rng.uniform(4,26 if when==82 else 10)))
        origin=Vector((side*2.38,rng.uniform(-1,1),rng.uniform(.23,2.4)))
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
    o=item('Flecks %03d'%f,g,dust);o.visible_shadow=False;o.color=(.74,.937,1,1)
    for n,val in [(f-1,True),(f,False),(f+1,True)]:
        key(o,'hide_render',n,val);key(o,'hide_viewport',n,val)
for f in range(54,151):spray(f)
s.name='ColdPress'
s.frame_set(lead+97)
sc=bpy.data.objects['Cotton rag']
report=bx.staging_report([sc],list(range(0,end+1,3)),camera=cam,res=(1280,720))
(W/'coverage.json').write_text(json.dumps(report,default=str))
print('coverage',bx.format_staging(report)[:390])
bx.graph_image(str(W/'flight.png'),paper,data_paths=['location'],frames=(0,end))
bpy.ops.wm.save_as_mainfile(filepath=str(W/'ColdPress.blend'),compress=True)
