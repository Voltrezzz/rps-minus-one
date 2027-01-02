extends Node3D
## One table-sized room. Dimensions are in metres, with the table at y = 0.
const TYPE = preload("res://fonts/IBMPlexMono-Medium.ttf")
const DISPLAY = preload("res://fonts/Anton-Regular.ttf")
const Occupant = preload("res://occupant.gd")
var lamp := SpotLight3D.new()
var occupant := Occupant.new()
var dust := CPUParticles3D.new()
var iron := metal("363b38", 0.72)
var rim := metal("93836b", 0.53)
var black := metal("191c1a", 0.7)
var enamel := metal("26403d", 0.41)
var rust := metal("75442f", 0.84)
var cable := material("131414")


func metal(color: String, rough: float) -> StandardMaterial3D:
    var m := material(color)
    m.metallic = 0.52
    m.roughness = rough
    return m


func surface(kind: String) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_texture = load("res://art/" + kind + "_albedo.png")
    m.roughness_texture = load("res://art/" + kind + "_rough.png")
    m.normal_enabled = true
    m.normal_texture = load("res://art/" + kind + "_normal.png")
    m.normal_scale = 1.25
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    return m


func luminous(color: String, power: float) -> StandardMaterial3D:
    var m := material(color)
    m.emission_enabled = true
    m.emission = Color(color)
    m.emission_energy_multiplier = power
    return m


func material(color: String) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(color)
    return m


func box(parent: Node3D, pos: Vector3, dimensions: Vector3, surface: Material) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    obj.mesh = mesh
    obj.material_override = surface
    obj.position = pos
    parent.add_child(obj)
    return obj


func lettering(parent: Node3D, pos: Vector3, content: String, height: float, ink: Color, face: Font = TYPE) -> Label3D:
    var label := Label3D.new()
    label.font = face
    label.font_size = 80
    label.pixel_size = height / 80.0
    label.outline_size = 0
    label.text = content
    label.modulate = ink
    label.position = pos
    label.double_sided = false
    parent.add_child(label)
    return label


func drum(parent: Node3D, pos: Vector3, r: float, h: float, m: Material, top := -1.0) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.bottom_radius = r
    mesh.top_radius = top if top >= 0 else r
    mesh.height = h
    mesh.radial_segments = 48 if r > 0.1 else 12
    mesh.rings = 1
    obj.mesh = mesh
    obj.material_override = m
    obj.position = pos
    parent.add_child(obj)
    return obj


func pipe(points: Array, radius: float, m: Material) -> void:
    for i in range(1,points.size()):
        var a: Vector3 = points[i-1]
        var b: Vector3 = points[i]
        var segment := drum(self,(a+b)*0.5,radius,a.distance_to(b)+radius*0.4,m)
        segment.quaternion = Quaternion(Vector3.UP, a.direction_to(b))


func plate(parent: Node3D, pos: Vector3, width: float, height: float, m: Material) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    var mesh := QuadMesh.new()
    mesh.size = Vector2(width, height)
    obj.mesh = mesh
    obj.material_override = m
    obj.position = pos
    parent.add_child(obj)
    return obj


func build_chamber() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("101915")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("72959d")
    env.ambient_light_energy = 0.24
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.10
    env.fog_enabled = true
    env.fog_light_color = Color("586864")
    env.fog_density = 0.035
    env.fog_light_energy = 0.20
    world.environment = env
    add_child(world)
    enclosure()
    bench()
    pendant()
    add_child(occupant)
    particles()


func enclosure() -> void:
    var concrete := surface("cell")
    plate(self,Vector3(0,0.57,-1.78),4.12,2.84,concrete)
    for sign_x in [-1,1]:
        var wall := plate(self,Vector3(sign_x*2.05,0.57,0.2),4.04,2.84,concrete)
        wall.rotation.y = -sign_x*PI/2
        box(self,Vector3(sign_x*2.01,0.57,-1.735),Vector3(0.09,2.84,0.1),iron)
    plate(self,Vector3(0,0.57,2.2),4.12,2.84,concrete).rotation.y = PI
    box(self,Vector3(0,-0.83,0.2),Vector3(4.1,0.07,4),iron)
    box(self,Vector3(0,2,0.2),Vector3(4.1,0.07,4),black)

    # Galvanized risers with clamps and an old radiator return.
    for x in [-1.85, 1.67, 1.84]:
        drum(self,Vector3(x,0.55,-1.62),0.045,2.75,rust if x > 1.8 else iron)
        for y in [0.19,0.85,1.02]:
            drum(self,Vector3(x,y,-1.62),0.058,0.053,rim if y > 1 else iron)
            box(self,Vector3(x,y,-1.73),Vector3(0.14,0.066,0.09),black)
    pipe([Vector3(-2.02,0.06,-1.685), Vector3(1.08,0.06,-1.685),
        Vector3(1.15,0.1,-1.685), Vector3(1.15,1.99,-1.685)],0.023,rust)
    pipe([Vector3(-1.86,1.18,-1.61),Vector3(-1.54,1.02,-1.55),
        Vector3(-1.28,0.96,-1.58),Vector3(-1.03,1.03,-1.63),
        Vector3(-0.89,1.28,-1.71),Vector3(0.96,1.28,-1.71)],0.012,cable)
    # Switchgear connected to the hanging light.
    box(self,Vector3(-1.29,0.61,-1.655),Vector3(0.48,0.59,0.21),black)
    box(self,Vector3(-1.29,0.61,-1.54),Vector3(0.443,0.553,0.03),enamel)
    for i in 6:
        box(self,Vector3(-1.29,0.78-i*0.035,-1.513),Vector3(0.29,0.018,0.024),iron).rotation.x = 0.36
    box(self,Vector3(-1.29,0.47,-1.511),Vector3(0.29,0.115,0.043),black)
    box(self,Vector3(-1.32,0.475,-1.485),Vector3(0.18,0.034,0.012),rust)
    drum(self,Vector3(-1.19,0.475,-1.478),0.016,0.02,luminous("da4723",1.8)).rotation.x = PI/2
    pipe([Vector3(-1.28,0.35,-1.62),Vector3(-1.28,-0.4,-1.62)],0.023,iron)
    # Recessed vent. Offset blades break up the long back wall.
    box(self,Vector3(0.79,0.69,-1.743),Vector3(0.53,0.38,0.06),iron)
    box(self,Vector3(0.79,0.69,-1.706),Vector3(0.48,0.33,0.02),cable)
    for i in 8:
        var slat := box(self,Vector3(0.79,0.83-i*0.04,-1.68),Vector3(0.453,0.016,0.058),iron)
        slat.rotation.x = -0.48 if i != 5 else -0.2
    # Deep joints between poured wall sections.
    for x in [-1.6,-0.76,0.39,1.35]:
        box(self,Vector3(x,0.54,-1.776),Vector3(0.009,2.7,0.009),black)
    for side in [-1,1]:
        box(self,Vector3(side*1.95,0.42,0.5),Vector3(0.06,0.08,4.0),rust)
        for z in [-1.1,-0.18,0.75]:
            box(self,Vector3(side*1.96,0.56,z),Vector3(0.14,2.82,0.09),iron)


