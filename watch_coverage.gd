extends RefCounted
## The thin brush on a road shoulder shows the real acquisition zone.
## Links and secondary impacts can travel farther than the first target.
const Garrison=preload("res://river_garrison.gd")
const Figure=preload("res://guard_figure.gd")
const Folio=preload("res://folio_art.gd")
const FORECAST:=["金线内可点照地面与空中墨影。","金线内可缓住地面墨影。","书楼按时添油，邻近照灯可借光延伸。","金线内可向地面墨影起鼓。","金线内可向地面与空中墨影发梭。","金线内可选地面或空中墨影起雷。","金线内可向地面墨影送风。","金线沿哨位两侧，守卒在路上拦地面墨影。"]
var key:Array=[]
var spans:Array[PackedVector2Array]=[]
var shoulders:Array[PackedVector2Array]=[]
var muster_feet:=PackedVector2Array()
var muster_label:=Rect2()
var muster_facing:=1.0
var muster_roads:=PackedStringArray()

func reset() -> void:
	key.clear()
	spans.clear()
	shoulders.clear()
	muster_feet.clear()
	muster_roads.clear()
	muster_label=Rect2()

func arrange(board,site:int,kind:int,reach:float) -> void:
	var bearing:=int(board.towers[site].get("post_watch",0))
	var escort:int=board._escort_itinerary() if kind==2 and board.mode!="shoe_lane" else -1
	var sketch:bool=kind==Garrison.KIND and board.towers[site].is_empty()
	var next:=[site,kind,reach,bearing,escort,sketch]
	if next==key: return
	reset()
	key=next
	if reach<=0.0: return
	var net=board.roadnet
	if kind==Garrison.KIND:
		var intervals:Dictionary={}
		var posts:Dictionary=board.garrison.patrol_lanes(board,site)
		if sketch:
			var point:Dictionary=board.garrison.muster_point(board,site)
			for ordinal in 2:
				muster_feet.append(Garrison.idle_foot(point.p,point.tangent,ordinal,2))
			if muster_feet[0].y>muster_feet[1].y: muster_feet.reverse()
			muster_facing=-1.0 if point.p.x<board.slots[site].x else 1.0
			muster_label=_label_at(board,point.p,site)
		for lane:int in posts:
			if sketch: muster_roads.append(board.lane_name(lane))
			var at:=float(posts[lane])
			var start:=0.0
			for i in net.edges[lane].size():
				var finish:=float(net.edge_ends[lane][i])
				var a:=maxf(at-reach,start)
				var b:=minf(at+reach,finish)
				if b>a:
					var edge:int=net.edges[lane][i]
					if not intervals.has(edge): intervals[edge]=[]
					intervals[edge].append(Vector2(a-start,b-start))
				start=finish
		for edge:int in intervals:
			for interval:Vector2 in _merge(intervals[edge]):
				_add(_length_section(net.courses[edge],interval.x,interval.y))
	else:
		var seen:Dictionary={}
		var lanes:PackedInt32Array=PackedInt32Array([escort]) if escort>=0 else PackedInt32Array(range(net.approach_count))
		for lane in lanes:
			for edge:int in net.edges[lane]:
				if seen.has(edge): continue
				seen[edge]=true
				for span in circle_sections(net.courses[edge],board.slots[site],reach): _add(span)

static func circle_sections(track:PackedVector2Array,center:Vector2,radius:float) -> Array[PackedVector2Array]:
	var result:Array[PackedVector2Array]=[]
	var current:=PackedVector2Array()
	for i in range(1,track.size()):
		var a:=track[i-1]
		var b:=track[i]
		var length:=a.distance_to(b)
		if length<.001: continue
		var direction:=(b-a)/length
		var projection:=(center-a).dot(direction)
		var gap:=radius*radius-(a+direction*projection-center).length_squared()
		if gap<=0: continue
		var half:=sqrt(gap)
		var left:=maxf(0,projection-half)
		var right:=minf(length,projection+half)
		if right-left<.001: continue
		var from:=a+direction*left
		if current.is_empty() or current[-1].distance_squared_to(from)>.0025:
			if current.size()>1: result.append(current)
			current=PackedVector2Array([from])
		current.append(a+direction*right)
	if current.size()>1: result.append(current)
	return result

