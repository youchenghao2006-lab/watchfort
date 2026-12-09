extends RefCounted

const QUAY := Vector2(51,530)
const WEST_FORK := Vector2(155,530)
const MULBERRY_TURN := Vector2(207,357)
const WAYSTONE_FORK := Vector2(425,426)
const WAYSTONE_MERGE := Vector2(575,311)
const OUTER_BEND := Vector2(569,548)
const DYKE_MERGE := Vector2(617,311)
const GATE := Vector2(647,278)
const SHOE_BENCH_LANE:=1
const SHOE_BENCH_AT:=240.0
const SHOE_INK_LANES:=[0,1,0,1,0,1,0,1,1,0,1,0,0,1,1,0,1,0]
# These two timber spans sit between the actual banks. Their shore paths
# meet the decks along the same tangent as the boat carts and pedestrians.
const FERRY_BRIDGE := [Vector2(314,483),Vector2(411,439)]
const MILL_BRIDGE := [Vector2(285,328),Vector2(369,328)]
const NAMES := [["渡桥道","桑陌"],["渡桥道","纸坊巷"],["渡桥道","纸坊巷","东堤"]]
const PIGMENTS := [Color("#8b593c"), Color("#426b63"), Color("#68577b")]
const SURFACES := [preload("res://art/field/road_stone.png"), preload("res://art/field/road_earth.png"),
	preload("res://art/field/road_dyke.png")]
const BRIDGE := preload("res://art/field/timber_bridge.png")
const TRACK_TINTS := [Color("#fff6eb"), Color("#f4f3eb"), Color("#f4fafb")]
const TRACK_WIDTHS := [33.0, 31.0, 29.0]
const DECK_WIDTHS := [39.0, 37.0]
const DRILL_NAMES := {"dike_post":["石塘正埠","圩田小埠"], "reed_mail":["南岸长堤","芦汊邮路","外河圩道"], "shoe_lane":["南桥长湾","北桥鞋巷"]}

enum Reach { QUAYSIDE, STONE_BANK, FERRY_DECK, EAST_LANDING, INN_TRACK, MILL_LANE, MULBERRY_BANK,
	MILL_DECK, MILL_ORCHARD, NORTH_BANK, OUTER_BANK, GATE_ORCHARD, DYKE_BANK, SILL,
	DITCH_APPROACH, DIKE_POST_BANK, REED_BANK, ESTUARY, SHOE_ORCHARD }
