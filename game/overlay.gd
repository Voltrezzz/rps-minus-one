extends Control

signal action(id: String)
const DISPLAY = preload("res://fonts/Anton-Regular.ttf")
const TYPE = preload("res://fonts/IBMPlexMono-Medium.ttf")
const BONE := Color("eee4cd")
const INK := Color("141310")
const RED := Color("ea5937")
const MUTED := Color("c1b59c")
const GESTURES := ["ROCK", "PAPER", "SCISSORS"]
const HORROR = preload("res://fonts/DejaVuSerif.ttf")
const LOBBY_LEFT := 80
const LOBBY_WIDTH := 352
const LOBBY_MODES := {"roulette":"Normal","standard":"Classic","quick":"Quick","shared":"Shared"}

const GestureButton = preload("res://gesture_button.gd")
var chambers := []
var controls := {}
var screen := ""
var threat: Label
var warning: Label
var prompt: Label
var subtitle: Label


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    get_viewport().size_changed.connect(layout)
    layout()


func layout() -> void:
    position = (get_viewport_rect().size - size) * 0.5
    if controls.has("start"):
        controls.start.position = -position
        controls.start.size = get_viewport_rect().size
    queue_redraw()


func _draw() -> void:
    var area := Rect2(-position, get_viewport_rect().size)
    if screen == "menu":
        draw_rect(area, Color(0.01, 0.015, 0.011, 0.09))
        draw_rect(Rect2(79, 270, 45, 5), RED)
    elif screen == "online_lobby":
        draw_rect(area, Color(0.01, 0.012, 0.011, 0.35))
        draw_rect(Rect2(LOBBY_LEFT-24,116,LOBBY_WIDTH+48,482),Color("14130fee"))
        draw_line(Vector2(LOBBY_LEFT-24,116),Vector2(LOBBY_LEFT+LOBBY_WIDTH+24,116),Color("a9714c"),2)
        draw_line(Vector2(LOBBY_LEFT,335),Vector2(LOBBY_LEFT+LOBBY_WIDTH,335),Color("75624b"),1)
    elif screen not in ["play","intro","story","ready","ending","online_intro","online_payout"]:
        draw_rect(area, Color(0.012, 0.014, 0.012, 0.78))
    if screen in ["intro","story","ready"] or (screen == "play" and (controls.has("pause") or controls.has("leave_online"))):
        var clear := Color("09090600")
        var ink_edge := Color("090906f4")
        var x := area.position.x
        var w := area.end.x
        draw_polygon([Vector2(x,528),Vector2(w,528),Vector2(w,695),Vector2(x,695)],
                [clear,clear,ink_edge,ink_edge])
        draw_rect(Rect2(x,695,area.size.x,area.end.y-695),ink_edge)
    if screen == "play" and (controls.has("pause") or controls.has("leave_online")):
        for i in chambers.size():
            var c := Vector2(63+1013*i,60)
            draw_circle(c,34,Color("121514"))
            draw_arc(c,32,0,TAU,60,MUTED,1.5,true)
            draw_circle(c,4,MUTED)
            for j in 6:
                var ink := Color("eab16b") if j < chambers[i] else Color("474643")
                var hole := c+Vector2.UP.rotated(TAU*j/6.0)*20
                draw_circle(hole,7,ink)
                draw_circle(hole,4,INK)
                draw_rect(Rect2(c.x+47+21*j,70,17,4),ink)


