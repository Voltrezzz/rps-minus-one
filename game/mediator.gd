extends Node3D
## The same standing referee mirrored across the two local seat coordinates.

var actor: Node3D
var prop: Node3D
const HIP := Vector3(0,0,-1.13)
var side := 1.0
var wound: Node3D
var forearms := []
var holding: Node3D
var free_hand: Node3D
var case_prop := Node3D.new()


func build(room) -> void:
    actor = room.Occupant.new()
    add_child(actor)
    prop = room.Prop.new()
    actor.add_child(prop)
    prop.setup(room)
    var coat = room.material("2d3333")
    for leg in [-1,1]:
        room.box(actor,Vector3(.13*leg,-.39,-1.13),Vector3(.19,.84,.24),coat)
    holding = room.Rig.new()
    prop.add_child(holding)
    holding.setup(true,false)
    holding.pose = "grip"
    holding.scale = Vector3.ONE*1.27
    holding.rotation.z = -PI/2
    holding.position = Vector3(0,.012,0)-holding.basis*Vector3(0,-.030,-.073)
    holding.animate(1.0)
    add_child(case_prop)
    room.box(case_prop,Vector3.ZERO,Vector3(.48,.105,.32),room.material("282217"))
    room.box(case_prop,Vector3(0,.052,0),Vector3(.48,.013,.326),room.metal("66634f",.43))
    for x in [-.163,.163]:
        room.box(case_prop,Vector3(x,.012,.162),Vector3(.044,.027,.014),room.rim)
    room.box(case_prop,Vector3(0,-.006,.183),Vector3(.145,.031,.029),room.black)
    wound = room.wound.duplicate()
    actor.head.add_child(wound)
    free_hand = room.Rig.new()
    actor.add_child(free_hand)
    free_hand.setup(false,false)
    free_hand.scale = Vector3.ONE*1.24
    free_hand.position = Vector3(.28,-.18,-.88)
    free_hand.rotation.x = -1.4
    free_hand.animate(1.)
    for i in 2:
        forearms.append(room.drum(actor,Vector3.ZERO,.068,1.0,coat,.048))
    var fill := OmniLight3D.new()
    fill.light_color = Color("f0d5ae")
    fill.light_energy = .42
    fill.omni_range = 1.25
    fill.position = Vector3(0,.72,-.35)
    actor.add_child(fill)
    case_prop.hide()


func reset(room, seat: int) -> void:
    side = 1.0 if seat == 0 else -1.0
    actor.show()
    wound.hide()
    room.injector.hide()
    room.stream.hide()
    stance(0,0)
    room.mediator_target = wound.global_position


func stance(gaze: float, fall: float) -> void:
    # Mirror the same midpoint between the players. Table edge is at 1.18 m.
    var pivot := Vector3(side*(1.44+.16*fall),.26-.84*fall,0)
    actor.rotation = Vector3(-.22*fall,-side*PI/2,.98*fall)
    actor.position = pivot-actor.basis*HIP
    actor.head.rotation = Vector3(.10-.46*fall,gaze*(1.-fall),-.24*fall)


func arm(index: int, wrist: Vector3) -> void:
    var sign_x := -1. if index == 0 else 1.
    var shoulder := Vector3(.247*sign_x,.322,-1.044)
    var line := shoulder.direction_to(wrist)
    var bend := Vector3(.32*sign_x,-1.,-.45).slide(line).normalized()
    var elbow := shoulder.lerp(wrist,.5)+bend*sqrt(maxf(.001,.32*.32-.25*shoulder.distance_squared_to(wrist)))
    actor.fit_arm(sign_x,actor.to_global(elbow))
    var sleeve: Node3D = forearms[index]
    sleeve.position = elbow.lerp(wrist,.5)
    sleeve.quaternion = Quaternion(Vector3.UP,elbow.direction_to(wrist))
    sleeve.scale.y = elbow.distance_to(wrist)+.035