# A reach starts at a junction or bridgehead. Triples after the first
# point are the two Bezier handles and the next point reached by the road.
const STROKES := [
	[QUAY, Vector2(83,534),Vector2(118,550),WEST_FORK],
	[WEST_FORK, Vector2(180,516),Vector2(180,492),Vector2(215,480),
		Vector2(250,468),Vector2(286,495.7),FERRY_BRIDGE[0]],
	FERRY_BRIDGE,
	[FERRY_BRIDGE[1], Vector2(418,435.8),Vector2(416,426),WAYSTONE_FORK],
	[WEST_FORK, Vector2(180,516),Vector2(157,482),Vector2(177,448),
		Vector2(193,421),Vector2(209,418),Vector2(207,396)],
	[Vector2(49,364), Vector2(106,352),Vector2(134,411),Vector2(173,411),
		Vector2(194,411),Vector2(208,407),Vector2(207,396)],
	[Vector2(207,396), Vector2(206,382),Vector2(199,367),MULBERRY_TURN,
		Vector2(222,338),Vector2(251,328),MILL_BRIDGE[0]],
	MILL_BRIDGE,
	[MILL_BRIDGE[1], Vector2(395,328),Vector2(419,338),Vector2(421,364),
		Vector2(423,390),Vector2(402,402),Vector2(409,416),
		Vector2(412.5,423),Vector2(418,426),WAYSTONE_FORK],
	[WAYSTONE_FORK, Vector2(444,426),Vector2(465,442),Vector2(493,426),
		Vector2(522,409.4),Vector2(515,377),Vector2(535,350),
		Vector2(547,333.8),Vector2(560,319),WAYSTONE_MERGE],
	[WAYSTONE_FORK, Vector2(443,426),Vector2(464,448),Vector2(466,477),
		Vector2(468,506),Vector2(472,524),Vector2(500,536),
		Vector2(524,546.3),Vector2(547,551),OUTER_BEND,
		Vector2(610,542.4),Vector2(653,504),Vector2(657,466),
		Vector2(661,428),Vector2(608,419),Vector2(581,390),
		Vector2(554,361),Vector2(550,324.3),WAYSTONE_MERGE],
	[WAYSTONE_MERGE, Vector2(591,302.5),Vector2(600,319),DYKE_MERGE],
	[Vector2(815,610), Vector2(772,611),Vector2(701,580),Vector2(702,550),
		Vector2(703,520),Vector2(763,508),Vector2(752,470),
		Vector2(742,435.5),Vector2(680,440),Vector2(691,406),
		Vector2(698,384.4),Vector2(759,385),Vector2(753,349),
		Vector2(749,325),Vector2(711,316),Vector2(678,321),
		Vector2(645,326),Vector2(637,343),Vector2(619,341),
		Vector2(597,338.5),Vector2(601,318.5),DYKE_MERGE],
	[DYKE_MERGE, Vector2(631,304.4),Vector2(636,288),GATE],
	[Vector2(51,391), Vector2(95,378),Vector2(131,400),Vector2(164,421),
		Vector2(197,442),Vector2(233,442),Vector2(259,462),
		Vector2(281,479),Vector2(293,492.5),FERRY_BRIDGE[0]],
	[WAYSTONE_FORK, Vector2(450,426),Vector2(455,462),Vector2(475,478),
		Vector2(494,493.2),Vector2(528,493),Vector2(550,478),
		Vector2(579,458.2),Vector2(578,430),Vector2(560,405),
		Vector2(541,378.6),Vector2(542,328.5),WAYSTONE_MERGE],
	[MILL_BRIDGE[1], Vector2(393,328),Vector2(399,318),Vector2(419,320),
		Vector2(449,323),Vector2(445,351),Vector2(474,351),
		Vector2(498,351),Vector2(498,327),Vector2(523,331),
		Vector2(545,334.5),Vector2(550,324.3),WAYSTONE_MERGE],
	[Vector2(843,492), Vector2(804,508),Vector2(757,499),Vector2(744,470),
		Vector2(727,432),Vector2(758,417),Vector2(779,404),
		Vector2(809,385.4),Vector2(817,355),Vector2(793,331),
		Vector2(767,305),Vector2(732,312),Vector2(707,323),
		Vector2(680,334.9),Vector2(661,350),Vector2(637,343),
		Vector2(613,336),Vector2(602,318.5),DYKE_MERGE],
	[MILL_BRIDGE[1], Vector2(392,328),Vector2(410,345),Vector2(437,331),
		Vector2(463,317.5),Vector2(477,292),Vector2(501,294),
		Vector2(524,296),Vector2(529,312),Vector2(548,315),
		Vector2(560,317),Vector2(566,316),WAYSTONE_MERGE],
]
const MAIN_REACHES := [Reach.QUAYSIDE,Reach.STONE_BANK,Reach.FERRY_DECK,Reach.EAST_LANDING,
	Reach.NORTH_BANK,Reach.GATE_ORCHARD,Reach.SILL]
const MULBERRY_REACHES := [Reach.QUAYSIDE,Reach.INN_TRACK,Reach.MULBERRY_BANK,Reach.MILL_DECK,
	Reach.MILL_ORCHARD,Reach.NORTH_BANK,Reach.GATE_ORCHARD,Reach.SILL]
const PAPER_REACHES := [Reach.MILL_LANE,Reach.MULBERRY_BANK,Reach.MILL_DECK,Reach.MILL_ORCHARD,
	Reach.OUTER_BANK,Reach.GATE_ORCHARD,Reach.SILL]
const DYKE_REACHES := [Reach.DYKE_BANK,Reach.SILL]

var paths:Array[PackedVector2Array]=[]
var distances:Array[PackedFloat32Array]=[]
var edges:Array[PackedInt32Array]=[]
var edge_ends:Array[PackedFloat32Array]=[]
var courses:Array[PackedVector2Array]=[]
var watch:=0
var approach_count:=0
var layout:="story"

