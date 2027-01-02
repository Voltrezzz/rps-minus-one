extends Node3D
## A theatrical prop in metres. All six faces are identical. The cylinder
## rotation is decorative and has no access to the native outcome.
var wheel := Node3D.new()


func setup(room) -> void:
    var steel = room.metal("757777",0.29)
    var dark = room.metal("343d41",0.31)
    var wood = room.material("6d3322")
    var brass = room.metal("c4934a",0.34)
    var grip := Node3D.new()
    grip.rotation.x = -0.31
    add_child(grip)
    room.box(grip,Vector3.ZERO,Vector3(.035,.111,.052),dark)
    for s in [-1,1]:
        room.box(grip,Vector3(s*.018,-.004,0),Vector3(.008,.096,.046),wood)
        for j in 8:
            room.box(grip,Vector3(s*.022,.024-.009*j,0),Vector3(.002,.002,.041),room.rust)
        room.drum(grip,Vector3(s*.023,0,0),.005,.003,brass).rotation.z = PI/2
    room.box(self,Vector3(0,.059,-.012),Vector3(.036,.049,.071),dark)
    room.box(self,Vector3(0,.079,.025),Vector3(.014,.031,.024),steel).rotation.x = .55
    room.box(self,Vector3(0,.097,-.055),Vector3(.022,.009,.113),steel)
    room.box(self,Vector3(0,.031,-.063),Vector3(.022,.011,.095),dark)
    room.box(self,Vector3(0,.065,-.105),Vector3(.032,.063,.015),dark)
    room.drum(self,Vector3(0,.080,-.184),.016,.154,steel).rotation.x = PI/2
    room.drum(self,Vector3(0,.080,-.262),.010,.002,room.black).rotation.x = PI/2
    room.box(self,Vector3(0,.061,-.174),Vector3(.018,.019,.132),dark)
    room.box(self,Vector3(0,.097,-.243),Vector3(.006,.017,.018),steel)
    add_child(wheel)
    wheel.position = Vector3(0,.064,-.072)
    room.drum(wheel,Vector3.ZERO,.031,.056,steel).rotation.x = PI/2
    for i in 6:
        var a := TAU*i/6
        var offset := Vector3(sin(a),cos(a),0)
        room.drum(wheel,.027*offset,.006,.039,dark).rotation.x = PI/2
        room.drum(wheel,.018*offset+Vector3(0,0,.029),.007,.003,brass).rotation.x = PI/2
    for i in 12:
        var a := i*TAU/12
        var part = room.box(self,Vector3(0,.007+.023*cos(a),-.055+.032*sin(a)),Vector3(.009,.004,.018),steel)
        part.rotation.x = a
    room.box(self,Vector3(0,.015,-.047),Vector3(.006,.029,.006),dark).rotation.x = .38
    # Batch rigid details by material. Only the cylinder needs its own pivot.
    merge_parts(grip)
    merge_parts(wheel)
    merge_parts(self)


static func merge_parts(pivot: Node3D) -> void:
    var surfaces := {}
    for child in pivot.get_children():
        if child is MeshInstance3D:
            var material: Material = child.material_override
            if not surfaces.has(material):
                var builder := SurfaceTool.new()
                builder.begin(Mesh.PRIMITIVE_TRIANGLES)
                builder.set_material(material)
                surfaces[material] = builder
            surfaces[material].append_from(child.mesh,0,child.transform)
            pivot.remove_child(child)
            child.queue_free()
    var merged := MeshInstance3D.new()
    var result := ArrayMesh.new()
    for builder in surfaces.values():
        builder.commit(result)
    merged.mesh = result
    pivot.add_child(merged)
