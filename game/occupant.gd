extends Node3D
## Articulated coat and mask. All geometry belongs to the room, never to the AI.
## Units are metres, with the tabletop at zero and the player facing -Z.

const COAT := Color("323a3b")
const LAPEL := Color("424b4a")
const LINEN := Color("faf9f3")
const SHIRT := Color("a59e85")
const TIE := Color("181919")
const SEAM := Color("e4e3db")
const MARK := Color("060608")

var cloth := FastNoiseLite.new()
var surface := SurfaceTool.new()
var vertex_count := 0
var head := Node3D.new()
var upper_arms := {}
var rival_cover: MeshInstance3D
var painted_cover: MeshInstance3D

# Reuse the sculpted sleeve rings, with an independent shoulder pivot per arm.
func fit_arm(side: float, world_elbow: Vector3) -> void:
    var shoulder := Vector3(.247*side,.322,-1.044)
    var rest := Vector3(.394*side,.083,-.87)-shoulder
    var reach := to_local(world_elbow)-shoulder
    var axis := rest.normalized()
    var stretch := Basis.IDENTITY
    for j in 3:
        stretch[j] += axis*axis[j]*(reach.length()/rest.length()-1)
    var basis_arm := Basis(Quaternion(axis,reach.normalized()))*stretch
    upper_arms[side].transform = Transform3D(basis_arm,shoulder-basis_arm*shoulder)



func _ready() -> void:
    cloth.seed = 147
    cloth.frequency = 25.0
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _jacket()



    var fabric := StandardMaterial3D.new()
    fabric.vertex_color_use_as_albedo = true
    fabric.vertex_color_is_srgb = true
    fabric.roughness = 0.94
    fabric.metallic_specular = 0.10
    fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
    surface.set_material(fabric)
    var cast := MeshInstance3D.new()
    cast.mesh = surface.commit()
    add_child(cast)
    for side in [-1.0,1.0]:
        surface.clear()
        vertex_count = 0
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        _sleeve(side)
        surface.set_material(fabric)
        var arm := MeshInstance3D.new()
        arm.mesh = surface.commit()
        upper_arms[side] = arm
        add_child(arm)
    surface.clear()
    vertex_count = 0
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _cover()
    surface.set_material(fabric)
    var mask := MeshInstance3D.new()
    mask.mesh = surface.commit()
    head.position = Vector3(0,0.56,-1.015)
    mask.position = -head.position
    add_child(head)
    head.add_child(mask)
    painted_cover = mask
    surface.clear()


func set_rival(rival: bool) -> void:
    painted_cover.visible = not rival
    if rival and rival_cover == null:
        surface.clear()
        vertex_count = 0
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        _cover(false)
        surface.set_material(painted_cover.mesh.surface_get_material(0))
        rival_cover = MeshInstance3D.new()
        rival_cover.mesh = surface.commit()
        rival_cover.position = -head.position
        head.add_child(rival_cover)
        surface.clear()
    if rival_cover:
        rival_cover.visible = rival


# Join ordered cross sections. Shared normals wrap around a closed seam,
# while open strips keep sharp edges on the collar and lapels.
func _loft(rows: Array, dye: Color, closed := true) -> void:
    var width: int = rows[0].size()
    var height := rows.size()
    var start := vertex_count
    vertex_count += height * width
    for j in height:
        for i in width:
            var a := posmod(i - 1, width) if closed else maxi(i - 1, 0)
            var b := (i + 1) % width if closed else mini(i + 1, width - 1)
            var tangent: Vector3 = rows[j][b] - rows[j][a]
            var rise: Vector3 = rows[mini(j + 1, height - 1)][i] - rows[maxi(j - 1, 0)][i]
            var point: Vector3 = rows[j][i]
            var stain := cloth.get_noise_3dv(point) * 0.24 + cloth.get_noise_3dv(point * 3.0) * 0.1
            surface.set_color(dye * (1.0 + stain))
            surface.set_normal(tangent.cross(rise).normalized())
            surface.add_vertex(point)
    for j in height - 1:
        for i in (width if closed else width - 1):
            var a := start + j * width + i
            var b := start + j * width + (i + 1) % width
            for k in [a, a + width, b, b, a + width, b + width]:
                surface.add_index(k)


