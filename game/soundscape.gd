extends Node
## One camera listener, independent mono sources in room coordinates. A cue
## can be armed only by entering a public phase, never by an uncommitted move.
const LEAD := 3.8
const CUES := {
    "approach": preload("res://sound/approach.wav"),
    "swish": preload("res://sound/swish.wav"),
    "thanks": preload("res://sound/thanks.wav"),
    "dreams": preload("res://sound/dreams.wav"),

    "mediator": preload("res://sound/mediator.wav"),
    "win": preload("res://sound/win.wav"),
    "lose": preload("res://sound/lose.wav"),
    "heartbeat": preload("res://sound/heartbeat.wav"),
    "spin": preload("res://sound/spin.wav"),
    "aim": preload("res://sound/lift.wav"),
    "blank": preload("res://sound/hammer.wav"),
    "impact": preload("res://sound/report.wav"),
    "relay": preload("res://sound/relay.wav"),
    "cloth": preload("res://sound/cloth.wav"),
    "chair": preload("res://sound/chair.wav"),
    "wood": preload("res://sound/wood.wav"),
    "fingers": preload("res://sound/fingers.wav"),
    "counter": preload("res://sound/counter.wav"),
    "draw": preload("res://sound/draw.wav")
}
const LOOPS := {
    "ballast": preload("res://sound/ballast.wav"),
    "pipes": preload("res://sound/pipes.wav"),
    "breath": preload("res://sound/breath.wav")
}
const LAMP := Vector3(0,.875,-.11)
const CHAIR := Vector3(0,.12,-1.34)
const NEAR := Vector3(.52,.14,.52)
const FAR := Vector3(-.52,.14,-.55)
const CLOCK := Vector3(0,.08,.26)
const BOARD := Vector3(.855,.191,-.38)
var music := AudioStreamPlayer.new()
var sources := {}
var gains := {}
var music_level := 0.0
var effects_level := 0.0
var bed := 1.0
var phase := "menu"
var frozen := false
var output := false
var elapsed := 0.0
var agenda := []
var cursor := 0


func _ready() -> void:
    output = AudioServer.get_driver_name() != "Dummy" or OS.has_feature("movie")
    add_child(music)
    music.stream = preload("res://sound/undertone.wav")
    music.volume_db = -80
    if output:
        music.play()
    for key in ["ballast","pipes","breath","near","far","prop","table","chair","finger","voice"]:
        var source := AudioStreamPlayer3D.new()
        source.name = key
        source.unit_size = 1.45
        source.max_db = 0
        source.volume_db = -80
        add_child(source)
        sources[key] = source
        gains[key] = 0.0
    start_voice("ballast",LOOPS.ballast,LAMP,.32,1)
    start_voice("pipes",LOOPS.pipes,Vector3(-2.35,.59,-.93),.68,1)
    start_voice("breath",LOOPS.breath,Vector3(.08,.54,-1.06),.43,1)


func start_voice(key: String, stream: AudioStream, at: Vector3, gain: float, pitch: float) -> void:
    var voice: AudioStreamPlayer3D = sources[key]
    voice.position = at
    voice.stream = stream
    voice.pitch_scale = pitch
    gains[key] = gain
    mix_voice(key)
    if output and (effects_level > 0 or LOOPS.has(key)):
        voice.play()
        voice.stream_paused = frozen or effects_level == 0


func mix_voice(key: String) -> void:
    var amount: float = gains[key] * effects_level
    if LOOPS.has(key):
        amount *= bed
    sources[key].volume_db = linear_to_db(amount) if amount > 0 else -80.0


func adjust(profile) -> void:
    music_level = profile.music*.01
    effects_level = profile.effects*.01
    if effects_level == 0:
        for key in sources:
            if not LOOPS.has(key):
                sources[key].stop()
    apply_pause()
    mix_levels()


func mix_levels() -> void:
    var gain := music_level*bed
    music.volume_db = linear_to_db(gain) if gain > 0 else -80.0
    for key in sources:
        mix_voice(key)


func freeze(value: bool) -> void:
    if frozen == value:
        return
    frozen = value
    apply_pause()


func apply_pause() -> void:
    music.stream_paused = frozen or music_level == 0
    for voice in sources.values():
        voice.stream_paused = frozen or effects_level == 0


func finger(right: bool) -> void:
    start_voice("finger",CUES.fingers,Vector3(.31 if right else -.31,.18,.72),.48,1.08 if right else .94)


func schedule(at: float, voice: String, sound: String, where: Vector3, gain: float, pitch := 1.0) -> void:
    agenda.append([at,voice,sound,where,gain,pitch])