func bench() -> void:
    var hardwood := material("432817")
    box(self,Vector3(0,-0.057,0),Vector3(2.36,0.11,1.72),hardwood)
    plate(self,Vector3.ZERO,2.36,1.72,surface("oak")).rotation.x = -PI/2
    for side in [-1,1]:
        box(self,Vector3(side*1.162,-0.064,0),Vector3(0.055,0.14,1.74),iron)
        box(self,Vector3(side*1.13,0.002,0),Vector3(0.008,0.006,1.72),rim)
        for z in [-0.79,-0.37,0.12,0.55,0.81]:
            drum(self,Vector3(side*1.16,0.011,z),0.013,0.01,rim)
        for z in [-0.69,0.69]:
            box(self,Vector3(side*1.06,-0.39,z),Vector3(0.11,0.78,0.11),iron)
    box(self,Vector3(0,-0.042,-0.845),Vector3(2.32,0.102,0.04),black)
    # Heavy steel chair frame behind the fabric silhouette.
    box(self,Vector3(0,0.12,-1.34),Vector3(0.58,0.58,0.09),hardwood)
    for side in [-1,1]:
        drum(self,Vector3(side*0.29,-0.14,-1.34),0.023,1.16,iron)


func pendant() -> void:
    var socket := Node3D.new()
    socket.position = Vector3(0,0.938,-0.11)
    add_child(socket)
    drum(socket,Vector3(0,0.095,0),0.30,0.178,enamel,0.108)
    drum(socket,Vector3(0,0.007,0),0.31,0.018,rim)
    drum(socket,Vector3(0,0.001,0),0.297,0.01,luminous("b87d42",0.78))
    drum(socket,Vector3(0,0.56,0),0.022,0.92,cable)
    var bulb := MeshInstance3D.new()
    var glass := SphereMesh.new()
    glass.radius = 0.052
    glass.height = 0.143
    bulb.mesh = glass
    bulb.material_override = luminous("ffe2b5",7.0)
    socket.add_child(bulb)
    for part in socket.get_children():
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lamp.position = socket.position - Vector3(0,0.063,0)
    lamp.light_energy = 0.89
    lamp.light_color = Color("ffdfb4")
    lamp.rotation_degrees.x = -90
    lamp.spot_angle = 76.0
    lamp.spot_angle_attenuation = 1.8
    lamp.spot_attenuation = 1.8
    lamp.spot_range = 3.0
    lamp.shadow_enabled = true
    lamp.shadow_bias = 0.025
    lamp.shadow_normal_bias = 0.55
    lamp.shadow_blur = 1.65
    add_child(lamp)


func particles() -> void:
    dust.amount = 135
    dust.lifetime = 18.0
    dust.preprocess = 18.0
    dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    dust.emission_box_extents = Vector3(0.95,0.46,0.67)
    dust.position = Vector3(0,0.52,-0.03)
    dust.gravity = Vector3(0,-0.0006,0)
    dust.direction = Vector3(0.3,-0.7,0.1)
    dust.initial_velocity_min = 0.003
    dust.initial_velocity_max = 0.019
    dust.scale_amount_min = 0.45
    var mesh := QuadMesh.new()
    mesh.size = Vector2(0.003,0.003)
    var fleck := material("f6dcab")
    fleck.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    fleck.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    fleck.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    var fade := Gradient.new()
    fade.colors = PackedColorArray([Color(1,1,1,0), Color(1,1,1,0.4), Color(1,1,1,0)])
    fade.offsets = PackedFloat32Array([0.0,0.48,1.0])
    dust.color_ramp = fade
    fleck.vertex_color_use_as_albedo = true
    mesh.material = fleck
    dust.mesh = mesh
    dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(dust)
