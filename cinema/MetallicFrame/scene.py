"""Build the client take from the real Luau curves and pooled Parts, in studs."""
from pathlib import Path
import bpy,sys,json,math,random,os
from mathutils import Vector,Matrix,Quaternion
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("METAL_LAB",D.parents[2]/"ForgeLab"))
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
for f,n in [(0,1.14),(12,1.12),(21,.49),(25,1.21),(33,1.02),(57,.64),(72,.52),(110,.51),
            (114,1.02),(125,.76),(145,.42),(153,.24),(155,1.35),(165,.38),(177,.65),(199,1.15)]:
    socket.default_value=n;socket.keyframe_insert('default_value',frame=f+lead)
s.view_settings.view_transform='Khronos PBR Neutral'
s.frame_start=0;s.frame_end=end;s.render.fps=30
s.render.resolution_x=1280;s.render.resolution_y=720;s.render.resolution_percentage=100
s.render.use_sequencer=False
s.cycles.samples=20;s.cycles.use_denoising=True
for o in list(s.objects):
    if not any(c.name.startswith(('SET ', 'PRINT ')) for c in o.users_collection):
        bpy.data.objects.remove(o,do_unlink=True)
for f,tag in [(0,'Epic overlap'),(14,'Dip'),(23,'Induction'),(34,'Lift & intake'),(62,'Maximum angular velocity'),
              (76,'01  /  East'),(90,'02  /  West'),(102,'03  /  Bed'),(112,'04  /  Crown'),
              (119,'Preload'),(130,'Barrel turn'),(142,'Free fall'),(154,'Bedrock'),(164,'Aftershock'),
              (171,'Silence'),(181,'Hone'),(198,'Pin'),(207,'Read')]:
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
cam.data.sensor_fit='VERTICAL';cam.data.sensor_height=24;cam.data.clip_end=600;cam.data.dof.use_dof=True;cam.data.dof.aperture_blades=7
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
    key(cam.data.dof,'focus_distance',f,(cam.location-paper.location).length)
    key(cam.data.dof,'aperture_fstop',f,1.1+2.7*smooth((f-110)/12)+1.4*smooth((f-154)/20))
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
mats=[stock('Basalt',0,.1,.76),stock('Milled nickel',.84,.12,.19),stock('Arc filament',.14,4.7,.24),stock('Light shaft',0,1.5,.4)]
def cube(bevel,index):
    import bmesh
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
    if bevel:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=2,profile=.5,affect='EDGES')
    d=bpy.data.meshes.new(mats[index].name)
    bm.to_mesh(d);bm.free();d.materials.append(mats[index])
    return d
geo=[cube(.13,0),cube(.057,1),cube(.014,2),cube(0,3)]
parts={}
keep=set(('Damask BrightCut Ribbon Milling Boss Seal Rail Socket Rim PrismLock RayLock '
          'Wake Crust Shard Spark Glide Bead Star Chip Pole Cap Diode Filings Thread Stream Echo '
          'Bow Weld SeamFlare Forging Flute MillBack HotEdge Rib ArcTrack Scintilla').split())
for f,data in enumerate(frames,-lead):
    counters={}
    for name,t,x,y,z,h,alpha,neon,metal,idx in data['boxes']:
        if name=='Contact':continue
        if name not in keep:continue
        slot=counters[name]=counters.get(name,0)+1
        ident=(name,idx if name=='Rail' else slot)
        i=3 if name in ('Echo','Thread','Wake','Bow','ArcTrack') else 2 if neon else 1 if metal else 0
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
for f,a,b in [(0,2.25,.62),(15,2.16,.61),(22,1.08,.38),(26,2.02,.52),
    (46,1.3,.32),(63,1.15,.22),(101,.86,.23),(116,1.87,.52),(132,1.46,.39),
    (151,.66,.16),(153,.5,.1),(156,1.8,.7),(162,.78,.26),(171,.9,.29),(195,2.19,.62)]:
    key(bpy.data.objects['Long afternoon'].data,'energy',f,a)
    key(env.inputs[1],'default_value',f,b)
