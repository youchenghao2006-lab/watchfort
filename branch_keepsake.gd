extends Control
## The chosen errand leaves an object on the cloth while its owner speaks.

const FACES:=preload("res://art/ledger_faces.png")
const WORKROOM:=preload("res://art/menders_room.png")
const HANDOFF:=preload("res://art/river_lamp_handoff.png")
const FOLIO:=preload("res://folio_art.gd")
const INK:=Color("#3d342e")
const PAPER:=Color("#f1d9a1")
const OCHRE:=Color("#c29b63")
const BRASS:=Color("#b28a4e")
const SEAL:=Color("#a74732")
const INDIGO:=Color("#40565a")
const SHADOW:=Color("#171d1daa")
const DURATION:=.80

var chapter:=0
var homes:=true
var age:=0.0

func setup(wave:int,route:String) -> void:
	chapter=clampi(wave,0,2)
	homes=route=="homes"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(142,110)
	age=0.0
	set_process(true)
	queue_redraw()

func _process(delta:float) -> void:
	age=minf(age+delta,DURATION)
	queue_redraw()
	if age>=DURATION: set_process(false)

func _draw() -> void:
	var t:=age/DURATION
	var still:=smoothstep(0,.8,t)
	var origin:=Vector2(71+5*(1-still),54+8*(1-still))
	draw_set_transform(origin,lerpf(-.065,-.025,still),Vector2.ONE)
	match chapter:
		0:
			if homes: _red_knot(t)
			else: _door_rubbing(t)
		1:
			if homes: _child_drawing(t)
			else: _book_chest(t)
		2:
			if homes: _lamp_ring(t)
			else: _thumbprint(t)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _material(points:PackedVector2Array,texture:Texture2D,source:Rect2) -> void:
	# Points use normalized coordinates over the chosen patch of the painting.
	var uv:=PackedVector2Array()
	var extent:=Rect2(points[0],Vector2.ZERO)
	for p in points: extent=extent.expand(p)
	for p in points:
		uv.append((source.position+(p-extent.position)/extent.size*source.size)/texture.get_size())
	draw_colored_polygon(points,Color.WHITE,uv,texture)

func _outline(points:PackedVector2Array,tint:Color,width:float=1.0) -> void:
	var path:=points.duplicate()
	path.append(path[0])
	draw_polyline(path,tint,width,true)

func _rag(points:PackedVector2Array) -> void:
	draw_colored_polygon(Transform2D(0,Vector2(2,3))*points,SHADOW)
	_material(points,FOLIO.PAPER_ART,Rect2(180,369,620,560))
	_outline(points,Color("#b0956f"),.85)

func _red_knot(t:float) -> void:
	# Follow the painted contours of the roof tile, its frayed bow and the two hands.
	var pull:=sin(smoothstep(0,.68,t)*PI)*3.0
	var cloth:=PackedVector2Array([Vector2(-44,-10),Vector2(-34,-18),Vector2(-33,-24),
		Vector2(-25,-27),Vector2(-18,-27),Vector2(-14,-33),Vector2(22,-43),
		Vector2(25,-37),Vector2(21,-25),Vector2(33,-29),Vector2(40,-25),Vector2(43,-20),
		Vector2(41,-10),Vector2(45,1),Vector2(50,13),Vector2(47,24),Vector2(35,27),
		Vector2(21,19),Vector2(16,16),Vector2(15,32),Vector2(6,38+pull),
		Vector2(1,43+pull),Vector2(-4,40),Vector2(-11,45+pull),Vector2(-16,40),
		Vector2(-18,34),Vector2(-22,33),Vector2(-19,17),Vector2(-32,24),
		Vector2(-49,29),Vector2(-55,25),Vector2(-52,12)])
	draw_colored_polygon(Transform2D(0,Vector2(2,3))*cloth,SHADOW)
	_material(cloth,FACES,Rect2(53,617,421,391))
	var gleam:=Color("#f0a27d",.23+.28*sin(PI*t))
	draw_polyline(PackedVector2Array([Vector2(-13,-11),Vector2(-4,-7),Vector2(0,0),Vector2(6,3)]),gleam,1,true)
	for i in 4:
		var root:=Vector2(-12+i*3,38+pull)
		draw_line(root,root+Vector2(-.8+i*.45,3.2+i%2),Color("#b16449"),.75,true)