func setup(wave:int,escort_entrance:int=-1,field_layout:String="story") -> void:
	watch=wave
	layout=field_layout
	if courses.is_empty():
		for stroke:Array in STROKES: courses.append(_sample(stroke))
	paths.clear()
	distances.clear()
	edges.clear()
	edge_ends.clear()
	match layout:
		"shoe_lane":
			var doorstep:=[Reach.GATE_ORCHARD,Reach.SILL]
			_add_lane(MAIN_REACHES.slice(0,4)+[Reach.OUTER_BANK]+doorstep)
			_add_lane(MULBERRY_REACHES.slice(0,4)+[Reach.SHOE_ORCHARD]+doorstep)
		"dike_post":
			var shared:=[Reach.FERRY_DECK,Reach.EAST_LANDING,Reach.DIKE_POST_BANK,Reach.GATE_ORCHARD,Reach.SILL]
			_add_lane([Reach.QUAYSIDE,Reach.STONE_BANK]+shared)
			_add_lane([Reach.DITCH_APPROACH]+shared)
		"reed_mail":
			_add_lane(MAIN_REACHES.slice(0,4)+[Reach.OUTER_BANK,Reach.GATE_ORCHARD,Reach.SILL])
			_add_lane(PAPER_REACHES.slice(0,3)+[Reach.REED_BANK,Reach.GATE_ORCHARD,Reach.SILL])
			_add_lane([Reach.ESTUARY,Reach.SILL])
		_:
			_add_lane(MAIN_REACHES)
			_add_lane(MULBERRY_REACHES if watch==0 else PAPER_REACHES)
			if watch==2: _add_lane(DYKE_REACHES)
	approach_count=paths.size()
	if wave>0 and not DRILL_NAMES.has(layout) and escort_entrance in [0,1]:
		var incoming:Array=MAIN_REACHES if escort_entrance==0 else PAPER_REACHES
		var outgoing:Array=PAPER_REACHES if escort_entrance==0 else MAIN_REACHES
		var alternate:=incoming.slice(0,4)
		alternate.append_array(outgoing.slice(4))
		_add_lane(alternate)

func lane_name(lane:int) -> String:
	return DRILL_NAMES.get(layout,NAMES[watch])[lane]

func _sample(stroke:Array) -> PackedVector2Array:
	if stroke.size()==2: return PackedVector2Array(stroke)
	var points:=PackedVector2Array([stroke[0]])
	for i in range(0,stroke.size()-1,3):
		var a:Vector2=stroke[i]
		var b:Vector2=stroke[i+1]
		var c:Vector2=stroke[i+2]
		var d:Vector2=stroke[i+3]
		var steps:=ceili((a.distance_to(b)+b.distance_to(c)+c.distance_to(d))/4.0)
		for j in range(1,steps):
			points.append(a.bezier_interpolate(b,c,d,float(j)/steps))
		points.append(d)
	return points

func _add_lane(reaches:Array) -> void:
	var points:=PackedVector2Array()
	var arc:=PackedFloat32Array([0.0])
	var ends:=PackedFloat32Array()
	for id:int in reaches:
		var course:=courses[id]
		if points.is_empty(): points.append(course[0])
		for i in range(1,course.size()):
			arc.append(arc[-1]+points[-1].distance_to(course[i]))
			points.append(course[i])
		ends.append(arc[-1])
	paths.append(points)
	distances.append(arc)
	edges.append(PackedInt32Array(reaches))
	edge_ends.append(ends)

func lane_for_enemy(index:int) -> int:
	if layout=="shoe_lane": return SHOE_INK_LANES[posmod(index,SHOE_INK_LANES.size())]
	if layout=="dike_post": return [0,0,1,1,0,1][posmod(index,6)]
	if layout=="reed_mail": return [1,2,0,1,0,2][posmod(index,6)]
	if watch==0: return 1 if index%4 in [1,2] else 0
	if watch==1: return (index/2)%2
	return [0,1,2,0,2,1][posmod(index,6)]

func segment_at(s:float,lane:int) -> int:
	var arc:=distances[lane]
	return clampi(arc.bsearch(s,false)-1,0,arc.size()-2)

func at(s:float,lane:int=0) -> Vector2:
	return on_segment(s,lane,segment_at(s,lane))

func on_segment(s:float,lane:int,segment:int) -> Vector2:
	var arc:=distances[lane]
	var u:=clampf(inverse_lerp(arc[segment],arc[segment+1],s),0,1)
	return paths[lane][segment].lerp(paths[lane][segment+1],u)

