"""Offline Blender animatic. Run from repo root with blender -b -t 3 -P cinema/preview.py."""
import bpy as b,math,os
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from stage_clock import clock as c, fps, frames, pose, unit, smooth
import json
packet = json.loads(Path(os.environ["EXPOSURE_DATA"]).read_text(encoding="utf-8")) if os.getenv("EXPOSURE_DATA") else None
if packet:
    c.update(packet['clock'])
    frames=math.ceil(c['finish']*fps)
from mathutils import Vector as V, Matrix
from math import sin,cos,pi
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=2 if packet else 1
s.cycles.use_denoising=False
s.cycles.max_bounces=0
s.cycles.transparent_max_bounces=32
s.cycles.min_transparent_bounces=32
s.render.threads_mode='FIXED'
s.render.threads=3
s.render.resolution_percentage=100
s.render.resolution_x=800
s.render.resolution_y=450
s.render.image_settings.file_format='PNG'
s.render.fps=fps
s.view_settings.view_transform='Standard'
s.world=b.data.worlds.new('Day')
s.world.color=(.055,.57,1)
s.render.use_persistent_data=True
s.render.filepath=os.path.abspath(os.getenv('PREVIEW_DIR','cinema/frames'))+'/'
os.makedirs(s.render.filepath,exist_ok=True)
def mat(c):
    if c in b.data.materials:return b.data.materials[c]
    m=b.data.materials.new(c)
    m.use_nodes=True
    n=m.node_tree.nodes
    def link(a,k,d,v):m.node_tree.links.new(a.outputs[k],d.inputs[v])
    e=n.new('ShaderNodeEmission')
    e.inputs[0].default_value=[(int(c[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
    if c not in ['FFFFFF','98FFFF','101532','FFDC38','97FF55']:
        geo=n.new('ShaderNodeNewGeometry')
        p=n.new('ShaderNodeVectorMath')
        p.operation='DOT_PRODUCT'
        p.inputs[1].default_value=(-.29,-.33,.57)
        link(geo,'Normal',p,0)
        g=n.new('ShaderNodeMath')
        g.operation='ADD'
        g.inputs[1].default_value=.68
        link(p,1,g,0)
        link(g,0,e,1)
    link(e,0,n.get('Material Output'),0)
    return m
def node(name,parent=None):
    obj=b.data.objects.new(name,None)
    s.collection.objects.link(obj)
    obj.parent=parent
    return obj
def box(parent,loc,dims,col,bevel=.04,cylinder=False):
    if cylinder:b.ops.mesh.primitive_cylinder_add(vertices=32,radius=1,depth=2)
    else:b.ops.mesh.primitive_cube_add()
    o=b.context.object
    o.dimensions=dims
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.parent=parent
    o.location=loc
    if cylinder:o.rotation_euler.x=pi/2
    o.data.materials.append(mat(col))
    if bevel:
        d=o.modifiers.new('Edge','BEVEL')
        d.width=bevel
        d.segments=2
    return o
font=b.data.fonts.load(os.getenv('DEJAVU_BOLD','C:/Windows/Fonts/DejaVuSans-Bold.ttf' if os.name=='nt' else '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'))
def label(p,txt,y,height,c='FFFFFF',outline=.035,z=.12):
    for step in ([1,0] if outline else [0]):
        curve=b.data.curves.new(txt,'FONT')
        curve.body=txt
        curve.font=font
        curve.align_x='CENTER'
        curve.align_y='CENTER'
        curve.offset=step*outline
        obj=b.data.objects.new(txt,curve)
        s.collection.objects.link(obj)
        obj.parent=p
        obj.location=(0,y,z-step*.004)
        obj.scale=(height,)*3
        obj.data.materials.append(mat('101532' if step else c))
def key(o,f,**kw):
    for k,v in kw.items():
        setattr(o,k,v)
        o.keyframe_insert(k,frame=f)
def size(x):return (max(x,.00001),)*3
b.ops.object.camera_add()
camera=s.camera=b.context.object
camera.data.lens=36
camera.data.clip_start=.025
# Character looking up the lane
navy='24213C'
skin='F7BD72'
box(None,(0,-1.5,1.8),(1.88,1,2.25),'EF3B46')
box(None,(0,-1.5,3.78),(1.91,1.54,1.71),skin,.24)
box(None,(0,-1.64,4.57),(2.1,1.78,.53),navy,.12)
arms=[]
for d in (-1,1):
    box(None,(d*.425,-.72,3.85),(.16,.12,.31),navy)
    box(None,(d*.49,-1.5,.09),(.92,.88,1.35),navy)
    arms.append((d,box(None,(0,0,0),(.78,.79,1),'EF3B46'),box(None,(0,0,0),(.72,.74,.69),skin)))
prop=node('Iskra')
box(prop,(0,0,0),(2,.76,1.25),'FFB21B',.09)
box(prop,(0,0,-.07),(2.08,.81,.76),navy)
box(prop,(0,0,.73),(.8,.57,.37),navy)
box(prop,(0,.3,.73),(.56,.06,.21),'FFFFFF')
box(prop,(-.69,0,.69),(.36,.37,.16),'FF3646')
for j,col in enumerate(['12182D','FFB21B','17253A','147CCA','98FFFF']):
    r=1.19-j*.16
    box(prop,(0,.45+j*.134,0),(r,r,.18),col,.022,True)
box(prop,(-.07,1.09,.09),(.10,.11,.04),'FFFFFF')
for j in range(4):box(prop,(.88,.44,-.35+j*.18),(.18,.12,.07),'5F6985')
# Stepped field
for y in range(-3,19):
    for x in range(-4,5):
        box(None,(x*3,y*3,-1.2),(3,3,.4),('8DEA29' if (x+y)%2 else '70DA24') if y>0 else 'FFC33C',0)
    for sign in (-1,1):
        box(None,(sign*13,y*3,1),(3,3,6),'95604D',0)
        box(None,(sign*13,y*3,5),(3.1,3,2+(y%3)),'6EE120',0)
        if y%3==1:
            box(None,(sign*13,y*3,7),(1,1,4),'AB592D')
            box(None,(sign*13,y*3,10),(5,4,3),'FD6DB5' if y%2 else '8BF016')
pet=node('Pixel')
box(pet,(0,0,0),(2.5,2.25,2.4),'6EB5FF',.1)
box(pet,(0,-1.1,.08),(1.96,.29,.9),navy)
for side in (-1,1):
    box(pet,(side*.48,-1.27,.1),(.3,.1,.45),'FFFFFF')
    box(pet,(side*.73,0,-1.26),(.68,1.4,.47),navy)
    o=box(pet,(side*.81,0,1.45),(.54,.57,.97),'6EB5FF')
    o.rotation_euler.y=side*.28
# Classic die for a sample 512 from the first server band.
overlay=node('Front',camera)
overlay.location=(0,0,-.95)
die=node('Band 6' if packet else 'Band 1',overlay)
box(die,(0,0,0),(2,2,2),'F8FBFF',.13)
pipsets=[[(0,0)],[(-1,-1),(1,1)],[(-1,-1),(0,0),(1,1)],
         [(-1,-1),(1,1),(-1,1),(1,-1)],
         [(-1,-1),(1,1),(-1,1),(1,-1),(0,0)],
         [(-1,-1),(-1,0),(-1,1),(1,-1),(1,0),(1,1)]]
for number,(pips,(rx,ry)) in enumerate(zip(pipsets,[(0,0),(-pi/2,0),(0,pi/2),(0,-pi/2),(pi/2,0),(0,pi)]),1):
    face=node('Face '+str(number),die)
    face.rotation_euler=(rx,ry,0)
    for x,y in pips:
        width=.46 if number==1 else .34
        pip=box(face,(x*.52,y*.52,1),(width,width,.033),'101532',.006,True)
        pip.rotation_euler=(0,0,0)
luck=node('Luck',overlay)
result=node('Result',overlay)
label(luck,'Luck',0,97,'97FF55')
label(result,'Luck ×10' if packet else 'Luck ×1',0,97,'97FF55')
if packet:
    label(result,'d1000   ·   1000',-376,34,'FFFFFF')
paper=node('Normal film')
box(paper,(0,-.28,0),(3.51,4.13,.07),'FFFFFF')
box(paper,(0,.13,.04),(3.21,3.05,.05),'A0D3E5')
title=node('Caption',paper)
label(title,'Пиксель',-1.65,.55)
label(title,'Обычный',-2.05,.37)
label(title,'NORMAL',-2.81,.77)
label(title,'Luck ×1     $4/с',-3.31,.51,'97FF55')
label(title,'[1 in 1]',2.39,.85)
def transparent(o):
    # Deterministic attenuation and emission, including at a single sample.
    material=o.data.materials[0].copy()
    o.data.materials[0]=material
    links=material.node_tree.links
    nodes=material.node_tree.nodes
    trans=nodes.new('ShaderNodeBsdfTransparent')
    output=nodes.get('Material Output').inputs[0]
    emit=output.links[0].from_node
    add=nodes.new('ShaderNodeAddShader')
    a=nodes.new('ShaderNodeValue').outputs[0]
    transmission=nodes.new('ShaderNodeMath')
    transmission.operation='SUBTRACT'
    transmission.inputs[0].default_value=1
    links.new(a,transmission.inputs[1])
    links.new(transmission.outputs[0],trans.inputs[0])
    links.new(a,emit.inputs[1])
    links.new(trans.outputs[0],add.inputs[0])
    links.new(emit.outputs[0],add.inputs[1])
    links.new(add.outputs[0],output)
    return a
def alpha(sock,f,value):
    sock.default_value=unit(value)
    sock.keyframe_insert(data_path='default_value',frame=f)
dark=box(camera,(0,0,-1.30),(25,16,.001),'18162F',0)
shade=transparent(dark)
flash=transparent(box(camera,(0,0,-.2),(.7,.5,.001),'FFFFFF',0))
beam=[]
for color,w,opacity in [('86EAFF',1.52,.06),('49DFFF',1.12,.10),('54EDFF',.78,.19),('91FCFF',.54,.36),('FFFFFF',.31,1)]:
    rod=box(None,(0,0,0),(1,1,1),color,0,True)
    beam.append((rod,w,opacity,transparent(rod)))
def circle(name,n,thickness):
    obj=node(name)
    for i in range(n):
        a=i*2*pi/n
        col='98FFFF' if i%3 or n<24 else 'FFF2B2'
        box(obj,(cos(a),0,sin(a)),(5.95/n,thickness,thickness),col,0).rotation_euler.y=-a+pi/2
    return obj
spiral=[box(None,(0,0,0),(.05,.05,1),'D7FBFF' if i<8 else '519FFF',0) for i in range(16)]
gate=node('Emulsion gate')
for i in [-1,1]:
    box(gate,(i*.525,0,0),(.046,1,.022),'FFF9E5',0)
    box(gate,(0,i*.5,0),(1.05,.046,.022),'FFF9E5',0)
    for k in range(6):
        box(gate,(i*.59,(k-2.5)*.164,0),(.032,.071,.025),'90DAFF',0)
traces=[box(None,(0,0,0),(.043,.043,1),'FFDC8A' if j<9 else '98EBFF',0) for j in range(18)]
shards=[box(None,(0,0,0),(1,1,1),'FFF5B1' if j%3==0 else 'A2F8FF',0) for j in range(15)]
floor_wave=circle('Refraction',28,.023)
wave=circle('Contact',24,.028)
rim=circle('Wavefront',14,.082)
streaks=[box(None,(0,0,0),(.036,.036,1),'98FFFF',0) for i in range(18)]
seal=circle('Diaphragm',20,.043)
echo=circle('Echo',20,.037)
charge_ring=circle('Lens',12,.093)
motes=[box(None,(0,0,0),(.07,.155,.07),'FFF2B2' if i%3==0 else '98FFFF',0) for i in range(20)]
scan=box(None,(0,0,0),(1,.048,.038),'98FFFF',0)
pulse_box=box(None,(0,24,1.7),(3.1,2.8,3.3),'98FFFF',.5)
pulse=transparent(pulse_box)
rx=lambda x: Matrix.Rotation(x,3,'X')
ry=lambda x: Matrix.Rotation(x,3,'Y')
rz=lambda x: Matrix.Rotation(x,3,'Z')
anchor=V((0,.16,3.05))
center=V((0,24,1.7))
forward=(center-anchor).normalized()
side=V((1,0,0))
up=side.cross(forward)
base=rx(math.atan2(forward.z,forward.y))
span=3.42
s.frame_start=1
s.frame_end=frames
for labelname in ['release','catch','shutter','roll','last','beam','hit','film','transfer','reveal']:
    s.timeline_markers.new(labelname,frame=1+round(c[labelname]*fps))
if packet:
    for marker,at in zip(('Super Rare','Epic','Metallic','Golden','Black Galactic'),c['start'][1:]):
        s.timeline_markers.new(marker,frame=round(at*fps)+1)
    records={p['frame']:p for p in packet['frames']}
for f in range(1,s.frame_end+1):
    s.frame_set(f)
    t=(f-1)/fps
    x,y,z,pitch,yaw,roll=pose(t)
    prop_pos=anchor+base@V((x,-z,y))
    rot=base@rx(math.radians(pitch))@rz(math.radians(yaw))@ry(-math.radians(roll))
    key(prop,f,location=prop_pos,rotation_euler=rot.to_euler('XYZ',prop.rotation_euler))
    if c['release']-.1<t<c['catch']+.25:
        for i,obj in enumerate(traces):
            tipPoint=V((.68 if i<9 else -.68,.28,.35))
            n=i%9
            if n==0:prev=prop_pos+rot@tipPoint
            tx,ty,tz,px,py,pz=pose(t-.016*(n+1))
            rotation=base@rx(math.radians(px))@rz(math.radians(py))@ry(-math.radians(pz))
            end=anchor+base@V((tx,-tz,ty))+rotation@tipPoint
            w=(1-n/11)*smooth((t-c['release'])/.11)*(1-smooth((t-c['catch']+.03)/.16))
            key(obj,f,location=(prev+end)/2,scale=(w,w,(prev-end).length) if w else size(0),
                rotation_euler=(prev-end).to_track_quat('Z','Y').to_euler())
            prev=end
    free=smooth((t-c['release'])/.115)*(1-smooth((t-c['catch']+.115)/.115))
    for d,arm,hand in arms:
        loc=V((d*(.94+.18*free),0,-.1))
        pos=(prop_pos+rot@loc).lerp(anchor+base@(V((.09*free,.04-.09*free,.37-.31*sin(pi*unit((t-c['release'])/(c['catch']-c['release'])))))+loc),free)
        start=V((d*1.24,-1.5,2.53))
        key(hand,f,location=pos)
        key(arm,f,location=(pos+start)/2,scale=(1,1,(pos-start).length),rotation_euler=(pos-start).to_track_quat('Z','Y').to_euler())
    origin=prop_pos+rot@V((0,1.076,0))
    u=unit((t-c['beam'])/c['flight'])
    flight=smooth(u)**.90
    tip=origin.lerp(center,flight)
    arrival=t-c['hit']
    orbit=smooth((t-c['last'])/c['orbit'])
    peak=sin(pi*smooth((t-.43)/1.02))
    a=(2.08-.29*smooth((t-.4)/1.08))*(1-orbit)+1.04*orbit
    radius=5.65+.49*peak+1.1*orbit-.6*sin(orbit*pi)-.58*smooth((t-1.11)/.34)*(1-smooth((t-c["shutter"])/.36))
    eye=anchor+(side*sin(a)-forward*cos(a))*radius+up*(.56-.93*peak+.70*orbit)+forward*orbit*.68
    close=anchor+forward*.15+up*(.17+1.23*peak)
    push=flight*smooth((u-.23)/.72)
    settle=smooth(arrival/c['hold'])
    stop=center-forward*span*(2.09-.16*settle)+up*span*.21+side*span*(.49-.20*settle)
    cam=eye.lerp(stop,push)+up*(sin(push*pi)*.74)
    leading=(origin.lerp(tip,smooth((u-.21)/.26))-cam).normalized()
    aim=leading.lerp((center-cam).normalized(),.5+.5*push).normalized()
    look=(close-eye).normalized().lerp(aim,orbit).normalized()
    intro=smooth(t/.39)
    lift=up*(span*.37*smooth((t-c['film'])/c['collapse']))
    cam=V((3,-5,5.4)).lerp(cam,intro)+lift
    look=forward.lerp(look,intro).normalized()
    beat=max(0,arrival)
    recoil=sin(beat*18.6)*math.exp(-beat*6.2)*(1-smooth(beat/.43))
    brace=smooth(beat/.105)*(1-smooth((beat-.26)/.17))
    bump=sin(beat*61)*math.exp(-beat*11)*.034
    view=look.to_track_quat('-Z','Y').to_matrix()@rz(bump+.055*peak*sin(5.1*t))
    fov=math.radians(68+(47-1.6*peak-2.2*recoil+8*orbit-15*push+4*sin(push*pi)-68)*intro)
    fov+=math.radians(8.2*smooth((beat-.04)/.40)*(1-smooth((beat-.63)/.42)))
    if packet and os.getenv('BAKE_CARD') and f in records:
        from bake_print import follow
        cam,view,fov=follow(records[f],cam,view,fov)
    depth=2*math.tan(fov*.5)
    key(camera.data,f,lens=36*.5625/depth)
    key(camera,f,location=cam,rotation_euler=view.to_euler('XYZ',camera.rotation_euler))
    key(overlay,f,scale=size(depth*.95/(805+92*smooth((t-c["transfer"])/c["develop"]))))
    rolltime=unit((t-c['roll'])/(c['last']-c['roll']))
    dt=t-c['last']
    fade=smooth((t-c['roll'])/.16)*(1-smooth((dt-.42)/.26))
    spin=(1-rolltime)**1.8
    hop,settle_die=unit(dt/.19),unit((dt-.19)/.115)
    bounce=4*hop*(1-hop)+.78*settle_die*(1-settle_die)
    rise=-1.7*(1-rolltime)**3+sin(rolltime*pi)*.97+.24*bounce
    z=-6*(1-smooth(rolltime*3))+bounce*.36+sin(rolltime*pi)*1.12
    key(die,f,location=(0,rise*36,0),rotation_euler=(.14+spin*pi*3.5,-.16-spin*pi*4.25+(pi if packet else 0),-spin*2-bounce*.095),scale=size(fade*36*22/(22-z)))
    key(luck,f,location=(0,195,0),scale=size(fade*(1-smooth((dt+.09)/.09))))
    key(result,f,location=(0,195,0),scale=size(fade*smooth(dt/.12)*(1+.14*sin(pi*smooth(dt/.25)))))
    fold=smooth((t-c['film'])/c['collapse'])
    show=smooth((t-c['transfer'])/c['develop'])
    key(dark,f,location=(0,0,-1.30 if packet or t<c['film'] else -(center+lift-cam).length-1.1))
    record=records.get(f,{}) if packet else {}
    alpha(shade,f,.5*fade+(.0 if packet else .59)*fold+record.get('shade',0))
    alpha(flash,f,record.get('flare',0)+(.32*(1-unit(arrival/.23))**2 if arrival>=0 else 0)+.67*(1-unit((t-c['shutter'])/.18))**2 if t>=c['shutter'] else 0)
    power=smooth((t-c['beam'])/.085)*(1-smooth(arrival/.32))
    axis=(center-origin).to_track_quat('Z','Y')
    width=min(1.65,max(1,.94+(cam-tip).length*.012))*(.8+.2*power)
    length=max(.0001,(tip-origin).length)
    for index,obj in enumerate(spiral):
        def point(k):
            a=flight*11-k*.47+(pi if index>=8 else 0)
            r=min(1,length*.13)*width*(.75+.17*sin(k*.8))
            return origin+axis@V((sin(a)*r,cos(a)*r,length-min(length,14)*k/8))
        lane=index%8
        lo,hi=point(lane),point(lane+1)
        w=power*(1-lane/8)
        key(obj,f,location=(lo+hi)/2,rotation_euler=(hi-lo).to_track_quat('Z','Y').to_euler(),
            scale=(w,w,(hi-lo).length) if w else size(0))
    h=span*(.88*(1-.80*fold+.046*sin(2*pi*fold))+.38*fold)
    gates=smooth(fold/.46)*(1-smooth((fold-.82)/.18))
    if packet: gates=0
    key(gate,f,location=center+lift+view@V((0,0,-.55*h)),
        rotation_euler=(view@rx(.58*(1-fold))@ry(-.52*(1-fold))@rz(-.21*(1-fold))).to_euler(),
        scale=(gates*h,h,h) if gates else size(0))
    for rod,w,opacity,fac in beam:
        key(rod,f,location=(origin+tip)/2,rotation_euler=axis.to_euler(),scale=(width*w,width*w,length) if power else size(0))
        alpha(fac,f,power*opacity)
    key(rim,f,location=tip,rotation_euler=(base@ry(flight*2.8)).to_euler(),
        scale=size(width*(.54+.18*flight)*power*(1-smooth(arrival/.14))))
    for j,o in enumerate(streaks,1):
        v=(j*.38197+flight*(1.55+j%4*.29))%1
        tail=min(length,19)*(1-v)
        r=width*(.43+.52*v)
        loc=tip+base@ry(j*2.4+flight*(4 if j%2==0 else -4))@V((0,-tail,r))
        k=power*sin(pi*v)
        key(o,f,location=loc,rotation_euler=axis.to_euler(),scale=(k,k,k*min(2*tail,.07+min(.63,tail)*(.35+.46*v))))
    charge=smooth((t-c['beam']+.51)/.51)
    key(charge_ring,f,location=origin,rotation_euler=(base@ry(charge*2.7+flight*3)).to_euler(),
        scale=size((.28+.46*(1-charge)+.14*power)*charge*(1-smooth(arrival/.12))))
    after=unit((arrival-.085)/.53)
    key(echo,f,location=center,rotation_euler=(view@rx(-.65)@ry(-after*1.6)).to_euler(),
        scale=size(span*(.17+.77*math.sqrt(after))*sin(pi*after)**.35))
    key(seal,f,location=center+lift,rotation_euler=(view@rx(.22+.39*fold)@ry(-arrival*1.6-fold*2.7)).to_euler(),
        scale=size(span*(.7-.16*settle)*(1-.81*fold)*smooth(arrival/.45)*(1-smooth((fold-.76)/.24))))
    for j,o in enumerate(motes,1):
        burst=unit(arrival/(.23+.039*(j%5)))
        curl=smooth((arrival-.16-(j%4)*.04)/.72)
        a=j*2.39996+curl*(1.34+.20*(j%7))+fold*3.1
        radius=span*(.14+(1-(1-burst)**3)*(.5+.063*(j%6))-.26*curl)*(1-.94*fold)
        key(o,f,location=center+lift+view@V((radius*sin(a),radius*cos(a),.12*span*sin(3*a+j))),
            rotation_euler=(view@rz(-a-.84*curl)).to_euler(),scale=size(unit(burst*6)*(1-fold**3)))
    w=unit(arrival/.74)
    wave_size=span*(.12+1.02*(1-(1-w)**3))
    ripple=unit((arrival-.07)/.83)
    extent=span*(.23+1.84*(1-(1-ripple)**2))
    key(floor_wave,f,location=center-V((0,0,span*.36)),
        rotation_euler=(rx(pi/2)@ry(-ripple*.77)).to_euler(),
        scale=(extent,.8,extent) if 0<ripple<1 else size(0))
    for j,obj in enumerate(shards,1):
        age=unit((arrival-.018*(j%3))/(.44+.076*(j%5)))
        a=2.39996*j+(.42 if j%2 else -.42)*age
        r=span*(.32+(.74+.16*(j%4))*(1-(1-age)**2))
        h=span*(1.15+.38*(j%5))*age*(1-age)
        edge=span*(.016+.007*(j%4))*sin(pi*age**.69)
        key(obj,f,location=center+V((sin(a)*r,-cos(a)*r,h-.29*span)),
            rotation_euler=(a+age*5,5*age,-a),scale=(edge,edge,edge*(2.97-1.45*age)))
    key(wave,f,location=center,rotation_euler=(view@rx(.48)@ry(w*.64)).to_euler(),
        scale=size(wave_size if 0<=arrival<.74 else 0))
    for o in wave.children:
        key(o,f,scale=size(1-w*w))
    key(pulse_box,f,scale=size(1 if 0<=arrival<.46 else 0))
    alpha(pulse,f,.56*(1-unit(arrival/.46))**2 if arrival>=0 else 0)
    # The paper grows from the same optical centre as the shrinking subject.
    projection=(cam-center-lift).length*depth/805
    card=.53+.47*show
    elapsed=t-c['reveal']
    if elapsed>0:card=1+.06*sin(elapsed*21)*math.exp(-elapsed*7)
    plateoffset=V((0,45*show*projection,0))
    position=center+lift+view@plateoffset-side*(.38*(1-smooth(u)))
    shrink=1-.80*fold+.20*show
    key(pet,f,location=position+forward*span*.24*recoil+up*span*(.081*abs(recoil)-.055*brace),rotation_euler=(-.48*recoil+.095*brace,.16*sin(pi*fold)+.16*recoil,.48-.79*fold+.16*show),scale=size(shrink))
    lineSize=span*(1-.8*fold)
    key(scan,f,location=center+lift+view@V((0,(.5-fold)*lineSize,lineSize*.56)),rotation_euler=view.to_euler(),
        scale=(lineSize*1.12,sin(fold*pi),sin(fold*pi)))
    cardrot=view@rz(math.radians(-12*(1-fold)-6*sin(show*pi)))
    paperScale=projection*card*114
    key(paper,f,location=center+lift+view@V((0,plateoffset.y-.13*paperScale,-.90)),rotation_euler=cardrot.to_euler(),
        scale=size(paperScale*smooth((t-c['transfer']+.09)/.21)))
    key(title,f,scale=size(smooth(elapsed/.14)*(1+.065*sin(pi*smooth(elapsed/.27)))))
if packet and os.getenv('BAKE_CARD'):
    from bake_print import bake
    bake(globals())
if os.getenv('BLEND_OUT'):
    if os.getenv('DEJAVU_LICENSE'):
        font.pack()  # Redistributable font with embedded license.
        b.data.texts.new('LICENSE_DEJAVU').write(Path(os.environ['DEJAVU_LICENSE']).read_text(encoding='utf-8'))
    path=s.render.filepath
    b.context.preferences.filepaths.save_version=0
    s.render.filepath='//frames/'
    s.frame_set(23)
    b.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.environ['BLEND_OUT']),compress=True)
    s.render.filepath=path
s.frame_start=int(os.getenv('FIRST_FRAME','1'))  # Optional incremental render.
s.frame_end=int(os.getenv('LAST_FRAME',str(frames)))
b.ops.render.render(animation=True)
