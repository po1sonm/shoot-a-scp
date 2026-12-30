"""SILVERPRINT / negative 01. Blender 4.3 Python. Frame zero is the first frame."""
import os,sys,math,random,json,shutil,time
from pathlib import Path
from math import sin,cos,radians,sqrt,atan2,pi,tau
import bpy,bmesh,numpy as np
from mathutils import Vector,Matrix,Euler
sys.path.insert(0,str(Path(__file__).parent))
from proof import D,W,config,import_pod,orient
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
S.name='01   /   SILVERPRINT'
config(S,12)
S.frame_start=0;S.frame_end=843
S.render.resolution_x=1280;S.render.resolution_y=720
S.render.image_settings.color_mode='RGB'
S.render.filepath='//rushes/shot_'
S.render.use_motion_blur=False
S.render.motion_blur_shutter=.22
S.render.film_transparent=False
S.render.fps=30
S.cycles.use_denoising=True
S.cycles.denoiser='OPTIX' if S.cycles.device=='GPU' else 'OPENIMAGEDENOISE'
S.cycles.use_light_tree=True
S.cycles.seed=871
S.cycles.sample_clamp_indirect=3
S.cycles.transparent_max_bounces=8
S.cycles.max_bounces=1
S.view_settings.look='None'
S.view_settings.exposure=-.08
S.world=bpy.data.worlds.new('Atmosphere')
S.world.use_nodes=True
BLOCK='--block' in sys.argv
R=random.Random(2309)
def group(name):
 global C
 C=bpy.data.collections.new(name);S.collection.children.link(C)
def obj(name,data=None,at=(0,0,0),parent=None):
 o=bpy.data.objects.new(name,data);C.objects.link(o);o.parent=parent;o.location=at
 if not data:o.empty_display_size=.22
 return o
def col(h):
 return tuple(((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4])+(1,)
def color(v):return col(v) if type(v)==str else v
def node(tree,typ):return tree.nodes.new('ShaderNode'+typ)
def rgba(n,k,c):n.inputs[k].default_value=color(c)
def rgb(m):return m.node_tree.nodes.get('Principled BSDF')
M={}
def mat(h,metal=0,r=.52,glow=.14):
 if not isinstance(h,str):return h
 key=(h,metal,r,glow)
 if key in M:return M[key]
 m=M[key]=bpy.data.materials.new('#'+h)
 m.use_nodes=True;m.diffuse_color=col(h)
 b=rgb(m);rgba(b,'Base Color',h);rgba(b,'Emission Color',h)
 b.inputs['Emission Strength'].default_value=glow
 b.inputs['Roughness'].default_value=r;b.inputs['Metallic'].default_value=metal
 m.cycles.emission_sampling='NONE'
 return m
def hot(h,e=3):return mat(h,0,.24,e)
def metal(h):return mat(h,.78,.23,.09)
def geom(name,vs,fs):
 a=bpy.data.meshes.new(name);a.from_pydata(vs,[],fs);a.update();return a
def put(name,g,m,p,a,rr=None):
 o=obj(name,g,p,a)
 if not len(g.materials):g.materials.append(mat(m))
 else:o.material_slots[0].link='OBJECT';o.material_slots[0].material=mat(m)
 if rr:o.rotation_euler=tuple(map(radians,rr))
 return o
cache={}
def box(name,p,d,m,a=None,b=0,r=None):
 k=(tuple(d),b)
 if k not in cache:
  bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
  for v in bm.verts:v.co=Vector([v.co[i]*d[i] for i in range(3)])
  if b>0:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(b,min(d)*.46),segments=3 if b>.045 else 1,affect='EDGES',profile=.5)
  bm.normal_update();me=bpy.data.meshes.new(name);bm.to_mesh(me);bm.free();cache[k]=me
 return put(name,cache[k],m,p,a,r)
def cyl(name,p,ra,h,m,a=None,n=32,r=(90,0,0),bevel=.012):
 k=('o',ra,h,n,bevel)
 if k not in cache:
  bm=bmesh.new();bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=n,radius1=ra,radius2=ra,depth=h)
  if bevel:bmesh.ops.bevel(bm,geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z)<1e-5],offset=min(ra*.18,h*.21,bevel),segments=2,affect='EDGES')
  me=bpy.data.meshes.new(name);bm.normal_update();bm.to_mesh(me);bm.free();cache[k]=me
 return put(name,cache[k],m,p,a,r)
def gem(name,p,scale,m,a=None,t=1):
 if ('gem',t) not in cache:
  bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=t,radius=1)
  me=bpy.data.meshes.new(name);bm.to_mesh(me);bm.free();cache['gem',t]=me
 o=put(name,cache['gem',t],m,p,a);o.scale=scale;return o
def strap(n,x,y,w,m,a,b=.04):
 d=Vector(y)-Vector(x);o=box(n,(Vector(x)+Vector(y))*.5,(w[0],w[1],d.length),m,a,b)
 o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o
def lamp(n,pos,watts,tint,r,aim=None,a=None):
 data=bpy.data.lights.new(n,'AREA' if aim!=None else 'POINT');data.color=col(tint)[:3];data.energy=watts
 o=obj(n,data,pos,a)
 if aim!=None:orient(o,aim);data.shape='DISK';data.size=r
 else:data.shadow_soft_size=r
 return o
def key(o,path,f,value):
 setattr(o,path,value);o.keyframe_insert(data_path=path,frame=f)
