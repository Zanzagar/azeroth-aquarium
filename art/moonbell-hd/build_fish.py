"""Run in a blank local Blender with the scripts and catalog.tsv in the current folder."""
import bpy, sys, math
from pathlib import Path
from math import sin, cos, pi
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root))
from sculpt import sculpt
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
scene.frame_start=1
scene.frame_end=33
material=bpy.data.materials.new('Enamel | painted colour')
material.use_nodes=True
tree=material.node_tree
color=tree.nodes.new('ShaderNodeVertexColor')
color.layer_name='Pigment'
color.location=(-470,320)
bs=tree.nodes.get('Principled BSDF')
bs.inputs['Roughness'].default_value=.48
tree.links.new(color.outputs['Color'],bs.inputs['Base Color'])
catalog={int(row[0]):row[1:] for row in [r.split('\t') for r in (root/'catalog.tsv').read_text().splitlines()] if len(row)==5 and row[0].isdigit()}

def pose(verts,item,phase):
    # Integrate a changing spine tangent so the tail does not stretch.
    # The length of every segment on this central curve stays fixed.
    if item==13755:
        # Pulse the mantle and pass a wave down the free tips. The eyes stay with the head.
        for x,y,z in verts:
            u=max(0,x-.29)
            pulse=max(0,min(1,-x*9))*.087*sin(phase+2*x)
            fan=max(0,abs(y)-.16)
            yield (x+.016*pulse, y*(1+pulse)+u*u*.178*sin(phase-9*u+4*z),
                   z*(1+pulse)+.27*u*u*sin(phase-7*u+6*y)+fan*.23*sin(phase+x*5))
        return
    if item==13888:
        for x,y,z in verts:
            # Rotate from hinge points so shins, pincers and the tail stay attached.
            def hinge(px,pz,theta):
                return (px+(x-px)*cos(theta)-(z-pz)*sin(theta),pz+(x-px)*sin(theta)+(z-pz)*cos(theta))
            if x<-.223 and abs(y)<.226:
                x,z=hinge(-.223,.0,.27*sin(phase-3*x)*min(1,(-x-.223)*7))
            elif x>.321 and abs(y)>.246 and z<.26:
                x,z=hinge(.321,-.12,.128*sin(phase+4*y))
            elif abs(y)>.237 and x<.24 and z<0:
                x,z=hinge(x,-.01,.207*sin(phase+7*y+13*x))
            elif z>.226:
                z+=max(0,x-.272)*.061*sin(phase+5*y)
            yield (x,y,z)
        return
    eel=item==13757
    start=.61 if eel else .3
    n=400
    h=.005
    stations=[(start,0,0)]
    x,y=start,0
    for i in range(1,n+1):
        t=i*h
        amp=(.27+.45*t) if eel else {6308:.34,13890:.24,8959:.215,6361:.32,251524:.59}.get(item,.5)
        a=amp*min(1,t*2.5)*sin(phase-t*(6.7 if eel else 3.7))
        x-=h*cos(a)
        y+=h*sin(a)
        stations.append((x,y,a))
    for x0,y0,z in verts:
        dist=max(0,start-x0)
        u=dist/h
        j=int(u)
        x,y,a=(s+(t-s)*(u-j) for s,t in zip(stations[j],stations[j+1]))
        flutter=.046*max(0,abs(y0)-.18)*sin(phase*2+x0*7.5)
        if item==251524:
            flutter+=.095*max(0,-x0-.205)*sin(phase*2-5*x0+6*y0)
        if item==13759:
            flutter+=.052*max(0,z-.33)*sin(phase-5*x0)
        if item==8959:
            # Undulate the fringe from the head toward the tail.
            y+=.062*min(1,max(0,abs(z)-.19)*4)*sin(phase-10*x0+z)
        if eel:
            z+=.04*dist*sin(phase-4*dist)
        yield ((x0 if dist==0 else x)+y0*sin(a),y+y0*cos(a),z+flutter)

items=[6291,6643,13755,13888,6308,6359,13757,13890,13759,6361,251524,8959]
for index,item in enumerate(items):
    name,q,body,style=catalog[item]
    assert q==('2' if item==6643 else '1')
    verts,faces,colors=sculpt(item)
    assert len(verts)==len(colors) and all(math.isfinite(v) for p in verts+colors for v in p)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    if mesh.validate(): raise RuntimeError('invalid source geometry')
    attr=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='POINT')
    for paint,c in zip(attr.data,colors):
        paint.color_srgb=(*c,1)
    for poly in mesh.polygons: poly.use_smooth=True
    mesh.materials.append(material)
    obj=bpy.data.objects.new(name,mesh)
    obj['catalogID']=item
    obj['swimStyle']='darter' if int(q)==2 else 'midwater'
    obj['quality']=int(q)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    obj.shape_key_add(name='Rest')
    period=32
    for i in range(8):
        key=obj.shape_key_add(name='Swim %d'%i,from_mix=False)
        for pt,p in zip(key.data,pose(verts,item,i*pi/4)):
            pt.co=p
        for frame in range(period+1):
            # Periodic cubic B-spline blends keep speed smooth at each keyframe.
            d=abs((frame/4-i+4)%8-4)
            key.value=(4-6*d*d+3*d**3)/6 if d<=1 else max(0,2-d)**3/6
            key.keyframe_insert(data_path='value',frame=frame+1)
    mesh.shape_keys.animation_data.action.name='Swim | '+name
    for other in scene.objects:
        other.select_set(other==obj)
    scene.frame_set(1)
    result=bpy.ops.export_scene.gltf(filepath=str(root/'refined'/(str(item)+'.glb')),export_format='GLB',
        use_selection=True, export_yup=True,export_normals=True,export_materials='EXPORT',
        export_vertex_color='ACTIVE',export_extras=True,export_animations=True,export_animation_mode='ACTIVE_ACTIONS',
        export_morph=True,export_morph_normal=False,export_morph_animation=True,export_force_sampling=True)
    assert 'FINISHED' in result
    print('Export',item,name,len(verts),len(mesh.loop_triangles))
for obj in scene.objects:
    j=items.index(int(obj['catalogID']))
    obj.location.z=(1-j//4)*1.19
    obj.location.x=(j%4-1.5)*2.42
    obj.select_set(False)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.shading.color_type='VERTEX'
            space.region_3d.view_rotation=(.70710678,.70710678,0,0)
            space.region_3d.view_distance=9
            space.region_3d.view_perspective='ORTHO'
            space.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Moonbell-HD.blend'),compress=True)
