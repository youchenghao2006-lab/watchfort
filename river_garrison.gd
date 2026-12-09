extends RefCounted
## Each post has a muster point on an actual road and one opponent per guard.
signal blocked(site:int,kind:int)
signal answered(site:int,bearing:int,kind:int)

const Foes=preload("res://foes.gd")
const Figure=preload("res://guard_figure.gd")
const RoadWalk=preload("res://post_watch_road.gd")
const KIND:=7
const PATROL:=62.0
const PACE:=91.0
const CONTACT:=8.0
const WATCH_STEP:=52.0

class Guard:
	var foot:Vector2
	var facing:=1.0
	var steps:=0.0
	var moving:=false
	var held:=false
	var target:=-1
	var strength:=1.0
	var recover:=0.0
	var strike_in:=0.0
	var last_strike:=-20.0
	var set_shield_at:=-20.0
	var relieved_at:=-20.0
	var shield_facing:=1.0
	var settled_bearing:=0
	var road_lane:=-1
	var marching_order:=false
	var journey:RoadWalk
	var journey_home:=false
	var chase:RoadWalk
	var chase_id:=-1
	var chase_s:=0.0

	func move(to:Vector2,dt:float) -> void:
		var next:=foot.move_toward(to,PACE*dt)
		moving=foot.distance_squared_to(next)>.002
		if moving:
			steps+=foot.distance_to(next)
			if absf(next.x-foot.x)>.06: facing=signf(next.x-foot.x)
		foot=next

class Post:
	var base:Dictionary
	var bearing:=0
	var settled_bearing:=0
	var stationed:=false
	var answer_distance:=0.0
	var station:Vector2
	var tangent:Vector2
	var lanes:Dictionary={}
	var guards:Array[Guard]=[]
	var status:=""

var posts:Dictionary={}
var total_blocks:=0
var _blocked_ids:Dictionary={}
var _muster_points:Dictionary={}

func reset() -> void:
	posts.clear()
	_blocked_ids.clear()
	_muster_points.clear()
	total_blocks=0

# A lane counts at a shared junction only if its own measured path goes
# through this muster point. Two close paths on different banks stay distinct.
func _nearest(board,point:Vector2,lane:int) -> Dictionary:
	var path:PackedVector2Array=board.roadnet.paths[lane]
	var arc:PackedFloat32Array=board.roadnet.distances[lane]
	var best:=INF
	var result:Dictionary={}
	for seg in path.size()-1:
		var a:=path[seg]
		var b:=path[seg+1]
		var foot:=Geometry2D.get_closest_point_to_segment(point,a,b)
		var dist:=foot.distance_squared_to(point)
		if dist<best:
			best=dist
			result={"p":foot,"s":arc[seg]+foot.distance_to(a),"tangent":a.direction_to(b),"distance":dist,"lane":lane,"available":true}
	return result

func muster_point(board,index:int) -> Dictionary:
	if _muster_points.has(index): return _muster_points[index]
	var near:Dictionary={}
	var stand:Vector2=board.slots[index]
	for lane in board.roadnet.approach_count:
		var hit:=_nearest(board,stand,lane)
		if near.is_empty() or hit.distance<near.distance: near=hit
	_muster_points[index]=near
	return near

func watch_point(board,index:int,bearing:int) -> Dictionary:
	if index<0 or index>=board.slots.size() or bearing not in [-1,0,1]: return {}
	var base:=muster_point(board,index)
	if bearing==0: return base
	var key:=Vector2i(index,bearing)
	if _muster_points.has(key): return _muster_points[key]
	var lane:int=base.lane
	var arc:PackedFloat32Array=board.roadnet.distances[lane]
	var stand:Vector2=board.slots[index]
	var radius:=maxf(72.0,sqrt(base.distance)+24.0)
	var s:float=base.s
	# Stop at the last reachable point if the curved bank turns away from
	# camp. Measuring along the lane preserves both bridge approaches.
	for step in range(4,int(WATCH_STEP)+1,4):
		var candidate:=clampf(base.s+bearing*step,0,arc[-1])
		if stand.distance_to(board.roadnet.at(candidate,lane))>radius: break
		s=candidate
	var at:Vector2=board.roadnet.at(s,lane)
	var tangent:Vector2=board.roadnet.at(s-2.0,lane).direction_to(board.roadnet.at(s+2.0,lane))
	var point:={"p":at,"s":s,"tangent":tangent,"distance":stand.distance_squared_to(at),"lane":lane,"available":at.distance_to(base.p)>=12.0}
	_muster_points[key]=point
	return point