func enter(stage: String, state = null, roulette := false, reaction := false) -> void:
    # Ordered offsets expire with the phase. Skip, discard and replay cannot
    # leave a timer behind to play an old sound over the next decision.
    var intro_ended := phase in ["story","intro","ending","online_intro"]
    phase = stage
    elapsed = 0
    cursor = 0
    agenda.clear()
    if intro_ended or stage in ["menu","intro","complete","ending"]:
        for key in sources:
            if not LOOPS.has(key):
                sources[key].stop()
    match stage:
        "online_intro":
            var side := Vector3(.7,.45,-.3)
            schedule(.47,"chair","cloth",side,.76,.84)
            schedule(1.41,"table","fingers",side,.71,.86)
            schedule(3.0,"chair","cloth",side,.65,.70)
            schedule(4.01,"table","fingers",side,.71,.90)
            schedule(5.06,"voice","mediator",side,.95)
        "ending":
            var bedside := Vector3(9,.69,-.53)
            schedule(.51,"chair","chair",bedside,.44,.71)
            schedule(1.8,"voice","thanks",bedside,1.)
            schedule(5.54,"voice","dreams",bedside,1.)
            schedule(7.36,"prop","relay",bedside,.52,1.1)
            schedule(9.03,"near","swish",Vector3(9,.2,-.17),.92)
        "story":
            bed = 0
            mix_levels()
            schedule(0,"table","approach",Vector3(0,.35,.64),.93)
            schedule(LEAD+.3,"chair","chair",NEAR,.64,.76)
            schedule(LEAD+1.1,"near","cloth",NEAR,.83,.64)
            schedule(LEAD+2.23,"near","cloth",NEAR,.82,.71)
            schedule(LEAD+3.48,"table","relay",NEAR,.45,.79)
            schedule(LEAD+4.38,"near","fingers",NEAR,.53,.72)
        "intro":
            bed = 0
            mix_levels()
            schedule(.44,"table","relay",LAMP,.74)
            schedule(.77,"chair","chair",CHAIR,.69)
            if roulette:
                schedule(1.27,"near","spin",NEAR,.55)
                schedule(1.30,"voice","win",CHAIR,1.0)
                schedule(1.46,"far","spin",FAR,.68,.90)
                schedule(2.91,"near","wood",NEAR,.68,.86)
                schedule(3.04,"far","wood",FAR,.78,.79)
            schedule(3.47 if roulette else 1.98,"far","cloth",FAR,.8)
            if roulette:
                schedule(4.92,"voice","lose",CHAIR,1.0)
        "revealing":
            schedule(.23,"far","cloth",FAR,.71)
        "final_reveal":
            schedule(.06,"near","cloth",NEAR,.46,.89)
            schedule(.36,"far","wood",FAR,.38)
        "resolved":
            if state.result.outcome == "draw":
                schedule(0,"table","draw",CLOCK,.64)
                if state.get("drawStreak",0) == 3:
                    if state.removed[0]:
                        schedule(.38,"near","counter",NEAR,.85)
                    if state.removed[1]:
                        schedule(.76,"far","counter",FAR,.85)
            elif state.mode == "roulette":
                schedule(0,"table","wood",CLOCK,.62,.77)
            else:
                schedule(0,"table","counter",BOARD,.93)
            if reaction:
                schedule(.19,"chair","chair",CHAIR,.48,.9)
        "redirect":
            schedule(0,"near","cloth",NEAR,.7)
        "retaliate":
            schedule(0,"prop","blank",NEAR,.84)
            schedule(.32,"chair","chair",CHAIR,.86,.82)
            schedule(.76,"far","cloth",FAR,.9)
            schedule(1.26,"prop","aim",FAR,.85)
        "complete":
            if state != null and state.get("redirected",false) and state.winner == "you":
                schedule(.25,"table","relay",CHAIR,.9,.65)
                schedule(.74,"chair","chair",CHAIR,.72,.68)
        "aim","blank","impact":
            var where := NEAR if state.shooter == 0 else FAR
            schedule(0,"prop",stage,where,.84 if stage != "impact" else .68)
            if stage == "blank":
                if state.shooter == 0:
                    schedule(.14,"near","heartbeat",NEAR,1.0)
                schedule(1.12,"table","wood",where,.63,.86)
        "transition":
            schedule(.04,"near","wood",Vector3(-.28,.09,.72),.33)
    advance(0)


func advance(delta: float, phase_time := -1.0) -> void:
    if frozen:
        return
    elapsed = phase_time if phase_time >= 0 else elapsed+delta
    while cursor < agenda.size() and elapsed >= agenda[cursor][0]:
        var event: Array = agenda[cursor]
        start_voice(event[1],CUES[event[2]],event[3],event[4],event[5])
        cursor += 1
    var hush := (phase == "story" and elapsed < LEAD) or phase in ["aim","redirect","retaliate","impact","revealing","final_reveal"] or (phase == "intro" and elapsed < .44)
    var next := move_toward(bed,0.0 if hush else 1.0,delta*(6 if hush else 1.15))
    if next != bed:
        bed = next
        mix_levels()
