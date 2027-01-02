extends Control
## Four scalable illustrations share the in-game gesture outlines.
const Icon = preload("res://gesture_button.gd")
const INK := Color("151511")
const PAPER := Color("f2e4ca")
const AMBER := Color("edab69")
const RED := Color("f46544")
var step := 0


func icon(x: int, gesture: int, tint := PAPER) -> void:
    var p := Vector2(x,53)
    draw_circle(p,36,INK)
    draw_arc(p,35,0,TAU,64,tint,2,true)
    draw_colored_polygon(Icon.outline(gesture,p,1.22),tint)


func arrow(x: int) -> void:
    draw_line(Vector2(x-19,53),Vector2(x+16,53),AMBER,3,true)
    draw_polyline([Vector2(x+6,44),Vector2(x+16,53),Vector2(x+6,62)],AMBER,3,true)


func _draw() -> void:
    draw_rect(Rect2(0,0,540,106),Color("28251ef0"))
    draw_line(Vector2(0,105),Vector2(540,105),Color("82694d"),1)
    match step:
        0:
            icon(82,0)
            icon(166,1)
            icon(250,2)
            arrow(322)
            icon(381,0,AMBER)
            icon(456,2,AMBER)
        1:
            icon(145,0,AMBER)
            icon(225,2)
            draw_line(Vector2(145,23),Vector2(145,4),AMBER,3,true)
            draw_polyline([Vector2(137,12),Vector2(145,4),Vector2(153,12)],AMBER,3,true)
            arrow(301)
            icon(380,0,AMBER)
        2:
            for i in 4:
                icon(84+124*i,[0,2,1,0][i])
                if i < 3:
                    arrow(146+124*i)
        3:
            var c := Vector2(165,53)
            draw_circle(c,43,INK)
            draw_arc(c,42,0,TAU,64,AMBER,2,true)
            for i in 6:
                var p := c+Vector2.UP.rotated(i*TAU/6)*26
                draw_circle(p,10,RED if i==0 else PAPER)
                if i:
                    draw_circle(p,7,INK)
            arrow(267)
            for r in [30,37,45]:
                draw_arc(Vector2(367,53),r,0,TAU,80,RED if r==30 else AMBER,2,true)
            draw_string(preload("res://fonts/Anton-Regular.ttf"),Vector2(351,65),"F",HORIZONTAL_ALIGNMENT_CENTER,32,31,PAPER)
