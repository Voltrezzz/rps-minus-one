extends "res://chamber.gd"

var camera := Camera3D.new()
const Rig = preload("res://hand.gd")
const Prop = preload("res://revolver.gd")
var hands := []
var guns := []
var spare := Prop.new()
var diverted := false
var lift_origin := Transform3D.IDENTITY
var grip_start := 0.0
var right_grip := 0.0
const CONSEQUENCE := ["aim","redirect","retaliate","blank","impact"]
var sleeves := []
var board := Node3D.new()
var shared := false
var mediator_target := Vector3.ZERO
var redirect_origin := Transform3D.IDENTITY
var roulette := true
var dragging := false
var can_look := false
var reduced := false
var impact := 0.0
var fallen := 0.0
var bounce := OmniLight3D.new()
var story_time := 0.0
var ward: Node3D
const Ward = preload("res://ward.gd")


const Detail = preload("res://detail.gd")
var seat := preload("res://seat.gd").new()
var stream := Node3D.new()
var spray: MultiMesh
var wound := Node3D.new()
var rope := Node3D.new()
var injector := Node3D.new()
var setup_time := 0.0
var reacting := false
var scores: Array[Label3D] = []
var clock: Label3D
var quality := "high"
var motion := 0.0
var look := Vector2.ZERO
var aim := Vector2.ZERO
var lens := ShaderMaterial.new()
var intro_mix := 1.0


func prepare_ward() -> void:
    if ward == null:
        ward = Ward.new()
        add_child(ward)
        ward.build(self)


func opening_duration(with_props: bool) -> float:
    return 8.2 if with_props else 3.16


func _ready() -> void:
    camera.position = Vector3(0,0.72,1.4)
    get_viewport().size_changed.connect(frame_table)
    frame_table()
    camera.near = 0.055
    camera.far = 10
    add_child(camera)
    var film := ColorRect.new()
    film.mouse_filter = Control.MOUSE_FILTER_IGNORE
    film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    lens.shader = preload("res://lens.gdshader")
    film.material = lens
    add_child(film)
    build_chamber()
    bounce.light_color = Color("acbbba")
    bounce.omni_range = .72
    bounce.position = Vector3(-.05,.64,1.09)
    add_child(bounce)
    scoreboard()
    countdown()
    for i in 4:
        var hand := Rig.new()
        add_child(hand)
        hand.setup(i%2 == 1,i < 2)
        hand.scale = Vector3.ONE * (1.33 if i < 2 else 1.39)
        hands.append(hand)
        var sleeve := Node3D.new()
        add_child(sleeve)
        var coat := material("413932" if i < 2 else "323a3b")
        # Round the folded fabric over the seam as the elbow swings out.
        var fold := MeshInstance3D.new()
        var shape := SphereMesh.new()
        shape.radius = .081
        shape.height = .46
        shape.radial_segments = 20
        shape.rings = 10
        fold.mesh = shape
        fold.material_override = coat
        sleeve.add_child(fold)
        drum(sleeve,Vector3(0,0.51,0),0.082,0.94,coat,0.05)
        drum(sleeve,Vector3(0,0.965,0),0.049,0.135,material("a69776"),0.045)
        for j in 5:
            drum(sleeve,Vector3(0,0.82+j*.02,0),0.057-j*.0008,.024,coat)
        sleeves.append(sleeve)
    for i in 2:
        var gun := Prop.new()
        add_child(gun)
        gun.setup(self)
        guns.append(gun)
    add_child(spare)
    spare.setup(self)
    spare.hide()
    Prop.merge_parts(self)
    Prop.merge_parts(board)
    for sleeve in sleeves:
        Prop.merge_parts(sleeve)
    build_story()
    set_quality(quality)
    place_camera("menu", 0.0)


func set_quality(level: String) -> void:
    quality = level
    var high := level == "high"
    get_viewport().positional_shadow_atlas_size = 2048 if high else 1024
    lens.set_shader_parameter("grain",high)
    dust.visible = high
    dust.emitting = high
    lamp.shadow_enabled = high
    lamp.shadow_blur = 1.65 if high else 0.8


