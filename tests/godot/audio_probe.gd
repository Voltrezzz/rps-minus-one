extends SceneTree
## Use Godot movie mode to record its actual stereo mix through the Dummy
## backend. No game timers, desktop audio or player data are used in this test.
var sound
var settings = preload("res://profile.gd").new()
var tick := 0


func _initialize() -> void:
    var ear := Camera3D.new()
    ear.position = Vector3(0,.72,1.40)
    ear.rotation_degrees.x = -18
    root.add_child(ear)
    sound = preload("res://soundscape.gd").new()
    root.add_child(sound)
    settings.music = 0
    settings.effects = 100



func _process(delta: float) -> bool:
    tick += 1
    match tick:
        1:
            print("MIX_OUTPUT ",sound.output)
            sound.adjust(settings)
        15:
            sound.enter("aim",{"shooter":0})
        27:
            sound.finger(false)
        43:
            sound.finger(true)
        60:
            settings.effects = 0
            sound.adjust(settings)
            sound.enter("resolved",{"mode":"quick","result":{"outcome":"win"}})
        80:
            settings.music = 100
            sound.adjust(settings)
        108:
            sound.freeze(true)
        117:
            sound.freeze(false)
            sound.music.stop()
            for source in sound.sources.values():
                source.stop()
    sound.advance(delta)
    return tick >= 124
