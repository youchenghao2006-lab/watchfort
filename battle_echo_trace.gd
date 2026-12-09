extends RefCounted
## A small circular notebook of near-gate road distances. Neither tower
## states nor entity dictionaries are copied into the notebook or a save.
const Roads=preload("res://route_network.gd")
const Foes=preload("res://foes.gd")
const WINDOW_MS:=4000
const SAMPLE_MS:=120
const CAPACITY:=36
const MAX_ACTORS:=64
const NEAR_GATE:=560.0
const PARTY_REACH:=108.0
var ring:Array[Dictionary]=[]
var head:=0
var next_ms:=0
var frozen:Dictionary={}

func reset() -> void:
	ring.clear()
	head=0
	next_ms=0
	frozen={}

static func _arc(roads,lane:int,s:float) -> int:
	return roundi(clampf(s,0,roads.distances[lane][-1])*10.0)

static func _actors(board,group:Array,foes:bool) -> PackedInt32Array:
	var data:=PackedInt32Array()
	for item:Dictionary in group:
		if item.get("road_left",INF)>NEAR_GATE: continue
		if foes and (item.hp<=0 or item.get("unfold_at",-1.0)>board.elapsed): continue
		data.append(item.id)
		data.append(item.lane)
		data.append(_arc(board.roadnet,item.lane,item.s))
		if data.size()>=MAX_ACTORS*3: break
	return data

func observe(board) -> void:
	var ms:=roundi(board.tide_time*1000.0)
	if ms<next_ms: return
	next_ms=(floori(ms/float(SAMPLE_MS))+1)*SAMPLE_MS
	var row:={"ms":ms,"inks":_actors(board,board.shadows,true),"parties":_actors(board,board.caravan,false)}
	if ring.size()<CAPACITY: ring.append(row)
	else:
		ring[head]=row
		head=(head+1)%CAPACITY

static func _arc_for(data:PackedInt32Array,id:int,lane:int) -> int:
	for i in range(0,data.size(),3):
		if data[i]==id and data[i+1]==lane: return data[i+2]
	return -1

func seal(board,lethal:Dictionary,previous_s:float,dt:float) -> void:
	var end:=roundi(board.tide_time*1000.0)
	var lane:int=lethal.lane
	var id:int=lethal.id
	var rows:Array=[]
	for i in ring.size():
		var row:=ring[(head+i)%ring.size()]
		if row.ms<end-WINDOW_MS or row.ms>=end: continue
		var arc:=_arc_for(row.inks,id,lane)
		if arc<0:
			rows.clear() # A newly unfolded drop only has a short history of its own.
			continue
		rows.append([row.ms,arc,row.parties])
	var last_step:=end-roundi(dt*1000.0)
	if previous_s>=0 and dt>0 and last_step>=end-WINDOW_MS and last_step<end and (rows.is_empty() or last_step>rows[-1][0]):
		# The gate can fail between sampling ticks. A new ink drop may have
		# been visible for a single physics step before reaching the sill.
		rows.append([last_step,_arc(board.roadnet,lane,previous_s),PackedInt32Array()])
	if rows.is_empty(): return
	rows.append([end,_arc(board.roadnet,lane,lethal.s),_actors(board,board.caravan,false)])
	var start:int=rows[0][0]
	var samples:Array=[]
	for row:Array in rows: samples.append([int(row[0])-start,int(row[1])])
	var ink:={"id":id,"kind":int(lethal.kind),"lane":lane,"samples":samples}
	frozen={"v":1,"wave":int(board.wave),"route":str(board.route),"entrance":board.escort_lane() if board.roadnet.paths.size()>board.roadnet.approach_count else -1,
		"duration_ms":end-start,"ink":ink}
	var witness:=_nearby_party(board.roadnet,rows,lane,start)
	if not witness.is_empty(): frozen.party=witness

static func _piece(roads,lane:int,s:float) -> Dictionary:
	var ends:PackedFloat32Array=roads.edge_ends[lane]
	var i:=mini(ends.bsearch(s,false),ends.size()-1)
	var start:=0.0 if i==0 else ends[i-1]
	var edge:int=roads.edges[lane][i]
	return {"edge":edge,"offset":s-start,"left":ends[i]-s}

static func _gap(roads,a_lane:int,a:float,b_lane:int,b:float) -> float:
	if a_lane==b_lane: return absf(a-b)
	var first:=_piece(roads,a_lane,a)
	var second:=_piece(roads,b_lane,b)
	if first.edge==second.edge: return absf(first.offset-second.offset)
	# Opposite banks may be close on screen. Count only a physically shared
	# end of two reaches, at the distance the parties would travel via it.
	var a_path:PackedVector2Array=roads.courses[first.edge]
	var b_path:PackedVector2Array=roads.courses[second.edge]
	var nearest:=INF
	for ai in [0,-1]:
		for bi in [0,-1]:
			if a_path[ai].distance_squared_to(b_path[bi])>.01: continue
			nearest=minf(nearest,(first.offset if ai==0 else first.left)+(second.offset if bi==0 else second.left))
	return nearest

