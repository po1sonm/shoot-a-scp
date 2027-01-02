"""Stage a deterministic four-die pickup in the same lens as the reporter."""
from mathutils import Euler
import bmesh
ivory=group('04   /   bone china')
def china(name,color,gloss):
    m=bpy.data.materials.new(name);m.use_nodes=True
    sh=bsdf(m);sh.inputs['Roughness'].default_value=gloss
    sh.inputs['Base Color'].default_value=(*rgb(color),1)
    sh.inputs['Emission Color'].default_value=(*rgb(color),1)
    sh.inputs['Emission Strength'].default_value=.48
    return m
porcelain=china('Bone china','FFFAF0',.22)
ink=china('Oxford','111835',.3)
red=china('Crimson','BB2251',.36)
faces=[[0],[1,9],[1,0,9],[1,3,7,9],[1,3,0,7,9],[1,3,4,6,7,9]]
rotations=[Euler(x).to_quaternion() for x in [(0,0,0),(-pi/2,0,0),(0,pi/2,0),(0,-pi/2,0),(pi/2,0,0),(0,pi,0)]]
bm=bmesh.new()
bmesh.ops.create_cube(bm,size=2)
bmesh.ops.bevel(bm,geom=list(bm.edges),offset=.174,segments=5,profile=.5,affect='EDGES')
for face,r in enumerate(rotations):
    for pip in faces[face]:
        q=pip or 5
        x=((q-1)%3-1)*.52;y=((q-1)//3-1)*.52
        v=bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=10,radius=.175 if face else .226)['verts']
        for p in v:
            p.co.z*=.17
            p.co=r@(p.co+Vector((x,y,1)))
            for poly in p.link_faces:poly.material_index=1 if face else 2
piece=bpy.data.meshes.new('Die')
for m in [porcelain,ink,red]:piece.materials.append(m)
bm.to_mesh(piece);bm.free()
for i,num in enumerate([1,4,3,6]):
    ob=item('Die %02d'%num,piece,ivory);ob.parent=cam
    for f in range(141,210):
        t=(f-142)/48*1.18
        side=-1 if not i%2 else 1
        dt=t-1.06-i*.04
        u=min(1,max(0,(t-i*.038)/(1.06+i*.002)))
        spin=(1-u)**1.7
        hop=max(0,1-((dt-.083)/.083)**2)+.20*max(0,1-((dt-.21)/.044)**2)
        x=(i-1.5)*3.48
        p=(x*(1+.23*spin)+side*.31*math.sin(u*pi*2),-2.06*spin+1.6*math.sin(pi*u)+hop*.32-.17, -6.6/math.tan(math.radians(34))-3.4*spin+.39*math.sin(u*pi)+.18*hop)
        r=Euler((.14+spin*pi*3.05,side*(.16+spin*pi*3.3)-x*.072,side*(spin*2+.122*hop)),'ZYX').to_quaternion()@rotations[num-1].inverted()
        k=smooth((t-i*.038)/.14)*(1-smooth((f-198)/9))
        track(ob,f-lead,Vector(p),r,(k,)*3)
    linear(ob)
