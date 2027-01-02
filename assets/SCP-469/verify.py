import bpy as b,bmesh,numpy as np,json
from pathlib import Path
P=Path(__file__).parent
mesh=b.data.objects['Seraph']
bm=bmesh.new();bm.from_mesh(mesh.data)
assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
assert all(f.calc_area()>1e-8 for f in bm.faces)
assert all(len(v.groups)==1 and v.groups[0].weight==1 for v in mesh.data.vertices)
rig=mesh.parent
sc=b.context.scene
report={'vertices':len(bm.verts),'triangles':len(mesh.data.loop_triangles),'bones':len(rig.pose.bones)}
included=[v.index for v in mesh.data.vertices if not mesh.vertex_groups[v.groups[0].group].name.startswith('Quill')]
for name in ['Appear','HoverIdle','HoverMove','Disappear']:
 rig.animation_data.action=b.data.actions[name]
 pts=[]
 for t in range(1,44 if name in ['Appear','Disappear'] else 98):
  sc.frame_set(t)
  ev=mesh.evaluated_get(b.context.evaluated_depsgraph_get())
  co=np.empty(len(mesh.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',co)
  pts.append(co.reshape(-1,3)[included])
 a=np.array(pts);lo=a.min(1);hi=a.max(1);dim=hi-lo
 if name.startswith('Hover'):assert np.max(abs(a[0]-a[-1]))<.001
 assert lo[:,2].min()+3.1>2.6 and hi[:,2].max()+3.1<24
 assert np.max(np.linalg.norm(a[:,:,:2],axis=2))<13
 report[name]={'height':[float(dim[:,2].min()),float(dim[:,2].max())],'span':[float(dim[:,0].min()),float(dim[:,0].max())],'maxRadius':float(np.max(np.linalg.norm(a[:,:,:2],axis=2))),'clearance':float(lo[:,2].min()+3.1),'top':float(hi[:,2].max()+3.1)}
for file in sorted(P.glob("*.fbx"))+[P/'SCP-469.glb']:
 b.ops.wm.read_factory_settings(use_empty=True)
 if file.suffix=='.glb':b.ops.import_scene.gltf(filepath=str(file))
 else:b.ops.import_scene.fbx(filepath=str(file),use_anim=True)
 rig=next(o for o in b.data.objects if o.type=='ARMATURE')
 shapes={b.custom_shape for b in rig.pose.bones}
 meshes=[o for o in b.context.scene.objects if o not in shapes and o.type=='MESH']
 print(file,[(o.name,len(o.vertex_groups),len(o.data.uv_layers)) for o in meshes])
 assert meshes and all(o.vertex_groups and o.data.uv_layers for o in meshes)
 assert len(rig.data.bones)>=31 and 'Root' in rig.data.bones
 report[file.name]=[len(meshes),len(rig.data.bones),len(b.data.actions)]
 if file.stem!='SCP-469':assert len(b.data.actions)
(P/'measurements.json').write_text(json.dumps(report,indent=2))
print('PASS',report)
