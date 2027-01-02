extends RefCounted
## Local, versioned preferences. Never save a seed or an unfinished match.
const PATH := "user://table-v1.cfg"
const LEVELS := ["easy","medium","hard","expert"]
var difficulty := "medium"
var best := 0
var music := 50
var effects := 70
var graphics := "high"
var reduced := false
var subtitles := true
var skip_story := false
var scale_percent := 0 if OS.has_feature("web") else 100


func read() -> void:
    var cfg := ConfigFile.new()
    if not FileAccess.file_exists(PATH) or cfg.load(PATH) != OK or cfg.get_value("table","version",-1) != 1:
        return
    for key in ["difficulty","best","music","effects","graphics","reduced","subtitles","skip_story","scale_percent"]:
        var value = cfg.get_value("table",key,get(key))
        if typeof(value) != typeof(get(key)):
            continue
        if key == "scale_percent" and value not in [0,65,80,100]:
            continue
        if key == "difficulty" and value not in LEVELS:
            continue
        if key == "graphics" and value not in ["low","high"]:
            continue
        if value is int and (value < 0 or value > (6 if key == "best" else 100)):
            continue
        set(key,value)


func save() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("table","version",1)
    for key in ["difficulty","best","music","effects","graphics","reduced","subtitles","skip_story","scale_percent"]:
        cfg.set_value("table",key,get(key))
    if cfg.save(PATH+".tmp") != OK or DirAccess.rename_absolute(PATH+".tmp",PATH) != OK:
        push_warning("Unable to save preferences")
