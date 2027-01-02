extends Node3D
## The far rail runs along the patient's right side. The player lies facing it.
const OFFSET := Vector3(9,0,0)
const DURATION := 10.85
const Detail = preload("res://detail.gd")
var drips: MultiMesh
var organ := Node3D.new()
var blade := Node3D.new()


static func oval(parent: Node3D, at: Vector3, radii: Vector3, surface: Material) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 1
    mesh.height = 2
    mesh.radial_segments = 24
    mesh.rings = 14
    part.mesh = mesh
    part.material_override = surface
    part.position = at
    part.scale = radii
    parent.add_child(part)
    return part


func build(room) -> void:
    position = OFFSET
    hide()
    add_child(organ)
    add_child(blade)
    var enamel = room.material("799892")
    var grout = room.material("394c4c")
    var steel = room.metal("819895",.27)
    var dark = room.material("243338")
    var light = room.luminous("d5fff5",1.7)
    var linen = room.surface("cell")
    linen.albedo_color = Color("cadad5")
    room.box(self,Vector3(0,.4,-2.36),Vector3(6,4,.10),grout)
    for y in range(-2,6):
        for x in range(-8,9):
            room.box(self,Vector3(x*.32,y*.32,-2.30),Vector3(.317,.317,.024),enamel)
    room.box(self,Vector3(0,2,-1),Vector3(6,.11,4),dark)
    room.box(self,Vector3(0,1.38,-2.18),Vector3(2.52,.25,.14),dark)
    for y in [1.33,1.43]:
        room.drum(self,Vector3(0,y,-2.09),.028,2.38,light).rotation.z = PI/2
    room.lettering(self,Vector3(1.43,.87,-2.26),"WARD  03",.093,Color("263333"))
    for side in [-1,1]:
        room.drum(self,Vector3(.04+side*.105,-.35,-1.07),.11,.86,dark)
    # IV stand with suspended saline bag and tubing.
    room.drum(self,Vector3(-.63,.44,-1.09),.014,1.55,steel)
    room.drum(self,Vector3(-.63,1.19,-1.09),.011,.34,steel).rotation.z = PI/2
    room.box(self,Vector3(-.75,.982,-1.09),Vector3(.136,.268,.042),linen)
    room.box(self,Vector3(-.75,1,-1.065),Vector3(.10,.055,.01),dark)
    room.drum(self,Vector3(-.75,1.15,-1.09),.006,.076,steel)
    room.drum(self,Vector3(-.75,.35,-1.09),.005,1,enamel)
    # Stretcher mattress, quilt and paired safety rails.
    room.box(self,Vector3(0,-.13,0),Vector3(2.15,.19,.84),linen)
    oval(self,Vector3(-.63,-.048,-.04),Vector3(.54,.235,.375),linen)
    for i in 5:
        oval(self,Vector3(-.42-i*.037,.115,-.12),Vector3(.063,.051+i*.005,.295),linen).rotation.x = -.11
    for y in [.048,.135]:
        room.drum(self,Vector3(0,y,-.411),.014,1.85,steel).rotation.z = PI/2
    for x in [-.77,-.24,.24,.77]:
        room.drum(self,Vector3(x,.011,-.411),.013,.25,steel)
    Detail.kidney(room,organ)
    drips = Detail.droplets(self,3,Color("930d12"))
    room.box(blade,Vector3.ZERO,Vector3(.025,.145,.018),steel)
    var edge := SurfaceTool.new()
    edge.begin(Mesh.PRIMITIVE_TRIANGLES)
    var bevel = room.luminous("a5c2c1",.45)
    bevel.cull_mode = BaseMaterial3D.CULL_DISABLED
    edge.set_material(bevel)
    var profile := [Vector3(-.012,.066,0),Vector3(.012,.066,0),Vector3(.012,.119,0),
            Vector3(.007,.144,0),Vector3(-.012,.173,0)]
    for index in [0,1,2,0,2,3,0,3,4]:
        edge.set_normal(Vector3.BACK)
        edge.add_vertex(profile[index])
    var scalpel := MeshInstance3D.new()
    scalpel.mesh = edge.commit()
    scalpel.material_override = bevel
    blade.add_child(scalpel)
    for i in 7:
        room.box(blade,Vector3(0,.023+.005*i,0),Vector3(.027,.002,.02),dark)
    for node in [self,organ,blade]:
        room.Prop.merge_parts(node)
    var key := OmniLight3D.new()
    key.position = Vector3(-.4,1.23,-.18)
    key.light_color = Color("c7f1ed")
    key.light_energy = 1.15
    key.omni_range = 3.6
    add_child(key)


func frame(room, t: float, delta: float) -> void:
    show()
    var reveal := smoothstep(.18,1.72,t)
    var display := smoothstep(.9,2.34,t)-smoothstep(5.04,6.34,t)
    var raise := smoothstep(6.55,8.33,t)
    var sweep := smoothstep(8.94,9.37,t)
    var wound := smoothstep(9.17,9.48,t)
    room.lens.set_shader_parameter("awake",reveal)
    room.lens.set_shader_parameter("fade",smoothstep(9.39,10.42,t))
    room.lens.set_shader_parameter("trauma",wound*.84)
    room.lens.set_shader_parameter("filament",Vector2(-1,-1))
    room.lens.set_shader_parameter("menu",0.)
    room.lens.set_shader_parameter("pulse",0.)
    room.camera.position = OFFSET + Vector3(0,.175,.21)
    var motion := 0.0 if room.reduced else 1.0
    room.camera.rotation = Vector3(.255+motion*(-.28*(1-reveal)-.15*wound),.36*motion*(1-reveal),-.08-motion*(.18*(1-reveal)+wound*.20))
    room.occupant.rotation = Vector3(.13+.37*raise,0,0)
    room.occupant.position = OFFSET + Vector3(.04,.268,-1.04)-room.occupant.basis*Vector3(0,0,-1.13)
    room.occupant.head.rotation = Vector3(.34-.18*raise,.16*display,.07*sin(t*2))
    for i in 2:
        room.hands[i].hide()
        room.sleeves[i].hide()
    var holding := Vector3(.36,.245,-.73).lerp(Vector3(.265,.435,-.477),display)
    var cutting := Vector3(-.35,.22,-.75).lerp(Vector3(-.26,.52,-.48),raise)
    cutting = cutting.lerp(Vector3(-.234,.21,-.157),smoothstep(8.32,8.96,t))
    cutting += Vector3(.416,-.10,.048)*sweep
    room.stage_hand(2,OFFSET+holding,Vector3.RIGHT,delta)
    room.stage_hand(3,OFFSET+cutting,Vector3.LEFT,delta)
    organ.position = holding+Vector3(-.032,.125,.037)
    organ.rotation = Vector3(-.13,.36*display,.24)
    Detail.leak(drips,organ.transform*Vector3(-.050,-.091,.033),t)
    blade.position = cutting
    blade.rotation.z = -.52-1.25*smoothstep(8.32,8.96,t)