func _door_rubbing(t:float) -> void:
	var leaf:=PackedVector2Array([Vector2(-52,-28),Vector2(-39,-31),Vector2(-7,-30),
		Vector2(38,-35),Vector2(51,-31),Vector2(51,-5),Vector2(54,20),Vector2(49,27),
		Vector2(20,31),Vector2(-16,32),Vector2(-25,30),Vector2(-46,33),Vector2(-51,25)])
	_rag(leaf)
	# A patch of charcoal gradually builds around the recessed pale character.
	var charcoal:=Color("#3e4341",.22+.78*smoothstep(.07,.80,t))
	for i in 25:
		var y:=-23+2*i
		var left:=-43+sin(i*1.83)*2.2
		var right:=43+cos(i*1.34)*1.7
		draw_line(Vector2(left,y),Vector2(right,y-3.8),charcoal,2.6,true)
	for i in 36:
		var p:=Vector2(-42+posmod(i*47,84),-24+posmod(i*19,47))
		draw_line(p,p+Vector2(1+i%3,-.3),Color("#d9c39270"),.7,true)
	draw_set_transform(Vector2(70,53),-.11,Vector2.ONE)
	draw_string(FOLIO.BRUSH,Vector2(-35,18),"春",HORIZONTAL_ALIGNMENT_CENTER,70,54,Color(PAPER,.60+.40*t))

func _child_drawing(t:float) -> void:
	var curl:=5*(1-smoothstep(.05,.78,t))
	var leaf:=PackedVector2Array([Vector2(-50,-21),Vector2(-45,-32),Vector2(-30,-34),
		Vector2(-9,-32),Vector2(19,-35),Vector2(28,-32),Vector2(38,-14),Vector2(43,-12),
		Vector2(47,-2),Vector2(51,0),Vector2(46,5),Vector2(53,20-curl),
		Vector2(49,24-curl),Vector2(42,26),Vector2(41,29),Vector2(31,30),
		Vector2(29,34),Vector2(23,31),Vector2(17,33),Vector2(8,30),Vector2(4,31),
		Vector2(0,25),Vector2(-14,27),Vector2(-38,29),Vector2(-47,27)])
	draw_colored_polygon(Transform2D(0,Vector2(2,4))*leaf,SHADOW)
	_material(leaf,WORKROOM,Rect2(495,472,278,136))
	_outline(leaf,Color("#bea67c"),.8)
	draw_polyline(PackedVector2Array([Vector2(14,30),Vector2(20,22),Vector2(24,17)]),Color("#a08153"),.9,true)

func _book_chest(t:float) -> void:
	# A bundle of blue cloth and the white edges of the pages show above the rim.
	var front:=PackedVector2Array([Vector2(-50,3),Vector2(25,13),Vector2(25,37),Vector2(-49,25)])
	var side:=PackedVector2Array([Vector2(25,13),Vector2(50,0),Vector2(49,23),Vector2(25,37)])
	var lip:=PackedVector2Array([Vector2(-51,3),Vector2(-22,-13),Vector2(49,-2),Vector2(25,15)])
	draw_colored_polygon(lip,INK)
	draw_colored_polygon(front,Color("#a4794e"))
	draw_colored_polygon(side,Color("#795c42"))
	_material(front,WORKROOM,Rect2(704,354,137,68))
	_material(side,WORKROOM,Rect2(824,379,81,57))
	for i in 3:
		var p:=Vector2(-43+i*4,7+i*6.0)
		draw_polyline(PackedVector2Array([p,p+Vector2(7+i*1.2,-.6),p+Vector2(15,1.1),p+Vector2(23+i*2,2.7)]),Color("#d4aa7180"),.75,false)
	var bundle:=PackedVector2Array([Vector2(-47,1),Vector2(-44,-15),Vector2(-23,-28),Vector2(1,-24),Vector2(20,-26),Vector2(42,-13),Vector2(46,-2),Vector2(23,10)])
	_material(bundle,FACES,Rect2(572,474,300,177))
	draw_colored_polygon(bundle,Color(INDIGO,.44))
	draw_polyline(PackedVector2Array([Vector2(-43,-13),Vector2(-19,-21),Vector2(-4,-12),Vector2(15,-14),Vector2(36,-6)]),Color("#86a3a0"),1.4,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-29,-6),Vector2(6,-11),Vector2(24,-5),Vector2(10,2),Vector2(-24,0)]),PAPER)
	draw_line(Vector2(-24,-3),Vector2(10,-1),OCHRE,1,true)
	draw_polyline(PackedVector2Array([Vector2(0,-26),Vector2(-6,-17),Vector2(-15,-6),Vector2(-23,7)]),Color("#ddce9e"),1.7,true)
	draw_polyline(PackedVector2Array([Vector2(-27,-24),Vector2(-15,-15),Vector2(-6,-17),Vector2(32,4)]),Color("#ddce9e"),1.5,true)
	_outline(front,INK)
	_outline(side,INK)
	var pin:=Vector2(-1,8)
	draw_rect(Rect2(pin-Vector2(6,3),Vector2(12,5)),BRASS)
	var angle:=lerpf(-1.28,.13,smoothstep(.12,.8,t))
	var latch:=Transform2D(angle,pin)*PackedVector2Array([Vector2(-4,0),Vector2(4,0),Vector2(4,10),Vector2(2,14),Vector2(-3,13),Vector2(-4,9)])
	draw_colored_polygon(latch,Color("#d2ac68"))
	_outline(latch,INK,.9)
	draw_circle(pin,1.6,Color("#6d573a"))
	draw_circle(pin+Vector2(0,9).rotated(angle),2.1,INK)

