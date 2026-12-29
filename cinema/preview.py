"""Offline Blender animatic. Run from repo root with blender -b -t 3 -P cinema/preview.py."""
import bpy as b,math,os
from mathutils import Vector as V
from math import sin,cos,pi
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=1
s.cycles.use_denoising=False
s.cycles.max_bounces=0
s.render.resolution_percentage=100
s.render.resolution_x=800
s.render.resolution_y=450
s.render.image_settings.file_format='PNG'
s.render.fps=24
s.view_settings.view_transform='Standard'
s.world=b.data.worlds.new('Day')
s.world.color=(.055,.57,1)
s.render.use_persistent_data=True
s.render.filepath=os.path.abspath('cinema/frames')+'/'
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
font=b.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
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
overlay=node('Front',camera)
overlay.scale=size(.22)
die=node('Roll',overlay)
box(die,(0,0,0),(1.72,1.72,1.72),'DCEBFF',.12)
box(die,(0,0,.86),(1.56,1.56,.03),'FFFFFF')
label(die,'512',0,1.03,'101532',0,.9)
for d in (-1,1):
    box(die,(d*.86,0,0),(.05,.64,.64),'344871').rotation_euler.x=.785
    box(die,(0,d*.86,0),(.64,.05,.64),'344871').rotation_euler.y=.785
luck=node('Luck',overlay)
label(luck,'Luck ×1',0,.73,'FFDC38')
paper=node('Normal film')
box(paper,(0,-.28,0),(3.51,4.13,.07),'FFFFFF')
box(paper,(0,.13,.04),(3.21,3.05,.05),'A0D3E5')
title=node('Caption',paper)
label(title,'Пиксель',-1.68,.50)
label(title,'Обычный',-2.06,.34)
label(title,'NORMAL',-2.81,.85)
label(title,'×1     $4/с',-3.4,.55,'97FF55')
label(title,'[1 in 1]',2.39,.93)
beam=[box(None,(0,0,0),(1,1,1),c,0) for c in ['69E6FF','FFFFFF']]
wave=node('contact')
for i in range(22):
    a=i*pi/11
    box(wave,(cos(a),0,sin(a)),(.23,.025,.035),'98FFFF',0).rotation_euler.y=-a+pi/2
flash=box(camera,(0,0,-.3),(.34,.21,.01),'FFFFFF',0)
def smooth(x):
    v=min(1,max(0,x))
    return v*v*(3-2*v)
s.frame_start=1
s.frame_end=113
for f in range(1,s.frame_end+1):
    t=(f-1)/24
    wind=sin(min(pi,t/.48*pi))
    roll=sin(min(2*pi,t/.48*2*pi))
    key(prop,f,location=(0,.16,3.05+.23*wind-.21*roll),rotation_euler=(.3*wind,-.55*roll,.13*roll))
    for side,arm,hand in arms:
        pos=prop.location+prop.rotation_euler.to_matrix()@V((side*.94,0,-.1))
        start=V((side*1.24,-1.5,2.53))
        key(hand,f,location=pos)
        key(arm,f,location=(pos+start)/2,scale=(1,1,(pos-start).length),rotation_euler=(pos-start).to_track_quat('Z','Y').to_euler())
    k=smooth((t-.46)/.67)
    a=1.96-k*1.40
    cam=V((sin(a)*6.6,-cos(a)*6.6,3.82+k*1.65))
    target=V((0,.15+3*k,3.18))
    push=smooth((t-1.605)/.465)
    zoom=smooth((t-2.4)/.45)
    end=V((1.55*(1-zoom),17.25-7.55*zoom,1.7+.61*zoom))
    cam=cam.lerp(end,push)
    aim=(target-cam).normalized() if push==0 else V((-.38*(1-push)-.23*push*(1-zoom),1,-.14*(1-push)))
    key(camera,f,location=cam,rotation_euler=aim.to_track_quat('-Z','Y').to_euler())
    key(flash,f,scale=size(1 if f==13 else 0))
    u=max(0,min(1,(t-.62)/.62))
    key(die,f,location=(0,0,-8+1.3*sin(pi*u)),rotation_euler=((1-u)**2*11,(1-u)**2*13.35,(1-u)**2*2),scale=size(smooth(u*4)*(1-smooth((t-1.48)/.16))))
    key(luck,f,location=(0,1.43,-7),scale=size(smooth((t-1.24)/.08)*(1-smooth((t-1.48)/.16))))
    travel=max(0,min(1,(t-1.66)/.41))
    for i,o in enumerate(beam):
        w=(.19 if i==0 else .125) if t>1.66 and t<2.2 else .0001
        key(o,f,location=(0,1.25+travel*11.375,3.05-travel*.675+i*.052),rotation_euler=(-.059,0,0),scale=(w,max(.001,travel*22.75),w))
    key(wave,f,location=(0,23.6,1.7),scale=size(3.7*smooth((t-2.07)/.43) if t<2.5 else 0))
    fold=smooth((t-2.23)/.31)
    show=smooth((t-2.47)/.36)
    key(pet,f,location=(0,24-.25*show,1.7+1.1*show),rotation_euler=(0,0,.29+fold*1.85-show*1.85),scale=size(1-.82*fold+.55*show))
    key(paper,f,location=(0,25,1.7+1.1*show),rotation_euler=(pi/2,-.25*(1-show),0),scale=size(.33*fold+.67*show))
    key(title,f,scale=size(smooth((t-2.8)/.16)*(1+.12*sin(pi*smooth((t-2.85)/.24)))))
s.frame_start=int(os.getenv('FIRST_FRAME','1'))
b.ops.render.render(animation=True)
