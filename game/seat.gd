extends Node3D
const Detail = preload("res://detail.gd")
const Prop = preload("res://revolver.gd")
const Ward = preload("res://ward.gd")
var light := OmniLight3D.new()


func build(room, rope: Node3D) -> void:
    var wood = room.material("563729")
    var frame = room.metal("626563",.46)
    var trousers = room.material("282727")
    var coat = room.material("453f37")
    var cuff = room.material("252320")
    room.box(self,Vector3(0,-.186,1.36),Vector3(.68,.07,.65),wood)
    room.box(self,Vector3(0,.13,1.68),Vector3(.65,.77,.055),wood)
    for side in [-1,1]:
        var x: float = .34*side
        room.box(self,Vector3(x,.019,1.31),Vector3(.098,.063,.63),wood)
        for z in [1.06,1.54]:
            room.drum(self,Vector3(x,-.293,z),.028,.64,frame)
            room.drum(self,Vector3(x,.052,z),.009,.003,frame)
        Ward.oval(self,Vector3(side*.146,-.053,1.12),Vector3(.134,.122,.36),trousers)
        for j in 4:
            Ward.oval(self,Vector3(side*.145,-.063,1.07+j*.045),Vector3(.139,.136,.059),trousers).rotation.y = side*.22
    Ward.oval(self,Vector3(0,.151,1.465),Vector3(.279,.376,.237),coat)
    # Follow the curvature of the chest so the seam stays visible looking down.
    var seam := []
    for j in 21:
        var a := .03 + .071*j
        var point := Vector3(0,.151+.376*sin(a),1.465-.237*cos(a))
        seam.append(point)
        if j in [1,6,10,14]:
            var normal := Vector3(0,sin(a),-cos(a))
            room.drum(self,point+normal*.012,.011,.007,frame).rotation.x = a-PI/2
    Detail.tube(self,seam,.012,.009,cuff)
    var cord = room.material("a57949")
    var braid = room.material("74512f")
    for turn in 3:
        var loop := []
        for j in 65:
            var a := TAU*j/64
            loop.append(Vector3(.286*sin(a),.02*(turn-1)+.008*sin(a+turn),-.255*cos(a)))
        Detail.tube(rope,loop,.012,.012,cord)
        for strand in 2:
            var wrap := []
            for j in 241:
                var a := TAU*j/240
                var twist := a*34+PI*strand
                wrap.append(Vector3((.286+.009*cos(twist))*sin(a),.02*(turn-1)+.008*sin(a+turn)+.009*sin(twist),-(.255+.009*cos(twist))*cos(a)))
            Detail.tube(rope,wrap,.004,.004,braid)
    rope.position = Vector3(0,.24,1.478)
    for i in 3:
        room.drum(rope,Vector3(.168+i*.014,0,-.195+i*.012),.014,.083,cord).rotation.z = .37
    Detail.tube(rope,[Vector3(.18,.01,-.191),Vector3(.214,-.037,-.195),Vector3(.19,-.11,-.216)],.012,.008,cord)
    Prop.merge_parts(self)
    Prop.merge_parts(rope)
    light.position = Vector3(.04,.57,1.14)
    light.omni_range = .87
    light.light_color = Color("f7ca92")
    light.light_energy = .32
    add_child(light)
