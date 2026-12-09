extends RefCounted
## Register the figures on the same points of the illustrated shop painting.
## Separate sleeves, lap and feet can then move in the little stage at the bench.
const Cart=preload("res://convoy_art.gd")
const Trial=preload("res://shoe_fitting.gd")
const Plate=preload("res://art/shoe_lane/bench.webp")
const Bench=preload("res://art/shoe_lane/shoe_bench.webp")
const BRUSH=preload("res://folio_art.gd").BRUSH
const REFERENCE:=Vector2(836,470.5)
const BROTHER:=[Vector2(307,168),Vector2(342,154),Vector2(368,142),Vector2(382,120),Vector2(400,111),
	Vector2(419,113),Vector2(432,124),Vector2(438,145),Vector2(430,165),Vector2(416,169),Vector2(415,185),
	Vector2(405,213),Vector2(397,235),Vector2(387,243),Vector2(381,258),Vector2(384,277),Vector2(376,291),
	Vector2(381,343),Vector2(364,350),Vector2(364,357),Vector2(385,361),Vector2(383,366),Vector2(351,367),
	Vector2(348,348),Vector2(340,336),Vector2(326,352),Vector2(314,354),Vector2(309,377),Vector2(316,390),
	Vector2(316,399),Vector2(293,399),Vector2(289,390),Vector2(293,374),Vector2(287,351),Vector2(288,273),
	Vector2(279,270),Vector2(287,247),Vector2(278,242),Vector2(277,224),Vector2(284,216),Vector2(285,190)]
const SISTER:=[Vector2(291,165),Vector2(300,151),Vector2(309,137),Vector2(317,127),Vector2(311,117),
	Vector2(315,102),Vector2(327,94),Vector2(340,94),Vector2(353,101),Vector2(360,117),Vector2(358,128),
	Vector2(352,134),Vector2(364,129),Vector2(378,118),Vector2(389,118),Vector2(390,124),Vector2(382,129),
	Vector2(376,133),Vector2(360,146),Vector2(347,153),Vector2(341,159),Vector2(325,162),Vector2(304,174),
	Vector2(289,184),Vector2(284,177)]
const HE:=[Vector2(553,162),Vector2(571,152),Vector2(576,145),Vector2(574,129),Vector2(581,110),
	Vector2(597,102),Vector2(618,104),Vector2(636,114),Vector2(640,134),Vector2(636,151),
	Vector2(650,160),Vector2(665,170),Vector2(680,198),Vector2(682,227),Vector2(698,247),
	Vector2(707,275),Vector2(704,290),Vector2(681,296),Vector2(677,317),Vector2(684,329),
	Vector2(679,337),Vector2(662,338),Vector2(649,331),Vector2(650,318),Vector2(631,315),
	Vector2(620,322),Vector2(587,324),Vector2(585,319),Vector2(594,309),Vector2(600,303),
	Vector2(575,289),Vector2(559,285),Vector2(547,267),Vector2(544,239),Vector2(554,226),
	Vector2(552,215),Vector2(562,202),Vector2(562,181)]
var outlines:Array[PackedVector2Array]=[]
var uvs:Array[PackedVector2Array]=[]

func _init() -> void:
	for joint:Array in [BROTHER,SISTER,HE]:
		var points:=PackedVector2Array(joint)
		var uv:=PackedVector2Array()
		for p in points: uv.append(p/REFERENCE)
		outlines.append(points)
		uvs.append(uv)

