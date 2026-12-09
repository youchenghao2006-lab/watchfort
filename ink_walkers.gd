extends RefCounted

const INK := Color("#231e32")
const PAPER := Color("#f3e8e1")
const OCHRE := Color("#86788b")
const SEAL := Color("#ca605e")
const TEAL := Color("#443b56")
const JADE := Color("#9d9aaf")
const SHALE := Color("#554963")
const SHALE_LIGHT := Color("#aaa1b4")

# The feet are at the local origin. The caller supplies scale and direction.
static func draw_figure(canvas:CanvasItem, kind:int, phase:float, armored:bool) -> void:
	match kind:
		0: _masked_walker(canvas,phase)
		1: _hare(canvas,phase)
		2: _tortoise(canvas,phase,armored)

# Cut-paper pieces keep a dark edge between overlapping colors at board scale.
static func _cut(canvas:CanvasItem, at:Vector2, points:PackedVector2Array, fill:Color, edge:float=1.25) -> void:
	var shape:=Transform2D(0.0,at)*points
	canvas.draw_colored_polygon(shape,fill)
	if edge>0:
		var rim:=shape.duplicate()
		rim.append(rim[0])
		canvas.draw_polyline(rim,INK,edge*.78,true)

static func _stroke(canvas:CanvasItem, at:Vector2, points:PackedVector2Array, tint:Color, width:float) -> void:
	canvas.draw_polyline(Transform2D(0.0,at)*points,tint,width,true)

static func _dot(canvas:CanvasItem, at:Vector2, radius:float, tint:Color) -> void:
	canvas.draw_circle(at,radius,tint,true,-1,true)

static func _masked_walker(canvas:CanvasItem, phase:float) -> void:
	var pull:=sin(phase)
	var curl:=sin(phase-.8)
	var body:=Vector2(pull*.55,-absf(pull)*1.45)
	# The hem peels off the road like three loaded brush hairs.
	_cut(canvas,body,[Vector2(0,-16),Vector2(6,-14),Vector2(7,-7),Vector2(4,1),
		Vector2(2,-4),Vector2(-3,1+curl),Vector2(-4,-4),Vector2(-12,-1-pull),
		Vector2(-8,-6),Vector2(-16,-4+curl),Vector2(-9,-10),Vector2(-5,-15)],TEAL,1.65)
	_cut(canvas,body,[Vector2(-1,-14),Vector2(2,-13),Vector2(-1,-8),Vector2(-8,-4)],JADE,0)
	_stroke(canvas,body,[Vector2(4,-13),Vector2(2,-9),Vector2(2,-6)],OCHRE,1)
	# A hollow half-mask sits under a folded hood. Its slit remains legible
	# against fields and stone and cannot be mistaken for a villager's face.
	_cut(canvas,body,[Vector2(-2,-20),Vector2(6,-21),Vector2(7,-17),Vector2(10,-16),
		Vector2(6,-12),Vector2(2,-10.5),Vector2(-1,-14)],PAPER,1.5)
	_stroke(canvas,body,[Vector2(.7,-16),Vector2(3.3,-17),Vector2(7,-18.5)],INK,2.15)
	_dot(canvas,body+Vector2(4.6,-17.45),.77,SEAL)
	_stroke(canvas,body,[Vector2(1,-14),Vector2(2.8,-13.3),Vector2(2,-11.8)],SHALE,.85)
	_cut(canvas,body,[Vector2(-12,-13),Vector2(-8,-18),Vector2(-9,-24.5+curl),
		Vector2(-4,-22),Vector2(1,-26),Vector2(7,-23),Vector2(10,-20),
		Vector2(3,-21),Vector2(-2,-19),Vector2(-5,-15)],INK,1.35)
	_stroke(canvas,body,[Vector2(-6,-21),Vector2(1,-24.5),Vector2(5,-23)],OCHRE,1.25)
	_stroke(canvas,body,[Vector2(-4,-14),Vector2(-7,-11),Vector2(-11,-10+curl)],SEAL,1.05)