func scoreboard() -> void:
    board.position = Vector3(0.855,0.191,-0.38)
    board.rotation_degrees = Vector3(-11,-24,0)
    add_child(board)
    box(board,Vector3.ZERO,Vector3(0.48,0.343,0.108),enamel)
    box(board,Vector3(0,0,0.055),Vector3(0.445,0.312,0.01),rim)
    box(board,Vector3(0,0,0.062),Vector3(0.436,0.302,0.01),black)
    for side in [-1,1]:
        var x: float = side*0.106
        box(board,Vector3(x,-0.024,0.073),Vector3(0.192,0.209,0.022),material("252522"))
        box(board,Vector3(x,-0.025,0.089),Vector3(0.194,0.005,0.006),black)
        lettering(board,Vector3(x,0.118,0.072),"YOU" if side < 0 else "THEM",0.041,Color("e0cba7"))
        scores.append(lettering(board,Vector3(x,-0.021,0.093),"0",0.17,Color("ffe3ad"),DISPLAY))
        for y in [0.133,-0.134]:
            drum(board,Vector3(side*0.20,y,0.07),0.008,0.012,rim).rotation.x = PI/2
        box(board,Vector3(side*0.17,-0.159,-0.02),Vector3(0.084,0.06,0.2),black)
    pipe([Vector3(1.04,0.045,-0.38),Vector3(1.1,0.008,-0.48),
        Vector3(1.115,0.008,-0.75),Vector3(1.04,0.008,-0.914),Vector3(1.02,-0.55,-1.04)],0.009,cable)


func countdown() -> void:
    var unit := Node3D.new()
    unit.position = Vector3(0,0.08,0.26)
    unit.rotation_degrees.x = -26
    add_child(unit)
    box(unit,Vector3.ZERO,Vector3(0.31,0.145,0.115),iron)
    box(unit,Vector3(0,0,0.058),Vector3(0.28,0.112,0.01),rim)
    box(unit,Vector3(0,0,0.064),Vector3(0.27,0.104,0.01),material("190f0b"))
    for x in [-0.144,0.144]:
        drum(unit,Vector3(x,0,0.059),0.006,0.01,black).rotation.x = PI/2
    clock = lettering(unit,Vector3(0,0,0.07),"--.-",0.084,Color("ff9d54"))
    pipe([Vector3(0,0.035,0.24),Vector3(-0.12,0.009,0.127),Vector3(-0.405,0.009,0.08),
        Vector3(-0.64,0.009,0.087),Vector3(-0.845,0.009,0.022),Vector3(-0.88,0.009,-0.035)],0.007,cable)
    drum(self,Vector3(-0.88,0.007,-0.035),0.039,0.015,iron)
    drum(self,Vector3(-0.88,0.018,-0.035),0.022,0.023,black)


func present(screen: String, view: Dictionary, _draft: Array) -> void:
    if screen in ["play","ready","intro","online_intro"]:
        # A skipped intro must immediately land on the readable playing view.
        intro_mix = 0.0
    if screen != "play":
        aim = Vector2.ZERO
    if screen == "menu":
        intro_mix = 1.0
    var s = view.state
    if screen == "menu":
        roulette = true
        setup_time = 0
        impact = 0
        fallen = 0
    if s == null or not s.get("redirected",false):
        diverted = false
        spare.hide()
    elif s.phase == "redirect" and not diverted:
        diverted = not s.get("online",false) or s.shooter == 0
        redirect_origin = guns[int(s.shooter)].transform
        lift_origin = guns[0].transform
        grip_start = right_grip
    rope.visible = roulette and screen != "menu"
    rope.scale = Vector3.ONE
    if s == null or s.phase != "impact":
        wound.hide()
        stream.hide()
    board.visible = not roulette
    for i in 2:
        guns[i].visible = roulette and not shared
        var value: int = 0 if s == null else (s.score.you if i == 0 else s.score.opponent)
        scores[i].text = str(value)
        scores[i].pixel_size = minf(0.17,0.29 / scores[i].text.length()) / 80
    for i in 4:
        var gesture := "rest"
        if s != null and s.pairs != null:
            gesture = s.pairs[0 if i < 2 else 1][i%2]
        var conceal: bool = i < 2 and s != null and s.phase == "selecting"
        if conceal and hands[i].visible:
            # Start the next reveal below the table, never in the previous pose.
            hands[i].position = Vector3(-.32 if i == 0 else .32,.072,.97)
            hands[i].pose = "rest"
            hands[i].animate(.6)
        hands[i].visible = not conceal
        sleeves[i].visible = not conceal
        hands[i].pose = gesture
    can_look = screen == "play" and s.phase not in CONSEQUENCE
    if not can_look:
        dragging = false
        aim = Vector2.ZERO