def animate(o,path,pairs):
 for f,v in pairs:key(o,path,f,v)
def pose(o,f,l=None,r=None,s=None):
 if l!=None:key(o,'location',f,l)
 if r!=None:key(o,'rotation_euler',f,tuple(map(radians,r)))
 if s!=None:key(o,'scale',f,(s,s,s) if isinstance(s,(float,int)) else s)
def poses(o,*arr):
 for row in arr:pose(o,*row)
def spans(o,*sp):animate(o,'scale',[(t,(q,)*3 if isinstance(q,(int,float)) else q) for t,q in sp])
def move(o,*sp):animate(o,'location',sp)
def rot(o,*sp):animate(o,'rotation_euler',[(t,tuple(map(radians,r))) for t,r in sp])
def bright(o,*sp):animate(o.data,'energy',sp)
def gate(o,t,u):
 for f,v in [(0,True),(t-1,True),(t,False),(u,False),(u+1,True)]:
  if f>=0:key(o,'hide_render',f,v)
def setcurve(o,hard=(),step=False):
 if not o.animation_data or not o.animation_data.action:return
 for fc in o.animation_data.action.fcurves:
  for k in fc.keyframe_points:
   if step or fc.data_path=='hide_render':k.interpolation='CONSTANT'
   else:
    k.interpolation='BEZIER';k.handle_left_type=k.handle_right_type='VECTOR' if round(k.co.x) in hard else 'AUTO_CLAMPED'
def pack_static(items,n):
 # Merge static scenery once so each frame has little dependency overhead.
 verts=[];mats=[];faces=[];idx=[];ids={}
 for o in items:
  me=o.data;A=o.matrix_basis
  base=len(verts);verts.extend([A@v.co for v in me.vertices])
  faces.extend([tuple(j+base for j in p.vertices) for p in me.polygons])
  m=o.material_slots[0].material
  if m not in ids:ids[m]=len(mats);mats.append(m)
  idx.extend([ids[m]]*len(me.polygons))
  bpy.data.objects.remove(o,do_unlink=True)
 if not verts:return
 g=geom(n,verts,faces)
 for m in mats:g.materials.append(m)
 g.polygons.foreach_set('material_index',np.array(idx,dtype='i'))
 return obj(n,g)
INK='11213C';PEARL='FFF9E5';Y='FFAE25';AQUA='1BF6FE'
ICE=hot('69FBFF',3);SUN=hot('FFCC52',3);WHT=hot('E3FFFF',7);GOLD=metal('FFBA37');SIL=metal('99BBDC');DARK=metal('263652')
clock={0:'Cold open',16:'Iris catchlight',47:'Wind',58:'Release',72:'Hang',88:'Catch',113:'Lock',129:'Shutter',146:'Dice in',176:'Six',190:'Settle',211:'Beam',244:'Touch',268:'Pinch',278:'Peel',300:'Contact',310:'Kick',320:'Land',351:'Anticipation',371:'Lift',417:'Cut in',447:'Rails',488:'Lock',538:'Macro',556:'Crane',575:'Eye',611:'Close',650:'Parallax',698:'Intake',717:'Negative',729:'Open',759:'Columns',797:'Spiral',823:'Resolve',843:'End'}
for f,k in clock.items():S.timeline_markers.new(k,frame=f)

group('SET    /    Peridot valley')
zero=(0,0,0)
world=S.world.node_tree
env=world.nodes.get('Background')
rgba(env,0,'CDDEFB')
animate(env.inputs[1],'default_value',[(0,.62),(131,.62),(150,.28),(197,.28),(215,.61),(423,.58),(523,.48),(570,.19),(667,.1),(709,.025),(730,.078),(796,.13),(843,.39)])
def sun():
 d=bpy.data.lights.new('Long afternoon','SUN');d.color=col('FFEFDD')[:3];d.angle=.038
 o=obj('Long afternoon',d);o.rotation_euler=tuple(map(radians,(27,-31,-12)))
 bright(o,(0,2.1),(130,2.1),(145,.47),(198,.47),(215,2.12),(375,1.98),(490,1.62),(535,1.5),(597,.19),(680,.1),(709,.02),(734,.4),(768,.15),(803,.04),(843,1.47))
sun()
# A gradient celestial cyclorama, darkened from the horizon upwards.
sky=mat('549ADD').copy();n=sky.node_tree;b=rgb(sky)
g=node(n,'TexCoord');sp=node(n,'SeparateXYZ');n.links.new(g.outputs['Generated'],sp.inputs[0]);ramp=node(n,'ValToRGB')
r=ramp.color_ramp;r.elements[0].position=.438;r.elements[1].position=.78
for p,day,night in [(.438,'FFE9B9','8754B4'),(.52,'84E9FF','45288E'),(.624,'309EFA','221559'),(.78,'2465DD','080C29')]:
 e=next((x for x in r.elements if abs(x.position-p)<.0001),None) or r.elements.new(p)
 for f,h in [(0,day),(510,day),(605,night),(790,night),(843,day)]:
  e.color=col(h);e.keyframe_insert(data_path='color',frame=f)