func _position_watch(board,post:Post,point:Dictionary,bearing:int) -> void:
	post.bearing=bearing
	post.station=point.p
	post.tangent=point.tangent
	post.lanes=_lanes_at(board,point,bearing)

func patrol_lanes(board,site:int) -> Dictionary:
	if posts.has(site): return posts[site].lanes
	return _lanes_at(board,muster_point(board,site),0)

func _lanes_at(board,point:Dictionary,bearing:int) -> Dictionary:
	var lanes:Dictionary={}
	for lane in board.roadnet.approach_count:
		if lane==point.lane:
			lanes[lane]=point.s
			continue
		var hit:=_nearest(board,point.p,lane)
		if hit.distance<(36.0 if bearing==0 else 1.0): lanes[lane]=hit.s
	return lanes

func add_post(board,index:int) -> void:
	var post:=Post.new()
	post.base=muster_point(board,index)
	var bearing:int=board.towers[index].get("post_watch",0)
	var point:=watch_point(board,index,bearing)
	if not point.get("available",false):
		bearing=0
		point=post.base
		board.towers[index].erase("post_watch")
	_position_watch(board,post,point,bearing)
	post.settled_bearing=bearing
	var stand:Vector2=board.slots[index]
	for ordinal in 3:
		var guard:=Guard.new()
		guard.foot=stand+Vector2(ordinal*3-3,4)
		guard.marching_order=bearing!=0
		post.guards.append(guard)
	posts[index]=post

func change_watch(board,site:int,bearing:int) -> void:
	var post:Post=posts[site]
	var point:=watch_point(board,site,bearing)
	var origin:=watch_point(board,site,post.settled_bearing)
	post.answer_distance=0.0
	if board.phase=="running" and post.stationed and bearing!=post.settled_bearing:
		post.answer_distance=minf(29.0,Vector2(origin.p).distance_to(point.p)*.52)
	if board.phase=="prep": post.settled_bearing=bearing
	_position_watch(board,post,point,bearing)
	for guard in post.guards:
		guard.chase=null
		guard.marching_order=board.phase=="running" or bearing!=0
		if not guard.journey_home: guard.journey=null
		if not guard.held: guard.target=-1

func _journey(board,post:Post,site:int,n:int,capacity:int,homeward:bool) -> RoadWalk:
	var g:=post.guards[n]
	var road:=RoadWalk.new()
	var lane:int=post.base.lane
	var start:float=post.base.s
	if g.road_lane>=0:
		var from:=_nearest(board,g.foot,g.road_lane)
		if g.road_lane==lane:
			start=from.s
		else:
			# Return to the actual common reach before following a new branch.
			var join:=watch_point(board,site,g.settled_bearing)
			var shared:=_nearest(board,join.p,g.road_lane)
			road.along(board.roadnet,g.road_lane,from.s,shared.s)
			start=join.s
	if homeward:
		road.along(board.roadnet,lane,start,post.base.s)
		road.add(board.slots[site]+Vector2(n*3-3,4),-1)
	else:
		var slot_s:=float(post.lanes[lane])+10.0*(n-.5*(capacity-1))
		road.along(board.roadnet,lane,start,slot_s)
		road.add(board.roadnet.at(slot_s,lane)+Vector2(0,4),lane)
	return road

func _approach(board,post:Post,g:Guard,ink:Dictionary,near:Vector2,dt:float) -> void:
	if g.foot.distance_squared_to(near)<16.0*16.0:
		g.chase=null
		g.move(near,dt)
		return
	if g.chase==null or g.chase_id!=ink.id or absf(g.chase_s-float(ink.s))>12.0:
		g.chase=RoadWalk.new()
		g.chase_id=ink.id
		g.chase_s=ink.s
		var lane:int=ink.lane
		var start:=_nearest(board,g.foot,lane)
		if g.road_lane>=0 and g.road_lane!=lane and post.lanes.has(g.road_lane) and start.distance>9.0*9.0:
			var old:=_nearest(board,g.foot,g.road_lane)
			g.chase.along(board.roadnet,g.road_lane,old.s,post.lanes[g.road_lane])
			start.s=post.lanes[lane]
		g.chase.along(board.roadnet,lane,start.s,g.chase_s+10.0)
		g.chase.add(near,lane)
	if g.chase.walk(g,dt,PACE): g.chase=null

