extends Control
## The ferry's saucer is waiting by the gate when only the escort remains.

const Convoy:=preload("res://convoy_art.gd")
const Gait=preload("res://homeward_gait.gd")
const SAUCER:=preload("res://art/river_oil_lamp.png")
const WICK_FLAME:=preload("res://art/towers/lamp_flame.png")
# Trace the glaze, foot ring and twisted cotton from the prologue painting.
# The cropped bowl faces into the arch here. The wick is the last dark tip.
const OUTLINE:=[
	Vector2(90,199),Vector2(97,182),Vector2(111,171),Vector2(145,157),Vector2(199,146),
	Vector2(258,142),Vector2(313,141),Vector2(367,143),Vector2(423,148),Vector2(469,157),
	Vector2(498,166),Vector2(522,177),Vector2(539,180),Vector2(556,173),Vector2(580,167),
	Vector2(590,166),Vector2(591,172),Vector2(573,178),Vector2(559,184),Vector2(548,193),
	Vector2(556,192),Vector2(560,196),Vector2(559,200),Vector2(539,205),Vector2(525,218),
	Vector2(508,241),Vector2(489,264),Vector2(465,281),Vector2(435,295),Vector2(422,301),
	Vector2(426,319),Vector2(432,332),Vector2(426,341),Vector2(407,350),Vector2(376,357),
	Vector2(341,361),Vector2(290,363),Vector2(252,360),Vector2(217,355),Vector2(193,347),
	Vector2(185,339),Vector2(185,327),Vector2(192,307),Vector2(192,299),Vector2(162,291),
	Vector2(137,279),Vector2(116,260),Vector2(104,240),Vector2(96,219)]
const FOOT:=Vector2(308,359)
const EMBER:=Vector2(588,169)
const SCALE:=Vector2(-.049,.049)

var board:Control
var tail_id:=-1
var tail_foot:=Vector2.ZERO
var tail_along:=Vector2.RIGHT
var tail:Dictionary={}
var gate:=Vector2.ZERO
var proximity:=0.0
var first_light:=0.0
var soft:GradientTexture2D
var saucer_outline:=PackedVector2Array()
var saucer_uv:=PackedVector2Array()

func setup(field:Control) -> void:
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var pigments:=Gradient.new()
	pigments.offsets=PackedFloat32Array([0,.26,.63,1])
	pigments.colors=PackedColorArray([Color("#ffe7a9"),Color("#ffca72bf"),Color("#e69c442e"),Color("#df9a4100")])
	soft=GradientTexture2D.new()
	soft.width=64
	soft.height=64
	soft.gradient=pigments
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(1,.5)
	saucer_outline.clear()
	saucer_uv.clear()
	for p:Vector2 in OUTLINE:
		saucer_outline.append((p-FOOT)*SCALE)
		saucer_uv.append(p/Vector2(679,453))
	tail_id=-1
	hide()

func _process(_delta:float) -> void:
	if not is_instance_valid(board) or board.phase!="running" or board.remaining!=0 or not board.shadows.is_empty() or board.caravan.is_empty():
		if visible:
			tail_id=-1
			tail={}
			hide()
		return
	# Different parties can finish out of launch order after a blockade.
	tail=Gait.rearmost(board.caravan)
	if not visible:
		first_light=board.elapsed
		show()
	var lane:int=tail.lane
	tail_id=int(tail.id)
	tail_along=board.roadnet.at(tail.s-5,lane).direction_to(board.roadnet.at(tail.s+5,lane))
	tail_foot=Vector2(tail.p)+Convoy.roadside(tail_along)
	gate=board.roadnet.paths[lane][-1]
	proximity=1.0-smoothstep(18,315,float(tail.road_left))
	queue_redraw()

func _draw() -> void:
	if tail_id<0 or not is_instance_valid(board): return
	var t:float=board.elapsed
	var reveal:=smoothstep(0,.56,t-first_light)
	var flicker:=.90+.055*sin(t*6.3)+.045*sin(t*10.7)
	var strength:=reveal*(.43+.57*proximity)
	# The last standard catches the light along its existing cloth edges.
	# Repaint the actual pennon on top so the forearm and both tails stay crisp.
	var flag:=tail_foot+Vector2(-tail.get("facing",1.0)*4,-26)
	draw_texture_rect(soft,Rect2(flag-Vector2(12,9),Vector2(24,18)),false,Color(1,.92,.64,.29*reveal))
	Convoy.standard(self,tail_foot,tail_along,tail,board.route=="books",t)
	var seat:=gate+Vector2(11,-1.5)
	var wick:Vector2=seat+(EMBER-FOOT)*SCALE
	var size_warm:=Vector2(24+10*proximity,21+5*proximity)
	draw_texture_rect(soft,Rect2(wick-size_warm,size_warm*2),false,Color(1,.87,.60,strength*.78*flicker))
	# Lay a low reflection along the real sill, behind the foot ring.
	draw_set_transform(seat+Vector2(-5,1),.32,Vector2.ONE)
	draw_texture_rect(soft,Rect2(-15,-3,30,6),false,Color(1,.90,.65,strength*.60))
	draw_set_transform(seat,0,Vector2.ONE)
	draw_polygon(saucer_outline,PackedColorArray([Color(1,.98,.90,reveal)]),saucer_uv,SAUCER)
	var height:=(6.2+4.2*proximity)*flicker
	var flame_size:=Vector2(height*.54,height)
	draw_set_transform(wick,.10*sin(t*6.1)-.09*proximity,Vector2.ONE)
	draw_texture_rect(WICK_FLAME,Rect2(-flame_size*Vector2(.21,.96),flame_size),false,Color(1,.98,.89,reveal))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