# Preserve the horizontal sightlines on narrow windows. The HUD uses the
# same centred 1280 x 720 safe region, leaving more headroom at 4:3.
func frame_table() -> void:
    var size := get_viewport().get_visible_rect().size
    var ratio := maxf(1.0, (16.0 / 9.0) * size.y / size.x)
    camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(29.5)) * ratio))


func _input(event: InputEvent) -> void:
    if not can_look:
        return
    if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
        dragging = event.pressed and (event.button_index == MOUSE_BUTTON_RIGHT or
            not get_viewport().gui_get_hovered_control() is BaseButton)
        if not dragging:
            aim = Vector2.ZERO
    if event is InputEventMouseMotion and dragging:
        aim = (aim + event.relative * 0.002).clamp(Vector2(-0.56,-0.26),Vector2(0.56,1.09))


func place_camera(screen: String, delta: float) -> void:
    if screen == "intro":
        intro_mix = 0.0
    var menu := smoothstep(0.0,1.0,intro_mix)
    if not dragging:
        aim = Vector2.ZERO
    look = look.lerp(aim,1.0-exp(-delta*12))
    var breath := 0.0 if reduced else sin(motion*1.48)
    camera.position = Vector3(0.12*menu,0.72+0.004*breath,1.4-0.15*menu)
    camera.rotation = Vector3(deg_to_rad(-18.0 + menu*4.2) - look.y,
        0.35*menu - look.x,0)
    if screen == "intro" and not reduced:
        # Wake looking down, follow the light up to the mask, settle on the table.
        var awake := smoothstep(.18,1.86,setup_time)
        var settle := smoothstep(.48,1.0,setup_time/opening_duration(roulette))
        camera.position += Vector3(-.036,-.088,.04)*(1.0-awake)
        camera.rotation_degrees = Vector3(-34.0+24.0*awake-8.0*settle,
                4.2*(1.0-awake),-3.1*(1.0-awake))
    if not reduced:
        camera.rotation.z += impact*(0.29+0.07*sin(motion*26.0))
        camera.rotation.x -= impact*0.35


func readiness() -> float:
    var time := setup_time - (3.36 if roulette else 1.87)
    return smoothstep(0,.50,time) * (1.0-smoothstep(.77,1.26,time))