func _jacket() -> void:
    # Each ring specifies height, half shoulder span, depth and spine offset.
    var rows := []
    for ring in [
        Vector4(-0.40, 0.20, 0.14, -1.185), Vector4(-0.15, 0.223, 0.153, -1.16),
        Vector4(0.005, 0.209, 0.154, -1.137), Vector4(0.15, 0.235, 0.152, -1.12),
        Vector4(0.25, 0.275, 0.159, -1.10), Vector4(0.302, 0.311, 0.146, -1.092),
        Vector4(0.335, 0.304, 0.132, -1.085), Vector4(0.357, 0.271, 0.124, -1.08),
        Vector4(0.386, 0.155, 0.110, -1.075), Vector4(0.405, 0.104, 0.102, -1.068),
        Vector4(0.48, 0.079, 0.076, -1.056)
    ]:
        var row := PackedVector3Array()
        for i in 64:
            var a := TAU * i / 64.0
            var crease := 0.005 * sin(17.0 * a + 8.0 * ring.x) + 0.003 * sin(25.0 * a)
            row.append(Vector3(sin(a) * ring.y, ring.x, ring.w + cos(a) * (ring.z + crease)))
        rows.append(row)
    _loft(rows, COAT)
    # Folded placket, ribbon, knot and two notched lapels.
    _front([[0.085,0.01,-0.952], [0.28,0.078,-0.931], [0.386,0.084,-0.952]], SHIRT)
    _front([[0.09,0.017,-0.946], [0.30,0.012,-0.922], [0.328,0.012,-0.925]], TIE)
    _front([[0.322,0.009,-0.921], [0.35,0.022,-0.915], [0.364,0.016,-0.924]], TIE)
    for side in [-1.0, 1.0]:
        _fold(side, [
            Vector4(0.012,0.024,-0.019,-0.958), Vector4(0.041,0.171,0.257,-0.918),
            Vector4(0.054,0.129,0.286,-0.921), Vector4(0.060,0.175,0.316,-0.924),
            Vector4(0.077,0.128,0.375,-0.951), Vector4(0.086,0.105,0.410,-0.992)
        ], LAPEL)
        _fold(side, [
            Vector4(0.041,0.044,0.298,-0.913), Vector4(0.013,0.073,0.352,-0.913),
            Vector4(0.038,0.088,0.387,-0.935), Vector4(0.074,0.087,0.421,-0.978)
        ], SHIRT)


func _front(profile: Array, dye: Color) -> void:
    var rows := []
    for row in profile:
        rows.append([Vector3(-row[1], row[0], row[2]), Vector3(0, row[0], row[2]+0.004),
                     Vector3(row[1], row[0], row[2])])
    _loft(rows, dye, false)


func _fold(side: float, profile: Array, dye: Color) -> void:
    var rows := []
    for v in profile:
        var a := Vector3(side * v.x, v.z, v.w)
        var b := Vector3(side * v.y, v.z, v.w - 0.018)
        var ridge := a.lerp(b, 0.4) + Vector3(0,0,0.002)
        rows.append([a, ridge, b] if side > 0 else [b, ridge, a])
    _loft(rows, dye, false)


func _sleeve(side: float) -> void:
    # Wrist to shoulder. Bend the ring planes with the forearm at the elbow.
    var path := [
        Vector4(0.394,0.083,-0.857,0.072), Vector4(0.394,0.091,-0.880,0.079),
        Vector4(0.383,0.122,-0.909,0.075), Vector4(0.367,0.149,-0.931,0.073),
        Vector4(0.353,0.161,-0.940,0.081), Vector4(0.342,0.179,-0.954,0.069),
        Vector4(0.330,0.197,-0.973,0.073), Vector4(0.293,0.271,-1.021,0.084),
        Vector4(0.258,0.316,-1.053,0.068), Vector4(0.229,0.329,-1.073,0.024)
    ]
    var rows := []
    for j in path.size():
        var v: Vector4 = path[j]
        var d: Vector4 = path[mini(j+1,path.size()-1)] - path[maxi(0,j-1)]
        var tangent := Vector3(side*d.x,d.y,d.z).normalized()
        var up := Vector3.RIGHT.cross(tangent).normalized()
        var right := tangent.cross(up)
        var row := PackedVector3Array()
        for i in 32:
            var a := TAU*i/32.0
            var rumple := 1.0 + 0.04*sin(a*6.0 + j*0.7) + 0.024*cos(a*9.0 - j)
            row.append(Vector3(side*v.x, v.y, v.z) + v.w * rumple * (sin(a)*right + cos(a)*up))
        rows.append(row)
    _loft(rows, COAT)


