extends RefCounted
## One journey on surveyed road segments. Entries from the barracks and
## the final few steps to a shoulder are the only free-standing waypoints.
var points:=PackedVector2Array()
var lanes:=PackedInt32Array()
var next:=0

func add(foot:Vector2,lane:int) -> void:
	if not points.is_empty() and points[-1].is_equal_approx(foot):
		lanes[-1]=lane
		return
	points.append(foot)
	lanes.append(lane)

func along(network,lane:int,from_s:float,to_s:float) -> void:
	var path:PackedVector2Array=network.paths[lane]
	var start:int=network.segment_at(from_s,lane)
	var end:int=network.segment_at(to_s,lane)
	add(network.at(from_s,lane),lane)
	if start<end:
		for index in range(start+1,end+1): add(path[index],lane)
	elif start>end:
		for index in range(start,end,-1): add(path[index],lane)
	add(network.at(to_s,lane),lane)

func walk(guard,dt:float,pace:float) -> bool:
	var remaining:=dt
	var before:float=guard.steps
	while next<points.size() and remaining>0.000001:
		var need:float=guard.foot.distance_to(points[next])/pace
		var used:=minf(remaining,need)
		guard.move(points[next],used)
		remaining-=used
		if used<need: break
		guard.road_lane=lanes[next]
		next+=1
	guard.moving=guard.steps-before>.002
	return next==points.size()