func update_table(delta: float, screen: String, view: Dictionary) -> void:
    if view.paused:
        return
    motion += delta
    var opening := screen == "intro"
    var power := smoothstep(.44,1.26,setup_time) if opening else 1.0
    lamp.light_energy = .89*power
    lens.set_shader_parameter("awake",smoothstep(.10,1.34,setup_time) if opening else 1.0)
    lens.set_shader_parameter("eyelids",not reduced)
    var phase: String = view.state.phase if screen == "play" else ""
    var t := 1.0 - float(view.remainingMs)/maxf(1.0,view.durationMs)
    var shooter: int = view.state.get("shooter",-1) if view.state != null else -1
    var online_turn: bool = phase in ["redirect","impact","retaliate"] and view.state.get("online",false) and view.state.get("redirected",false)
    var secret: bool = phase == "impact" and diverted and view.state.victim == 1 and not view.state.get("online",false)
    wound.visible = secret
    stream.visible = secret
    if phase == "impact":
        var victim: int = view.state.victim
        impact = smoothstep(0,0.45,t) if victim == 0 else 0.0
        fallen = smoothstep(0,0.55,t) if victim == 1 else 0.0
    elif screen != "complete":
        impact = 0
        fallen = 0
    lens.set_shader_parameter("trauma",impact)
    var hold_impact: bool = secret or (online_turn and view.state.mediatorHit)
    var fade := 1.0 if screen == "complete" and roulette else 0.0
    if phase == "impact":
        fade = smoothstep(.72 if hold_impact else .28,.99,t)
    lens.set_shader_parameter("fade",fade)
    place_camera(screen,delta)
    if secret and not reduced:
        var push := smoothstep(0,.41,t)
        camera.position.z -= .54*push
        camera.rotation.x += .11*push
    var ringing := phase == "blank" and shooter == 0 and not reduced
    var jolt := exp(-6.2*t)*sin(25*t) if ringing else 0.0
    camera.rotation.x += jolt*.042
    camera.rotation.z += jolt*.019
    lens.set_shader_parameter("pulse",absf(jolt))
    var viewport_size := get_viewport().get_visible_rect().size
    lens.set_shader_parameter("filament",camera.unproject_position(lamp.position)/viewport_size)
    lens.set_shader_parameter("menu",intro_mix)
    if phase in ["selecting", "withdrawing"]:
        clock.text = "%04.1f" % (ceil(view.remainingMs / 100.0) / 10.0)
        clock.modulate = Color("ff6542") if view.remainingMs <= 2500 else Color("ff9d54")
    else:
        clock.text = "--.-"
        clock.modulate = Color("ba583b")
    # Keep the seated pivot near the back of the chair during a collapse.
    var hips := Vector3(0,0,-1.13)
    occupant.rotation = Vector3(0.62*fallen,0,0.20*fallen)
    occupant.position = hips-occupant.basis*hips
    occupant.position.y += .003*sin(1.65*motion)-.085*fallen
    occupant.head.rotation = Vector3(-fallen*0.45+0.028*sin(motion*1.7), -look.x*.25+0.055*sin(motion*0.7),0.035*sin(motion))
    if secret:
        var recoil := smoothstep(0,.16,t)
        var settle := smoothstep(.18,.56,t)
        occupant.rotation = Vector3(-.43*recoil+.13*settle,.025*settle,-.13*settle)
        occupant.position = hips-occupant.basis*hips-Vector3.UP*.067*settle
        occupant.head.rotation = Vector3(-.32*recoil+.39*settle,.11*settle,-.21*settle)
        Detail.spray(spray,wound.global_position,t*view.durationMs*.001)
    if opening:
        occupant.head.rotation.x -= .28*(1.0-smoothstep(.91,2.18,setup_time))
    if phase == "resolved":
        var beat := smoothstep(.04,.41,t)*(1.0-smoothstep(.56,1.0,t))
        if reacting:
            occupant.head.rotation.z += .16*beat
            occupant.position.z += .048*beat
        else:
            occupant.head.rotation.x += {"win":-.11,"loss":.055,"draw":-.025}[view.state.result.outcome]*beat
    var counter: bool = (phase == "retaliate" or (phase == "impact" and diverted and shooter == 1)) and (view.state == null or not view.state.get("online",false))
    spare.visible = counter
    if counter:
        var reach := smoothstep(.36,.83,t) if phase == "retaliate" else 1.0
        var kick := .09*sin(PI*clampf(t*7,0,1)) if phase == "impact" else 0.0
        # Lift behind the table lip before moving the muzzle forward.
        spare.position = Vector3(-.38,-.13,-1.05).lerp(Vector3(-.21,.405,-.55),reach)
        spare.position.z -= .21*sin(PI*reach)
        spare.rotation = Vector3(.114+kick,-PI+.10,0)
        occupant.head.rotation.x += .34*sin(PI*reach)
    for i in 2:
        if online_turn and i == (shooter if shooter >= 0 else int(view.state.victim)):
            pose_redirect(i,phase,t)
        elif not shared:
            pose_gun(i,screen,phase,t,shooter)
    for i in 4:
        pose_hand(i,screen,phase,t,view.state,shooter,delta)


# The barrel runs along -Z, 80 mm above the grip. Aim the bore, not the handle.
func sight_line(origin: Vector3, target: Vector3) -> Transform3D:
    var basis := Basis.looking_at(origin.direction_to(target),Vector3.UP)
    return Transform3D(basis,origin-basis.y*.08)


