import bpy as b,math,numpy as np,sys,json,random
from mathutils import Vector as V,Matrix
from pathlib import Path
from math import sin,cos,pi
P=Path(__file__).parent
block='block' in sys.argv
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene;sc.render.engine="CYCLES";sc.cycles.transparent_max_bounces=160
col=b.data.collections.new("ASSET");sc.collection.children.link(col)
bones={'Root':((0,0,0),None),'Mantle':((0,0,8),'Root'),'Cowl':((0,-.8,12.3),'Mantle')}
verts=[]; faces=[]; weights=[];UV=[]; palette=[]
# Closed swept vanes, ridged upper half and shallow underside
def vane(bone,p,q,w,curve=0,rise=0,tone=2,th=.29,roll=0):
 a,z=V(p),V(q)
 axis=(z-a).normalized()
 lat=V((-axis.z,0,axis.x)).normalized()
 lat=Matrix.Rotation(roll,3,axis)@lat
 normal=lat.cross(axis).normalized()
 start=len(verts)
 def point(v,t,u):
  verts.append(tuple(v));weights.append(bone);UV.append(((tone+.06+.88*u)/8,.045+.91*t));palette.append((tone,t,u))
 point(a,0,.5)
 prev=[]
 for t,width in [(.14,.66),(.37,1),(.64,.83),(.84,.45)]:
  c=a.lerp(z,t)+sin(pi*t)*(lat*curve+normal*rise)
  ids=[]
  for u,h in [(-1,0),(0,th),(1,0),(0,-th*.73)]:
   ids.append(len(verts));point(c+w*width*(u*lat+h*normal),t,.5+.5*u)
  for j in range(4):
   k=(j+1)%4
   if prev:faces.append((prev[j],ids[j],ids[k],prev[k]))
   else:faces.append((start,ids[j],ids[k]))
  prev=ids
 for j in range(4):faces.append((prev[j],len(verts),prev[(j+1)%4]))
 point(z,1,.5)
# A single small socket; the rest of the silhouette is feathered.
vane('Cowl',(0,-1.98,14.4),(0,-2.08,12.33),.56,0,.01,0,.53)
for j in range(4):
 vane('Mantle',(0,.42,14.33-1.6*j),(.18*(-1)**j,1.58,9.53-1.6*j),1.16,.09,-.58,3+j%2,.74)
