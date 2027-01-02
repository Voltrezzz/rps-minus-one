extends Node3D
## Generic WebXR's 25 joints are siblings. Compose the knuckle transforms
## explicitly in wrist space so a bent joint carries every joint beyond it.
const LEFT = preload("res://art/left.glb")
const RIGHT = preload("res://art/right.glb")
const DIGITS := ["index", "middle", "ring", "pinky"]
const JOINTS := ["phalanx-proximal", "phalanx-intermediate", "phalanx-distal", "tip"]
var skeleton: Skeleton3D
var basis_change: Basis
var side: float
var chains := []
var pose := "rest"
var curls := PackedFloat32Array([0.38,0.44,0.5,0.58])
var thumb := 0.4
var spread := 0.0


func setup(right: bool, own: bool) -> void:
    side = 1.0 if right else -1.0
    var model = (RIGHT if right else LEFT).instantiate()
    add_child(model)
    skeleton = model.find_children("*","Skeleton3D",true,false)[0]
    basis_change = Basis(Vector3.UP*side,Vector3.BACK,Vector3.RIGHT*side)
    var wrist := skeleton.get_bone_rest(skeleton.find_bone("wrist")).origin
    model.transform = Transform3D(basis_change,-(basis_change*wrist))
    var leather := StandardMaterial3D.new()
    leather.albedo_color = Color("c29274") if own else Color("775345")
    leather.roughness = 0.62
    leather.metallic_specular = 0.32
    leather.normal_enabled = true
    leather.normal_texture = preload("res://art/cell_normal.png")
    leather.normal_scale = 0.11
    leather.emission_enabled = true
    leather.emission = Color("462b21") if own else Color("271611")
    leather.emission_energy_multiplier = 0.36
    model.find_children("*","MeshInstance3D",true,false)[0].material_override = leather
    for digit in DIGITS:
        var chain := []
        for joint in JOINTS:
            chain.append(skeleton.find_bone(digit+"-finger-"+joint))
        chains.append(chain)
    var thumb_chain := []
    for joint in ["metacarpal","phalanx-proximal","phalanx-distal","tip"]:
        thumb_chain.append(skeleton.find_bone("thumb-"+joint))
    chains.append(thumb_chain)


func bend(chain: Array, rotations: Array) -> void:
    var transform := Transform3D.IDENTITY
    for j in chain.size():
        var bone: int = chain[j]
        var rest := skeleton.get_bone_rest(bone)
        if j < rotations.size():
            var twist: Basis = basis_change.transposed()*rotations[j]*basis_change
            transform *= Transform3D(twist,rest.origin-twist*rest.origin)
        var moved := transform * rest
        skeleton.set_bone_pose_position(bone,moved.origin)
        skeleton.set_bone_pose_rotation(bone,moved.basis.orthonormalized().get_rotation_quaternion())


var last_pose := ""
var settling := 0.0


func animate(delta: float) -> void:
    if pose != last_pose:
        last_pose = pose
        settling = .55
    elif settling <= 0:
        return
    settling -= delta
    var weight := 1.0-exp(-delta*15.0)
    spread = lerpf(spread,1.0 if pose == "scissors" else 0.0,weight)
    var folded := pose in ["scissors","rock","grip"]
    for i in 4:
        var target := 0.30+0.065*i
        if pose == "paper" or (pose == "scissors" and i < 2):
            target = 0.0
        elif folded:
            # Leave the index forward of the other fingers around a grip.
            target = [0.73,0.80,0.84,0.87][i] if pose == "grip" else .95+.013*i
        var speed := (13.0+i*1.8) if target > curls[i] else (19.0-i*1.6)
        curls[i] = lerpf(curls[i],target,1.0-exp(-delta*speed))
        var curl := curls[i]
        var fan: float = side * ([0.035,0.0,-0.06,-0.1][i] + spread*[0.21,-0.17,0,0][i])
        bend(chains[i],[Basis(Vector3.UP,fan)*Basis(Vector3.RIGHT,-1.43*curl),
            Basis(Vector3.RIGHT,-1.72*curl),Basis(Vector3.RIGHT,-1.04*curl)])
    var thumb_target := .72 if pose == "grip" else (0.0 if pose == "paper" else (1.0 if folded else .4))
    thumb = lerpf(thumb,thumb_target,1.0-exp(-delta*12))
    bend(chains[4],[Basis(Vector3.UP,-side*0.52*thumb)*Basis(Vector3.RIGHT,-0.12*thumb),
        Basis(Vector3.UP,-side*0.60*thumb), Basis(Vector3.UP,-side*0.42*thumb)])