func pose_redirect(i: int, phase: String, t: float) -> void:
    var near := i == 0
    var origin := Vector3(.29,.54,.80) if near else Vector3(-.23,.49,-.53)
    if mediator_target.x < 0:
        origin.x -= .25
    var sight := sight_line(origin,mediator_target)
    var turn := smoothstep(0,.78,t) if phase == "redirect" else 1.0
    var gun = guns[i]
    gun.transform = redirect_origin.interpolate_with(sight,turn)
    if phase != "redirect":
        var kick := sin(PI*minf(1,t*8))
        gun.translate_object_local(Vector3(0,.018,.056)*kick)
        gun.rotate_object_local(Vector3.RIGHT,.13*kick)


func pose_gun(i: int, screen: String, phase: String, t: float, shooter: int) -> void:
    var own := i == 0
    var gun = guns[i]
    if diverted and own and phase in ["redirect","retaliate","impact"]:
        var sight := Transform3D(Basis.from_euler(Vector3(.014,.14,0)),Vector3(.21,.433,.65))
        if phase == "redirect":
            var turn := smoothstep(.24,.82,t)
            gun.transform = lift_origin.interpolate_with(sight,turn)
            gun.position.y += .052*sin(PI*turn)
        else:
            var lower := smoothstep(.09,.9,t) if phase == "retaliate" else (1.0 if shooter == 1 else smoothstep(.19,.81,t))
            gun.transform = sight.interpolate_with(Transform3D(Basis.from_euler(Vector3(-.45,.29,.33)),Vector3(.38,.14,.87)),lower)
            if phase == "impact" and shooter == 0:
                gun.rotation.x += .14*sin(PI*minf(1,t*7))
        bounce.light_energy = .10
        return
    if diverted and not own:
        shooter = -1
    var lift := 0.0
    var set_up := screen == "intro" and roulette
    var local_time := setup_time - (1.22 if own else 1.35)
    if set_up:
        lift = 1.0-smoothstep(0.95,1.77,local_time)
    elif shooter == i:
        if phase == "aim":
            lift = smoothstep(0.3,0.82,t)
        elif phase == "blank":
            lift = 1.0-smoothstep(0.12,0.78,t)
        elif phase == "impact":
            lift = 1.0-smoothstep(0.03,0.49,t)
    if not own and phase == "redirect" and shooter == 1:
        lift = smoothstep(0.0,.85,t)
    var rest := Vector3(.64,.038,.42) if own else Vector3(-.62,.038,-.48)
    var target := Vector3(.262,.554,.91) if own else Vector3(-.382,.484,-.93)
    if set_up:
        target = Vector3(.32,.26,.62) if own else Vector3(-.35,.255,-.60)
    if own:
        bounce.light_energy = .105*lift
    gun.position = rest.lerp(target,lift) + Vector3.UP*.08*sin(PI*lift)
    var idle := Vector3(0,.81 if own else -2.32,PI/2)
    var raised := Vector3(.115,2.64 if own else -1.42,0)
    if not own and phase == "redirect":
        raised = Vector3(.06,-.75,0)
        gun.position = rest.lerp(Vector3(-.34,.39,-.59),lift)
    if set_up:
        raised = Vector3(.39,.62 if own else -2.52,0)
    gun.quaternion = Quaternion.from_euler(idle).slerp(Quaternion.from_euler(raised),lift)
    gun.wheel.rotation.z = 4*TAU*smoothstep(0.05,1.0,local_time) if set_up else 0.0


