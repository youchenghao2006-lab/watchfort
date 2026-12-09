extends RefCounted

const Roll:=preload("res://gate_roll.gd")
const Road:=preload("res://route_network.gd")
const QUAY:=-1
const GATE:=10000
const PENDING:=-2

static func lane_for(entrance:int,branch:int,approach_count:int) -> int:
	return entrance if branch<0 or branch==entrance else approach_count

static func road_mark(distance:float,length:float) -> int:
	return clampi(roundi(distance/length*GATE),0,GATE-1)

static func filed(progress:Dictionary) -> Dictionary:
	var roll:=Roll.filed(progress)
	if roll.is_empty(): return {}
	var result:Dictionary=progress.get("result",{})
	var chapter:Dictionary=progress.get("watch_counts",{}).get("2",{})
	var trail:Dictionary={}
	for receipt:Dictionary in [result,chapter]:
		if not receipt.has("gate_trail"): continue
		var raw=receipt.gate_trail
		if not raw is Dictionary or not _integer(raw.get("v"),1,1): return {}
		var branch=raw.get("branch")
		if not _integer(branch,-1,1) or raw.get("route")!=receipt.get("route"): return {}
		if receipt.get("gate_roll")!=roll or branch!=receipt.get("waystone_lane",-1): return {}
		var marks=raw.get("marks")
		if not marks is Array or marks.size()!=roll.size(): return {}
		var numbers:Array[int]=[]
		for id in marks.size():
			if not _integer(marks[id],QUAY,GATE) or (marks[id]==GATE)!=(roll[id]=="arrived"): return {}
			numbers.append(int(marks[id]))
		var page:={"v":1,"route":raw.route,"branch":int(branch),"marks":numbers}
		if not trail.is_empty() and trail!=page: return {}
		trail=page
	if trail.is_empty(): return {}
	var passed:=-1
	for receipt:Dictionary in [result,chapter]:
		if receipt.is_empty(): continue
		if receipt.has("waystone_lane") and (not _integer(receipt.waystone_lane,0,1) or receipt.waystone_lane!=trail.branch): return {}
		if receipt.has("waystone_passed"):
			if trail.branch<0 or not _integer(receipt.waystone_passed,0,roll.size()): return {}
			if passed>=0 and passed!=receipt.waystone_passed: return {}
			passed=int(receipt.waystone_passed)
	if passed>=0 and not _crossings_agree(passed,trail): return {}
	return trail

static func _integer(value:Variant,minimum:int,maximum:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value>=minimum and value<=maximum and value==int(value)

static func _crossings_agree(passed:int,trail:Dictionary) -> bool:
	var network:=Road.new()
	var entrance:=0 if trail.route=="homes" else 1
	network.setup(2,entrance)
	var lane:=lane_for(entrance,trail.branch,network.approach_count)
	var lengths:=network.distances[lane]
	var fork:float=lengths[network.paths[lane].find(Road.WAYSTONE_FORK)]/lengths[-1]*GATE
	var certain:=0
	var possible:=0
	for mark:int in trail.marks:
		# At the fork rounding can put either side at the same recorded mark.
		if mark-0.5>=fork: certain+=1
		if mark+0.5>=fork: possible+=1
	return passed>=certain and passed<=possible