n.links.new(sp.outputs['Z'],ramp.inputs[0]);n.links.new(ramp.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=1.06
rgba(b,'Base Color','000000')
sk=gem('Cerulean / twilight',(0,0,0),(235,235,235),sky,None,3);sk.visible_shadow=False
# Build the path with inset physical squares and a pressed four-stud motif.
def stud_tile():
 a=[]
 for x in (-.875,-.292,.292,.875):
  for y in (-.875,-.292,.292,.875):
   a.append(box('press',(x,y,.011),(.29,.29,.035),'FFFFFF',None,.019))
 return pack_static(a,'Pattern')
stud=stud_tile()
for row in range(-14,25):
 for j in range(-4,4):
  x=2.4*j+1.2;y=2.4*row
  h=['72CE38','85D943'][(row+j)%2] if row<13 else ['F6B937','FFCD4A'][(row+j)%2]
  if row<-5:h=['FCB341','FFCD4F'][(row+j)%2]
  box('Sod',(x,y,-.235),(2.395,2.395,.47),h,None,.018)
  if -10<=row<=5:
   q=put('Emboss',stud.data,h,(x,y,0),None);q.material_slots[0].material=mat(h)
bpy.data.objects.remove(stud,do_unlink=True)
box('Earth',(0,0,-1.7),(120,136,2.8),'845555')
for side in [-1,1]:
 for j in range(-9,16):
  y=j*4
  h=4.4+R.uniform(-.45,1.4)
  box('Loam',(side*11.8,y,h/2-.62),(4.36,3.98,h+1.2),R.choice(['8B4941','A45137','A4593B']),None,.065)
  box('Topsoil',(side*15.3,y,h+.12),(11.8,3.99,.89),R.choice(['71C531','8ABD25','5FBE28']),None,.051)
  for off in [-1.46,-.49,.49,1.46]:
   hh=R.uniform(1,2.4)
   box('Overhang',(side*9.51,y+off,h-.11-hh/2),(.46,.975,hh),'65B72A',None,.04)
  if -7<j<11 and j%2==0:
   for z in range(3):box('Ochre',(side*9.57,y+R.uniform(-1.7,1.7),.76+z),(.17,.8,.42),'C27046',None,.03)
  if j%2==0:
   for sign in (-1,1):
    x=side*R.uniform(7.5,9.12);yy=y+sign*1.6
    for i in range(5):box('Leaf',(x+R.uniform(-.4,.4),yy+R.uniform(-.5,.5),.44),(.27,.29,R.uniform(.56,1.05)),R.choice(['1DBA69','219454','95EB49']),None,.027,(R.uniform(-38,38),R.uniform(-40,40),0))
    if sign>0:
     cyl('Stipe',(x,yy,.48),.17,.98,'FFF1CD',None,8,zero)
     box('Cap',(x,yy,1),(.98,.97,.55),'F34249',None,.16)
     for a1 in (-.23,.23):box('Dot',(x+a1,yy+a1,1.27),(.19,.18,.04),'FFF6CC',None,.018)
 for y in (-9,6,23,37):
  x=side*9.33
  for i in [-1,1]:box('Upright',(x,y+i*1.55,1.34),(.49,.41,2.7),SIL,None,.04)
  box('Gate',(x,y,1.44),(.35,2.82,2.9),INK,None,.04)
  for i in range(3):
   box('Lintel',(x,y,2.74+i*.31),(.51,3.36-i*.55,.36),'83E4F9',None,.04)
  for s in [-1,1]:box('Guide',(x-side*.253,y+s*1.27,1.39),(.07,.1,2.73),ICE)
def tree(x,y,z,size):
 p=Vector((x,y,z))
 def limb(l,d,c,r=None):box('Orchard',p+Vector(l)*size,tuple(size*i for i in d),c,None,.055,r)
 dry='8A482B';leaf=R.choice([('309D4C','66DE38','B3EC3E'),('178F69','26CC78','62EA70'),('CD4686','F06EA2','FF9EAD')])
 limb((0,0,1.68),(.71,.74,3.5),dry)
 for side in (-1,1):
  limb((side*.62,0,2.93),(.43,.48,1.93),'A75633',(0,side*41,0))
  limb((side*1.26,.1,3.56), (2,1.97,1.02),leaf[0])
  limb((side*1.31,-.02,4.14),(1.81,1.7,.43),leaf[1])
 limb((0,0,4.21),(2.91,2.86,1.25),leaf[1]);limb((0,.2,5.04),(2.5,2.38,.68),leaf[2])
for side in (-1,1):
 for j in range(-7,12):
  tree(side*R.uniform(10.3,14),j*5+.6,4.97,R.uniform(.74,1.45))
 for y in [-24,-5.7,10,19,32,49]:tree(side*7.52,y,0,R.uniform(.78,1.18))
 for j in range(22):
  z=R.uniform(5,15);box('Skyline',(side*R.uniform(18,47),R.uniform(-44,51),z*.5),(R.uniform(4,8),R.uniform(5,9),z),'648F9B',None,.11)
for j in range(38):
 a=R.random()*tau;h=R.uniform(14,32);x=cos(a)*66;y=sin(a)*66
 for k in range(3):
  box('Cloudstep',(x+3.1*k,y,h+k%2*1.3),(R.uniform(5,10),4,1.5+k%2*1.8),'F6FCFF',None,.3)
# Contrast ticks along the runway.
for i in [-1,1]:
 for j in range(4):box('Chevron',(i*.49+j*2.7-4,-13.6,.06),(.24,1.33,.038),'FFF9D1',None,0,(0,0,i*54))
pack_static([o for o in C.objects if o.type=='MESH' and o!=sk],'Meadow   /   inlaid terrain')
group('LENS   /   field reporter')
L=(0,-18,0);base=obj('Planted feet',None,L)
mid=obj('Spine',None,(0,0,1.68),base)
for side in [-1,1]:
 x=side*.51;y=side*.24
 box('Trouser',(x,y,1.18),(.94,.99,1.77),'203250',base,.084,(side*9,0,0))
 box('High tops',(x,y+.19*side,.42),(1,1.26,.65),'182240',base,.106)
 box('Gum sole',(x,y+.19*side,.16),(1,1.29,.21),'FCEDD4',base,.061)
 box('Band',(x,y+.19*side,.61),(1.02,1.31,.1),Y,base,.024)
box('Parka',(0,0,1.12),(2,1.08,2.04),'094356',mid,.135)
box('Quilted bib',(0,.52,1.15),(1.7,.22,1.21),'177F8B',mid,.06)
for x in [-.76,.76]:
 box('Shoulder tape',(x,0,1.66),(.27,1.28,1.07),'F9AE2C',mid,.055)
 box('Buckle',(x,.65,1.35),(.29,.11,.26),SIL,mid,.037)
box('Safety hood',(0,.015,2),(2.21,1.42,.51),'EB661B',mid,.19)
head=obj('Follow-through',None,(0,0,2.55),mid)
box('Face',(0,.05,.16),(1.59,1.38,1.48),'FFC485',head,.32)
for j in [-1,1]:
 x=.34*j
 box('Eye',(x,.729,.19),(.107,.081,.235),INK,head,.044)
 box('Spark',(x+.011,.774,.253),(.05,.024,.056),PEARL,head,.008)
 box('Brow',(x,.733,.422),(.31,.062,.078),INK,head,.028,(0,j*15,0))
 cyl('Ear cup',(.823*j,0,.24),.4,.21,DARK,head,24,(0,90,0));cyl('Seal',(.953*j,0,.24),.27,.09,Y,head,24,(0,90,0))
box('Mouth',(0,.756,-.111),(.31,.052,.059),'753D34',head,.021)
box('Padded cap',(0,-.08,.82),(1.86,1.63,.69),'18294A',head,.24)
box('Peak',(0,.68,.622),(1.95,.77,.14),'F29316',head,.061)
for x in [-.21,0,.21]:box('Bar',(x,.746,.898),(.107,.061,.266),'6CF9F4',head,.013,(0,22,0))
arms=[]
for side in (-1,1):
 arm=obj('Sleeve',None,(side*1.21,-.08,1.69),mid);arms.append(arm)
 box('Sleeve',(side*.03,.73,0),(.84,1.81,.93),'16A2A8',arm,.119)
 box('Cuff',(0,1.47,.01),(.89,.38,.97),'F28B25',arm,.051)
 box('Glove',(-side*.087,1.85,.023),(.72,.68,.75),'213153',arm,.116)
 box('Thumb',(-side*.39,1.81,.18),(.35,.38,.37),'334368',arm,.085)
camtool=obj('Field   /   FM-6')
box('Chassis',zero,(2.32,.93,1.38),'15243D',camtool,.16)
box('Titanium trim',(0,0,.486),(2.42,.99,.37),SIL,camtool,.083)
box('Brake',(0,0,-.56),(2.4,.98,.2),DARK,camtool,.065)
box('Prism housing',(0,0,.738),(.77,.85,.39),'1F3E4F',camtool,.084)
box('Sync lamp',(0,.446,.754),(.58,.065,.201),'E8FFED',camtool,.03)
box('Thumb grip',(.95,.28,-.057),(.49,.64,.98),'22334F',camtool,.086)
box('Preview LCD',(0,-.487,.006),(1.47,.085,.81),INK,camtool,.032)
box('LCD film gate',(0,-.538,.01),(1.35,.04,.68),'307187',camtool,.021)
for i in range(7):
 box('Lightmeter',(-.4+.137*i,-.575,-.07),(.06,.018,.1+.05*i),ICE,camtool)
for x in [-.91,.91]:cyl('Dial',(x,0,.72),.21,.17,GOLD if x<0 else DARK,camtool,24,zero)
for i in range(9):box('Grip rib',(.96,.612,-.47+i*.109),(.31,.051,.035),'38476A',camtool,.011)
for y,ra,h,m in [(.479,.722,.17,SIL),(.64,.675,.23,INK),(.789,.687,.104,GOLD),(.973,.651,.3,DARK),(1.15,.643,.102,INK),(1.209,.613,.063,SIL),(1.253,.548,.067,'061833'),(1.295,.458,.046,ICE),(1.33,.425,.055,'063060'),(1.364,.33,.041,'0F81A7'),(1.392,.29,.04,'09294F')]:
 cyl('Optics',(0,y,-.02),ra,h,m,camtool,48)
for j in range(36):
 a=tau*j/36
 box('Focus ring',(sin(a)*.65,.973,cos(a)*.65-.02),(.045,.222,.054),'475675',camtool,.008,(0,j*10,0))
for j in range(7):
 al=j*tau/7
 box('Iris vane',(.22*sin(al),1.426,.22*cos(al)-.02),(.204,.018,.077),'328CB2',camtool,.008,(0,360*j/7+31,0))
box('Glint',(.095,1.441,.14),(.132,.031,.105),WHT,camtool,.013,(0,15,0))
cyl('Record',(-.95,.519,.41),.086,.034,hot('FF5937'),camtool)
lens=obj('Film plane',None,(0,1.45,-.02),camtool)

# Only the feet are fixed. Grip, sleeves, head and body follow through independently.
rot(mid,(0,(8,0,-12)),(16,(1,0,4)),(35,(-3,0,0)),(49,(-16,1,1)),(62,(1,-2,0)),(80,(2,1,0)),(92,(-9,-1,0)),(111,(-2,0,0)),(132,(2,0,0)),(139,(-2,0,0)))
rot(head,(0,(6,3,-14)),(18,(-2,2,0)),(35,(-6,0,0)),(47,(-13,0,0)),(60,(22,-3,0)),(73,(35,-3,0)),(88,(2,1,0)),(96,(-4,1,0)),(116,(-6,-4,0)),(131,(2,0,0)),(140,(-3,0,0)))
for j,o in enumerate(arms):
 z=1 if j else -1
 rot(o,(0,(25,0,-17-z*10)),(16,(11,0,4+z*8)),(34,(-5,0,z*7)),(49,(-35,0,z*8)),(59,(33,0,z*9)),(65+j,(41,8*z,-5*z)),(77+j,(18,-5*z,-9*z)),(86,(29,0,z*8)),(93,(-16,0,z*8)),(112,(13,0,z*9)),(131,(19,0,z*9)),(141,(13,0,z*9)))
poses(camtool,(0,(.96,-16.57,4.22),(14,0,-30)),(16,(-.31,-16.19,3.8),(12,-4,9)),(34,(0,-16,3.15),(-5,2,1)),(49,(0,-16.21,2.1),(-32,-7,0)),(54,(0,-16,3.17),(-6,0,0)),(58,(0,-16.36,4.55),(34,3,0)),(64,(.05,-16.46,6.31),(103,-4,10)),(72,(.09,-16.55,7.23),(206,-14,16)),(80,(.055,-16.46,6.56),(298,-5,9)),(87,(0,-16.26,4.39),(380,0,0)),(92,(0,-15.88,2.72),(345,-3,0)),(97,(0,-15.94,3.23),(357,2,0)),(114,(0,-16.14,3.84),(353,0,0)),(129,(0,-16.14,3.84),(353,0,0)),(132,(0,-16.32,4.036),(359,1,0)),(141,(0,-16.14,3.84),(353,0,0)))
l=lamp('Shutter',(.05,1.51,.59),0,'ACF5FF',.38,None,camtool)
bright(l,(11,0),(15,232),(21,0),(123,0),(128,90),(130,1800),(132,550),(137,0),(192,0),(205,290),(211,1300),(221,0))
rim=lamp('Sky card',(-2,-20,8),610,'80F7FF',4,(0,-17,4))
lamp('Sun card',(4,-14,7),425,'FFF3DB',4,(0,-17,4))
group('PROP    /    ivory die')
die=obj('Six sides')
box('Ivory',zero,(1,1,1),'FFFCF1',die,.128)
for n,axis,direction in [(6,1,-1),(1,1,1),(3,2,1),(4,2,-1),(5,0,1),(2,0,-1)]:
 for u,v in ({1:[(0,0)],2:[(-1,1),(1,-1)],3:[(-1,1),(0,0),(1,-1)],4:[(u,v) for u in (-1,1) for v in (-1,1)],5:[(u,v) for u in (-1,1) for v in (-1,1)]+[(0,0)],6:[(u,v) for u in (-1,1) for v in (-1,0,1)]}[n]):
  p=[u*.267,v*.267];p.insert(axis,direction*.501)
  cyl('Pip '+str(n),p,.091,.012,INK if n!=1 else 'FF392A',die,16,[(0,90,0),(90,0,0),zero][axis])
poses(die,(142,(0,-11,2.45),(34,0,1),.0001),(151,(0,-11,4.03),(236,113,179),.69),(163,(0,-11,4.47),(410,255,318),1),(175,(0,-11,3.33),(716,352,349),1),(179,(0,-11,3.62),(734,365,364),1),(187,(0,-11,3.57),(720,360,360),1),(191,(0,-11,3.61),(714,362,352),1.138),(198,(0,-11,3.57),(712,360,352),1),(202,(0,-11,3.59),(714,360,355),1),(210,(0,-11,3.86),(750,360,405),.001))
for o in die.children:gate(o,143,205)
lamp('Bounce',(-.5,-13,5.4),93,'FFF5EE',2,(0,-11,3.6))
group('SUBJECT   /   archive copy only')
r=import_pod()
S.render.fps=30;S.render.fps_base=1.0
pod=obj('Reaction');r.parent=pod;r.scale=(3.55,)*3;r.location=(0,0,-1.47)
poses(pod,(0,(-2.3,.4,1.48),(0,-5,18)),(196,(-3,.12,1.48),(0,-3,21)),(213,(-1,.03,1.5),(0,2,18)),(238,(-.14,0,1.47),(0,-3,12)),(244,(0,0,1.47),(0,0,17)),(247,(0,.47,1.8),(-27,-9,17)),(251,(0,.17,1.51),(6,3,19)),(255,(0,.2,1.52),(0,0,17)),(267,(0,.2,1.52),(0,0,17)),(275,(0,.18,2.15),(-4,-9,13)),(282,(0,.16,2.53),(0,0,6)))
spans(pod,(0,1),(244,1),(247,(1.13,.77,1.07)),(252,1),(267,1),(274,(.98,.59,.97)),(278,(.86,.24,.84)),(282,(.725,.038,.72)),(285,.0001))
lamp('Amber key',(-4,-4,7),285,'FFD6A4',5,(0,0,2));lamp('Rim',(3,3,5),510,'64F3FF',3,(0,0,2))
group('PRINT    /    instant positive')
paper=obj('Negative')
WIDE=1.46;HIGH=1.8
body=box('Cotton rag',zero,(2.92,.166,3.6),'FFF8E9',paper,.068)
box('Laminated reverse',(0,.087,0),(2.81,.036,3.5),'173A50',paper,.016)
box('Cyan stripe',(0,.114,-1.18),(2.81,.021,.17),ICE,paper,.004)
box('Foil bed',(0,-.093,.218),(2.655,.041,2.636),'223E50',paper,.019)
for i in [-1,1]:
 for j in range(3):box('Assay mark',(1.164*i,-.107,-1.392+.075*j),(.174,.024,.044),'168194',paper,.006)
# Print emulsion uses a separately lit plate from this exact subject, packed in the blend.
def photo():
 m=mat('A9C6CC').copy();m.name='Gelatin / solarisation'
 n=m.node_tree;bs=rgb(m)
 im=node(n,'TexImage');im.image=bpy.data.images.load(str(W/'Plate.png'));im.image.pack()
 tx=node(n,'TexCoord');sep=node(n,'SeparateXYZ');n.links.new(tx.outputs['Generated'],sep.inputs[0])
 add=node(n,'CombineXYZ');n.links.new(sep.outputs['X'],add.inputs['X']);n.links.new(sep.outputs['Z'],add.inputs['Y'])
 n.links.new(add.outputs[0],im.inputs[0])
 inv=node(n,'Invert');n.links.new(im.outputs['Color'],inv.inputs['Color'])
 animate(inv.inputs[0],'default_value',[(270,0),(282,.95),(304,1),(308,.78),(317,.11),(332,0)])
 n.links.new(inv.outputs[0],bs.inputs['Base Color']);n.links.new(inv.outputs[0],bs.inputs['Emission Color'])
 animate(bs.inputs['Emission Strength'],'default_value',[(270,.67),(286,1.47),(303,.85),(322,.44),(517,.49),(619,.76),(707,.92),(719,2.7),(734,.83),(843,.68)])
 bs.inputs['Roughness'].default_value=.31;bs.inputs['Specular IOR Level'].default_value=.13
 return m
pic=box('Exposed image',(0,-.128,.223),(2.551,.027,2.537),photo(),paper,.012)
def label(value,pos,sz,colour,parent,back=False):
 cv=bpy.data.curves.new('Printed lettering',type='FONT')
 cv.body=value;cv.size=sz;cv.align_x='CENTER';cv.align_y='CENTER';cv.extrude=.004;cv.resolution_u=4;cv.space_character=1.045
 o=obj(value,cv,pos,parent);o.rotation_euler=(pi/2,0,pi if back else 0);cv.materials.append(mat(colour));return o
label('SCP-131  /  A',(0,-.108,-1.358),.235,INK,paper)
label('S I L V E R    •    0 1',(0,-.113,-1.614),.094,'13657A',paper)
label('NEGATIVE',(0,.118,0),.34,PEARL,paper,True)
for j in range(21):box('ID strip',((j-10)*.081,.12,-.43),(.027 if j%3 else .064,.025,.209),'E9EEF7',paper)
for j in range(10):
 for x in [-1.25,1.25]:box('Perforation',(x,.11,1.44-j*.234),(.16,.022,.106),'FFFCF1',paper,.009)
# Height from the lowest support corner. A ballistic fall with no braking at either landing.
def height(rx,ry,rz,k):
 Rm=Euler(tuple(map(radians,(rx,ry,rz)))).to_matrix()
 return (.16*abs(Rm[2][1])+1.8*abs(Rm[2][2])+1.46*abs(Rm[2][0]))*k+.038
poses(paper,(266,(0,.28,1.51),(0,-9,16),.0001),(273,(0,.37,1.96),(0,-6,16),.27),(279,(0,.42,2.3),(0,-4,12),.76),(284,(0,.2,2.83),(-12,10,9),.91),(289,(0,.14,3.22),(-19,13,6),.95))
for f in range(290,324):
 if f<=300:u=(f-289)/11;rr=(-19+22*u*u,13-24*u*u,6-15*u);bounce=1.26*(1-u*u)
 elif f<=312:u=(f-300)/12;rr=(3-5*u,-11+17*u,-9+12*u);bounce=2.06*u*(1-u)
 else:u=(f-312)/11;rr=(-2+2*u,6-7*u,3-u*1.5);bounce=.35*u*(1-u)
 pose(paper,f,(0,.14-.23*(f-289)/34,height(*rr,.95)+bounce),rr,.95)
poses(paper,(334,(0,-.09,1.78),(0,-.4,1.5),.95),(347,(0,-.09,1.78),(0,-.4,1.5),.95),(358,(0,.21,1.62),(-16,2,1),.85),(365,(0,.37,1.53),(-24,7,0),.782),(371,(0,-.11,4.85),(12,-9,27),1.71),(380,(0,.14,5.42),(4,1,49),1.6),(397,(0,0,4.14),(0,5,158),1.6),(410,(0,-.38,4.6),(-10,19,298),1.64),(418,(0,-.41,4.72),(4,-11,357),1.98),(429,(0,0,4.34),(0,2,366),1.81),(439,(0,.15,4.2),(-7,6,365),1.73),(448,(0,-.15,5.97),(5,-4,341),2.73),(460,(0,0,5.41),(0,2,357),2.39),(479,(0,0,5.24),(-1,-1,370),2.38),(489,(0,0,5.33),(4,-3,374),2.48),(499,(0,0,5.23),(0,1,371),2.39),(518,(0,.17,5.24),(0,-.6,365),2.41),(539,(0,-.45,5.34),(-6,4,347),2.51),(552,(0,0,7.68),(3,-5,363),3.12),(579,(0,0,7.18),(1,1,366),3),(610,(0,0,6.65),(-4,3,355),3.07),(625,(0,0,7.61),(2,-2,364),3.14),(650,(0,0,7.01),(2,1,366),3.15),(678,(0,.12,7.95),(1,2,353),3.32),(697,(0,.14,8.52),(-8,-4,348),3.22),(712,(0,.51,7.36),(-16,4,339),2.82),(717,(0,.21,7.84),(-3,2,364),3.08),(724,(0,-.44,10.84),(16,-14,623),4.13),(731,(0,0,15.1),(8,5,726),6.55),(741,(0,0,14.18),(-1,-4,718),5.87),(754,(0,0,14.3),(1,1,721),6),(788,(0,0,14.69),(1,-2,730),6.06),(810,(0,0,14.19),(-1,1,721),6),(827,(0,0,14.13),(0,-.38,717),6.01),(843,(0,0,14.12),(0,0,719),6))

group('CAMERA   /   Arri moves')
cam=obj('Hero',bpy.data.cameras.new('Gate / 36mm'));S.camera=cam;cam.data.clip_end=440;cam.data.clip_start=.045;cam.data.passepartout_alpha=.99
# The shot list uses exact targets and roll. Interpolate the look point, not yaw round a pole.
eye=obj('Track');target=obj('Aim');focal=obj('Focal and roll')
shots=[
 (0,(1.02,-12.1,4.14),(.62,-16,4.21),54,-9),(6,(2.3,-12.21,4.02),(.5,-16,4.19),46,-7),(16,(3.61,-12,3.54),(-.28,-16.22,3.71),29,5),(21,(3.94,-11.9,3.31),(0,-16.7,3.38),28,2),
 (22,(-3.55,-23.8,4.61),(.72,-15.73,2.95),25,-2),(37,(-3.22,-22.29,3.88),(.58,-16.29,2.79),26,0),(50,(-2.51,-21.38,3.05),(.48,-16.71,2.43),27,-5),
 (51,(3.75,-12.99,2.07),(0,-16.82,2.91),27,-8),(57,(3.51,-12.85,1.94),(0,-16.86,3.74),27,-6),(65,(2.39,-12.32,2.15),(.05,-16.74,5.84),34,1),(73,(1.2,-12.14,3.54),(.09,-16.55,7.18),40,6),(79,(.01,-12.18,3.79),(.03,-16.53,6.51),37,5),(87,(-2.1,-12.37,3.52),(0,-16.65,4.21),30,-4),(93,(-2.94,-12.62,3.14),(0,-16.72,3.33),30,-6),(102,(-3.52,-12.89,3.4),(0,-16.65,3.59),34,-3),(116,(-2.58,-13.02,3.55),(0,-16.12,3.94),38,2),(129,(-.27,-12.37,3.84),(0,-15.35,3.85),42,0),(138,(0,-12.17,3.71),(0,-15.6,3.81),42,0),
 (139,(1.69,-16,3.74),(0,-11,3.62),39,6),(152,(1.19,-16.74,3.89),(0,-11,3.75),37,3),(169,(.31,-16.77,3.92),(0,-11,3.78),36,.2),(188,(0,-16.33,3.91),(0,-11,3.58),33,0),(193,(0,-16.21,3.96),(0,-11,3.55),35,-2),(206,(-.95,-16.88,4.51),(0,-11,3.58),31,1),
 (207,(5.22,-17.32,4.83),(-.43,-12.44,3.37),25,3),(215,(5.77,-16.83,4.92),(-1.02,-10.59,3.19),24,2),(223,(4.67,-13.52,4.16),(-1,-6.11,2.8),26,-6),(234,(1.86,-8.12,2.1),(-.49,-1.47,1.67),25,-4),(243,(.41,-5.81,1.29),(0,0,1.53),26,1),(245,(.53,-5.37,1.25),(0,.14,1.39),27,-4),(248,(.92,-6.57,1.53),(0,.36,1.7),25,2),(251,(1.19,-6.01,1.38),(0,.26,1.61),26,-1),(258,(1.61,-5.84,1.64),(0,.2,1.57),26,0),(271,(1.74,-5.69,2.14),(0,.24,1.87),25,1),(284,(1.35,-5.69,2.42),(0,.1,2.51),24,4),(291,(.6,-6.11,2.43),(0,.1,2.8),23,2),(299,(-.62,-6.27,1.06),(0,0,2.06),24,-1),(301,(-.82,-6.68,.78),(0,0,1.79),23,2.1),(307,(-1.43,-6.36,1.14),(0,0,2.12),25,-1.6),(320,(-1.01,-6,1.41),(0,0,1.89),26,.4),(343,(.31,-5.98,1.78),(0,0,1.84),26.2,0),(358,(1.61,-5.1,1.55),(0,.04,1.64),27,3),(365,(1.9,-4.14,1.12),(0,0,1.51),25,5),(372,(2.17,-8.33,1.52),(0,0,4.75),23,-5),(383,(3.82,-10.02,3.54),(0,0,5.12),26,-3),(398,(2.35,-9.17,5.86),(0,0,4.13),25,5),(414,(-2.53,-7.83,4.12),(0,0,4.8),25,10),(419,(-2.8,-7.2,4.24),(0,0,4.86),24,2),(430,(-2.95,-10.11,3.35),(0,0,4.27),24,-3),(441,(-3.8,-8.53,2.29),(0,0,4.35),25,-6),(449,(-4.59,-12.82,1.18),(0,0,5.86),21,1),(462,(-3.35,-15.5,2.33),(0,0,5.46),24,0),(480,(2.51,-14.87,4.2),(0,0,5.3),25,-1),(489,(4.1,-13.18,4.58),(0,0,5.43),24,-3),(504,(5.6,-14.68,5.48),(0,0,5.43),25,0),(522,(1.85,-13.05,6.28),(0,0,5.3),24,2),(531,(-2,-9.37,6.64),(-.46,0,5.63),25,7),(540,(-1.7,-4.1,5.93),(-1.44,0,5.35),36,11),(545,(-1.04,-3.88,6.07),(-.48,0,5.94),34,8),
 (556,(1.86,-18.48,10.2),(0,0,8.65),22,-3),(574,(3.23,-25.15,12.88),(0,1,11.02),22,-1),(592,(2.09,-28.08,13.47),(0,2,12.38),22,0),(615,(-1.33,-25.51,11.42),(0,1.3,11.62),23,2),(647,(-4.8,-27.76,9.43),(0,2,11.61),23,0),(679,(-2.93,-26.44,7.89),(0,1.6,12.36),23,-2),(701,(2.17,-22.68,6.88),(0,.75,11.48),23,1),(710,(2.03,-13.41,6.19),(0,0,8.38),22,8),(716,(.69,-7.14,7.05),(0,0,8.43),29,0),(722,(-.6,-10.08,8.43),(0,0,9.14),24,-6),(731,(-4,-30.42,10.67),(0,1,15.46),21,3),(746,(-6.07,-38.43,13.54),(0,1,15.3),23,-1),(770,(-2.5,-39.76,15.31),(0,1,15.37),24,0),(802,(4.7,-37.4,11.58),(0,1,14.57),24,2),(829,(1.08,-35.13,9.26),(0,0,14.24),25,-.6),(843,(.46,-34.86,9.48),(0,0,14.24),25,0)]
# Film-back overscan around the actor, kept tighter for optical match cuts.
for f,pos,aim,mm,roll in shots:
 if 6<=f<=21:mm*=.76
 if 22<=f<=50:mm*=.78;aim=(aim[0],aim[1],aim[2]+.33)
 if 51<=f<=116:mm*=.82 if 64<=f<=79 else .69
 if 87<=f<=116:aim=(aim[0],aim[1],aim[2]+.14)
 if 139<=f<=206:aim=(aim[0],aim[1],aim[2]+.48);mm*=.76
 if 238<=f<=365:mm*=.91
 if 372<=f<=530:mm*=.925
 if 731<=f:mm*=.92
 move(eye,(f,pos));move(target,(f,aim));move(focal,(f,(mm,roll,0)))
for o in [eye,target,focal]:setcurve(o,(21,22,50,51,138,139,206,207))
for f in range(844):
 S.frame_set(f)
 a=(target.location-eye.location).to_track_quat('-Z','Y').to_matrix()@Matrix.Rotation(radians(focal.location.y),3,'Z')
 key(cam,'location',f,eye.location);key(cam,'rotation_euler',f,a.to_euler())
 key(cam.data,'lens',f,focal.location.x)
 key(cam.data.dof,'focus_distance',f,max(.25,(target.location-eye.location).length-(.48 if f<138 else .14)))
cam.data.dof.use_dof=True
cam.data.dof.aperture_blades=7
animate(cam.data.dof,'aperture_fstop',[(0,.41),(20,.53),(50,.6),(65,.34),(93,.47),(130,.46),(140,.18),(197,.18),(206,.75),(258,.39),(290,.31),(351,.4),(461,.31),(536,.66),(561,.61),(843,.63)])
# Clear the reverse angle for the insert without altering the player's geometry.
def children(o):
 for child in o.children:
  yield child
  yield from children(child)
for o in [*children(base),*children(camtool)]:
 if o.type=='MESH':
  for f,val in [(0,False),(139,True),(207,False),(237,True)]:key(o,'hide_render',f,val)
if not BLOCK:
 from fx import build
 build(globals())
for o in [mid,head,camtool,paper,pod,die,*arms]:
 setcurve(o,(58,87,176,244,300,312,371,448,717,731),BLOCK)
S.frame_set(323)
bpy.context.preferences.filepaths.save_version=0
for a in bpy.context.screen.areas if bpy.context.screen else []:
 if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA'
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(W/('Block.blend' if BLOCK else 'SilverPrint.blend')),compress=True)
print('Saved props and choreography',len(S.objects))