func pose_hand(i: int, screen: String, phase: String, t: float, state, shooter: int, delta: float) -> void:
    if not hands[i].visible:
        return
    var own := i < 2
    var actor := 0 if own else 1
    var side := -1.0 if i in [0,3] else 1.0
    var hand = hands[i]
    var hidden := state == null or (not own and state.pairs == null)
    var travel := 0.0
    if state != null and state.result != null and state.result.withdrawn[actor] == ["left","right"][i%2]:
        travel = smoothstep(0,1,t) if phase == "final_reveal" else 1.0
    var home := Vector3(side*.30,.204,.675) if own else Vector3(side*.325,.173,-.54)
    var idle := Vector3(side*.34,.115,.77) if own else Vector3(side*.319,.094,-.59)
    if hidden or phase in CONSEQUENCE:
        home = idle
    elif own:
        home += Vector3(side*.09,-.12,.33)*travel
    else:
        home += Vector3(side*.022,-.08,-.26)*travel
    var rot := Vector3(0.43 if own else 0.95, side*.23 if own else PI-side*.18, -side*.24)
    if hidden or phase in CONSEQUENCE:
        rot.x = .02
    elif own and hand.pose == "rock":
        rot.z = side*.40
    if not reduced:
        home.y += .004*sin(1.8*motion+i)
    var elbow := Vector3(side*.41,.075,1.20) if own else occupant.transform * Vector3(side*.394,.083,-.87)
    var grab := 0.0
    var using_spare: bool = not own and diverted and state != null and not state.get("online",false) and (phase == "retaliate" or (phase == "impact" and shooter == 1))
    if i%2 == 1 and roulette and not shared:
        if screen == "intro":
            grab = 1.0-smoothstep(1.76,2.18,setup_time-(1.22 if own else 1.35))
        elif state != null and state.get("online",false) and state.get("redirected",false) and actor == (shooter if shooter >= 0 else state.victim):
            grab = 1.0
        elif diverted and own and phase in ["redirect","retaliate","impact"]:
            grab = lerpf(grip_start,1.0,smoothstep(0,.24,t)) if phase == "redirect" else 1.0
        elif using_spare:
            var reach := smoothstep(.08,.34,t) if phase == "retaliate" else 1.0
            home = home.lerp(Vector3(-.39,-.10,-1.04),reach)
            home.z -= .15*sin(PI*reach)
            home.y += .11*sin(PI*reach)
            grab = smoothstep(.23,.36,t) if phase == "retaliate" else 1.0
        elif actor == shooter:
            if phase in ["aim","redirect"]:
                grab = smoothstep(0.0,.29,t)
            elif phase == "blank":
                grab = 1.0-smoothstep(.79,1.0,t)
            elif phase == "impact":
                grab = 1.0-smoothstep(.5,.8,t)
    if screen == "intro" and not own:
        # Both hands show the same uncommitted, relaxed posture.
        var rise := readiness()
        home += Vector3(side*.035,.17,.062)*rise
        rot.x += .91*rise
        rot.z -= side*.29*rise
    if i == 1:
        right_grip = grab
    var rotation := Quaternion.from_euler(rot)
    if grab > 0:
        var gun = spare if using_spare else guns[actor]
        # Move the elbow as the prop rises. Align the wrist with the forearm,
        # keeping roll about the forearm axis independent of barrel yaw.
        var height := smoothstep(.04,.49,gun.position.y)
        var raised_elbow := Vector3(.52,.18,1.08) if own else Vector3(-.54,.18,-.67)
        if diverted:
            var turn := smoothstep(.24,.82,t) if phase == "redirect" else 1.0
            raised_elbow = raised_elbow.lerp(Vector3(.42,.20,1.05),turn) if own else Vector3(-.38,.145,-.85)
        if using_spare:
            elbow = Vector3(-.54,.075,-1.19)
        elbow = elbow.lerp(raised_elbow,height*grab)
        # Pin the cavity inside the curled fingers to the handle as it turns.
        # A barrel-relative wrist offset separates them when the muzzle turns inward.
        var center: Vector3 = gun.position + gun.basis*Vector3(0,.012,0)
        if not own and not using_spare:
            elbow = solve_elbow(center,side,.413)
        var forward := elbow.direction_to(center)
        # Keep the forearm near its resting length as the grip passes the elbow.
        var span := clampf(elbow.distance_to(center),.36,.48)
        elbow = elbow.lerp(center-forward*span,grab)
        # Project a lateral reference onto the palm plane. Unlike world up it
        # remains stable when the barrel rises beside the player's head.
        var normal := Vector3.RIGHT if own else Vector3.LEFT
        if not own:
            # Keep the knuckle row oriented along the prop while it rolls upright.
            var rail: Vector3 = gun.basis.y.slide(forward)
            if rail.length_squared() > .08:
                var knuckles := forward.cross(rail.normalized())
                if knuckles.dot(normal) < 0:
                    knuckles = -knuckles
                normal = normal.lerp(knuckles,.58*height)
        var palm := Basis.looking_at(forward,normal) * Basis(Vector3.FORWARD,-.15)
        var wrist: Vector3 = center - palm*(hand.scale*Vector3(0,-.030,-.073))
        rotation = rotation.slerp(palm.get_rotation_quaternion(),grab)
        home = home.lerp(wrist,grab)
        hand.pose = "grip"
    elif screen == "intro" or phase in CONSEQUENCE:
        hand.pose = "rest"
    var rate := 1.0 if grab == 1.0 or screen == "menu" or delta == 0 else 1.0-exp(-delta*18)
    hand.position = hand.position.lerp(home,rate)
    hand.quaternion = hand.quaternion.slerp(rotation,rate)
    hand.animate(delta)
    if not own and not using_spare and grab < 1:
        elbow = solve_elbow(hand.position,side,.316).lerp(elbow,grab)
    fit_sleeve(i,elbow)


