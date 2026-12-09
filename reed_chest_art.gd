extends RefCounted
## The plank grain and the oiled cover come from the chest on Zhou's skiff.
## The broad planes and the hanging ends still read at sixteen pixels wide.
const QUAY:=preload("res://art/quay_rubbing.webp")
const Letters=preload("res://reed_letters.gd")
const CORD:=Color("#d4b786")
const WOOD_RIM:=Color("#543f2b")
static var front:=PackedVector2Array([Vector2(-8,0),Vector2(5,0),Vector2(5,6),Vector2(-8,6)])
static var top:=PackedVector2Array([Vector2(-8,0),Vector2(-5.0,-2.8),Vector2(8,-2.8),Vector2(5,0)])
static var side_panel:=PackedVector2Array([Vector2(5,0),Vector2(8,-2.8),Vector2(8,3.5),Vector2(5,6)])
static var front_uv:=PackedVector2Array([Vector2(.470,.679),Vector2(.529,.679),Vector2(.529,.738),Vector2(.470,.738)])
static var top_uv:=PackedVector2Array([Vector2(.478,.514),Vector2(.493,.488),Vector2(.542,.484),Vector2(.526,.514)])
static var side_uv:=PackedVector2Array([Vector2(.673,.683),Vector2(.701,.678),Vector2(.701,.719),Vector2(.673,.725)])

static func draw(pen:CanvasItem,beam:Vector2,face:float,sway:float,mark:int,scale_factor:float=1.0) -> void:
	if mark<0 or mark>=Letters.MARKS.size(): return
	var at:=beam+Vector2(-face*sway*.7,5.0)*scale_factor
	pen.draw_set_transform(at,sway*.045,Vector2.ONE*scale_factor)
	for side:float in [-1.0,1.0]:
		var sling:=PackedVector2Array([Vector2(side*2.5,-4.9),Vector2(side*7.2,0),Vector2(side*7.1,3.0)])
		pen.draw_polyline(sling,WOOD_RIM,2.1,true)
		pen.draw_polyline(sling,CORD,.9,true)
	pen.draw_polygon(front,PackedColorArray([Color(1.28,1.18,1.04)]),front_uv,QUAY)
	pen.draw_polygon(side_panel,PackedColorArray([Color(.90,.83,.70)]),side_uv,QUAY)
	pen.draw_polygon(top,PackedColorArray([Color(1.25,1.2,1.05)]),top_uv,QUAY)
	pen.draw_polyline(PackedVector2Array([Vector2(-8,0),Vector2(5,0),Vector2(8,-2.8)]),Color("#bb9b71"),.75,true)
	pen.draw_polyline(PackedVector2Array([Vector2(-8,0),Vector2(-8,6),Vector2(5,6),Vector2(8,3.5)]),WOOD_RIM,.9,true)
	match mark:
		0:
			_wrap(pen,.2,-4.7,3.4,Color("#69bdab"),Color("#427e74"))
		1:
			_wrap(pen,-5.5,-5.5,2.15,Color("#f1e4bf"),Color("#b6ae92"))
			_wrap(pen,.7,.7,2.15,Color("#f1e4bf"),Color("#b6ae92"))
		2:
			_corner_knot(pen,sway)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# One continuous band folds across the lid and down over the front board.
static func _wrap(pen:CanvasItem,top_x:float,bottom_x:float,width:float,cloth:Color,fold:Color) -> void:
	pen.draw_colored_polygon(PackedVector2Array([Vector2(top_x,0),Vector2(top_x+2.8,-2.7),
		Vector2(top_x+2.8+width,-2.7),Vector2(top_x+width,0)]),cloth.lightened(.13))
	pen.draw_colored_polygon(PackedVector2Array([Vector2(top_x,0),Vector2(top_x+width,0),
		Vector2(bottom_x+width,5.9),Vector2(bottom_x,5.9)]),cloth)
	pen.draw_line(Vector2(top_x,.1),Vector2(bottom_x,5.75),fold,.65,true)

static func _corner_knot(pen:CanvasItem,sway:float) -> void:
	var red:=Color("#cd6748")
	var light:=Color("#f2946c")
	var dark:=Color("#84422e")
	var bend:=sway*.85
	pen.draw_polyline(PackedVector2Array([Vector2(-6.2,-1.25),Vector2(1.6,-1.45),Vector2(4.2,.4)]),red,1.75,true)
	pen.draw_colored_polygon(PackedVector2Array([Vector2(3.9,.4),Vector2(5.0,1.1),Vector2(3.9+bend,6.8),
		Vector2(2.1+bend,5.3),Vector2(2.9,2.3)]),red)
	pen.draw_colored_polygon(PackedVector2Array([Vector2(4.0,.9),Vector2(5.4,.5),Vector2(8.7,3.5+bend),
		Vector2(8.1,5.2+bend),Vector2(5.8,3.4)]),light)
	pen.draw_polyline(PackedVector2Array([Vector2(4.2,.7),Vector2(1.0,-.6),Vector2(.1,-2.7),
		Vector2(2.0,-3.0),Vector2(4.3,.6),Vector2(5.6,-3.0),Vector2(7.2,-3.1),Vector2(7.4,-1.4),Vector2(4.8,1)]),red,1.55,true)
	pen.draw_line(Vector2(3.8,.0),Vector2(5.2,1.6),dark,2.0,true)
	pen.draw_line(Vector2(3.65,.0),Vector2(4.9,1.2),light,1.15,true)