lamp('Fill',(-8,-9,12),'FFF2CB',9,[(0,930),(19,660),(32,1100),(72,1090),(120,940),(142,1510),(153,600),(165,690),(189,1150)],(0,0,6))
lamp('Blade kicker',(9,3,14),'82C7FF',8,[(0,1250),(25,2900),(57,2790),(78,2500),(102,1620),(114,3210),(139,4500),(153,1500),(156,5010),(180,1830)],(0,0,8))
lamp('Pressure underfoot',(0,-.8,1.45),'79DBFF',2.24,[(0,0),(18,20),(23,4460),(34,1170),(47,30),(119,2200),(130,250),(151,40),(154,10400),(159,4800),(170,550),(183,0)])
lamp('Afterburn',(0,3.8,5.4),'FFA562',2.3,[(0,0),(151,0),(154,7800),(163,2200),(182,0)])
l=lamp('Nickel bounce',(-13,-9,8),'B0EAFF',9,[(0,20),(34,1480),(72,1870),(81,360),(84,3450),(101,1840),(129,3070),(145,880),(160,240),(180,3720),(190,4800),(202,780)],(0,0,6))
for f,x in ((0,-13),(43,9),(72,-9),(96,9),(113,-10),(131,14),(155,-10),(172,-15),(192,14),(205,13)):
    key(l,'location',f,(x,-8,10))
    key(l,'rotation_euler',f,(Vector((0,0,6))-l.location).to_track_quat('-Z','Y').to_euler())
seats=[(76,1,0),(90,-1,0),(102,0,-1),(112,0,1)]
contacts=[]
for j,(n,x,y) in enumerate(seats):
    q=frames[n]
    loc,rot=cf(q['cf'])
    pivot=loc+rot @ Vector((1.81*x,-.23,2.17*y))*q['size']
    contacts.append((n,pivot,rot,x,y))
    lamp('Weld light %02d'%j,pivot+Vector((.4*x,-.69,.2*y)),'87F0FF' if x else 'FFB670',1.04,
         [(0,0),(n-5,0),(n-1,190),(n,3850),(n+2,2350),(n+8,0)])
# Rim light follows each rail's leading tip before the brake.
for j,(n,_,_,_,_) in enumerate(contacts):
    source=lamp('Pole field %d'%j,(0,0,5),'68CFFF' if j<2 else 'FF8C45',1.28,[(0,0),(24,0),(36,610),(64,1210),(n-4,350),(n,0)])
    for f in range(24,n+1):
        poles=[x for x in frames[f]['boxes'] if x[0]=='Pole']
        if not poles:continue
        pos=cf(poles[min(len(poles)-1,2*[1,3,2,0][j])][1])[0]
        if f<=76:key(source,'location',f,pos+Vector((0,-.38,0)))
        else:key(source,'location',f,contacts[j][1]+Vector((0,-.5,0)))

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
# FX assets are PNG image data only. Pack the CC0 particle masks for editing.
textures={name:bpy.data.images.load(str(D/(name+'.png'))) for name in ('smoke_05','spark_04','slash_02')}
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
# The photograph emits its first pulse before the bars approach.
for side in (-1,1):
    card('smoke_05',23,25,(side*2,0,.33),(side*7.9,.8,.42),4.6,side*.4,side*1.1,'B0D6E4',.86,1.36,1.63)
    card('slash_02',22,13,(0,.52,4.7),(0,1,1.12),16,side*math.pi/2,-1.7,'87DBFF',5,1.21)
for n,at,rot,x,y in contacts:
    tint='ABF9FF' if x else 'FFCF70'
    card('spark_04',n,9,at,(x*.57,-.41,y*.45),8.6,n,.33,tint,7,1.6,1.41,.03)
    card('slash_02',n,13,at,(x*1.3,.26,y*1.23),9.2,math.atan2(y,x)+.63,-1.02,tint,3.6,1.18)
    for side in (-1,1):
        base=at+rot@Vector((side*1.74*abs(y),-.04,side*1.74*abs(x)))
        v=(x*2.1+y*side*1.2,.23,y*1.62+side*x*1.8)
        particle(n,15,base,v,2.73,side*1.49)
        card('smoke_05',n+1,19,base,v,4.36,.41*side,.97*side,'98BADA',.93,1.48)