# Intersection of the shoulder and wrist reach spheres. The outward pole
# chooses a consistent bend plane instead of flipping at a straight arm.
func solve_elbow(goal: Vector3, side: float, lower: float) -> Vector3:
    var shoulder := occupant.transform * Vector3(.247*side,.322,-1.044)
    var axis := shoulder.direction_to(goal)
    var distance := maxf(.001,shoulder.distance_to(goal))
    var along := (.342*.342 - lower*lower + distance*distance)/(2.0*distance)
    var radius := sqrt(maxf(0,.342*.342-along*along))
    var outward := occupant.basis * Vector3(side*.78,-.8,.21)
    var pole := outward.slide(axis).normalized()
    var joint := shoulder + along*axis + radius*pole
    joint.y = maxf(.078,joint.y)
    return joint


func fit_sleeve(i: int, elbow: Vector3) -> void:
    var hand = hands[i]
    if i >= 2:
        occupant.fit_arm(1.0 if i == 2 else -1.0,elbow)
    var distance := elbow.distance_to(hand.position)
    var sleeve = sleeves[i]
    sleeve.quaternion = Quaternion(Vector3.UP,elbow.direction_to(hand.position))
    sleeve.scale = Vector3(1,distance,1)
    sleeve.position = elbow


func build_story() -> void:
    add_child(rope)
    add_child(injector)
    add_child(seat)
    seat.build(self,rope)
    occupant.head.add_child(wound)
    wound.position = occupant._linen(.41,.039,.006)-occupant.head.position
    var stain := material("940910")
    stain.roughness = .23
    Ward.oval(wound,Vector3.ZERO,Vector3(.026,.023,.011),stain)
    Ward.oval(wound,Vector3(0,0,.01),Vector3(.014,.014,.006),black)
    for i in 12:
        var a := TAU*i/12.
        Ward.oval(wound,Vector3(.027*cos(a),.023*sin(a),-.001),Vector3(.003,.009+.005*sin(3*a),.004),stain).rotation.z = a-PI/2
    for j in 3:
        var path := []
        for i in 12:
            var point: Vector3 = occupant._linen(.32+.09*j+.027*sin(i),.035-.011*i,.007)
            path.append(point-occupant.head.position-wound.position)
        Detail.tube(wound,path,.006,.002,stain)
    Prop.merge_parts(wound)
    wound.hide()
    add_child(stream)
    spray = Detail.droplets(stream,84,Color("c01412"))
    stream.hide()
    var glass := metal("a7b9ac",.25)
    drum(injector,Vector3(0,.111,0),.016,.117,glass)
    drum(injector,Vector3(0,.023,0),.0018,.057,rim)
    drum(injector,Vector3(0,.052,0),.008,.018,iron)
    for i in 7:
        drum(injector,Vector3(0,.07+i*.009,0),.0165,.002,black)
    drum(injector,Vector3(0,.166,0),.029,.007,rim)
    drum(injector,Vector3(0,.19,0),.006,.045,iron)
    drum(injector,Vector3(0,.215,0),.018,.008,rim)
    Prop.merge_parts(injector)
    end_story()