# Local mask profile from gathered neck to crown. Radial offsets shape
# cheekbones, sockets, bridge and chin under the linen.
const PROFILE := [
    Vector3(-0.175,0.073,0.071), Vector3(-0.149,0.072,0.087),
    Vector3(-0.132,0.069,0.102), Vector3(-0.105,0.089,0.108),
    Vector3(-0.050,0.108,0.113), Vector3(-0.023,0.114,0.119),
    Vector3(0.020,0.111,0.122), Vector3(0.054,0.114,0.130),
    Vector3(0.085,0.108,0.125), Vector3(0.112,0.097,0.112),
    Vector3(0.133,0.082,0.091), Vector3(0.151,0.054,0.061),
    Vector3(0.159,0.026,0.028), Vector3(0.161,0.0001,0.0001)
]


func _linen(a: float, y: float, lift := 0.0) -> Vector3:
    var r: Vector3 = PROFILE[0]
    for i in range(1, PROFILE.size()):
        var v: Vector3 = PROFILE[i]
        if y <= v.x:
            r = r.lerp(v, (y-r.x)/(v.x-r.x))
            break
        r = v
    var x := sin(a)*r.y
    var f := maxf(0.0,cos(a))
    var z := cos(a)*r.z
    var nose := 0.029 * exp(-pow(x/0.022, 2) - pow((y+0.030)/0.032, 2))
    var brow := 0.008 * exp(-pow((y-0.044)/0.016, 2))
    var orbit := -0.013 * exp(-pow((absf(x)-0.045)/0.037, 2) - pow((y-0.016)/0.016, 2))
    var chin := 0.009 * exp(-pow((y+0.115)/0.018, 2))
    var tension := 0.002 * sin(90*y + 8*a) * smoothstep(0.04,0.15,-y)
    var gather := 0.006 * sin(18*a+9*y) * smoothstep(0.08,0.16,-y)
    z += f * (nose + brow + orbit + chin + tension + gather)
    var p := Vector3(x+lift*sin(a), y, z+lift*cos(a))
    return Vector3(-0.006,0.56,-1.015) + p.rotated(Vector3.RIGHT, 0.075).rotated(Vector3.FORWARD, 0.044)


func _cover(painted := true) -> void:
    var rows := []
    for j in 59:
        var y := lerpf(-0.175,0.161,j/58.0)
        var row := PackedVector3Array()
        for i in 64:
            row.append(_linen(TAU*i/64.0,y))
        rows.append(row)
    _loft(rows, LINEN if painted else Color("6f6657"))
    if not painted:
        return
    # Two rough paint strokes follow the brow and nose relief.
    for slope in [-1,1]:
        var strip := [[],[],[]]
        for i in 55:
            var t := i/27.0-1.0
            var a := t*.8
            var y: float = slope*t*.094 + .006*sin(t*4)
            for edge in 3:
                strip[edge].append(_linen(a,y+(edge-1)*(.014+.002*sin(i*3.3)),.004))
        _loft(strip,MARK,false)
    for side in [-1.0,1.0]:
        var seam := []
        for i in 45:
            var y := lerpf(-0.164,0.155,i/44.0)
            var a: float = side*(1.038 + 0.080*sin(13*y))
            seam.append([_linen(a-0.021,y,0.002),_linen(a+0.021,y,0.002)])
        _loft(seam, SEAM, false)