for side in [-1,1]:
    for j,(delay,r,dx,dy,dz) in enumerate([(0,14.4,10,.6,3.1),(2,15.2,8,2,7.6),(4,12.1,4,4,11.8),(2,9,13,2,4.7)]):
        particle(154+delay+(side==1),33+j*3,(side*1.9,1.7,.76),(dx*side,dy,dz),r,side*(.8+.41*j))
    for j in range(3):
        particle(157+j*3,37,(side*(4+j*.4),2+j,1+j*.94),(side*(7.4-j),.51,2.4+j*2),14+2*j,side*.83,True)
        card('smoke_05',155+2*j,39,(side*1.86,-2-j,.31),(side*(8.8-j*1.74),-.81,1.42+.59*j),8.6+j,side*j*.54,side*.93,'828997',.67,1.92,1.18)
        card('smoke_05',156+2*j,32,(side*3,-1.2,.52),(side*(14-j*1.55),-.48,1.37),7.4,side*j,side*1.35,'D9BC96',1.01,1.84,1.37)
    particle(154,21,(side*1.3,-1.92,.68),(side*4.8,-1.24,1.27),10.57,side*.91)
    card('smoke_05',154,27,(0,-2.16,2.18),(side*5.26,-1,4.09),13.56,side*.87,side*1.39,'95ADC4',.81,3.25,1.21)
    card('spark_04',154,11,(side*2,-1.56,1.4),(side*2,.4,.82),16,side*.96,.56,'FFE9B5',5,1.35,1.6,.02)
particle(154,26,(0,1.2,1.3),(0,.3,1),15,.42)
# Separate populations of directional filings originate on each active seam.
rng=random.Random(137)
flecks=[]
for n,at,rot,x,y in contacts:
    for _ in range(61):
        side=rng.choice((-1,1))
        origin=at+rot@Vector((abs(y)*side*rng.uniform(0,2.8),-.41,abs(x)*side*rng.uniform(0,2.8)))
        v=rot@Vector((x*rng.uniform(3,14)+abs(y)*side*rng.uniform(6,23),rng.uniform(-6,5),y*rng.uniform(5,16)+abs(x)*side*rng.uniform(6,21)))
        flecks.append((n+rng.random()*2,origin,v,rng.uniform(.14,.55),rng.uniform(.013,.039),rng.uniform(.01,.054)))
for _ in range(256):
    side=rng.choice((-1,1))
    v=Vector((side*rng.uniform(6,33),rng.uniform(-12,10),rng.uniform(4,26)))
    origin=Vector((side*rng.uniform(0,3.4),rng.uniform(-1,1),rng.uniform(.23,1.8)))
    flecks.append((154+rng.random()*5,origin,v,rng.uniform(.24,1.38),rng.uniform(.011,.045),rng.uniform(.007,.044)))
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
    o=item('Flecks %03d'%f,g,dust);o.visible_shadow=False;o.color=(.94,.49,.11,1) if f>=102 else (.7,.96,1,1)
    for n,val in [(f-1,True),(f,False),(f+1,True)]:
        key(o,'hide_render',n,val);key(o,'hide_viewport',n,val)
for f in range(76,202):spray(f)
s.name='MagneticForge'
s.frame_set(lead+79)
sc=bpy.data.objects['Cotton rag']
report=bx.staging_report([sc],list(range(0,end+1,3)),camera=cam,res=(1280,720))
(W/'coverage.json').write_text(json.dumps(report,default=str))
print('coverage',bx.format_staging(report)[:390])
bx.graph_image(str(W/'flight.png'),paper,data_paths=['location'],frames=(0,end))
bpy.ops.wm.save_as_mainfile(filepath=str(W/'MagneticForge.blend'),compress=True)