func end_story() -> void:
    if ward:
        ward.hide()
    occupant.head.rotation = Vector3.ZERO
    lens.set_shader_parameter("trauma",0.)
    lens.set_shader_parameter("pulse",0.)
    bounce.position = Vector3(-.05,.64,1.09)
    bounce.omni_range = .72
    bounce.light_energy = 0
    injector.hide()
    rope.hide()
    rope.scale = Vector3.ONE
    occupant.transform = Transform3D.IDENTITY
    lens.set_shader_parameter("awake",1.0)
    lens.set_shader_parameter("fade",0.0)
    lamp.light_energy = .89


func story_frame(delta: float) -> void:
    var t := maxf(0,story_time)
    var black := smoothstep(4.6,5.86,t)
    var awake := smoothstep(.05,1.45,t)*(1.0-black)
    lens.set_shader_parameter("awake",awake)
    lens.set_shader_parameter("eyelids",not reduced)
    lens.set_shader_parameter("menu",0.0)
    lens.set_shader_parameter("trauma",0.0)
    camera.position = Vector3(0,.71,1.40)
    var glance := 1.-smoothstep(1.62,2.97,t) if not reduced else 0.
    var bow := 0.0 if reduced else .12*cos(t*1.5)+.20*black
    camera.rotation = Vector3(lerpf(-.51-bow,-1.23,glance),lerpf(-.73,-.30,glance),bow*.18)
    lens.set_shader_parameter("filament",Vector2(-1,-1))
    lamp.light_energy = .65
    bounce.position = Vector3(.45,.52,.88)
    bounce.omni_range = 1.12
    bounce.light_energy = .38
    for gun in guns:
        gun.hide()
    var pivot := Vector3(0,0,-1.13)
    occupant.rotation = Vector3(.41+.055*sin(t*2),-1.15,0)
    occupant.position = Vector3(1.08-.16*glance,.08,.31+.55*glance)-occupant.basis*pivot
    occupant.head.rotation = Vector3(.32,0,0)
    var tug := smoothstep(1.15,2.65,t)
    rope.show()
    rope.scale = Vector3.ONE*lerpf(1.08,1.0,tug)
    var pierce := smoothstep(3.2,4.42,t)
    injector.visible = t >= 2.95
    # Approach from outside the coat, above the rope, never through the sternum.
    injector.position = Vector3(.45,.284,.506).lerp(Vector3(.32,.19,.766),pierce)
    injector.position.y += .025*sin(PI*pierce)
    injector.rotation.z = -.51
    for i in 4:
        var hand = hands[i]
        var elbow := Vector3(-.39 if i == 0 else .39,.14,1.2)
        var wrist := Vector3(-.32 if i == 0 else .34,.126,.742)
        if i >= 2:
            var knot := rope.position+Vector3(.22+.023*tug,.036,-.195 if i==2 else -.278)
            var brace := Vector3(.48,.177,.93 if i==2 else .69)
            var center := brace.lerp(knot,glance)
            if i == 3:
                var lift := smoothstep(2.35,2.95,t)
                center = center.lerp(injector.position+injector.basis*Vector3(0,.114,0),lift)
            stage_hand(i,center,occupant.basis.x*(1.0 if i == 2 else -1.0),delta)
            continue
        hand.pose = "rest"
        hand.position = wrist
        hand.quaternion = Quaternion(Vector3.FORWARD,elbow.direction_to(wrist))
        hand.animate(delta)
        fit_sleeve(i,elbow)


func stage_hand(i: int, center: Vector3, outside: Vector3, delta: float) -> void:
    var hand = hands[i]
    var side := 1.0 if i == 2 else -1.0
    var elbow := solve_elbow(center,side,.418)
    var forward := elbow.direction_to(center)
    var palm := Basis.looking_at(forward,outside) * Basis(Vector3.FORWARD,-.14*side)
    hand.pose = "grip"
    hand.position = center - palm*(hand.scale*Vector3(0,-.030,-.073))
    hand.quaternion = palm.get_rotation_quaternion()
    hand.animate(delta)
    fit_sleeve(i,elbow)