vane('Cowl',(0,-1.43,15.46),(0,.57,11.31),1.21,.06,-.31,3,.75)
for s in [-1,1]:
 suf='L' if s>0 else 'R'
 def f(bone,x,y,h,u,v,k,w,c=0,r=0,t=2,d=.3,roll=0):
  vane(bone,(s*x,y,h),(s*u,v,k),w,c*s,r,t,d,roll*s)
 for layer,(x,h,outer,tip,root,low,y) in enumerate([(3.55,17.92,9.86,7,13.45,11.45,1.35),(5.46,11.96,8.35,2.1,10.57,7.36,.62),(3.72,8.45,5.37,.78,8.72,4.52,.04)]):
  name='Wing'+str(layer+1)+suf
  bones[name]=((s*1.12,y,root),'Mantle')
  f(name,.48,y,root-.34,x,y+.55,h,.86,-.57,.14,1,.65)
  # curved leading edge and overlapping flight feathers
  for j in range(8):
   t=j/7
   a=x*(1-t)+1.15*t
   top=h*(1-t)+root*t-1.25*sin(t*pi)
   out=(outer-.55)*(1-t)+(2.32-layer*.32)*t+1.06*sin(t*pi)
   end=tip*(1-t)+low*t-1.88*sin(t*pi)
   f(name,a,y+.24+t*.2,top-.27,out,y+3.06-2.46*t,end,.88-.27*t,1.12-.72*t,.39,2+(j%3==0),.49,.32)
  for j in range(6):
   t=j/5
   a=x*(1-t)+1.06*t
   top=h*(1-t)+root*t-1.07*sin(t*pi)
   f(name,a,y-.22,top-.06,outer*(1-t)+2.36*t+.7*sin(t*pi),y+1.34,tip+2.65+(low-tip-1)*t-1.12*sin(t*pi),.73,.66,.42,3+(j%2),.48,.21)
  for j in range(5):
   t=j/4
   f(name,x-.74*t,y+.1,h-.03-t*.8,x+(outer-x)*(.38+.143*j),y+.39+j*.37,h-.5-.69*j-.13*j*j,.47+.048*j,.23,.14,5-j%2,.36,.15)
  if not block:
   for j in range(6):
    t=j/5
    f(name,1.02+(x-1)*t,y-.32,root+(h-root)*t-.9*sin(t*pi),1.8+(x-.1)*t,y-.26,root-1.26+(h-root)*t-1.23*sin(t*pi),.4,.15,.18,4,.46)
  # Raised scapular ridge, convex dorsal fan and shorter overlapping coverts
  f(name,.73,y+.35,root-.1,x,y+.48,h-.21,.78,-.44,-.63,3,.83,-.31)
  for j in range(8):
   t=j/7;bow=sin(pi*t)
   a=x*(1-t)+1.08*t
   top=h*(1-t)+root*t-1.16*bow
   out=(outer-.87)*(1-t)+(2.39-layer*.28)*t+.98*bow
   end=tip*(1-t)+low*t-1.52*bow
   f(name,a,y+.5,top-.18,out,y+4.14-1.99*t,end+1.23,.81-.12*t,.76-.45*t,-.73-.32*bow,3+j%2,.54,-.34)
  for j in range(6):
   t=j/5;bow=sin(pi*t)
   a=x*(1-t)+1.01*t;top=h*(1-t)+root*t-1.11*bow
   f(name,a,y+.33,top-.13,a+1.46+.76*(1-t),y+2.87+.53*bow,top-2.48-1.12*(1-t),.62,.26,-.77,4+j%2,.61,-.58)
  for j in range(4):
   t=j/3
   f(name,x-.64*t,y+.52,h-.16-t*.97,x+(outer-x)*(.28+.181*j),y+2.14+j*.81,h-1.11-1.24*j-.12*j*j,.57+.045*j,.31,-.48,4-j%2,.52,-.72)
 # crown pinions and shoulders
 f('Mantle',.43,.17,12.42,2.32,.74,16.43,.66,.65,.32,3,.43)
 f('Mantle',.95,.25,12.05,3.83,.34,14.54,.56,.4,.11,4,.5)
 f('Mantle',1.25,.25,12.4,4.45,-.04,9.94,.76,-.28,.5,2,.48)
 for j in range(3):
  f('Mantle',1.22,-.13,12.48-.45*j,4.1-.35*j,-.23,11.2-j*1.22,.55,-.33,.24,4-j%2,.38)
 for j in range(4):
  f('Mantle',.56,1.22,14.3-1.42*j,1.01,2.1,10.05-1.42*j,.98,.18,-.34,2+j%2,.87,.7)
  f('Mantle',1.25,-.2,13.53-1.36*j,2.05,1.45,10.5-1.41*j,.88,.26,.04,3+j%2,.64,.98)
 # articulated hanging knees and swept greaves
 upper='Thigh'+suf; lower='Shin'+suf
 bones[upper]=((s*1.02,0,7.34),'Mantle')
 bones[lower]=((s*1.64,-.97,4.13),upper)
 f(upper,.86,.27,7.99,1.63,-1.08,3.36,1.05,.05,0,1,.9)
 f(lower,1.63,-.88,4.82,1.01,.11,.08,.71,-.25,.1,2,.79)
 for j in range(4):
  f(upper,.62+.41*j,-.66,7.43+.03*j,1.02+.48*j,-1.04,3.42+.2*j,.54,.24,.63,2+j%3,.53)
  f(lower,1.4,-1.09+j*.12,4.55-j*.6,.48+.21*j,-.94+j*.14,2.45-j*.8,.49,-.38,.29,3+j%2,.48)
  f(lower,1.74,-.84+j*.09,4.48-j*.54,2.02-.21*j,-.68,2.46-j*.68,.48,.21,.23,2+j%2,.4)
 for j in range(4):
  for k in range(3):
   f('Mantle',.42+.48*k,-1.49+.32*k,12.92-j*1.39,.28+1.12*k+.12*j,-1.92+.32*k,9.64-j*1.4-.31*k,.67,.4,.21,2+(j+k)%3,.5)
  f('Mantle',1.12,.22,12.5-j*1.41,3.26,.06,10.78-j*1.44,.58,-.34,.33,4,.53)
  f('Mantle',.38,1.12,12.5-j*1.48,1.83,1.24,9.44-j*1.45,.93,.33,-.45,2+j%3,.64)
 # Lateral collar and overlapping flank/neck fans
 for j in range(4):
  z=13.8-1.54*j
  f('Mantle',.58,-.52,z,1.25,-.36,z-4.45,1.11,.16,.12,3,.81,1.24)
  f('Mantle',1.31,-.97,z,2.38,.67,z-3.63,.88,.23,.26,4-j%2,.59,1.39)
  f('Mantle',1.2,.26,z+.16,2.04,1.98,z-3.34,.83,.14,-.27,3+j%2,.61,1.07)
  f('Mantle',.51,.91,z,1.53,2.6,z-3.92,.8,.2,-.39,4,.63,.61)
 for j in range(4):
  f('Cowl',.17,-1.33+.38*j,15.43-.13*j,1.41+.12*j,-1.13+.67*j,11.85-.24*j,.77,.39,.04,4-j%2,.73,1.18)
 f('Cowl',.61,-1.67,14.68,.37,-1.93,11.93,.36,.25,.06,3,.61,.41)
 f('Cowl',.22,-.78,15.61,1.12,1.24,11.14,.86,.27,-.51,4,.72,.72)
 for j in range(3):
  f(upper,.66+.44*j,.64,7.36,1.21+.53*j,-.03,3.39+.22*j,.63,.18,-.34,3+j%2,.68,.5*j)
  f(lower,1.29+.32*j,-.42,4.52,1.03+.29*j,.63,.39+.28*j,.47,.12,-.29,4-j%2,.69,.66*j)
  f(lower,1.94,-.83+.14*j,4.24-.67*j,1.95-.17*j,.37,2.29-.73*j,.43,.12,-.14,3+j%2,.62,1.33)
 # swept hood and angled collar
 for j in range(4):
  f('Cowl',.32,-1.38,15.48-.28*j,1.0+.56*j,-1.67+.1*j,13.73-.55*j,.43,.3,.49,5-j%3,.52)
 f('Cowl',.94,-1.81,14.22,.17,-1.89,11.56,.36,.12,.17,1,.64)
 f('Cowl',1.64,-1.56,13.82,.16,-2.16,10.6,.57,.53,.42,4,.48)
 f('Cowl',1.86,-1.48,13.1,2.84,-1.58,10.36,.46,-.23,.32,3,.48)
 f('Cowl',1.76,-1.77,12.56,-.52,-2.02,9.93,.44,-.4,.35,5,.44)
