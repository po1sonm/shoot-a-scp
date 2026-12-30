"""Bake Luau's world transforms, one solid mesh per sample. No screen-space print."""
import bpy as b
from mathutils import Matrix, Vector as V
from math import pi, sin, cos, exp

PRINT_BASE = V((0,24,-1))
PRINT_BASIS = Matrix(((1,0,0),(0,0,-1),(0,1,0)))


def world(data):
    return PRINT_BASE+PRINT_BASIS@V(data[:3]), PRINT_BASIS@Matrix((data[3:6],data[6:9],data[9:12]))


def follow(data, cam, view, fov):
    xyz,rot=world(data['camera'])
    u=data['fold']
    return (cam.lerp(xyz,u),view.to_quaternion().slerp(rot.to_quaternion(),u).to_matrix(),
            fov*(1-u)+data['fov']*pi/180*u)


def shader():
    m=b.data.materials.new('Emulsion • solid geometry')
    m.use_nodes=True
    tree=m.node_tree
    def link(a,i,d,j):
        tree.links.new(a.outputs[i],d.inputs[j])
    color=tree.nodes.new('ShaderNodeVertexColor')
    color.layer_name='Pigment'
    light=tree.nodes.new('ShaderNodeEmission')
    clear=tree.nodes.new('ShaderNodeBsdfTransparent')
    mix=tree.nodes.new('ShaderNodeMixShader')
    link(color,0,light,0)
    link(color,1,mix,0)
    link(clear,0,mix,1)
    link(light,0,mix,2)
    link(mix,0,tree.nodes.get('Material Output'),0)
    return m


def bake(g):
    globals().update({k:v for k,v in g.items() if not k.startswith('_')})
    for o in paper.children_recursive:
        o.hide_render=True
        o.hide_viewport=True
    material=shader()
    legend=node('SCP-P001',overlay)
    label(legend,'Пиксель   •   Обычный',-343,40)
    label(legend,'Luck ×10       $40/с',-391,49,'97FF55')
    key(legend,1,scale=size(0))
    labels={}
    def caption(value,y,height,tint,f,stamp):
        if not value or stamp<.001:return
        if value not in labels:
            o=node(value,overlay)
            label(o,value,0,height,tint,.048)
            key(o,1,scale=size(0))
            labels[value]=o
        o=labels[value]
        key(o,f-1,scale=size(0)) if o.get('last',0)!=f-1 else None
        key(o,f,location=(0,y,0),scale=size(stamp))
        key(o,f+1,scale=size(0))
        o['last']=f
    light=V((-.24,-.59,.77)).normalized()
    directions=[(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]
    faces=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    normals=[V(q) for q in [(0,0,-1),(0,0,1),(0,-1,0),(1,0,0),(0,1,0),(-1,0,0)]]
    for data in packet['frames']:
        f=data['frame']
        t=(f-1)/fps
        if t<c['film']:continue
        s.frame_set(f)
        pos,rotation=world(data['cf'])
        scale=data['size']
        k=data['fold']
        # Reuse the posed subject. Flatten along its own Y axis toward the emulsion.
        target=pos+rotation@V((0,.41,.47))*scale
        q=rotation@PRINT_BASIS.transposed()
        direction=rz(.48).to_quaternion().slerp(q.to_quaternion(),k)
        factor=1+(2.49/3.42*scale-1)*k
        key(pet,f,location=center.lerp(target,k),rotation_euler=direction.to_euler('XYZ',pet.rotation_euler),
            scale=(factor,(1-.79*k)*factor,factor))
        vertices,polygons,pigment=[],[],[]
        for name,pose,w,h,d,hexcolor,a,neon,metal in data['boxes']:
            point,rot=world(pose)
            index=len(vertices)
            vertices.extend(point+rot@V((x*w*.5,y*h*.5,z*d*.5)) for x,y,z in directions)
            rgb=[(int(hexcolor[j:j+2],16)/255)**2.2 for j in (0,2,4)]
            for face,axis in zip(faces,normals):
                n=rot@axis
                gloss=max(0,n.dot((light+(camera.location-point).normalized()).normalized()))**18 if metal else 0
                lit=1.48 if neon else .61+.6*max(0,n.dot(light))
                polygons.append(tuple(index+i for i in face))
                pigment.extend([(*(v*lit+gloss*.43 for v in rgb),a)]*4)
        if vertices:
            mesh=b.data.meshes.new('Exposure %03d'%f)
            mesh.from_pydata(vertices,[],polygons)
            mesh.update()
            attr=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='CORNER')
            attr.data.foreach_set('color',[q for color in pigment for q in color])
            o=b.data.objects.new(mesh.name,mesh)
            s.collection.objects.link(o)
            mesh.materials.append(material)
            for frame,hidden in ((1,True),(f,False),(f+1,True)):
                key(o,frame,hide_render=hidden,hide_viewport=hidden)
        key(legend,f,scale=size(1 if t>=c['reveal'] else 0))
        caption(data['counter'],367,65,data['ink'],f,smooth((t-c['transfer'])/.16))
        name=data.get('caption')
        caption(name,-276 if t>=c['reveal'] else -312,54 if name and len(name)>14 else 68,
                data['ink'],f,data.get('pop',0))