func _capacity(tower:Dictionary) -> int:
	return 3 if tower.level==2 and tower.get("alternate",false) else 2

static func idle_foot(station:Vector2,tangent:Vector2,ordinal:int,capacity:int) -> Vector2:
	return station+tangent*(10.0*(ordinal-.5*(capacity-1)))+Vector2(0,4)

const ROLL_LABELS := {
	"building":"搭营", "ready":"营前待更", "marching":"赴哨", "watching":"守哨",
	"closing":"迎墨", "holding":"接盾", "recovering":"整队", "waiting":"候令"
}

func _live_target(board,id:int) -> Dictionary:
	if id>=0:
		for ink:Dictionary in board.shadows:
			if ink.id==id and ink.hp>0 and not ink.get("flying",false): return ink
	return {}

func held_target(board,site:int,ordinal:int) -> Dictionary:
	if board.phase!="running" or not posts.has(site) or ordinal<0 or ordinal>=_capacity(board.towers[site]):
		return {}
	var g:Guard=posts[site].guards[ordinal]
	if not g.held or g.recover>0: return {}
	var ink:=_live_target(board,g.target)
	return ink if ink.get("guard_held",false) else {}

func roll(board,site:int) -> Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	if not posts.has(site) or board.phase not in ["prep","running"]: return rows
	var post:Post=posts[site]
	var capacity:=_capacity(board.towers[site])
	var building:bool=board.construction_progress(site)<1.0
	# A later tower can kill the guard's opponent in the same tick. Resolve
	# IDs against the field as it is now, without changing claims or the AI.
	for n in capacity:
		var g:Guard=post.guards[n]
		var ink:=_live_target(board,g.target)
		var state:="watching"
		if building: state="building"
		elif board.phase=="prep": state="ready"
		elif g.recover>0: state="recovering"
		elif not ink.is_empty(): state="holding" if g.held and ink.get("guard_held",false) else "closing"
		elif g.target>=0 or g.held: state="waiting"
		elif g.marching_order or g.moving: state="marching"
		elif g.steps==0: state="waiting"
		var held:bool=state=="holding"
		rows.append({
			"ordinal":n,"state":state,"label":ROLL_LABELS[state],"foot":painted_foot(post,n),
			"road_lane":g.road_lane,"bearing":post.bearing,"settled_bearing":g.settled_bearing,
			"station":post.station,"station_lane":post.base.lane,"recover":g.recover,
			"enemy_id":int(ink.id) if held else -1,"enemy_kind":int(ink.kind) if held else -1,
			"enemy_lane":int(ink.lane) if held else -1,"enemy_foot":Vector2(ink.p) if held else Vector2.INF
		})
	return rows

func status(board,index:int) -> String:
	if not posts.has(index): return ""
	var post:Post=posts[index]
	var capacity:=_capacity(board.towers[index])
	var resting:=0
	var locks:=0
	for n in capacity:
		var guard:=post.guards[n]
		if guard.recover>0.0: resting+=1
		if guard.held: locks+=1
	return "在岗 %d/%d · 拦截 %d · 整队 %d"%[capacity-resting,capacity,locks,resting]

func _can_reach(post:Post,ink:Dictionary) -> bool:
	var lane:int=ink.get("lane",0)
	return not ink.get("flying",false) and post.lanes.has(lane) and absf(ink.s-float(post.lanes[lane]))<=PATROL

func _claim(post:Post,guard:Guard,live:Dictionary,claimed:Dictionary) -> Dictionary:
	var target:Dictionary=live.get(guard.target,{})
	if not target.is_empty() and target.hp>0 and _can_reach(post,target): return target
	if claimed.get(guard.target)==guard: claimed.erase(guard.target)
	guard.target=-1
	var nearest:=INF
	target={}
	for ink:Dictionary in live.values():
		if ink.hp<=0 or claimed.has(ink.id) or not _can_reach(post,ink): continue
		var dist:=guard.foot.distance_squared_to(ink.p)
		if dist<nearest:
			nearest=dist
			target=ink
	if not target.is_empty():
		guard.target=target.id
		claimed[guard.target]=guard
	return target