vane('Cowl',(-.77,-1.75,14.78),(.94,-1.29,15.74),.38,-.16,.22,5,.52)
vane('Cowl',(.45,-1.99,15.39),(-.96,-2.03,13.51),.41,.2,.17,5,.46)
vane('Cowl',(0,-2.14,14.07),(0,-2.22,12.68),.299,0,-.045,6,.78)
vane('Cowl',(0,-2.355,13.8),(0,-2.41,13.01),.136,0,-.01,7,.54)
if not block:
 for j in range(4):
  vane('Mantle',(.18*(-1)**j,-1.69,11.31-j*1.23),(-.19*(-1)**j,-2.14,8.36-j*1.24),.56,.09,.14,4-j%2,.62)
 for s in [-1,1]:
  f('Cowl',.79,-1.17,14.31,2.01,-.44,16.79,.45,-.4,.15,4,.48)
  f('Cowl',.8,-1.19,14.6,2.87,-.59,15.46,.42,.13,.16,3,.41)
# feather stream is skinned on its own joints
basecount=len(verts)
if not block:
 bones['Veil']=((0,0,0),'Root')
 bones['Light']=((0,0,0),'Root')
 for i in range(16):
  name='Quill%02d'%i
  bones[name]=((0,0,0),'Root')
  vane(name,(0,0,.68),(0,.03,-.74),.154,.18,.11,5,.44)