func caption(content: String, rect: Rect2, font_size := 18, color := BONE,
        display := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
    var label := Label.new()
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.text = content
    label.position = rect.position
    label.size = rect.size
    label.horizontal_alignment = align
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_override("font", DISPLAY if display else TYPE)
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_shadow_color", Color("080908d0"))
    label.add_theme_constant_override("shadow_offset_y", 2)
    add_child(label)
    return label


func style(bg: Color, edge: Color) -> StyleBoxFlat:
    var stylebox := StyleBoxFlat.new()
    stylebox.bg_color = bg
    stylebox.set_border_width_all(1)
    stylebox.border_width_left = 4
    stylebox.skew = Vector2(-.055,0)
    stylebox.shadow_size = 3
    stylebox.shadow_color = Color("04040377")
    stylebox.border_color = edge
    return stylebox


func button(id: String, content: String, rect: Rect2, active := false) -> Button:
    var b := Button.new()
    b.name = id
    b.text = content
    b.position = rect.position
    b.size = rect.size
    b.focus_mode = FOCUS_NONE
    b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    b.add_theme_font_override("font", TYPE)
    b.add_theme_font_size_override("font_size", 17)
    b.add_theme_color_override("font_color", BONE)
    b.add_theme_color_override("font_hover_color", INK)
    b.add_theme_color_override("font_pressed_color", INK)
    b.add_theme_stylebox_override("normal", style(Color("6d2115eb") if active else Color("151410dd"), Color("ffa26b") if active else Color("9d8c6a99")))
    b.add_theme_stylebox_override("hover", style(BONE, RED))
    b.add_theme_stylebox_override("pressed", style(RED, RED))
    b.add_theme_stylebox_override("disabled", style(Color("11110db0"), Color("524b42")))
    # Handle the press in the same revision as the visible control.
    b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
    b.pressed.connect(func(): action.emit(id))
    add_child(b)
    controls[id] = b
    return b


func present(page: String, view: Dictionary, draft: Array, menu_index: int, profile, stats: Dictionary, memory_status: String, line := "") -> void:
    for child in get_children():
        remove_child(child)
        child.queue_free()
    controls.clear()
    threat = null
    warning = null
    prompt = null
    subtitle = null
    chambers = []
    screen = page
    queue_redraw()
    if screen == "ready":
        var start_anywhere := Button.new()
        start_anywhere.position = -position
        start_anywhere.size = get_viewport_rect().size
        start_anywhere.focus_mode = FOCUS_NONE
        start_anywhere.flat = true
        start_anywhere.modulate.a = 0
        start_anywhere.pressed.connect(action.emit.bind("start"))
        add_child(start_anywhere)
        controls.start = start_anywhere
        caption("CLICK ANYWHERE TO BEGIN",Rect2(305,613,670,69),32,BONE,true)
        caption("ESC   Return",Rect2(25,636,180,40),16,MUTED)
    if screen in ["menu","paused","ready"]:
        var book := button("manual","     H  Rules",Rect2(840,635,167,45))
        book.draw.connect(func():
            for side in [-1,1]:
                var spine := Vector2(27,15)
                var corner := Vector2(11*side,-3)
                var height := Vector2(0,17)
                book.draw_polyline([spine,spine+corner,spine+corner+height,spine+height,spine],Color("cd8854"),2,true))
        button("settings", "S   Settings", Rect2(1030,635,210,45))
    match screen:
        "menu":
            caption("MINUS ONE", Rect2(74, 101, 660, 162), 134, BONE, true, HORIZONTAL_ALIGNMENT_LEFT)
            caption("Two hands. One choice. It remembers.", Rect2(80, 294, 620, 35), 20, BONE, false, HORIZONTAL_ALIGNMENT_LEFT)
            caption("ROULETTE BEST   /   ROUNDS WON  %02d" % profile.best,Rect2(80,328,440,34),16,
                    Color("efae6e"),false,HORIZONTAL_ALIGNMENT_LEFT)
            var start := button("roulette","  1   NORMAL   /   ROULETTE",Rect2(80,384,365,56),menu_index==0)
            start.alignment = HORIZONTAL_ALIGNMENT_LEFT
            button("multiplayer","MULTIPLAYER",Rect2(465,384,225,56))
            var names := ["CLASSIC      First to 5","QUICK        First to 3","ENDLESS      No limit"]
            for i in 3:
                var b := button(["standard","quick","endless"][i],"  %d    %s" % [[4,2,3][i],names[i]],
                    Rect2(80,454+49*i,365,43),menu_index == i+1)
                b.alignment = HORIZONTAL_ALIGNMENT_LEFT
            caption("OPPONENT    "+profile.difficulty.to_upper(),Rect2(936,591,303,32),16,BONE,false,HORIZONTAL_ALIGNMENT_RIGHT)
            button("quit", "ESC   Quit", Rect2(80, 635, 150, 45))
        "manual":
            caption("FIELD MANUAL",Rect2(0,8,1280,76),47,BONE,true)
            var steps := [
                ["CHOOSE TWO    /    10 s","Pick one per hand. Doubles allowed.","Lock early. Empty slots fill at random."],
                ["PLAY ONE    /    5 s","Tap the hand you want to play. A or D.","Time up? The game picks for you."],
                ["WHICH HAND WINS?","Rock beats scissors. Scissors beat paper.","Roulette: 3 draws in a row cost 1 blank each."],
                ["ROULETTE    /    1 LIVE + 5 BLANKS","Loser fires. A blank lets you play on.","F in 2.5 s → aim at him. Live wins. Blank loses."]
            ]
            for i in 4:
                var x := 80+580*(i%2)
                var y := 91+247*floori(i*.5)
                var plate = preload("res://manual_plate.gd").new()
                plate.step = i
                plate.position = Vector2(x,y+45)
                plate.size = Vector2(540,106)
                plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
                add_child(plate)
                caption("0%d     "%(i+1)+steps[i][0],Rect2(x,y,540,40),23,Color("efae6e"),true,HORIZONTAL_ALIGNMENT_LEFT)
                for j in 2:
                    caption(steps[i][j+1],Rect2(x,y+159+29*j,540,29),18,BONE,false,HORIZONTAL_ALIGNMENT_LEFT)
            caption("CLASSIC   First to 5       QUICK   First to 3       ENDLESS   Pause to finish",Rect2(0,585,1280,38),17,MUTED)
            button("back","ESC   Close manual",Rect2(480,640,320,50),true)
        "settings":
            caption("SETTINGS",Rect2(0,24,1280,94),68,BONE,true)
            if view.state == null:
                button("difficulty","D   OPPONENT     "+profile.difficulty.to_upper(),Rect2(395,131,480,49),true)
                caption(strategy_note(profile.difficulty),Rect2(150,183,980,32),16,MUTED)
                var summary := "Previous rounds    %d" % stats.prior.rounds if memory_status.is_empty() else memory_status
                caption(summary,Rect2(190,528,900,32),17,MUTED)
                button("forget","X   Reset opponent memory",Rect2(395,562,480,40))
            else:
                caption("OPPONENT     "+profile.difficulty.to_upper(),Rect2(395,131,480,49),20,BONE)
                caption("Difficulty and memory can be changed at the main menu.",Rect2(180,183,920,32),16,MUTED)
            for i in 2:
                var key := "music" if i == 0 else "effects"
                var y := 235+69*i
                var title := "MUSIC   ← →" if i == 0 else "EFFECTS ↑ ↓"
                caption(title,Rect2(395,y,214,46),19,BONE,false,HORIZONTAL_ALIGNMENT_LEFT)
                button(key+"_down","−",Rect2(651,y,52,46))
                caption("%d%%" % profile.get(key),Rect2(706,y,114,46),19)
                button(key+"_up","+",Rect2(823,y,52,46))
            button("quality","F2   GRAPHICS    "+profile.graphics.to_upper(),Rect2(395,364,260,45))
            button("scale","V  3D SCALE  " + ("65%" if profile.graphics == "low" else ("AUTO" if not profile.scale_percent else "%d%%" % profile.scale_percent)),Rect2(666,364,209,45))
            button("cutscene","K   SKIP CUTSCENE    "+("ON" if profile.skip_story else "OFF"),Rect2(395,477,480,43))
            button("motion","M  REDUCED MOTION   "+("ON" if profile.reduced else "OFF"),Rect2(395,420,274,45))
            button("subtitles","C   SUBTITLES  "+("ON" if profile.subtitles else "OFF"),Rect2(681,420,194,45))
            button("back","ESC   Back",Rect2(495,613,280,48),true)
        "forget":
            heading("ERASE MEMORY?", "Forget learned choices and previous results? Your high score and settings stay.")
            button("back","ESC   Cancel",Rect2(475,365,330,50),true)
            button("yes","Y   Erase memory",Rect2(475,435,330,50))
        "report":
            report(stats,profile.difficulty,view.state)
        "ending":
            if profile.subtitles or profile.effects == 0:
                threat = caption("",Rect2(100,555,1080,80),28,BONE)
                threat.add_theme_font_override("font",HORROR)
                threat.add_theme_constant_override("outline_size",5)
            button("skip","SPACE   Skip",Rect2(1045,644,190,45))
        "story":
            button("skip","SPACE   Skip",Rect2(1045,644,190,45))
        "intro":
            if menu_index == 0 and (profile.subtitles or profile.effects == 0):
                threat = caption("",Rect2(105,586,1020,103),28,BONE)
                threat.add_theme_font_override("font",HORROR)
                threat.add_theme_constant_override("outline_size",5)
            else:
                caption("Show two hands. Play one.",Rect2(0,606,1280,50),22)
            button("skip", "SPACE   Skip", Rect2(1045, 644, 190, 45))
        "play":
            play_controls(view.state,profile.reduced)
            mark_picks(draft)
            if view.state.phase in ["selecting","withdrawing"]:
                warning = caption("",Rect2(490,566,300,38),22,Color("ffb87c"))
                warning.add_theme_constant_override("outline_size",6)
                warning.add_theme_color_override("font_outline_color",INK)
                update_clock(view.remainingMs)
            if profile.subtitles and line and view.state.phase == "resolved":
                subtitle = caption("“"+line+"”",Rect2(90,534,1100,58),26)
                subtitle.add_theme_constant_override("outline_size",7)
                subtitle.add_theme_color_override("font_outline_color",INK)
        "paused":
            heading("PAUSED", "The clock is stopped.")
            button("resume", "ENTER   Resume", Rect2(480, 360, 320, 50), true)
            if view.state.mode == "endless":
                button("finish", "F   Finish endless run", Rect2(480, 420, 320, 50))
            button("discard", "X   Discard match", Rect2(480, 480, 320, 50))
        "confirm":
            heading("DISCARD MATCH?", "This will erase the current score and return to the menu.")
            button("back", "ESC   Go back", Rect2(480, 360, 320, 50), true)
            button("yes", "Y   Discard", Rect2(480, 430, 320, 50))
        "complete":
            var s: Dictionary = view.state
            button("report","A   Match report",Rect2(480,542,320,50))
            if not memory_status.is_empty():
                caption(memory_status,Rect2(0,619,1280,38),16,MUTED)
            if s.mode == "roulette":
                var died: bool = s.winner == "opponent"
                var escaped: bool = s.redirected and not died
                if escaped:
                    caption("S E C R E T   E N D I N G",Rect2(0,63,1280,44),21,Color("e49b69"))
                    caption("The lock releases. You walk out alone.",Rect2(0,240,1280,38),19,BONE)
                var end := caption("YOU DIED" if died else ("THE WAY OUT" if escaped else "YOU SURVIVED"),Rect2(0,86,1280,190),
                    108 if died else 113,Color("ba3028") if died else BONE)
                if died:
                    var cut := FontVariation.new()
                    cut.base_font = HORROR
                    cut.spacing_glyph = 14
                    end.add_theme_font_override("font",cut)
                    end.add_theme_color_override("font_shadow_color",Color("510b10"))
                    end.add_theme_constant_override("shadow_offset_y",5)
                    end.add_theme_constant_override("shadow_outline_size",3)
                else:
                    end.add_theme_font_override("font",DISPLAY)
                caption("ROUNDS WON   %d      /      BEST   %d" % [s.score.you,profile.best],Rect2(0,284,1280,42),19)
                end.modulate.a = 0
                end.create_tween().tween_property(end,"modulate:a",1.0,0.62)
                button("again","ENTER   Try again",Rect2(480,397,320,50),true)
                button("menu","ESC   Main menu",Rect2(480,467,320,50))
                return
            var title := "RUN ENDED" if s.winner == null else ("MATCH WON" if s.winner == "you" else "MATCH LOST")
            heading(title, "YOU  %d    /    %d  OPPONENT      •      ROUNDS  %d    DRAWS  %d" % [
                s.score.you, s.score.opponent, s.roundsPlayed, s.draws])
            button("again", "ENTER   Play again", Rect2(480, 360, 320, 50), true)
            button("menu", "ESC   Main menu", Rect2(480, 430, 320, 50))


func heading(title: String, subtitle: String) -> void:
    caption(title, Rect2(0, 144, 1280, 120), 85, BONE, true)
    caption(subtitle, Rect2(0, 268, 1280, 40), 19, MUTED)


func play_controls(s: Dictionary, reduced: bool) -> void:
    if s.phase == "impact":
        return
    var online_match: bool = s.get("online",false)
    var menu_action := "leave_online" if online_match else "pause"
    var menu_text := "ESC   Leave room" if online_match else "ESC   Pause"
    if s.mode in ["roulette","shared"]:
        chambers = [int(s.chambers[0])] if s.mode == "shared" else s.chambers
        for i in chambers.size():
            var label := "SHARED" if s.mode == "shared" else ("YOU" if i==0 else "THEM")
            caption(label+"   %d / 6" % chambers[i],
                Rect2(110+1013*i,22,160,30),18,BONE,false,HORIZONTAL_ALIGNMENT_LEFT)
            caption("1 LIVE",Rect2(110+1013*i,47,126,20),13,Color("efae6e"),false,HORIZONTAL_ALIGNMENT_LEFT)
        button(menu_action,menu_text,Rect2(1045,103,194,36))
        caption("ROUND %02d" % s.round,Rect2(31,99,165,36),15,MUTED)
    else:
        caption("ROUND %02d    /    %s     %d – %d" % [s.round, s.mode.to_upper(),s.score.you,s.score.opponent],
                Rect2(35,23,430,44),17,BONE,false,HORIZONTAL_ALIGNMENT_LEFT)
        button(menu_action,menu_text,Rect2(1045,24,194,41))
    if online_match:
        caption(s.rivalName,Rect2(460,20,360,42),20)
    if s.get("locked", false) and s.phase in ["selecting","withdrawing"]:
        caption("WAITING FOR "+str(s.rivalName).to_upper(),Rect2(0,630,1280,55),27,BONE,true)
        return
    match s.phase:
        "aim":
            if s.mode == "shared":
                caption("X TARGETS YOU" if s.shooter == 0 else "X TARGETS THEM",Rect2(0,621,1280,65),34,BONE,true)
            elif s.shooter == 0:
                var turn = preload("res://turn_button.gd").new()
                turn.size = Vector2(100,100)
                turn.position = Vector2(590,488)
                turn.reduced = reduced
                turn.focus_mode = FOCUS_NONE
                turn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
                turn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
                turn.pressed.connect(action.emit.bind("redirect"))
                add_child(turn)
                controls.redirect = turn
                caption("TURN ON THE MEDIATOR" if online_match else "TURN ON HIM",Rect2(0,609,1280,51),32,BONE,true)
                caption("Click the ring or press F",Rect2(0,660,1280,30),16)
            else:
                caption("THEIR TURN",Rect2(0,621,1280,65),37,BONE,true)
        "retaliate":
            caption("BLANK",Rect2(0,623,1280,65),42,RED,true)
        "blank":
            caption("BLANK",Rect2(0,623,1280,65),42,BONE,true)
        "selecting":
            var keys := ["Q", "W", "E", "I", "O", "P"]
            for i in 6:
                var x := (119 if i < 3 else 925) + (i%3)*118
                var b := GestureButton.new()
                var id := "pick%d" % i
                b.name = id
                b.flat = true
                b.gesture = i%3
                b.position = Vector2(x-30,614)
                b.size = Vector2(60,60)
                b.focus_mode = FOCUS_NONE
                b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
                b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
                b.pressed.connect(action.emit.bind(id))
                add_child(b)
                controls[id] = b
                caption(keys[i]+" "+GESTURES[i%3],Rect2(x-59,678,118,30),15)
            prompt = caption("",Rect2(461,615,358,31),17,BONE)
            button("lock", "SPACE    ◆    LOCK IN", Rect2(498,650,284,50),true)
        "withdrawing":
            caption("PLAY ONE HAND",Rect2(423,610,434,49),31,BONE,true)
            caption("THEM    %s   /   %s" % [s.pairs[1][1].to_upper(),s.pairs[1][0].to_upper()],
                Rect2(408,664,464,32),16,MUTED)
            for i in 2:
                var side: String = ["left","right"][i]
                var x := 309+i*662
                var pick := GestureButton.new()
                pick.keep = true
                pick.gesture = GESTURES.find(s.pairs[0][i].to_upper())
                pick.size = Vector2(96,96)
                pick.position = Vector2(x-48,573)
                pick.focus_mode = FOCUS_NONE
                pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
                pick.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
                pick.pressed.connect(action.emit.bind(side))
                add_child(pick)
                controls[side] = pick
                caption(["A   LEFT","D   RIGHT"][i]+"  /  "+GESTURES[pick.gesture],Rect2(x-133,675,266,32),16)
        "revealing":
            caption("BOTH PAIRS REVEALED", Rect2(0, 640, 1280, 60), 23)
        "final_reveal":
            caption("HANDS IN PLAY", Rect2(0, 640, 1280, 60), 23)
        "resolved":
            var result: Dictionary = s.result
            if s.get("drawStreak",0) == 3:
                var loss := "NO BLANKS LEFT"
                if s.mode == "shared" and s.removed[0]:
                    loss = "ONE BLANK REMOVED FROM THE SHARED CYLINDER"
                elif s.removed[0] and s.removed[1]:
                    loss = "ONE BLANK REMOVED FROM EACH CYLINDER"
                elif s.removed[0] or s.removed[1]:
                    loss = "ONE BLANK REMOVED FROM "+("YOUR CYLINDER" if s.removed[0] else "THEIR CYLINDER")
                caption("THREE DRAWS",Rect2(0,600,1280,58),36,Color("ffae60"),true)
                caption(loss,Rect2(0,664,1280,38),20,BONE)
                return
            caption({"win":"ROUND WON", "loss":"ROUND LOST", "draw":"DRAW"}[result.outcome],
                    Rect2(0, 624, 1280, 55), 34, BONE, true)
            caption("%s   /   %s" % [result.remaining[0].to_upper(), result.remaining[1].to_upper()],
                    Rect2(0, 677, 1280, 30), 17, MUTED)
        "transition":
            caption("NEXT ROUND", Rect2(0, 640, 1280, 60), 23)


func mark_picks(draft: Array) -> void:
    if not controls.has("lock"):
        return
    for i in 6:
        var selected: bool = draft[0 if i < 3 else 1].to_upper() == GESTURES[i % 3]
        var b = controls["pick%d" % i]
        b.selected = selected
        b.queue_redraw()
    controls.lock.disabled = draft.has("")
    if draft[0] and draft[1]:
        prompt.text = draft[0].to_upper()+"   /   "+draft[1].to_upper()
    elif draft[0] or draft[1]:
        prompt.text = "CHOOSE RIGHT  →" if draft[0] else "←  CHOOSE LEFT"
    else:
        prompt.text = "←  PICK ONE EACH  →"


func update_clock(remaining_ms: int, duration_ms := 2500) -> void:
    if controls.has("redirect"):
        controls.redirect.remaining = clampf(float(remaining_ms)/maxi(1,duration_ms),0,1)
        controls.redirect.queue_redraw()
    if warning:
        var value := "0%d s" % ceili(remaining_ms*.001) if remaining_ms <= 3000 else ""
        if warning.text != value:
            warning.text = value


func strategy_note(level: String) -> String:
    return {
        "easy":"Random choices. Results are remembered for the other levels.",
        "medium":"Counters your most frequent gestures and played side.",
        "hard":"Looks for sequences, recent habits and responses to revealed hands.",
        "expert":"Balances learned habits against the worst possible reply."
    }[level]


func accuracy(hits: int, trials: int) -> String:
    if trials == 0:
        return "—"
    return "%d / %d   (%d%%)" % [hits,trials,roundi(100.0*hits/trials)]


func short_pair(index: int) -> String:
    return GESTURES[index/3].left(1)+" + "+GESTURES[index%3].left(1)


func report(stats: Dictionary, level: String, state: Dictionary) -> void:
    var s: Dictionary = stats.current
    var prior: Dictionary = stats.prior
    var outcome := "RUN ENDED" if state.winner == null else ("WON" if state.winner == "you" else "LOST")
    caption("MATCH REPORT",Rect2(0,34,1280,90),62,BONE,true)
    caption("%s     /     %s     /     ROUNDS  %d     /     DRAWS  %d" % [
        state.mode.to_upper(),outcome,s.rounds,s.draws],Rect2(0,129,1280,30),17,MUTED)
    var counts := [0,0,0]
    var best := 0
    for i in 9:
        counts[i/3] += s.pairs[i]
        counts[i%3] += s.pairs[i]
        if s.pairs[i] > s.pairs[best]:
            best = i
    var pattern := "No repeated pair"
    if s.pairs[best] > 1:
        pattern = "%s + %s   × %d" % [GESTURES[best/3],GESTURES[best%3],s.pairs[best]]
    var forecasts := "—"
    if s.pairTrials >= 2:
        forecasts = short_pair(stats.firstForecast)+"   →   "+short_pair(stats.lastForecast)
    var rows := [
        ["Your gestures","R %d    P %d    S %d" % counts],
        ["Most repeated pair",pattern],
        ["Hands you played","Left %d    Right %d" % [s.sides[1],s.sides[0]]],
        ["AI predicted both hands",accuracy(s.pairHits,s.pairTrials)],
        ["AI predicted played side",accuracy(s.sideHits,s.sideTrials)],
        ["AI pair forecast · first → last",forecasts],
        ["AI round wins this run",accuracy(s.aiWins,s.rounds)],
        ["AI round wins before this run",accuracy(prior.aiWins,prior.rounds)]
    ]
    for i in rows.size():
        caption(rows[i][0],Rect2(263,175+i*40,420,38),18,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT)
        caption(rows[i][1],Rect2(685,175+i*40,332,38),18,BONE,false,HORIZONTAL_ALIGNMENT_RIGHT)
    caption(level.to_upper()+"   /   "+strategy_note(level),Rect2(50,511,1180,35),17,BONE)
    caption("Automatic choices are excluded from habits and predictions. A dash means no samples.",
        Rect2(50,552,1180,31),15,MUTED)
    button("back","ESC   Back",Rect2(500,622,280,48),true)


func offer(seconds: float) -> void:
    if threat:
        if seconds < 1.3:
            threat.text = ""
        elif seconds < 4.92:
            threat.text = "“Win, and I give you $100,000.”"
        else:
            threat.text = "“Lose… and I take your organs.”"

func farewell(t: float) -> void:
    if threat:
        if t >= 1.8 and t < 5.28:
            threat.text = "“Thank you. This one’s perfect.”"
        elif t >= 5.54 and t < 8.69:
            threat.text = "“Good night. Sweet dreams.”"
        else:
            threat.text = ""


func online_field(hint: String, value: String, y: int, max_chars: int) -> LineEdit:
    var entry := LineEdit.new()
    entry.placeholder_text = hint
    entry.text = value
    entry.max_length = max_chars
    entry.position = Vector2(440,y)
    entry.size = Vector2(400,53)
    entry.add_theme_font_override("font", TYPE)
    entry.add_theme_font_size_override("font_size", 20)
    entry.add_theme_stylebox_override("normal",style(Color("151410eb"),Color("9d8c6a99")))
    add_child(entry)
    return entry


func online_panel(session) -> void:
    match screen:
        "online_entry":
            heading("Multiplayer", "Enter a display name to play with a friend.")
            controls.player_name = online_field("Display name",session.player_name,328,20)
            button("create_online","Create room",Rect2(440,401,400,52),true)
            controls.room_code = online_field("Room code",session.room_code,471,6)
            button("join_online","Join room",Rect2(440,534,400,52))
            caption(session.status,Rect2(0,599,1280,34),16)
            button("leave_online","Main menu",Rect2(505,645,270,50))
        "online_lobby":
            show_lobby(session.lobby, session.status)
        "online_intro":
            threat = caption("",Rect2(120,558,1040,94),30)
            threat.add_theme_constant_override("outline_size",8)
        "online_payout":
            threat = caption("",Rect2(120,560,1040,92),37,BONE,true)
            threat.add_theme_constant_override("outline_size",8)
        "online_result":
            var state: Dictionary = session.get_meta("result") if session.has_meta("result") else {}
            var winner: String = str(state.get("winner"))
            var title := "PRIZE SPLIT" if winner == "split" else ("YOU WIN" if winner == "you" else "MATCH LOST")
            var prize := "$50,000 EACH" if winner == "split" else ("YOU RECEIVE $100,000" if winner == "you" else "%s receives $100,000" % state.get("rivalName","Opponent"))
            heading(title,prize)
            button("leave_online","Main menu",Rect2(440,440,400,52),true)


func show_lobby(lobby: Dictionary, status: String) -> void:
    var left := LOBBY_LEFT
    var width := LOBBY_WIDTH
    var align := HORIZONTAL_ALIGNMENT_LEFT
    var ready: bool = lobby.names.size() == 2
    caption("Room "+str(lobby.code),Rect2(left,140,width,50),32,BONE,false,align)
    caption("Share the code with a friend.",Rect2(left,189,width,30),16,MUTED,false,align)
    caption("Match settings",Rect2(left,235,width,30),19,BONE,false,align)
    if lobby.host:
        var index := 0
        for key: String in LOBBY_MODES:
            var mode_button := button("online_mode_"+key,LOBBY_MODES[key],
                Rect2(left+120*index,275,112,40),key == lobby.mode)
            mode_button.focus_mode = FOCUS_ALL
            index += 1
    else:
        caption(LOBBY_MODES[lobby.mode],Rect2(left,275,width,40),19,MUTED,false,align)

    if lobby.mode == "shared":
        caption("One cylinder. X fires at the loser.",Rect2(left,318,440,27),15,MUTED,false,align)
    for index in 2:
        var row := 351+index*39
        var occupied: bool = index < lobby.names.size()
        var name_text: String = lobby.names[index] if occupied else "Waiting for a player"
        caption(str(index+1),Rect2(left,row,30,34),17,MUTED,false,align)
        var player := caption(name_text,Rect2(left+40,row,width-40,34),19,BONE if occupied else MUTED,false,align)
        player.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        player.name = "Player%d" % (index+1)

    if lobby.host:
        var start_match := button("online_start","Start match",Rect2(left,448,width,46),true)
        start_match.focus_mode = FOCUS_ALL
        start_match.disabled = not ready
    else:
        caption("Waiting for the host to start",Rect2(left,448,width,46),17,MUTED,false,align)
    button("leave_online","Leave room",Rect2(left,511,160,40)).focus_mode = FOCUS_ALL
    if not status.is_empty():
        caption(status,Rect2(left,552,width,30),14,MUTED,false,align).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