func _lamp_ring(t:float) -> void:
	# Three taps against the ear; the hush after the third leaves the lamp steady.
	var strike:=t*3.9
	var ripple:=fposmod(strike,1.0) if strike<3 else 1.0
	var tremor:=sin(ripple*TAU)*(1-ripple)*2.4
	# One hand supports the dish while another shields the wick. Both come
	# from the painted close-up, along the exact edges of each sleeve.
	var source:=Rect2(612,463,504,254)
	var cut:=PackedVector2Array([Vector2(612,691),Vector2(619,650),Vector2(646,630),
		Vector2(673,631),Vector2(692,637),Vector2(715,630),Vector2(738,629),
		Vector2(751,617),Vector2(768,610),Vector2(790,617),Vector2(801,599),
		Vector2(827,590),Vector2(865,588),Vector2(904,589),Vector2(941,597),
		Vector2(954,562),Vector2(963,551),Vector2(944,544),Vector2(927,537),
		Vector2(919,526),Vector2(927,522),Vector2(912,516),Vector2(910,510),
		Vector2(917,503),Vector2(929,500),Vector2(920,495),Vector2(924,489),
		Vector2(945,479),Vector2(961,477),Vector2(964,468),Vector2(973,463),
		Vector2(986,471),Vector2(1000,476),Vector2(1032,484),Vector2(1050,501),
		Vector2(1059,532),Vector2(1082,553),Vector2(1104,570),Vector2(1116,596),
		Vector2(1104,628),Vector2(1089,651),Vector2(1069,663),Vector2(1049,658),
		Vector2(1026,640),Vector2(1014,621),Vector2(1001,596),Vector2(978,574),
		Vector2(969,593),Vector2(975,602),Vector2(959,624),Vector2(945,632),
		Vector2(939,653),Vector2(934,670),Vector2(943,677),Vector2(930,688),
		Vector2(892,697),Vector2(874,706),Vector2(845,713),Vector2(824,712),
		Vector2(800,717),Vector2(773,713),Vector2(746,702),Vector2(716,699),
		Vector2(683,702),Vector2(644,710)])
	var hands:=Transform2D(0,Vector2(.237,.25),0,Vector2(-60,-32)-source.position*Vector2(.237,.25))*cut
	draw_colored_polygon(Transform2D(0,Vector2(1,3))*hands,SHADOW)
	_material(hands,HANDOFF,source)
	var ring:=Vector2(-11+tremor*.65,5)
	draw_arc(ring,5.4,.38*PI,2.26*PI,22,Color("#6c4e33"),2.5,false)
	draw_arc(ring,5.4,.55*PI,1.98*PI,18,Color("#d9b577"),1.3,false)
	if ripple<1:
		var echo:=Color("#eed9a1",.75*(1-ripple))
		draw_arc(ring,8+11*ripple,PI*.91,PI*1.53,15,echo,1.2,true)
		draw_arc(ring,12+13*ripple,PI*1.08,PI*1.48,10,echo,1.0,true)

func _thumbprint(t:float) -> void:
	var leaf:=PackedVector2Array([Vector2(-51,-29),Vector2(-19,-32),Vector2(2,-28),Vector2(16,-33),Vector2(52,-30),
		Vector2(54,22),Vector2(49,29),Vector2(12,31),Vector2(2,34),Vector2(-9,29),Vector2(-48,31)])
	_rag(leaf)
	draw_polyline(PackedVector2Array([Vector2(2,-28),Vector2(0,-8),Vector2(3,30)]),Color("#bba07a"),1.2,true)
	for i in 2:
		draw_line(Vector2(-43,-17+i*32),Vector2(-3,-19+i*32),Color("#b9a078"),.9,true)
		draw_line(Vector2(9,-18+i*32),Vector2(46,-20+i*32),Color("#b9a078"),.9,true)
	var spread:=smoothstep(.08,.74,t)
	# Only the outer half of the thumb is transferred; the facing leaf stays dry.
	for n in 9:
		var ridge:=PackedVector2Array()
		for j in 22:
			var theta:=lerpf(-PI*.45,PI*.54,j/21.0)
			var x:=cos(theta)*(1+n*1.85)
			var y:=sin(theta)*(3+n*2.05)
			ridge.append(Vector2(-19-x+y*.23,-1+y))
		var pigment:=Color(SEAL,clampf(spread*1.75-n*.09,0,.92))
		draw_polyline(ridge,pigment,.86,false)
	draw_line(Vector2(-8,30),Vector2(-1,32),Color("#a08561"),1,true)
