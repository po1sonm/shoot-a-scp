"""One handed moulding, reflected about world X by the assembler.
Coordinates are (abs(X)-48, depth=-Z, height). No negative object scale.
"""
import bpy,bmesh,json,math,sys
from pathlib import Path
from mathutils import Vector
root=Path(__file__).parent
preview='--block' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(str(root.parent/'SafeZoneWalls/SafeZoneWallV2.blend')) as (_,dst):
    dst.objects=['WallPanel']
mat=dst.objects[0].data.materials[0]
collection=bpy.data.collections.new("ASSET")
bpy.context.scene.collection.children.link(collection)
cells=[]
def box(name,x,u,d,v,y,h,tile,faces):
    assert u>x and v>d and h>y
    cells.append(dict(name=name,bounds=[x,u,d,v,y,h],tile=tile,faces=faces))
# Recess the spine behind the real SupportPier envelope. Return the rail
# across the joint up to the back face of SafeZone's existing beam.
bands=[
 (0,.62,1.684,.10,3.45,3),
 (.62,5.96,1.684,.18,3.44,1),
 (5.96,7.12,1.674,.06,3.45,3),
 (7.12,9.20,1.664,.17,3.44,1),
 (9.20,18.84,1.664,.17,3.44,1),
 (18.84,19.55,1.684,.04,3.46,3),
 (19.55,38.68,1.664,.17,3.44,0),
 (38.68,39.01,1.664,.09,3.42,7),
 (39.01,40.56,1.774,.03,3.55,3),
 (40.56,40.96,1.774,.03,3.55,3)]
if preview: bands=[(0,9.2,1.684,.18,3.44,1),(9.2,39.01,1.684,.17,3.44,1),(39.01,40.96,1.774,.03,3.55,3)]
for i,(y,h,d,lip,out,t) in enumerate(bands):
    upper=y>=39.01
    base=y<9.20
    cap=y>=40.56
    a,b=(1.775,5.325) if base else ((1.87,5.23) if cap else (2.115,4.985))
    name='Course%02d'%i
    outer=out+(.83 if t==3 else .66)
    # No overlap between spine, cheek and return. A diagonal gusset turns the outer corner.
    box(name+'Web',2.52,out,d,6,y,h,t,'EWUD')
    # Fold a sheet over the uneditable coincident end caps of the adjacent
    # asset. It is render-only and sits above the walking surface.
    if y>=5.96:
        z0={5.96:-.31,18.84:-.34,38.68:-.36,39.01:-.56,40.56:-.56}.get(y,.002)
        sheet=.09 if t==3 else .048
        box(name+'Fold',-sheet,0,z0,a,y,h,t,'WNSUD')
        lip=0
    box(name+'Turn',lip,2.52,d,a,y,h,t,'WN' + ('S' if y<5.96 else '')+'UD')
    box(name+'Seat',1.13 if upper else (1.35 if t==3 else 1.63),2.52,b,6,y,h,t,'WNUD')
    box(name+'Rib',out,outer,d,2.40,y,h,t,'ENSUD')
    if not preview:box(name+'Mitre',out,outer,2.4,2.4+outer-out,y,h,t,'TUD')
# Union by exact boundary extraction. Subdivide only on interface coordinates.
# Diagonal ribs replace the corresponding rectangular side, including their end caps.
def make_mesh():
    import itertools
    axes=[sorted(set(round(k['bounds'][i],5) for k in cells for i in [2*j,2*j+1])) for j in range(3)]
    def idx(p):return tuple(axes[i].index(round(a,5)) for i,a in enumerate(p))
    filled={}
    for k in cells:
        if k['name'].endswith('Mitre'):continue
        lo,hi=idx(k['bounds'][::2]),idx(k['bounds'][1::2])
        for p in itertools.product(*(range(a,b) for a,b in zip(lo,hi))):
            assert p not in filled
            filled[p]=k['tile']
    bm=bmesh.new();verts={}
    def point(p):
        if p not in verts:verts[p]=bm.verts.new(tuple(axes[i][j] for i,j in enumerate(p)))
        return verts[p]
    for p,t in filled.items():
        for axis in range(3):
            for sign in (-1,1):
                q=list(p);q[axis]+=sign
                if tuple(q) in filled:continue
                ring=[]
                for u,v in [(0,0),(1,0),(1,1),(0,1)]:
                    a=list(p);a[axis]+=int(sign>0);a[(axis+1)%3]+=u;a[(axis+2)%3]+=v
                    ring.append(point(tuple(a)))
                f=bm.faces.new(ring[::sign]);f.material_index=t
    bmesh.ops.dissolve_limit(bm,angle_limit=.00001,verts=list(bm.verts),edges=list(bm.edges),delimit={'MATERIAL'})
    data=bpy.data.meshes.new("Sector elbow")
    bm.to_mesh(data);bm.free()
    o=bpy.data.objects.new('CornerConnector',data);collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    # Chamfer the vertical edge using the same lateral run as the Studio wedge.
    if not preview:
        for k in cells:
            if not k['name'].endswith('Mitre'):continue
            x,u,d,v,y,h=k['bounds']
            vs=[(a,b,z) for z in [y,h] for a,b in [(x,d),(u,d),(x,v)]]
            m=bpy.data.meshes.new('Mitre')
            m.from_pydata(vs,[],[(2,1,0),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)])
            cutter=bpy.data.objects.new('Mitre',m);collection.objects.link(cutter)
            mod=o.modifiers.new('Weld return','BOOLEAN');mod.operation='UNION';mod.solver='EXACT';mod.object=cutter
            bpy.ops.object.modifier_apply(modifier=mod.name)
            bpy.data.objects.remove(cutter,do_unlink=True)
    data=o.data
    bm=bmesh.new();bm.from_mesh(data)
    bmesh.ops.dissolve_limit(bm,angle_limit=.00001,verts=list(bm.verts),edges=list(bm.edges),delimit={'MATERIAL'})
    bmesh.ops.dissolve_verts(bm,verts=[v for v in bm.verts if len(v.link_edges)==2 and (v.link_edges[0].other_vert(v).co-v.co).normalized().dot((v.link_edges[1].other_vert(v).co-v.co).normalized())<-.999999],use_face_split=False)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges)
    bm.to_mesh(data);bm.free()
    data.materials.append(mat)
    data.update()
    uv=data.uv_layers.new(name='GraphiteAtlasUV')
    for f in data.polygons:
        t=next(t for y,h,_,_,_,t in bands if y<=f.center.z+.00001<h+.00002)
        f.material_index=0
        n=f.normal
        a=Vector((n.y,-n.x,0)).normalized() if abs(n.z)<.99 else Vector((1,0,0))
        b=n.cross(a)
        for l in f.loop_indices:
            p=data.vertices[data.loops[l].vertex_index].co-f.center
            uv.data[l].uv=((1024*(t%4)+512+34*p.dot(a))/4096,(1024*(t//4)+512+34*p.dot(b))/2048)
    return o
o=make_mesh()
bpy.context.preferences.filepaths.save_version=0
if preview:root=Path(sys.argv[-1])
else:(root/'Corner.json').write_text(json.dumps(cells,indent=2))
if not preview:bpy.ops.export_scene.gltf(filepath=str(root/'Corner.glb'),use_selection=True,export_yup=True,export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=str(root/('blockout.blend' if preview else 'Corner.blend')),compress=True)