static func _hare(canvas:CanvasItem, phase:float) -> void:
	var stride:=sin(phase)
	var leap:=absf(stride)
	var body:=Vector2(0,-1.0-leap*2.2)
	# The long rear foot folds under the body as the front foot reaches forward.
	var heel:=Vector2(-7.0-stride*3.7,-3.0-leap)
	_cut(canvas,body,[Vector2(-5,-10),Vector2(-1,-7),heel+Vector2(1,1),heel+Vector2(-5,2.2),heel+Vector2(-5,.4),heel+Vector2(-1,-1)],TEAL)
	var toe:=Vector2(6.7+stride*4.5,-2.0+leap)
	_cut(canvas,body,[Vector2(1,-10),Vector2(4,-10),Vector2(4,-6),toe, toe+Vector2(3,.3),toe+Vector2(2,1.5),toe+Vector2(-1,1.5),Vector2(1,-5)],JADE,.95)
	# A triangular folded tail and two swept ears give the hare its profile.
	_cut(canvas,body,[Vector2(-8,-12),Vector2(-14,-14+stride),Vector2(-12,-9+stride),Vector2(-9,-7),Vector2(-6,-9)],PAPER)
	_cut(canvas,body,[Vector2(-11,-8),Vector2(-10,-13),Vector2(-6,-16),Vector2(-1,-15),Vector2(3,-17),Vector2(7,-15),Vector2(5,-10),Vector2(2,-8),Vector2(-4,-6)],TEAL)
	_cut(canvas,body,[Vector2(-8,-12),Vector2(-6,-14.5),Vector2(-2,-13.5),Vector2(-6.7,-10)],JADE,0)
	var ear_tip:=Vector2(-6,-25+stride*1.6)
	_cut(canvas,body,[Vector2(3,-17),Vector2(-2,-18),ear_tip+Vector2(-2,-1),ear_tip+Vector2(2,.5),Vector2(5,-20)],TEAL)
	var high_tip:=Vector2(1,-25-stride*1.1)
	_cut(canvas,body,[Vector2(4,-17),high_tip+Vector2(-2,-1),high_tip+Vector2(.5,-.7),Vector2(7,-20),Vector2(7,-16)],PAPER,1.05)
	_stroke(canvas,body,[high_tip+Vector2(.3,1.5),Vector2(4.9,-20)],SEAL,.9)
	_cut(canvas,body,[Vector2(1,-16),Vector2(4,-20),Vector2(8,-19),Vector2(10,-15.3),Vector2(13,-14),Vector2(11,-12),Vector2(6,-11),Vector2(3,-12)],PAPER)
	_stroke(canvas,body,[Vector2(5.9,-15.3),Vector2(8.6,-16.4)],INK,1.45)
	_dot(canvas,body+Vector2(12,-13.8),.86,INK)
	_cut(canvas,body,[Vector2(1,-14),Vector2(3,-12),Vector2(1,-10),Vector2(-5,-10),Vector2(-9,-12+stride*.8),Vector2(-3,-12)],SEAL,.85)

static func _tortoise(canvas:CanvasItem, phase:float, armored:bool) -> void:
	var step:=sin(phase)
	var body:=Vector2(0,-absf(step)*.7)
	for side:float in [-1.0,1.0]:
		var foot:=Vector2(side*7+step*side*1.6,-2-maxf(0.0,step*side)*1.2)
		_cut(canvas,foot,[Vector2(-2,-6),Vector2(2,-6),Vector2(2.1,-1.1),Vector2(4,.3),Vector2(3.3,1.8),Vector2(-2.6,1.8)],SHALE_LIGHT)
	_cut(canvas,body,[Vector2(-12,-10),Vector2(-15,-12),Vector2(-14,-8),Vector2(-10,-5),Vector2(-7,-8)],OCHRE)
	var head:=body+Vector2(1.8,-.5+step*.3)
	_cut(canvas,head,[Vector2(6,-14),Vector2(11,-15),Vector2(14,-12),Vector2(16,-10),Vector2(15,-8),Vector2(12,-7),Vector2(10,-5),Vector2(6,-6),Vector2(3,-9)],PAPER)
	_stroke(canvas,head,[Vector2(10,-11),Vector2(13,-11.6)],INK,1.3)
	_stroke(canvas,head,[Vector2(12,-8.7),Vector2(14.4,-9.1)],OCHRE,.85)
	_cut(canvas,body,[Vector2(-13,-6),Vector2(-12,-14),Vector2(-9,-19),Vector2(-4,-22),Vector2(2,-22),Vector2(7,-19),Vector2(10,-15),Vector2(12,-7),Vector2(7,-5),Vector2(0,-5),Vector2(-7,-4)],SHALE,1.55)
	# High arched bands resemble the ribs of a covered inkstone.
	_stroke(canvas,body,[Vector2(-10.5,-12.5),Vector2(-8,-17),Vector2(-3,-20),Vector2(1.5,-20)],SHALE_LIGHT,1.3)
	_stroke(canvas,body,[Vector2(-11.8,-7.5),Vector2(-5,-6.2),Vector2(2,-7.1),Vector2(9.8,-8.2)],PAPER,1.2)
	if armored:
		_cut(canvas,body,[Vector2(-12,-13),Vector2(-8,-21),Vector2(-3,-25),Vector2(2,-25),Vector2(8,-21),Vector2(11,-14),Vector2(6,-15),Vector2(4,-12),Vector2(-1,-14),Vector2(-6,-12),Vector2(-8,-15)],SHALE_LIGHT)
		_stroke(canvas,body,[Vector2(-9.7,-17),Vector2(-6,-21.4),Vector2(-2,-23.3),Vector2(2.4,-23.3)],PAPER,1.35)
		_cut(canvas,body,[Vector2(-2,-19),Vector2(.6,-21),Vector2(3,-19),Vector2(.6,-16.9)],SEAL,.75)
	else:
		_cut(canvas,body,[Vector2(-6,-14),Vector2(-2,-17.5),Vector2(2,-14),Vector2(-2,-10.5)],SHALE_LIGHT,.9)
		_cut(canvas,body,[Vector2(-4,-14),Vector2(-2,-15.5),Vector2(0,-14),Vector2(-2,-12.5)],INK,0)

