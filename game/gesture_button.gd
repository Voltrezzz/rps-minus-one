extends Button
## Ink silhouettes inside a circular hit area.
var gesture := 0
var selected := false
var keep := false


func _has_point(p: Vector2) -> bool:
    return p.distance_to(size*.5) <= size.x*.5


func _draw() -> void:
    var c := size*.5
    var hover := is_hovered()
    var ink := Color("181714") if hover else Color("f2e4ca")
    draw_circle(c,c.x-1,Color("f2e4ca") if hover else (Color("a53522") if selected else Color("161615")))
    draw_arc(c,c.x-2,0,TAU,64,Color("ff7847") if selected else Color("a39780"),2,true)
    if keep:
        draw_colored_polygon(outline(gesture,c+Vector2(0,12),1.23),ink)
        var tip := c+Vector2(0,-36)
        var arrow := ink if hover else Color("ffae60")
        draw_line(tip,tip+Vector2(0,23),arrow,4,true)
        draw_polyline([tip+Vector2(-10,11),tip,tip+Vector2(10,11)],arrow,4,true)
    else:
        draw_colored_polygon(outline(gesture,c,.98),ink)


static func outline(kind: int, c: Vector2, factor: float) -> PackedVector2Array:
    var path: Array
    match kind:
        0: # clenched fist
            path = [[-14,11],[-18,-1],[-16,-11],[-11,-14],[-9,-7],[-9,-15],[-3,-16],[-1,-8],[0,-17],[6,-16],[8,-8],[9,-14],[15,-12],[16,-3],[3,-4],[-2,1],[-1,4],[5,0],[17,1],[13,10],[8,14],[-9,14]]
        1: # open palm
            path = [[-10,11],[-19,-2],[-16,-5],[-9,1],[-12,-14],[-8,-15],[-5,-3],[-5,-19],[-1,-20],[0,-4],[3,-18],[7,-17],[5,-2],[11,-12],[14,-10],[12,6],[7,16],[-6,16]]
        _:
            path = [[-10,15],[-15,4],[-14,-3],[-10,-4],[-7,1],[-7,-5],[-3,-6],[0,0],[-5,-18],[-1,-20],[5,-6],[12,-18],[16,-16],[9,1],[14,3],[12,8],[5,16]]
    var points := PackedVector2Array()
    for p in path:
        points.append(c+Vector2(p[0],p[1])*factor)
    return points