func step(board,frame_dt:float) -> void:
	if posts.is_empty(): return
	var live:Dictionary={}
	for ink:Dictionary in board.shadows:
		live[ink.id]=ink
		ink.erase("guard_held")
	var claimed:Dictionary={}
	for site:int in posts:
		var post:Post=posts[site]
		for g in _capacity(board.towers[site]):
			var guard:=post.guards[g]
			if guard.target>=0 and live.has(guard.target): claimed[guard.target]=guard
	for site:int in posts:
		var post:Post=posts[site]
		var tower:Dictionary=board.towers[site]
		var dt:float=board.tower_work_time(site,frame_dt)
		if dt<=0.0: continue
		var capacity:=_capacity(tower)
		for n in post.guards.size():
			var guard:=post.guards[n]
			var previous_foe:=guard.target if guard.held else -1
			guard.held=false
			guard.strike_in=maxf(0,guard.strike_in-dt)
			if n>=capacity or guard.recover>0:
				var home:Vector2=board.slots[site]+Vector2(n*3-3,4)
				if guard.foot.distance_squared_to(home)<.02:
					guard.road_lane=-1
					guard.moving=false
				elif guard.journey_home or guard.marching_order or guard.settled_bearing!=0:
					if not guard.journey_home:
						guard.journey=_journey(board,post,site,n,capacity,true)
						guard.journey_home=true
					guard.journey.walk(guard,dt,PACE)
				else: guard.move(home,dt)
				guard.target=-1
				if guard.recover>0:
					guard.recover=maxf(0,guard.recover-dt)
					if guard.recover<=0.0: guard.strength=1.0
				continue
			if guard.journey_home:
				guard.journey_home=false
				guard.journey=null
				guard.marching_order=true
			var target:Dictionary={}
			if guard.marching_order:
				# A shield already supporting a load stays there, even after that
				# stretch of road falls outside the newly selected patrol.
				if previous_foe>=0: target=live.get(previous_foe,{})
				if target.is_empty() or target.hp<=0:
					if claimed.get(guard.target)==guard: claimed.erase(guard.target)
					guard.target=-1
					if guard.journey==null: guard.journey=_journey(board,post,site,n,capacity,false)
					if guard.journey.walk(guard,dt,PACE):
						guard.journey=null
						guard.marching_order=false
						guard.settled_bearing=post.bearing
						post.settled_bearing=post.bearing
						post.stationed=true
					continue
			else: target=_claim(post,guard,live,claimed)
			if target.is_empty():
				var station:=idle_foot(post.station,post.tangent,n,capacity)
				guard.chase=null
				if post.bearing!=0 and guard.foot.distance_squared_to(station)>12.0*12.0:
					guard.marching_order=true
					guard.journey=_journey(board,post,site,n,capacity,false)
					guard.journey.walk(guard,dt,PACE)
					continue
				guard.move(station,dt)
				if guard.foot.distance_squared_to(station)<1.0:
					guard.road_lane=post.base.lane
					post.stationed=true
				continue
			var approach:Vector2=board.roadnet.at(target.s+9.0,target.lane)-board.roadnet.at(target.s,target.lane)
			if approach.is_zero_approx(): approach=post.tangent*9.0
			# Leave the middle of the widened track open for households. When two
			# enemies bunch up, each shield still reads from its own roadside.
			var flank:=approach.normalized().orthogonal()
			var side:float=[-8.5,8.5,0.0][n]
			var near:=Vector2(target.p)+approach*1.25+flank*side
			if post.bearing!=0 and previous_foe!=guard.target: _approach(board,post,guard,target,near,dt)
			else: guard.move(near,dt)
			if guard.foot.distance_squared_to(near)>CONTACT*CONTACT: continue
			guard.held=true
			target.guard_held=true
			guard.road_lane=target.lane
			post.stationed=true
			guard.facing=-1.0 if target.p.x<guard.foot.x else 1.0
			if previous_foe!=guard.target: guard.set_shield_at=board.elapsed
			guard.shield_facing=guard.facing
			if not _blocked_ids.has(target.id):
				_blocked_ids[target.id]=true
				total_blocks+=1
				if post.answer_distance>0.0 and not guard.marching_order and guard.settled_bearing==post.bearing:
					if post.station.distance_to(target.p)<=post.answer_distance:
						post.answer_distance=0.0
						answered.emit(site,post.bearing,int(target.kind))
				blocked.emit(site,int(target.kind))
			var armored:bool=tower.level==2 and capacity==2
			var durability:=11.0 if armored else 6.0
			guard.strength-=dt*(1.85 if target.get("heavy",false) else 1.0)/durability
			if guard.strength<=0:
				guard.strength=0
				guard.relieved_at=board.elapsed
				guard.recover=4.0 if board.has_link(site,1) else 6.0
				if board.has_link(site,1): board._link_pulse(site,1)
				guard.target=-1
				guard.held=false
				target.erase("guard_held")
				continue
			if guard.strike_in<=0:
				guard.strike_in=1.2
				guard.last_strike=board.elapsed
				board.tower_last_work[site]=board.elapsed
				board.sound_cue.emit("shell_tap")
				if Foes.hurt(board,target,.93 if armored else .62,"guard",guard.foot,0.0,site,n):
					guard.target=-1
					guard.held=false
		var current:=status(board,site)
		if post.status!=current:
			post.status=current
			if board.selected==site: board.changed.emit()