static func _nearby_party(roads,rows:Array,ink_lane:int,start:int) -> Dictionary:
	var candidates:Dictionary={}
	var best:Dictionary={}
	# Only a continuous, co-observed stretch can be published. The one
	# extra physics sample of the fatal shadow has no corresponding flag.
	for row:Array in rows:
		var t:int=row[0]-start
		var parties:PackedInt32Array=row[2]
		for i in range(0,parties.size(),3):
			var id:=parties[i]
			var lane:=parties[i+1]
			var s:=parties[i+2]
			var distance:=_gap(roads,ink_lane,row[1]*.1,lane,s*.1)
			if distance>PARTY_REACH:
				candidates.erase(id)
				continue
			var candidate:Dictionary=candidates.get(id,{})
			if candidate.is_empty() or t-int(candidate.samples[-1][0])>270:
				candidate={"id":id,"lane":lane,"samples":[],"closest":distance}
				candidates[id]=candidate
			candidate.samples.append([t,s])
			candidate.closest=minf(candidate.closest,distance)
			if best.is_empty() or candidate.samples.size()>best.samples.size() or (candidate.samples.size()==best.samples.size() and candidate.closest<best.closest):
				best=candidate
	if best.is_empty(): return {}
	return {"id":best.id,"lane":best.lane,"samples":best.samples}

static func network(record:Dictionary) -> Roads:
	var roads:=Roads.new()
	roads.setup(int(record.wave),int(record.entrance),"story")
	return roads

static func actor_at(actor:Dictionary,t_ms:float,roads:Roads) -> Dictionary:
	var samples:Array=actor.get("samples",[])
	if samples.is_empty() or t_ms<samples[0][0] or t_ms>samples[-1][0]: return {}
	var i:=0
	while i+1<samples.size() and samples[i+1][0]<t_ms: i+=1
	var a:Array=samples[i]
	var b:Array=samples[mini(i+1,samples.size()-1)]
	var blend:=0.0 if a[0]==b[0] else inverse_lerp(a[0],b[0],t_ms)
	var lane:=int(actor.lane)
	var units:=lerpf(a[1],b[1],blend)
	var lane_length:=float(roads.distances[lane][-1])
	var s:=lane_length if is_equal_approx(units,roundf(lane_length*10.0)) else units*.1
	var along:=roads.at(s-2.0,lane).direction_to(roads.at(s+2.0,lane))
	var waiting:bool=a[0]!=b[0] and a[1]==b[1]
	var pose:={"id":int(actor.id),"lane":lane,"s":s,"p":roads.at(s,lane),"along":along,"facing":-1.0 if along.x<0.0 else 1.0,"waiting":waiting,"brace":1.0 if waiting else 0.0}
	if actor.has("kind"): pose.kind=int(actor.kind)
	return pose

static func _integer(value:Variant,low:int,high:int) -> bool:
	return (value is int or value is float) and value>=low and value<=high and value==int(value)

static func _clean_actor(raw:Variant,roads:Roads,route:String,duration:int,ink:bool) -> Dictionary:
	if not raw is Dictionary: return {}
	var max_id:=1199 if ink else (5 if route=="homes" else 2)
	if not _integer(raw.get("id"),0,max_id) or not _integer(raw.get("lane"),0,(roads.approach_count if ink else roads.paths.size())-1): return {}
	var lane:=int(raw.lane)
	if ink and not _integer(raw.get("kind"),0,Foes.DROP): return {}
	if not ink and lane!=(0 if route=="homes" else 1) and lane!=roads.approach_count: return {}
	var source=raw.get("samples")
	if not source is Array or source.size()<(2 if ink else 1) or source.size()>CAPACITY+2: return {}
	var max_s:=roundi(roads.distances[lane][-1]*10.0)
	var samples:Array=[]
	for row in source:
		if not row is Array or row.size()!=2 or not _integer(row[0],0,duration) or not _integer(row[1],0,max_s): return {}
		if not samples.is_empty():
			var gap:=int(row[0])-int(samples[-1][0])
			var move:=int(row[1])-int(samples[-1][1])
			if gap<=0 or gap>300 or move>gap*1.5+20 or (not ink and move<0): return {}
			if ink and move < -2500: return {}
		samples.append([int(row[0]),int(row[1])])
	if ink and (samples[0][0]!=0 or samples[-1][0]!=duration or samples[-1][1]!=max_s): return {}
	var actor:={"id":int(raw.id),"lane":lane,"samples":samples}
	if ink: actor.kind=int(raw.kind)
	return actor

static func validated(raw:Variant,wave:int,route:String,breach_note:Dictionary) -> Dictionary:
	if not raw is Dictionary or not _integer(raw.get("v"),1,1) or not _integer(raw.get("wave"),0,2) or raw.wave!=wave: return {}
	if route not in ["homes","books"] or raw.get("route")!=route or not _integer(raw.get("entrance"),-1,1): return {}
	if raw.entrance!=-1 and (wave==0 or raw.entrance!=(0 if route=="homes" else 1)): return {}
	if not _integer(raw.get("duration_ms"),1,WINDOW_MS) or not _integer(breach_note.get("wave"),wave,wave): return {}
	if not _integer(breach_note.get("breaches"),1,999) or not _integer(breach_note.get("kind"),0,Foes.DROP): return {}
	var clean:={"v":1,"wave":wave,"route":route,"entrance":int(raw.entrance),"duration_ms":int(raw.duration_ms)}
	var roads:=network(clean)
	if not _integer(breach_note.get("lane"),0,roads.approach_count-1): return {}
	var ink:=_clean_actor(raw.get("ink"),roads,route,clean.duration_ms,true)
	if ink.is_empty() or ink.kind!=breach_note.kind or ink.lane!=breach_note.lane: return {}
	clean.ink=ink
	if raw.has("party"):
		var party:=_clean_actor(raw.party,roads,route,clean.duration_ms,false)
		if party.is_empty(): return {}
		var times:Dictionary={}
		for sample:Array in ink.samples: times[sample[0]]=true
		for row:Array in party.samples:
			if not times.has(row[0]): return {}
			var p:=actor_at(ink,row[0],roads)
			if p.is_empty() or _gap(roads,ink.lane,p.s,party.lane,row[1]*.1)>PARTY_REACH+.02: return {}
		clean.party=party
	return clean