mesh=b.data.meshes.new("Plumage");mesh.from_pydata(verts,[],faces);mesh.update()
import bmesh
bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(mesh);bm.free()
ob=b.data.objects.new('Seraph',mesh);col.objects.link(ob)
uv=mesh.uv_layers.new()
for l in mesh.loops:uv.data[l.index].uv=UV[l.vertex_index]
colors=['352f38','85818b','aaa8b1','c4c5cf','dadce4','f4f4fa','ffae11','fff89e']
im=b.data.images.new('Argent',width=512,height=256)
a=np.ones((256,512,4),dtype='float32')
y,x=np.mgrid[0:256,0:64]
for i,h in enumerate(colors):
 c=np.array(list(bytes.fromhex(h)))/255
 t=(.79+.2*y/255+.105*np.exp(-abs(x-32)/3)+.014*np.cos(.53*y+.84*abs(x-32))) if i<6 else 1
 a[:,i*64:(i+1)*64,:3]=np.clip(np.expand_dims(t,-1)*c,0,1)
im.pixels.foreach_set(a.ravel());im.filepath_raw=str(P/'Argent.png');im.file_format='PNG';im.save();im.pack()
for i,n in enumerate(['Porcelain','Beacon']):
 m=b.data.materials.new(n);m.use_nodes=True;m.diffuse_color=(.8,.81,.87,1) if not i else (1,.56,.01,1)
 nt=m.node_tree;tex=nt.nodes.new('ShaderNodeTexImage');tex.image=im
 bs=nt.nodes.get('Principled BSDF');nt.links.new(tex.outputs[0],bs.inputs['Base Color'])
 if i:nt.links.new(tex.outputs[0],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=2.2
 mesh.materials.append(m)
fx=mesh.materials[0].copy();fx.name='Quills';mesh.materials.append(fx)
for p in mesh.polygons:p.material_index=2 if p.vertices[0]>=basecount else int(palette[p.vertices[0]][0]>=6)
print("EXTENT",np.min(verts,0),np.max(verts,0),len(verts))
if block:
 b.ops.wm.save_as_mainfile(filepath=str(P/'blockout.blend'))
else:
 import mathutils
 arm=b.data.armatures.new('SCP469');rig=b.data.objects.new('SCP469',arm);col.objects.link(rig)
 b.context.view_layer.objects.active=rig;rig.select_set(True)
 b.ops.object.mode_set(mode='EDIT')
 for name,(origin,parent) in bones.items():
  bone=arm.edit_bones.new(name);bone.head=origin;bone.tail=V(origin)+V((0,.63,0))
  if parent:bone.parent=arm.edit_bones[parent]
 b.ops.object.mode_set(mode='OBJECT')
 ob.parent=rig;ob.modifiers.new('Skin','ARMATURE').object=rig
 for n in bones:
  group=ob.vertex_groups.new(name=n)
  group.add([i for i,k in enumerate(weights) if k==n],1,'REPLACE')
 assert all(len(v.groups)==1 and v.groups[0].weight==1 for v in mesh.vertices)
 for mat,driver in zip(mesh.materials,['Veil','Light']):
  shader=mat.node_tree.nodes.get('Principled BSDF')
  dr=shader.inputs['Alpha'].driver_add('default_value').driver
  var=dr.variables.new();var.name='alpha';var.type='SINGLE_PROP';var.targets[0].id=rig
  var.targets[0].data_path='pose.bones["'+driver+'"].scale[0]';dr.expression='alpha'
 def cv(v):return [-v[0],v[2],v[1]]
 def clean(v):return [round(float(x),5) for x in v]
 data={'bones':{},'clips':{},'palette':colors,'groups':{}}
 for n,(pos,parent) in bones.items():data['bones'][n]=[cv(pos),parent or '']
 mesh.calc_loop_triangles()
 for n in [x for x in bones if x not in ('Root','Veil','Light') and (not x.startswith('Quill') or x=='Quill00')]+['Eye']:
  ids=[i for i,k in enumerate(weights) if ('Eye' if palette[i][0]>=6 else k)==n]
  idx={v:i+1 for i,v in enumerate(ids)}
  data['groups'][n]={'v':[clean(cv(verts[i])+[palette[i][0]+1,palette[i][1],palette[i][2]]) for i in ids],'f':[[idx[v] for v in t.vertices] for t in mesh.loop_triangles if t.vertices[0] in idx]}
 rig.animation_data_create();sc.render.fps=30
 b.context.preferences.filepaths.save_version=0
 def ease(x):
  x=max(0,min(1,x));return x*x*(3-2*x)
 def export(path,clip):
  ob.select_set(True);rig.select_set(True)
  b.ops.export_scene.fbx(filepath=str(P/path),use_selection=True,object_types={'ARMATURE','MESH'},add_leaf_bones=False,axis_forward='-Z',axis_up='Y',path_mode='COPY',embed_textures=True,bake_anim=clip,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0)
 export("SCP-469.fbx",False)
 bounds=[]
 for name,num in [('HoverIdle',96),('HoverMove',96),('Appear',42),('Disappear',42)]:
  action=b.data.actions.new(name);action.use_fake_user=True
  rig.animation_data.action=action;sc.frame_start=1;sc.frame_end=num+1
  frames=[];data['clips'][name]=frames
  for i in range(num+1):
   u=i/num;moving=name=='HoverMove';intro=name=='Appear';out=name=='Disappear';flow=intro or out
   h=u if intro else 1-u if out else 1
   t=2*pi*((u-1 if intro else u)*num/96)
   pose={}
   for n,bn in rig.pose.bones.items():
    bn.rotation_mode='XYZ';bn.rotation_euler=(0,0,0);bn.location=(0,0,0);bn.scale=(1,1,1)
    s=1 if n.endswith('L') else -1
    if n=='Mantle':
     bn.location.z=.36*sin(t);bn.rotation_euler=(.112*moving+.032*sin(t+.7),.028*sin(t),.037*sin(t+.1))
    if n=='Cowl':bn.rotation_euler=(-.08*moving+.04*sin(t-.4),0,.072*sin(t))
    if n.startswith('Wing'):
     j=int(n[4]);v=t*(2 if moving else 1)-.79*j+s*.18
     bn.rotation_euler=(.09*sin(v+.6),s*(.106 if moving else .059)*sin(v),s*(.17*moving+(.26 if moving else .126)*cos(v)))
    if n.startswith('Thigh'):bn.rotation_euler.x=-.24+.19*sin(t+s*1.45)+.12*moving
    if n.startswith('Shin'):bn.rotation_euler.x=.49+.154*sin(t+s*1.45-.8)+.22*moving
    if n in ('Veil','Light'):
     alpha=ease((h-.28)/.72) if n=='Veil' else ease((h-.12)/.37)
     bn.scale=(max(.0001,alpha),)*3
    if n.startswith('Quill'):
     j=int(n[-2:]);a=j*2.4+3.1*h;rad=(10-7*h)*(1+.22*sin(j*77))
     bn.location=(rad*cos(a),1.7*sin(a*2)-2,9.3+rad*.77*sin(a))
     bn.rotation_euler=(.52*cos(a),a+1.24,2.8*h+j)
     bn.scale=(max(.0001,(.74+.28*sin(j*31))*ease(h*4)*ease((1-h)*2.1)),)*3
    for prop in ['location','rotation_euler','scale']:bn.keyframe_insert(data_path=prop,frame=i+1)
    if i%2==0:
     q=bn.rotation_euler.to_quaternion()
     pose[n]=clean(cv(bn.location)+[-q.x,q.z,q.y,q.w,bn.scale.x])
   if i%2==0:frames.append(pose)
   sc.frame_set(i+1)
   if not flow:
    ev=ob.evaluated_get(b.context.evaluated_depsgraph_get())
    pts=np.empty(len(verts)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',pts)
    pts=pts.reshape(-1,3)[:basecount];bounds.append([pts.min(0),pts.max(0)])
  export(name+'.fbx',True)
 low,high=np.min(bounds,0)[0],np.max(bounds,0)[1]
 print("BOUNDS",low,high,high-low,"TRIS",len(mesh.loop_triangles))
 data['bounds']=[clean(low),clean(high)]
 (P/'Flight.json').write_text(json.dumps(data,separators=(',',':')))
 rig.animation_data.action=b.data.actions['HoverIdle'];sc.frame_end=97;sc.frame_set(1)
 b.ops.wm.save_as_mainfile(filepath=str(P/'SCP-469.blend'))
 b.ops.export_scene.gltf(filepath=str(P/'SCP-469.glb'),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS')
