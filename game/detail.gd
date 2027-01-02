extends RefCounted
## Geometry in metres. These props never read the chamber order.
static func tube(parent: Node3D, path: Array, radius: float, finish: float, mat: Material) -> void:
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    var axis := Vector3.BACK
    for i in path.size():
        var tangent: Vector3 = path[maxi(0,i-1)].direction_to(path[mini(path.size()-1,i+1)])
        if absf(axis.dot(tangent)) > .98:
            axis = Vector3.UP
        axis = axis.slide(tangent).normalized()
        var other := tangent.cross(axis)
        for j in 10:
            var angle := TAU*j/10.
            var normal := axis*cos(angle)+other*sin(angle)
            mesh.set_normal(normal)
            mesh.add_vertex(path[i]+normal*lerpf(radius,finish,float(i)/(path.size()-1)))
            if i > 0:
                var a := (i-1)*10+j
                var b := (i-1)*10+(j+1)%10
                for index in [a,a+10,b,b,a+10,b+10]:
                    mesh.add_index(index)
    attach(parent,mesh,mat)


static func attach(parent: Node3D, surface: SurfaceTool, mat: Material) -> void:
    var part := MeshInstance3D.new()
    part.mesh = surface.commit()
    part.material_override = mat
    parent.add_child(part)


static func kidney(room, organ: Node3D) -> void:
    var skin = room.material("ffffff")
    skin.vertex_color_use_as_albedo = true
    skin.vertex_color_is_srgb = true
    skin.roughness = .24
    skin.cull_mode = BaseMaterial3D.CULL_DISABLED
    var body := SurfaceTool.new()
    body.begin(Mesh.PRIMITIVE_TRIANGLES)
    var noise := FastNoiseLite.new()
    noise.frequency = .11
    # Continuous bean profile with a medial recess and softly rounded poles.
    for i in 57:
        var latitude := PI*(i/56.-.5)
        var y := sin(latitude)
        var r := cos(latitude)
        var hollow := exp(-pow((y-.02)/.265,2))
        for j in 56:
            var angle := TAU*j/56.
            var x := cos(angle)
            var p := Vector3(.065*r*x+.031*y*y+.017*y-.04*hollow*pow(maxf(0,x),2),.111*y,.049*r*sin(angle))
            p.x -= .018
            var marbling := noise.get_noise_3dv(p*340.)
            body.set_color(Color("ad452f").lerp(Color("64201f"),clampf(.31+.23*marbling+.25*hollow-.29*y,0,1)))
            body.add_vertex(p*(1.+.009*marbling))
            if i > 0:
                var a := (i-1)*56+j
                var b := (i-1)*56+(j+1)%56
                for idx in [a,b,a+56,b,b+56,a+56]:
                    body.add_index(idx)
    body.generate_normals()
    attach(organ,body,skin)
    var vein = room.material("354b87")
    vein.roughness = .28
    var duct = room.material("d49466")
    var wet = room.material("b80b10")
    wet.roughness = .12
    for i in 2:
        var y := .006+i*.017
        tube(organ,[Vector3(-.014,y,.036),Vector3(.02,y,.029),Vector3(.054,y-.008,.024),Vector3(.087,y-.014,.025)],.006,.009,vein)
    for branch in [
        [Vector3(.02,.014,.031),Vector3(-.003,.027,.049),Vector3(-.022,.041,.048),Vector3(-.037,.054,.039)],
        [Vector3(-.003,.027,.049),Vector3(-.005,.048,.046),Vector3(-.017,.067,.036)],
        [Vector3(.02,.008,.034),Vector3(-.008,-.006,.05),Vector3(-.027,-.021,.048),Vector3(-.04,-.047,.041)],
        [Vector3(-.008,-.006,.05),Vector3(-.035,-.011,.047),Vector3(-.056,-.022,.036)]]:
        tube(organ,branch,.004,.001,vein)
    tube(organ,[Vector3(0,-.016,.012),Vector3(.032,-.021,.02),Vector3(.052,-.041,.023),Vector3(.063,-.074,.029),Vector3(.065,-.118,.026)],.012,.006,duct)
    tube(organ,[Vector3(-.035,.026,.046),Vector3(-.046,.002,.046),Vector3(-.048,-.035,.042),Vector3(-.035,-.07,.036),Vector3(-.044,-.091,.038)],.003,.005,wet)


static func droplets(parent: Node3D, count: int, color: Color) -> MultiMesh:
    var bead := SphereMesh.new()
    bead.radial_segments = 8
    bead.rings = 4
    bead.radius = 1
    bead.height = 2
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.emission_enabled = true
    mat.emission = color*.23
    mat.roughness = .19
    bead.material = mat
    var node := MultiMeshInstance3D.new()
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = bead
    batch.instance_count = count
    node.multimesh = batch
    parent.add_child(node)
    return batch


static func leak(batch: MultiMesh, origin: Vector3, t: float) -> void:
    for i in batch.instance_count:
        var age := fposmod(t+i*.43,1.27)
        var size := .005*minf(1.,age*3.)
        var pos := origin+Vector3(.006*i,-3.7*pow(maxf(0,age-.76),2),.005*i)
        batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(size,size*(1.35+age),size)),pos))


static func spray(batch: MultiMesh, origin: Vector3, seconds: float) -> void:
    for i in batch.instance_count:
        var age := seconds - (i%17)*.027 if i < 60 else seconds - .45 - (i-60)*.043
        var radius := (.003+.0016*(i%6))*smoothstep(0,.03,age)*(1.-smoothstep(.26,.51,age))
        var velocity := Vector3(.84*sin(i*3.42),.26+.77*cos(i*1.72),.41+.09*(i%5))
        var point := origin+velocity*age+Vector3.DOWN*(4.9*age*age)
        batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(radius,radius*1.72,radius)),point))