func figure(pen:CanvasItem,id:int,at:Vector2,pivot:Vector2,k:float,angle:float=0,flip:float=1) -> void:
	var scale:=Vector2(k*flip,k)
	pen.draw_set_transform(at-(pivot*scale).rotated(angle),angle,scale)
	pen.draw_polygon(outlines[id],PackedColorArray([Color.WHITE]),uvs[id],Plate)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func stall(board,trial:Trial) -> void:
	var t:float=board.elapsed
	# Sit back to give the small feet the near side of the slabs.
	figure(board,2,Vector2(126,423),Vector2(650,335),.142,-.012*cos(t*2.2))
	board.draw_texture_rect(Bench,Rect2(129,405,52,28),false)
	if board.phase=="prep":
		board.draw_string_outline(BRUSH,Vector2(121,391),"阿禾修鞋",HORIZONTAL_ALIGNMENT_LEFT,-1,16,4,Color("#413e32"))
		board.draw_string(BRUSH,Vector2(121,391),"阿禾修鞋",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#ffe5a9"))
	for i in trial.landed.size():
		var foot:Vector2=trial.landed[i]
		var offset:=Vector2(0,1.3 if i%2 else -1.1)
		board.draw_set_transform(foot+offset,-.18 if i%2 else .14,Vector2.ONE)
		board.draw_ellipse(Vector2.ZERO,2.3,1.08,Color("#65523f8a"),true,-1,true)
		board.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func small_girl(pen:CanvasItem,foot:Vector2,phase:float,face:float,lean:float) -> void:
	# The short jacket and reaching hand are from the shop painting. Her two
	# shoes alternate independently, so a stopped foot stays on its stone.
	var hip:=foot+Vector2(0,-6.1)
	for side:float in [-1.0,1.0]:
		var swing:=sin(phase)*side
		var ankle:=foot+Vector2((side*1.1+swing*2.35)*face,-maxf(0,swing)*1.45)
		pen.draw_polyline(PackedVector2Array([hip+Vector2(side*.7,0),hip.lerp(ankle,.55)+Vector2(.6*face,0),ankle]),Color("#564b47"),2.05,true)
		pen.draw_line(ankle-Vector2(face*.4,0),ankle+Vector2(face*2.3,-.25),Color("#3d3734"),1.8,true)
		pen.draw_line(ankle+Vector2(0,.6),ankle+Vector2(face*1.9,.4),Color("#b49776"),.66,true)
	figure(pen,1,hip+Vector2(-face,-.2),Vector2(301,174),.103,lean,face)

func family(board,trial:Trial,item:Dictionary,road_foot:Vector2,along:Vector2) -> void:
	var t:float=board.elapsed
	var face:float=1.0 if along.x>=0 else -1.0
	var stride:=sin(float(item.s)*.22)*(1.0-float(item.get("brace",0)))
	var brother:=road_foot+Vector2(0,absf(stride)*.75)
	var shoulder:=brother+Vector2(-face*2.5,-17.8)
	var godown:=smoothstep(0.0,Trial.LOWER_TIME,trial.lower)
	var child:=shoulder
	var has_tried:=trial.status=="fitted"
	var phase:=float(item.s)*.21
	var turn:=face
	var lean:=0.0
	if trial.held:
		var forward:=1.0 if trial.status=="trying" else 1.0-smoothstep(0.0,Trial.RETURN_TIME,trial.returning)
		brother.y+=3.0*sin(PI*godown)*forward
		shoulder=brother+Vector2(-face*2.5,-17.8)
		child=shoulder.lerp(trial.sole,godown)
		if trial.status!="trying":
			var home:=road_foot+Vector2(-10,2) if has_tried else shoulder
			child=trial.returned_from.lerp(home,1.0-forward)
		turn=-1.0
		phase=Trial.FIRST_STONE.distance_to(trial.sole)*PI/8.3
		lean=-.12 if trial.close_ink else .035*sin(phase)
	elif has_tried:
		child=road_foot+Vector2(-10,2)
	else:
		child.y+=stride*.3
	figure(board,0,brother,Vector2(315,396),.103,.024*stride,face)
	if not trial.held and not has_tried:
		figure(board,1,child+Vector2(0,3),Vector2(304,175),.099,0,face)
	else:
		small_girl(board,child,phase,turn,lean)
	if trial.held and godown<1.0:
		board.draw_line(brother+Vector2(-face*1.5,-13),child+Vector2(0,-4.5),Color("#c7a37d"),1.35,true)