func paint(board) -> void:
	if board.preview_kind==KIND and board.selected>=0:
		_marker(board,board.selected,muster_point(board,board.selected).p)
	if posts.is_empty(): return
	for site:int in posts:
		var post:Post=posts[site]
		var capacity:=_capacity(board.towers[site])
		if board.selected==site:
			_marker(board,site,post.station)
		if board.phase=="prep" or board.construction_progress(site)<1.0: continue
		var order:=[0,1,2]
		order.sort_custom(func(a:int,b:int) -> bool: return post.guards[a].foot.y<post.guards[b].foot.y)
		for n:int in order:
			var g:=post.guards[n]
			var home:Vector2=board.slots[site]+Vector2(n*3-3,4)
			var returning:=n>=capacity or g.recover>0.0
			var alpha:=smoothstep(3.0,11.0,g.foot.distance_to(home)) if returning else smoothstep(0.0,7.0,g.steps)
			if alpha<=0.0: continue
			var pose:=Figure.posture(g.held,returning,g.moving)
			var phase:=Figure.sample_phase(pose,g.steps+n*8.0,board.elapsed,g.set_shield_at,g.last_strike)
			var facing:=g.shield_facing if returning and board.elapsed-g.relieved_at<.12 else g.facing
			var pos:=painted_foot(post,n)
			Figure.draw(board,pos,facing,pose,phase,alpha,board.shield_lamp.rim_phase(board,site,n))
			if not returning and g.strength<.99 and (board.selected==site or (g.held and g.strength<.34)):
				var left:=pos+Vector2(-6,-32)
				board.draw_line(left,left+Vector2(12,0),Color("#31483f"),2.5)
				board.draw_line(left,left+Vector2(12*maxf(0,g.strength),0),Color("#b8e6ad"),1.5)

func painted_foot(post:Post,n:int) -> Vector2:
	var g:=post.guards[n]
	if not g.held and not g.moving: return g.foot
	# On a narrow section the defenders turn slightly sideways. Also open
	# the formation as they cross the threshold shoulder to shoulder.
	var spread:=Vector2.ZERO
	for i in post.guards.size():
		var mate:=post.guards[i]
		if i==n or (not mate.held and not mate.moving): continue
		var apart:=g.foot-mate.foot
		var distance:=apart.length()
		var outward:=apart/maxf(.01,distance)
		if g.moving and mate.moving and not g.held and not mate.held:
			outward.y+=signi(n-i)*.85
		if outward.is_zero_approx(): outward=Vector2(0,signi(n-i))
		else: outward=outward.normalized()
		spread+=outward*(1.0-smoothstep(0.0,25.0,distance))*7.0
	return g.foot+spread.limit_length(6.5)

func _marker(board,site:int,stake:Vector2) -> void:
	board.draw_dashed_line(board.slots[site],stake,Color("#ede1aeaa"),1.5,4,true)
	board.draw_ellipse(stake,10,4,Color("#a9d5b0c4"),false,1.6,true)
