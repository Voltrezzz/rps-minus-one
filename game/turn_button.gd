extends Button
## Only the public countdown drives the rings. No timing depends on the chamber.
var remaining := 1.0
var reduced := false


func _has_point(point: Vector2) -> bool:
    return point.distance_to(size*.5) <= size.x*.5


func _draw() -> void:
    var center := size*.5
    var ink := Color("ffedca")
    if not reduced:
        for offset in [0.0,.5]:
            var wave := fposmod((1.0-remaining)*3.0+offset,1.0)
            draw_arc(center,51+wave*31,0,TAU,80,Color(1,.55,.32,.72*(1-wave)),2,true)
    draw_circle(center,49,Color("130e0b"))
    draw_circle(center,39,Color("c24225") if is_hovered() else Color("762615"))
    draw_arc(center,40,0,TAU,80,Color("e89561"),1.5,true)
    draw_arc(center,46,-PI*.5,TAU*remaining-PI*.5,80,ink,4,true)
    for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
        draw_line(center+axis*23,center+axis*34,ink,2,true)
    draw_string(preload("res://fonts/Anton-Regular.ttf"),center+Vector2(-16,13),"F",HORIZONTAL_ALIGNMENT_CENTER,32,33,ink)