func weapon(room, target: int, lift: float, kick: float) -> void:
    var rest := Transform3D(Basis.from_euler(Vector3(-1.12,PI,0)),Vector3(-.29,.08,-.78))
    var goal := Vector3(0,.71,1.4) if target == 0 else Vector3(0,.56,-1.015)
    var aim: Transform3D = room.sight_line(Vector3(-.18,.395,-.46),actor.to_local(goal))
    prop.transform = rest.interpolate_with(aim,lift)
    prop.rotate_object_local(Vector3.RIGHT,kick*.15)
    arm(0,prop.transform*holding.position)
    arm(1,free_hand.position)


func frame_pair(room, focus: float) -> void:
    room.camera.rotation.y -= side*lerpf(.38,.76,focus)
    room.camera.rotation.x += lerpf(.069,.30,focus)


func intro(room, t: float) -> void:
    stance(side*.55*cos(t*PI/2),0)
    weapon(room,0,0,0)
    var dizzy := 1.-smoothstep(.04,1.65,t)
    frame_pair(room,0. if room.reduced else dizzy)
    if not room.reduced:
        room.camera.rotation.z = .10*dizzy
        room.lens.set_shader_parameter("pulse",.45*dizzy)
    room.lens.set_shader_parameter("awake",smoothstep(.04,1.1,t))


func during_match(room, state: Dictionary, progress: float) -> void:
    var phase: String = state.phase
    var hit: bool = state.mediatorHit
    var counter: bool = phase == "retaliate" or (phase == "impact" and state.get("shooter",0) == -1 and not hit)
    var firing: bool = counter or (state.mode == "shared" and phase in ["aim","impact","blank"])
    var target := int(state.get("shooter",-1))
    if target < 0:
        target = int(state.get("victim",-1))
    var lift := 0.
    var kick := 0.
    if firing:
        lift = smoothstep(0,.74,progress) if phase in ["aim","retaliate"] else 1.
        if phase == "blank":
            lift -= smoothstep(.17,.88,progress)
        if phase == "impact":
            kick = sin(PI*minf(1,progress*8))
    # Start reacting before the shot. Both possible outcomes have the same wind-up.
    if phase == "redirect":
        lift = .32*smoothstep(.42,1.,progress)
    elif phase == "retaliate":
        lift = lerpf(.32,1.,smoothstep(0,.73,progress))
    elif hit:
        lift = .32*(1.-smoothstep(0,.23,progress))
    var gaze := .60*sin(room.motion*1.15)
    if firing or phase == "redirect" or hit:
        gaze = .64*side*(1 if target == 0 else -1)
    var fall := smoothstep(.06,.58,progress) if hit else 0.
    stance(gaze,fall)
    if phase == "redirect":
        room.mediator_target = wound.global_position
    if hit:
        actor.head.rotation.x -= .37*sin(PI*minf(1.,progress*5.))
    weapon(room,target,lift,kick)
    wound.visible = hit
    if hit:
        room.stream.show()
        room.Detail.spray(room.spray,wound.global_position,progress*2.4)
    var focus := 0.
    if not room.reduced:
        if phase == "redirect":
            focus = smoothstep(0,.76,progress)
        elif hit or counter:
            focus = 1.
        elif firing:
            focus = lift*.55
    frame_pair(room,focus)
    if not room.reduced:
        room.camera.rotation.x -= .43*fall


func payout(room, t: float, winner: String) -> void:
    actor.visible = winner != "split"
    stance(.58*side*(1 if winner == "you" else -1),0)
    weapon(room,0,0,0)
    case_prop.show()
    var destination := Vector3(0,.057,.44 if winner == "you" else (-.44 if winner == "opponent" else 0.0))
    case_prop.position = Vector3(side*1.01,.22,0).lerp(destination,smoothstep(.12,1.54,t))
    room.camera.rotation = Vector3(-.40,-.13,0)
