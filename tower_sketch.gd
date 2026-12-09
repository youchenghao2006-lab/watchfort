extends RefCounted

const EDGE := Color("#394e48")
const LIGHT := Color("#f4d88d")
static var _lamplight:GradientTexture2D

static func _prepare_light() -> void:
	if _lamplight!=null: return
	var light:=Gradient.new()
	light.offsets=PackedFloat32Array([0.0,.37,1.0])
	light.colors=PackedColorArray([Color("#fff0a2bd"),Color("#fbc46c65"),Color("#eab05500")])
	_lamplight=GradientTexture2D.new()
	_lamplight.width=96
	_lamplight.height=96
	_lamplight.gradient=light
	_lamplight.fill=GradientTexture2D.FILL_RADIAL
	_lamplight.fill_from=Vector2(.5,.5)
	_lamplight.fill_to=Vector2(1,.5)

static func draw_bridge_light(pen:CanvasItem,seat:Vector2,moment:float) -> void:
	_prepare_light()
	var k:=.78
	pen.draw_set_transform(seat+Vector2(0,15*k),0,Vector2.ONE*k)
	pen.draw_texture_rect(_lamplight,Rect2(-26,-53,62,57),false,Color(1,1,1,.8+.13*sin(moment*3.8)))
	draw_saucer(pen,false,moment,false)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func draw_saucer(pen:CanvasItem,split:bool,moment:float,boosted:bool,pulse:float=0.0) -> void:
	# Narrow foot ring, swelling glazed body and the visible dark pool of oil.
	pen.draw_ellipse(Vector2(0,-15),5.6,1.9,EDGE,true,-1,false)
	pen.draw_colored_polygon(PackedVector2Array([Vector2(-14,-23),Vector2(-10,-23),Vector2(-5,-24),
		Vector2(5,-24),Vector2(10,-23),Vector2(16,-25),Vector2(14,-21),Vector2(9,-17),
		Vector2(4,-15),Vector2(-4,-15),Vector2(-9,-17),Vector2(-12,-20)]),Color("#526f67"))
	pen.draw_colored_polygon(PackedVector2Array([Vector2(-12,-22),Vector2(-5,-21),Vector2(5,-21),
		Vector2(14,-23),Vector2(9,-18.7),Vector2(3,-16.5),Vector2(-4,-17),Vector2(-9,-18.5)]),Color("#8fb4a4"))
	pen.draw_line(Vector2(-7,-19),Vector2(-2,-17.8),Color("#dce6c8"),1.0,false)
	pen.draw_line(Vector2(5.2,-18.25),Vector2(9,-19.7),Color("#789e92"),.75,false)
	pen.draw_ellipse(Vector2(-.5,-22.6),11.5,2.45,Color("#c2d3b3"),true,-1,false)
	pen.draw_ellipse(Vector2(-.5,-22.6),9.1,1.55,Color("#5b5537"),true,-1,false)
	pen.draw_line(Vector2(1,-22.9),Vector2(6,-23),Color("#dec17e"),.8,false)
	if pulse>.03:
		pen.draw_ellipse(Vector2(0,-22.4),3.2+5.4*(1-pulse),.65+1.1*(1-pulse),Color(LIGHT,.76*pulse),false,.9,true)
	_wick(pen,Vector2(13,-24),1.0,moment,boosted,pulse)
	if split: _wick(pen,Vector2(-12,-23),-1.0,moment+2.0,boosted,pulse)

static func _wick(pen:CanvasItem,lip:Vector2,side:float,moment:float,boosted:bool,pulse:float) -> void:
	var root:=lip-Vector2(side*.65,2.3)
	var lean:=(sin(moment*5)*.9+sin(moment*11+.4)*.44+pulse*2.6)*side
	var height:=7.3+sin(moment*6.7)*1.35+(2.0 if boosted else 0.0)+pulse*5.5
	pen.draw_line(lip-Vector2(side*4.2,-1.4),root,Color("#4c3929"),2.4,false)
	pen.draw_line(lip-Vector2(side*4,-.9),lip,Color("#d1bc83"),1.1,false)
	pen.draw_colored_polygon(PackedVector2Array([root+Vector2(-1.4,.8),root+Vector2(lean*.30-2.4,-height*.30),
		root+Vector2(lean*.72-1.15,-height*.72),root+Vector2(lean,-height),
		root+Vector2(lean*.72+1.0,-height*.72),root+Vector2(lean*.30+2.05,-height*.30),
		root+Vector2(1.2,.8)]),Color("#f4ac44"))
	pen.draw_colored_polygon(PackedVector2Array([root+Vector2(-1,.6),root+Vector2(lean*.22-1.2,-height*.22),
		root+Vector2(lean*.65,-height*.65),root+Vector2(lean*.22+1.0,-height*.22),root+Vector2(.8,.6)]),Color("#fff3bc"))