func place(item:Dictionary) -> void:
	var lane:int=item.get("lane",0)
	var s:float=item.s
	var seg:=segment_at(s,lane)
	item.p=on_segment(s,lane,seg)
	var travel_x:=paths[lane][seg+1].x-paths[lane][seg].x
	if absf(travel_x)>.001: item.facing=signf(travel_x)
	var ends:=edge_ends[lane]
	var ids:=edges[lane]
	var reach:=mini(ends.bsearch(s,false),ids.size()-1)
	item.road_left=ends[-1]-s
	item.edge=ids[reach]
	item.edge_s=s-(ends[reach-1] if reach>0 else 0.0)
	item.edge_left=ends[reach]-s
	item.next_edge=ids[reach+1] if reach+1<ids.size() else -1

func paint(pen:CanvasItem) -> void:
	pen.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	var seen:Dictionary={}
	for lane in approach_count:
		for id:int in edges[lane]:
			if seen.has(id): continue
			seen[id]=true
			if id in [Reach.MILL_DECK,Reach.FERRY_DECK]:
				_ribbon(pen,courses[id],DECK_WIDTHS[1 if id==Reach.MILL_DECK else 0],BRIDGE,Color.WHITE,false)
			else:
				_ribbon(pen,courses[id],TRACK_WIDTHS[lane],SURFACES[lane],TRACK_TINTS[lane],true)

func _ribbon(pen:CanvasItem,track:PackedVector2Array,width:float,material:Texture2D,tint:Color,road:bool) -> void:
	var length:=0.0
	for i in range(1,track.size()):
		length+=track[i-1].distance_to(track[i])
	var vertices:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var colors:=PackedColorArray()
	var triangles:=PackedInt32Array()
	var travelled:=0.0
	# Feather just the dirt shoulders. The illustrated bridge carries its own
	# transparent outline, including the ends of the low wooden posts.
	var bands:=PackedFloat32Array([0.0,.18,.82,1.0]) if road else PackedFloat32Array([0.0,1.0])
	for i in track.size():
		var center:=track[i]
		var before:=track[maxi(i-1,0)].direction_to(center)
		var after:=center.direction_to(track[mini(i+1,track.size()-1)])
		var tangent:=(before+after).normalized()
		var normal:=Vector2(-tangent.y,tangent.x)
		var miter:=1.0/maxf(.6,tangent.dot(after if i+1<track.size() else before))
		if i>0: travelled+=track[i-1].distance_to(center)
		var u:=travelled/length
		if road: u=travelled/(width*3.35)
		for j in bands.size():
			var v:=bands[j]
			var edge:=width*(v-.5)
			if road:
				var grain:=sin(center.x*.093+center.y*.072+v*5.7)
				edge+=grain*.68
			vertices.append(center+normal*edge*miter)
			uvs.append(Vector2(u,v))
			var pigment:=tint
			if road and (j==0 or j==bands.size()-1): pigment.a=0.0
			colors.append(pigment)
			if i>0 and j>0:
				var k:=vertices.size()-1
				var n:=bands.size()
				triangles.append_array(PackedInt32Array([k-n-1,k-n,k,k-n-1,k,k-1]))
	RenderingServer.canvas_item_add_triangle_array(pen.get_canvas_item(),triangles,vertices,
		colors,uvs,PackedInt32Array(),PackedFloat32Array(),material.get_rid())

func paint_guide(pen:CanvasItem,lane:int,time:float) -> void:
	# Broken brush marks leave the material of the road visible between them.
	# The tip and both ends of each stroke follow real distances along the bend.
	var edge:Color=PIGMENTS[lane].darkened(.3)
	var face:=Color("#f4e3b6")
	var limit:=distances[lane][-1]-10.0
	var s:=fposmod(time*13.0,66.0)
	while s<limit:
		var first:=maxf(s-23.0,0.0)
		var brush:=PackedVector2Array()
		for j in 7: brush.append(at(lerpf(first,s,j/6.0),lane))
		if s>first:
			pen.draw_polyline(brush,edge,3.0,true)
			pen.draw_polyline(brush,face,1.35,true)
		var p:=at(s,lane)
		var along:=at(s-2.0,lane).direction_to(at(s+2.0,lane))
		var cross:=along.orthogonal()*3.0
		var chevron:=PackedVector2Array([p-along*4.5+cross,p+along,p-along*4.5-cross])
		pen.draw_polyline(chevron,edge,3.2,true)
		pen.draw_polyline(chevron,face,1.4,true)
		s+=66.0