static func _merge(ranges:Array) -> Array[Vector2]:
	ranges.sort_custom(func(a:Vector2,b:Vector2) -> bool: return a.x<b.x)
	var merged:Array[Vector2]=[]
	for span:Vector2 in ranges:
		if not merged.is_empty() and span.x<=merged[-1].y+.05:
			merged[-1]=Vector2(merged[-1].x,maxf(merged[-1].y,span.y))
		else: merged.append(span)
	return merged

static func _length_section(track:PackedVector2Array,begin:float,end:float) -> PackedVector2Array:
	var out:=PackedVector2Array()
	var distance:=0.0
	for i in range(1,track.size()):
		var a:=track[i-1]
		var b:=track[i]
		var section:=a.distance_to(b)
		if section<.001: continue
		var from:=maxf(begin,distance)
		var to:=minf(end,distance+section)
		if to>from:
			if out.is_empty(): out.append(a.lerp(b,(from-distance)/section))
			out.append(a.lerp(b,(to-distance)/section))
		distance+=section
		if distance>=end: break
	return out

func _add(span:PackedVector2Array) -> void:
	if span.size()<2: return
	spans.append(span)
	shoulders.append(road_shoulder(span))

static func road_shoulder(span:PackedVector2Array) -> PackedVector2Array:
	var shoulder:=PackedVector2Array()
	for i in span.size():
		var tangent:=span[maxi(0,i-1)].direction_to(span[mini(i+1,span.size()-1)])
		shoulder.append(span[i]+tangent.orthogonal()*7.5)
	return shoulder

func paint(pen:CanvasItem,in_battle:bool) -> void:
	draw_shoulders(pen,shoulders,in_battle)

# The two brush figures use the same idle stance and feet as a freshly built
# two-guard post. The small rehearsal slip distinguishes them from live patrols.
func paint_muster(pen:CanvasItem) -> void:
	if muster_feet.size()!=2: return
	var paper:=muster_label
	var ink:=Vector2(paper.get_center().x,clampf(muster_feet[0].y,paper.position.y,paper.end.y))
	var station:=muster_feet[0].lerp(muster_feet[1],.5)
	pen.draw_line(ink,station,Color("#564c32b8"),1.4,true)
	for foot in muster_feet:
		Figure.draw(pen,foot,muster_facing,Figure.Pose.WATCH,.15,.78)
	pen.draw_texture_rect_region(Folio.PAPER_ART,paper,Rect2(Folio.PAPER_ART.get_size()*.31,Folio.PAPER_ART.get_size()*.19),Color("#eae0bc"))
	pen.draw_rect(paper,Color("#69583d"),false,1.2)
	pen.draw_string(Folio.TYPE,paper.position+Vector2(0,16),"拟设原哨",HORIZONTAL_ALIGNMENT_CENTER,paper.size.x,15,Folio.INK)

func muster_hint(with_links:bool) -> String:
	if muster_roads.is_empty(): return FORECAST[Garrison.KIND]
	var roads:="、".join(muster_roads) if muster_roads.size()<3 else "三路合口"
	var deployment:="只守" if muster_roads.size()==1 else "合守"
	return "%s%s。%s拦地墨，飞墨过盾。"%[deployment,roads,"" if with_links else "\n"]

func _label_at(board,point:Vector2,site:int) -> Rect2:
	var size:=Vector2(72,22)
	var candidates:=[Vector2(0,24),Vector2(53,14),Vector2(-53,14),Vector2(0,-54)]
	var best:=Rect2()
	var lowest:=INF
	for offset:Vector2 in candidates:
		var rect:=Rect2((point+offset-size*.5).round(),size)
		if not board.FIELD.grow(-3).encloses(rect): continue
		var score:=offset.length()
		for i in board.slots.size():
			var stand:Vector2=board.slots[i]
			var art:=Rect2(stand-Vector2(29,51),Vector2(64,66)) if i==site or not board.towers[i].is_empty() else Rect2(stand-Vector2(16,12),Vector2(44,28))
			if rect.intersects(art): score+=100.0
		if score<lowest:
			lowest=score
			best=rect
	return best

static func draw_shoulders(pen:CanvasItem,lines:Array[PackedVector2Array],in_battle:bool) -> void:
	var ink:=Color("#594530",.51 if in_battle else .63)
	var ochre:=Color("#ffe6a1",.73 if in_battle else .89)
	for line in lines:
		pen.draw_polyline(line,ink,3.9,true)
		pen.draw_polyline(line,ochre,1.8,true)
