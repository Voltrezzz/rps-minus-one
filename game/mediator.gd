extends Node3D
## Side of the table seen from each player's local seat.

var actor: Node3D
var prop: Node3D
var reaching: Node3D
var sleeve: Node3D
var case_prop := Node3D.new()


func build(room) -> void:
    actor = room.Occupant.new()
    add_child(actor)
    prop = room.Prop.new()
    actor.add_child(prop)
    prop.setup(room)
    prop.position = Vector3(-.39,.122,-.87)
    prop.rotation = Vector3(-1.14,0,.10)
    var coat = room.material("2d3333")
    for side in [-1,1]:
        room.box(actor,Vector3(.13*side,-.39,-1.13),Vector3(.19,.84,.24),coat)
    var holding = room.Rig.new()
    prop.add_child(holding)
    holding.setup(true,false)
    holding.pose = "grip"
    holding.scale = Vector3.ONE*1.27
    holding.position = Vector3(0,-.075,.056)
    holding.animate(1.0)
    add_child(case_prop)
    room.box(case_prop,Vector3.ZERO,Vector3(.48,.105,.32),room.material("282217"))
    room.box(case_prop,Vector3(0,.052,0),Vector3(.48,.013,.326),room.metal("66634f",.43))
    for x in [-.163,.163]:
        room.box(case_prop,Vector3(x,.012,.162),Vector3(.044,.027,.014),room.rim)
    room.box(case_prop,Vector3(0,-.006,.183),Vector3(.145,.031,.029),room.black)
    reaching = room.Rig.new()
    add_child(reaching)
    reaching.setup(false,false)
    reaching.scale = Vector3.ONE*1.24
    reaching.pose = "grip"
    reaching.hide()
    sleeve = room.drum(self,Vector3.ZERO,.062,1.0,coat,.046)
    sleeve.hide()
    case_prop.hide()


func position_actor(near_side: bool, lean: float, recoil: float) -> void:
    var pivot := Vector3(0,0,-1.13)
    actor.rotation = Vector3(.12*lean, -1.0 if near_side else -1.7, -.19*lean-.5*recoil)
    var place := Vector3(.91,.27,.62 if near_side else -.77)
    actor.position = place-actor.basis*pivot
    actor.head.rotation = Vector3(.05+.23*lean,0,.18*recoil)


func intro(room, t: float, seat_index: int) -> void:
    var first := t < 2.6
    var near_side := (0 if first else 1) == seat_index
    var local_time := t if first else t-2.6
    var contact := smoothstep(.4,1.4,local_time)*(1.0-smoothstep(1.62,2.45,local_time))
    if t >= 5.0:
        near_side = false
        contact = 0.0
    position_actor(near_side,contact,0)
    prop.rotation.x = -1.14
    var dizzy := contact if near_side else 0.0
    room.camera.rotation = Vector3(-.15-.17*dizzy,-.20,-.16*dizzy) if not room.reduced else Vector3(-.15,-.20,0)
    room.lens.set_shader_parameter("awake",1.0-.54*dizzy)
    room.lens.set_shader_parameter("pulse",.32*dizzy if not room.reduced else 0.0)
    room.occupant.head.rotation.x = .35*contact if not near_side else 0.0
    room.injector.visible = t >= .3 and t < 4.95
    room.injector.position = Vector3(.84,.53,.62 if near_side else -.75).lerp(
        Vector3(.38,.46,.86 if near_side else -.89),contact)
    room.injector.rotation = Vector3(.52,0,.98)
    reaching.visible = room.injector.visible
    sleeve.visible = reaching.visible
    if reaching.visible:
        var palm: Vector3 = room.injector.transform * Vector3(0,.114,0)
        var shoulder: Vector3 = actor.transform * Vector3(.247,.322,-1.044)
        var forearm := shoulder.lerp(palm,.52)+Vector3(.09,-.04,-.04)
        var wrist_basis := Basis.looking_at(forearm.direction_to(palm),Vector3.UP)
        reaching.quaternion = wrist_basis.get_rotation_quaternion()
        reaching.position = palm - wrist_basis*(reaching.scale*Vector3(0,-.030,-.073))
        reaching.animate(.15)
        var upper_end: Vector3 = reaching.position
        sleeve.position = (forearm+upper_end)*.5
        sleeve.quaternion = Quaternion(Vector3.UP,forearm.direction_to(upper_end))
        sleeve.scale.y = forearm.distance_to(upper_end)
        actor.fit_arm(1.0,forearm)


func during_match(room, state: Dictionary, progress: float) -> void:
    reaching.hide()
    sleeve.hide()
    var hit: bool = state.mediatorHit
    var returns_fire: bool = state.phase == "retaliate" or (state.phase == "impact" and state.shooter == -1 and not hit)
    position_actor(false,.24 if returns_fire else 0.0,smoothstep(0.0,.40,progress) if hit else 0.0)
    prop.rotation.x = lerpf(-1.14,.11,smoothstep(.2,.8,progress)) if state.phase == "retaliate" else (.11 if returns_fire else -1.14)
    if returns_fire or hit:
        room.spare.hide()
        if not room.reduced:
            room.camera.rotation.y -= .37*smoothstep(0,.32,progress)


func payout(room, t: float, winner: String) -> void:
    actor.visible = winner != "split"
    position_actor(winner == "you",.55,0)
    case_prop.show()
    var destination := Vector3(0,.057,.44 if winner == "you" else (-.44 if winner == "opponent" else 0.0))
    case_prop.position = Vector3(.87,.22,destination.z).lerp(destination,smoothstep(.12,1.54,t))
    room.camera.rotation = Vector3(-.40,-.13,0)
