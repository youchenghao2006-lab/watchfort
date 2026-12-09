extends Control
## The same procession can bring people or books. Ink reaching the gate scatters
## one group which has not yet made it inside, even if the wall holds.
signal changed
signal resolved(won:bool)
signal slot_chosen(index:int)
signal sound_cue(cue:String)
signal homeward_step(route_id:String,strength:float,side:int,carrier_id:int)
signal carrier_crossed(id:int)
signal carrier_departed(id:int,inside:bool)
signal gate_chime_at_entry(road:String)
signal watch_answered(site:int,bearing:int)
signal dike_party_helped(id:int)

const FIELD := Rect2(32,90,844,565)
const LISTEN_MARK := .35
const ESCORT_STEP := 1.0/60.0
const HomewardGait=preload("res://homeward_gait.gd")
const ESCORT_HURRY_SCALE := 2.2
const WAYSTONE_BRANCH_NAMES := ["北岸近道","纸坊外湾"]
const RIVER_ART:=preload("res://art/field/river.webp")
const SHOE_WORKSHOP:=preload("res://art/shoe_lane/workshop.webp")
const RIVER_MASK:=preload("res://art/field/river_water_mask.png")
const RIVER_SURFACE:=preload("res://river_surface.gdshader")
const FORT_ART:=preload("res://art/field/fort.png")
const SKIFF_ART:=preload("res://art/field/skiff.png")
const FORT_RECT:=Rect2(558,118,299,197)
const WATCH_LIGHT:=[Color("#fff1db"),Color("#b4c5cc"),Color("#d9dfdd")]
const MAP_FONT := preload("res://fonts/LXGWWenKai-Regular.ttf")
const RouteNetwork = preload("res://route_network.gd")
const ShoeFitting=preload("res://shoe_fitting.gd")
const ShoeShop=preload("res://shoe_lane_art.gd")
const GateTrail=preload("res://gate_trail.gd")
const Arsenal=preload("res://arsenal.gd")
const Garrison=preload("res://river_garrison.gd")
const Construction=preload("res://tower_construction.gd")
const WorkshopArt=preload("res://workshop_art.gd")
const ConvoyArt=preload("res://convoy_art.gd")
const COSTS := Arsenal.COSTS
const UPGRADE_COST := 2
const MAX_INTEGRITY := 8
const TOWER_CUES := ["lamp","bell","archive","drum","shuttle","lightning","fan"]
const TargetOrders = preload("res://target_orders.gd")
const TidePatterns = preload("res://tide_patterns.gd")
const Foes = preload("res://foes.gd")
const TowerPlate = preload("res://painted_towers.gd")
const TowerSketch = preload("res://tower_sketch.gd")
const LINK_DISTANCE := 170.0
const BORROWED_REACH := 26.0
const CLOCK_DAMAGE := 0.7
const LONG_ECHO := 1.2
const ESCORT_RADIUS := 105.0
const ESCORT_TIME := 2.5
const POST_FLAG_OFFSET:=Vector2(12,-42)
const POST_FLAG_SIZE:=Vector2(17,24)
const POST_FLAG_TINT:=Color("#9be2cd")
const SITES := [
	Vector2(139,477), Vector2(248,532), Vector2(294,429), Vector2(375,531),
	Vector2(451,374), Vector2(538,452), Vector2(568,365), Vector2(644,349),
	Vector2(166,359), Vector2(395,292), Vector2(595,479), Vector2(719,365)
]
const INK := Color("#273734")
const DEEP := Color("#2f4945")
const JADE := Color("#66968a")
const GOLD := Color("#ebc788")
const PAPER := Color("#f0e1b8")
const BRICK := Color("#a75e44")

var slots:Array = SITES.duplicate()
var towers:Array = []
var phase := "prep"
var rallied := false
var escort_hurry := false
var _escort_remainder := 0.0
var _homeward_step_gap:=0.0
var faction := ""
var skill_used := false
var skill_left := 0.0
var ward_ready := false
var upgrade_discount_used := false
var oil := 9
var integrity := MAX_INTEGRITY
var _oil_note:=""
var _wall_note:=""
var saved := 0
var book_repairs := 0
var missed := 0
var remaining := 0
var people := 0
var books := 0
var route_total := 6
var final_party_id:=-1
var _gate_recording:=""
var gate_keepsake:Node2D
var mail_assigned:=-1
var mail_lamp_hits:=PackedInt32Array([0,0,0])
var _party_states:Array[String]=[]
var _trail_marks:Array[int]=[]
var final_party_status:String:
	get: return party_state(final_party_id)
var first_escort_tracked:=false
var first_escort_status:String:
	get: return party_state(0) if first_escort_tracked else ""
var first_escort_waiting:bool:
	get: return first_escort_waiting_id()==0
var first_escort_help_id:=-1
var first_escort_help_status:String:
	get: return party_state(first_escort_help_id)
var first_escort_helped:bool:
	get: return first_escort_help_id==0
var _requested_boat_id:=-1
var first_escort_lesson_enabled:=false:
	set(enabled):
		first_escort_lesson_enabled=enabled
		if not enabled: dismiss_first_escort_pause()
var first_escort_pause_left:=0.0
var first_escort_pause_id:=-1
var _first_escort_pause_shown:=false
var selected := -1
var wave := 0
var mode := "story"
var route := "homes"
var waystone_available:=false
var waystone_lane:=-1
var waystone_passed:=0
var waystone_sheltered:=false
var waystone_sheltered_id:=-1
var pennon_reserved:=false
var pennon_collected:=false
var _fork_distance:=0.0
var roadnet:=RouteNetwork.new()
var garrison:=Garrison.new()
var lamp_watch:=preload("res://lamp_watch.gd").new()
var shield_lamp:=preload("res://shield_lamp.gd").new()
var _split_ledger:=preload("res://split_ledger.gd").new()
var shoe_fitting:ShoeFitting
var shoe_shop:ShoeShop
var watch_answer:Dictionary={}
var _dike_pass_seen:=false
var lane_paths:Array[PackedVector2Array]=[]
var road_distances := PackedFloat32Array()
var lane_length := 0.0
var shadows:Array = []
var caravan:Array = []
var effects:Array = []
var tower_timers:Array[float] = []
var tower_last_work:=PackedFloat64Array()
var _construction_ends:Dictionary={}
var _fold_sounds:Array[Dictionary]=[]
# The drawing paper is magnified in the handbook. At that scale Godot's
# one-unit feather on ink lines would become a four-pixel halo.
var soft_ink_edges:=true
var shuttle_axes:=PackedVector2Array()
var neighbors:Array[PackedInt32Array] = []
var partner_sites:Array[Array] = []
var partner_kinds:=PackedInt32Array()
var preview_kind:=-1
var coverage:=preload("res://watch_coverage.gd").new()
var coverage_suspended:=false
var guide_lane:=-1
var elapsed := 0.0
var tide_time := 0.0
var ink_launched := 0
var travelers_launched := 0
var dispersed := 0
var breaches_by_lane:=PackedInt32Array()
var last_breach:Dictionary={}
var _battle_echo:=preload("res://battle_echo_trace.gd").new()
var next_ink := 0.0
var next_traveler := 0.0
var gate_flash := 0.0
var ink_total := 0
var paint_due := 0.0
var map_paint:MapPainting
var river_paint:Sprite2D
var river_surface:ShaderMaterial

class MapPainting extends Node2D:
	var field
	func _draw() -> void:
		field._paint_map(self)

func _ready() -> void:
	garrison.blocked.connect(func(_site:int,_kind:int): sound_cue.emit("shield_set"))
	garrison.answered.connect(_record_watch_answer)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clip := Control.new()
	clip.position = FIELD.position
	clip.size = FIELD.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.show_behind_parent = true
	add_child(clip)
	river_surface=ShaderMaterial.new()
	river_surface.shader=RIVER_SURFACE
	river_surface.set_shader_parameter("water_mask",RIVER_MASK)
	river_paint=Sprite2D.new()
	river_paint.texture=RIVER_ART
	river_paint.centered=false
	river_paint.scale=FIELD.size/RIVER_ART.get_size()
	river_paint.material=river_surface
	clip.add_child(river_paint)
	map_paint = MapPainting.new()
	map_paint.field = self
	map_paint.position = -FIELD.position
	clip.add_child(map_paint)
	if towers.is_empty():
		setup(0,"homes",{})
	else:
		_set_map_light()

static func sites_for(layout:String) -> Array:
	var positions:=SITES.duplicate()
	if layout=="shoe_lane":
		positions[6]=Vector2(603,366)
		positions[7]=Vector2(660,355)
	return positions

func setup(wave_index:int, next_route:String, carried:Dictionary, faction_id:String="", allow_waystone:bool=false, track_final_party:bool=false, track_first_escort:bool=false) -> void:
	coverage.reset()
	_split_ledger.reset()
	lamp_watch.last_cast.clear()
	shield_lamp.reset()
	coverage_suspended=false
	slots=sites_for(mode)
	shoe_fitting=ShoeFitting.new() if mode=="shoe_lane" else null
	shoe_shop=ShoeShop.new() if shoe_fitting!=null else null
	watch_answer={}
	mail_assigned=-1
	mail_lamp_hits.fill(0)
	_gate_recording=""
	if is_instance_valid(gate_keepsake): gate_keepsake.queue_free()
	gate_keepsake=null
	wave=clampi(wave_index,0,2)
	route="books" if next_route=="books" else "homes"
	route_total=0 if mode=="siege" else (3 if route=="books" else 6)
	final_party_id=route_total-1 if track_final_party and wave==2 and mode=="story" else -1
	first_escort_tracked=track_first_escort and wave==0 and mode=="story"
	first_escort_help_id=-1
	_requested_boat_id=-1
	first_escort_lesson_enabled=false
	_first_escort_pause_shown=false
	_party_states.resize(route_total if first_escort_tracked or final_party_id>=0 or mode in ["reed_mail","shoe_lane"] else 0)
	_party_states.fill("queued")
	_trail_marks.resize(route_total if final_party_id>=0 else 0)
	_trail_marks.fill(GateTrail.PENDING)
	phase="prep"
	rallied=false
	escort_hurry=false
	_escort_remainder=0.0
	_homeward_step_gap=0.0
	faction=faction_id if faction_id in ["ferry","scribes","builders"] else ""
	skill_used=false
	skill_left=0.0
	ward_ready=false
	var resumed_prep:bool=carried.get("phase","")=="prep" and int(carried.get("wave",-1))==wave
	waystone_available=allow_waystone and mode=="story" and wave>0
	waystone_lane=-1
	waystone_passed=0
	waystone_sheltered=false
	waystone_sheltered_id=-1
	pennon_collected=false
	_fork_distance=0.0
	if waystone_available and resumed_prep and carried.get("route","")==route:
		var previous=carried.get("waystone_lane",-1)
		if (previous is int or previous is float) and (previous==0 or previous==1):
			waystone_lane=int(previous)
	upgrade_discount_used=faction=="builders" and resumed_prep and carried.get("faction","")==faction and carried.get("upgrade_discount_used",false)==true
	selected=-1
	guide_lane=-1
	_oil_note=""
	_wall_note=""
	integrity=clampi(int(carried.get("integrity",MAX_INTEGRITY)),1,MAX_INTEGRITY)
	oil=maxi(0,int(carried.get("oil",9)))
	people=maxi(0,int(carried.get("people",0)))
	books=maxi(0,int(carried.get("books",0)))
	var old_towers = carried.get("towers",[])
	towers=[]
	_construction_ends.clear()
	_fold_sounds.clear()
	tower_timers.clear()
	tower_last_work.resize(slots.size())
	tower_last_work.fill(-60.0)
	shuttle_axes.resize(slots.size())
	shuttle_axes.fill(WorkshopArt.REST_AXIS)
	for i in slots.size():
		var tower:Dictionary={}
		if old_towers is Array and i<old_towers.size() and old_towers[i] is Dictionary:
			var source:Dictionary=old_towers[i]
			var kind:=int(source.get("kind",-1))
			if kind>=0 and kind<COSTS.size():
				tower={"kind":kind,"level":clampi(int(source.get("level",1)),1,2)}
				if source.has("paid"):
					tower.paid=clampi(int(source.paid),0,int(COSTS[kind]))
				var order=source.get("order",0)
				if kind==0 and (order is int or order is float) and (order==1 or order==2):
					tower.order=int(order)
				if kind==0 and tower.level==2 and source.get("split",false) is bool and source.get("split",false):
					tower.split=true
				if kind!=0 and tower.level==2 and source.get("alternate",false) is bool and source.get("alternate",false):
					tower.alternate=true
				var bearing=source.get("post_watch",0)
				if kind==Garrison.KIND and (bearing is int or bearing is float) and (bearing==-1 or bearing==1):
					tower.post_watch=int(bearing)
		towers.append(tower)
		tower_timers.append(4.0 if tower.get("kind",-1)==2 else 0.0)
	pennon_reserved=can_reserve_pennon() and is_same(carried.get("pennon_reserved"),true) and carried.get("wave",-1)==wave
	_rebuild_neighbors()
	preview_kind=-1
	_refresh_links()
	roadnet.setup(wave,escort_lane() if waystone_available else -1,mode)
	lane_paths=roadnet.paths.slice(0,roadnet.approach_count)
	garrison.reset()
	_dike_pass_seen=false
	for i in towers.size():
		if towers[i].get("kind",-1)==Garrison.KIND: garrison.add_post(self,i)
	if waystone_available:
		var entrance:=escort_lane()
		_fork_distance=roadnet.distances[entrance][lane_paths[entrance].find(RouteNetwork.WAYSTONE_FORK)]
	road_distances=roadnet.distances[0]
	lane_length=road_distances[-1]
	ink_total=Foes.formation(wave,mode).size()
	remaining=ink_total
	saved=0
	book_repairs=0
	missed=0
	ink_launched=0
	travelers_launched=0
	dispersed=0
	breaches_by_lane.resize(lane_paths.size())
	breaches_by_lane.fill(0)
	last_breach={}
	_battle_echo.reset()
	tide_time=0.0
	elapsed=0.0
	paint_due=0.0
	next_ink=1.9
	next_traveler=.5
	gate_flash=0.0
	shadows.clear()
	caravan.clear()
	effects.clear()
	if is_instance_valid(map_paint):
		_set_map_light()
		map_paint.queue_redraw()
	queue_redraw()
	changed.emit()

func party_state(id:int) -> String:
	return _party_states[id] if id>=0 and id<_party_states.size() else ""

func loss_replay() -> Dictionary:
	return _battle_echo.frozen.duplicate(true) if mode=="story" and phase=="lost" else {}

func split_report(parent_id:int) -> Dictionary:
	return _split_ledger.report(parent_id)

func split_reports() -> Array[Dictionary]:
	return _split_ledger.reports()

func assign_mail(id:int) -> bool:
	if mode!="reed_mail" or phase not in ["prep","running"] or id==mail_assigned: return false
	if id!=-1 and party_state(id) not in ["queued","traveling"]: return false
	mail_assigned=id
	changed.emit()
	return true

func snapshot() -> Dictionary:
	var state:={"wave":wave,"route":route,"phase":phase,"oil":oil,"integrity":integrity,
		"saved":saved,"missed":missed,"remaining":remaining,"route_total":route_total,
		"people":people,"books":books,"rallied":rallied,"towers":towers.duplicate(true),
		"faction":faction,"upgrade_discount_used":upgrade_discount_used,
		"skill_used":skill_used,"skill_left":skill_left,"ward_ready":ward_ready}
	if mode=="dike_post": state.camp_blocks=garrison.total_blocks
	if phase in ["won","lost"]:
		var splits:=split_reports()
		if not splits.is_empty(): state.split_reports=splits
	if shoe_fitting!=null: state.shoe_fitting=shoe_fitting.snapshot()
	if phase in ["won","lost"] and not watch_answer.is_empty(): state.watch_answer=watch_answer.duplicate()
	if mode=="reed_mail":
		state.mail_lamp_hits=Array(mail_lamp_hits)
		state.mail_states=_party_states.duplicate()
	if phase=="won" and route=="books": state.book_repairs=book_repairs
	if phase=="won" and first_escort_status in ["arrived","scattered"]:
		state.first_escort={"id":0,"status":first_escort_status,"helped":first_escort_helped}
		if first_escort_help_status in ["arrived","scattered"]:
			state.first_escort.help_id=first_escort_help_id
			state.first_escort.help_status=first_escort_help_status
	if phase=="won" and final_party_id>=0 and final_party_status in ["arrived","scattered"]:
		state.final_party={"id":final_party_id,"status":final_party_status}
		if saved+missed==route_total and _party_states.count("arrived")==saved and _party_states.count("scattered")==missed:
			state.gate_roll=_party_states.duplicate()
			if final_party_status=="arrived" and _gate_recording==route: state.gate_recording=route
			if not _trail_marks.has(GateTrail.PENDING):
				state.gate_trail={"v":1,"route":route,"branch":waystone_lane,"marks":_trail_marks.duplicate()}
	if waystone_available and waystone_lane>=0:
		state.waystone_lane=waystone_lane
		if pennon_reserved and phase in ["prep","won"]:
			state.pennon_reserved=true
			if phase=="won" and pennon_collected: state.pennon_collected=true
		if phase=="won":
			state.waystone_passed=waystone_passed
			if waystone_sheltered:
				state.waystone_sheltered=true
				state.waystone_sheltered_id=waystone_sheltered_id
	return state

func select_slot(index:int) -> void:
	if index<0 or index>=slots.size() or phase not in ["prep","running"]: return
	selected=index
	preview_kind=-1
	queue_redraw()
	slot_chosen.emit(index)
	changed.emit()

func build_cost(kind:int) -> int:
	if kind<0 or kind>=COSTS.size(): return -1
	return 3 if kind==2 and faction=="scribes" else int(COSTS[kind])

func upgrade_cost() -> int:
	return 1 if faction=="builders" and not upgrade_discount_used else UPGRADE_COST

func resource_note(kind:String) -> String:
	match kind:
		"oil": return _oil_note
		"wall","integrity": return _wall_note
	return ""

func change_oil(amount:int,reason:String) -> void:
	if amount==0: return
	oil+=amount
	_oil_note=reason

func _set_wall(value:int,reason:String) -> void:
	if value==integrity: return
	integrity=value
	_wall_note=reason

func reclaim_value(index:int) -> int:
	if phase!="prep" or index<0 or index>=towers.size() or towers[index].is_empty(): return 0
	var tower:Dictionary=towers[index]
	var paid:int=tower.get("paid",build_cost(tower.kind))
	return floori(paid*.5)

func reclaim(index:int) -> bool:
	if phase!="prep" or index<0 or index>=towers.size() or towers[index].is_empty(): return false
	change_oil(reclaim_value(index),"拆第%d台%s退油"%[index+1,Arsenal.NAMES[towers[index].kind]])
	_construction_ends.erase(index)
	garrison.posts.erase(index)
	towers[index]={}
	if index==10: pennon_reserved=false
	tower_timers[index]=0.0
	preview_kind=-1
	_refresh_links()
	queue_redraw()
	changed.emit()
	return true

func _rebuild_neighbors() -> void:
	neighbors.clear()
	for i in slots.size():
		var nearby:=PackedInt32Array()
		for j in slots.size():
			if i!=j and Vector2(slots[i]).distance_squared_to(slots[j])<=LINK_DISTANCE*LINK_DISTANCE:
				nearby.append(j)
		neighbors.append(nearby)

func _refresh_links() -> void:
	partner_sites.clear()
	partner_kinds.resize(towers.size())
	partner_kinds.fill(0)
	for index in towers.size():
		var links:Array=[]
		var kind:int=towers[index].get("kind",-1)
		if kind>=0:
			for other in neighbors[index]:
				var other_kind:int=towers[other].get("kind",-1)
				if not link_name(kind,other_kind).is_empty():
					links.append(other)
					partner_kinds[index]|=1<<other_kind
		partner_sites.append(links)

func link_partners(index:int,proposed_kind:int=-1) -> Array:
	if index<0 or index>=partner_sites.size(): return []
	if not towers[index].is_empty(): return partner_sites[index].duplicate()
	var result:Array=[]
	if proposed_kind>=0 and proposed_kind<COSTS.size():
		for other in neighbors[index]:
			var other_kind:int=towers[other].get("kind",-1)
			if not link_name(proposed_kind,other_kind).is_empty(): result.append(other)
	return result

func link_name(kind:int,other:int) -> String:
	return Arsenal.link_name(kind,other)

func has_link(index:int,other_kind:int) -> bool:
	return index>=0 and index<partner_kinds.size() and other_kind>=0 and other_kind<COSTS.size() and (partner_kinds[index]&(1<<other_kind))!=0

func set_link_preview(kind:int=-1) -> void:
	var next:=kind if kind>=0 and kind<COSTS.size() and selected>=0 and towers[selected].is_empty() else -1
	if preview_kind!=next:
		preview_kind=next
		queue_redraw()

func coverage_kind() -> int:
	if selected<0 or coverage_suspended or phase not in ["prep","running"]: return -1
	return preview_kind if preview_kind>=0 else int(towers[selected].get("kind",-1))

func coverage_hint(site:int,kind:int) -> String:
	if kind==2: return coverage.FORECAST[kind]
	coverage.arrange(self,site,kind,forecast_reach(site,kind))
	if kind==Garrison.KIND: return coverage.muster_hint(not link_partners(site,kind).is_empty())
	return coverage.FORECAST[kind] if not coverage.spans.is_empty() else "这个台址够不到来墨的路。"

func suspend_coverage(value:bool) -> void:
	coverage_suspended=value
	if value: set_link_preview(-1)
	queue_redraw()

func cycle_order(index:int) -> bool:
	if phase not in ["prep","running"] or index<0 or index>=towers.size() or towers[index].get("kind",-1)!=0: return false
	var next:=(int(towers[index].get("order",0))+1)%TargetOrders.NAMES.size()
	if next==0: towers[index].erase("order")
	else: towers[index].order=next
	shield_lamp.release_invalid(self)
	changed.emit()
	return true

func toggle_wick(index:int) -> bool:
	if index<0 or index>=towers.size() or towers[index].get("kind",-1)!=0: return false
	return toggle_form(index)

func toggle_form(index:int) -> bool:
	if phase not in ["prep","running"] or index<0 or index>=towers.size(): return false
	var tower:Dictionary=towers[index]
	if tower.get("level",0)!=2: return false
	var option:="split" if tower.kind==0 else "alternate"
	if tower.get(option,false): tower.erase(option)
	else: tower[option]=true
	shield_lamp.release_invalid(self)
	changed.emit()
	queue_redraw()
	return true

func build(index:int,kind:int) -> bool:
	var cost:=build_cost(kind)
	if phase not in ["prep","running"] or index<0 or index>=slots.size() or cost<0: return false
	if not towers[index].is_empty() or oil<cost: return false
	change_oil(-cost,"建第%d台%s"%[index+1,Arsenal.NAMES[kind]])
	towers[index]={"kind":kind,"level":1,"paid":cost}
	_construction_ends[index]=elapsed+Construction.DURATION
	if kind==Garrison.KIND: garrison.add_post(self,index)
	preview_kind=-1
	_refresh_links()
	tower_timers[index]=4.0 if kind==2 else .2
	queue_redraw()
	changed.emit()
	return true

func garrison_status(index:int) -> String:
	return garrison.status(self,index)

func post_watch_point(site:int,bearing:int) -> Vector2:
	if not garrison.posts.has(site): return Vector2.INF
	var point:=garrison.watch_point(self,site,bearing)
	return point.get("p",Vector2.INF) if point.get("available",false) else Vector2.INF

func can_set_post_watch(site:int,bearing:int) -> bool:
	if phase not in ["prep","running"] or not garrison.posts.has(site): return false
	return bearing!=int(towers[site].get("post_watch",0)) and post_watch_point(site,bearing).is_finite()

func set_post_watch(site:int,bearing:int) -> bool:
	if not can_set_post_watch(site,bearing): return false
	if bearing==0: towers[site].erase("post_watch")
	else: towers[site].post_watch=bearing
	garrison.change_watch(self,site,bearing)
	queue_redraw()
	changed.emit()
	return true

func _record_watch_answer(site:int,bearing:int,kind:int) -> void:
	if watch_answer.is_empty(): watch_answer={"site":site,"bearing":bearing,"kind":kind}
	watch_answered.emit(site,bearing)

func construction_progress(index:int) -> float:
	if not _construction_ends.has(index): return 1.0
	return clampf(1.0-(float(_construction_ends[index])-elapsed)/Construction.DURATION,0,1)

# Returns only the active part of a step crossing the instant of completion.
func tower_work_time(index:int,dt:float) -> float:
	return minf(dt,maxf(0.0,elapsed-float(_construction_ends[index]))) if _construction_ends.has(index) else dt

func upgrade(index:int) -> bool:
	if phase not in ["prep","running"] or index<0 or index>=slots.size() or towers[index].is_empty(): return false
	var cost:=upgrade_cost()
	if int(towers[index].level)>=2 or oil<cost: return false
	change_oil(-cost,"加固第%d台%s"%[index+1,Arsenal.NAMES[towers[index].kind]])
	if faction=="builders": upgrade_discount_used=true
	towers[index].level=2
	_effect("set",slots[index],slots[index],.52)
	queue_redraw()
	changed.emit()
	return true

func start_wave() -> void:
	if phase!="prep": return
	phase="running"
	queue_redraw()
	changed.emit()

func is_home_stretch() -> bool:
	return phase=="running" and remaining==0 and saved+missed<route_total

func set_escort_hurry(value:bool) -> bool:
	if not is_home_stretch(): return false
	if escort_hurry!=value:
		escort_hurry=value
		changed.emit()
	return true

func can_rally() -> bool:
	if phase!="running" or remaining==0 or rallied: return false
	for ink:Dictionary in shadows:
		if Foes.can_hit(ink,"bell"): return true
	return false

func rally() -> bool:
	if not can_rally(): return false
	rallied=true
	for ink:Dictionary in shadows:
		if Foes.can_hit(ink,"bell"): ink.slow=maxf(3.0,ink.slow)
	_effect("rally",Vector2(647,255),Vector2.ZERO,1.35)
	queue_redraw()
	changed.emit()
	return true

func can_use_faction_skill() -> bool:
	if phase!="running" or remaining==0 or skill_used: return false
	match faction:
		"ferry":
			return saved+missed<route_total
		"scribes":
			return true
		"builders":
			for tower:Dictionary in towers:
				if tower.get("kind",-1)==0: return true
	return false

func use_faction_skill() -> bool:
	if not can_use_faction_skill(): return false
	skill_used=true
	match faction:
		"ferry":
			_requested_boat_id=first_escort_waiting_id()
			dismiss_first_escort_pause()
			skill_left=6.0
			var entry:Vector2=lane_paths[escort_lane()][0]
			_effect("wake",entry,entry,1.0)
		"scribes":
			ward_ready=true
			_effect("arrive",RouteNetwork.GATE,RouteNetwork.GATE,.85)
		"builders":
			skill_left=6.0
			for i in towers.size():
				if towers[i].get("kind",-1)==0:
					_effect("set",slots[i]-Vector2(0,21),slots[i],.68)
	queue_redraw()
	changed.emit()
	return true

func _unhandled_input(event:InputEvent) -> void:
	if not is_visible_in_tree() or not can_process() or phase not in ["prep","running"]: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var point:Vector2=make_input_local(event).position
		for i in slots.size():
			if point.distance_to(Vector2(slots[i])+Vector2(0,-7))<=28:
				select_slot(i)
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventKey and event.pressed and not event.echo:
		var shortcuts:=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_MINUS,KEY_EQUAL]
		var i:int=shortcuts.find(event.keycode)
		if i>=0:
			select_slot(i)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
			select_slot(posmod(selected+(-1 if event.keycode==KEY_BRACKETLEFT else 1),slots.size()))
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		select_slot(posmod(selected+(-1 if event.button_index==JOY_BUTTON_LEFT_SHOULDER else 1),slots.size()))
		get_viewport().set_input_as_handled()

func lane_for_enemy(seq:int) -> int:
	return roadnet.lane_for_enemy(seq)

func lane_name(id:int) -> String:
	return roadnet.lane_name(id)

func escort_lane() -> int:
	return 0 if route=="homes" else 1

func set_waystone_lane(lane:int) -> bool:
	if not waystone_available or phase!="prep" or lane not in [-1,0,1]: return false
	if waystone_lane!=lane:
		waystone_lane=lane
		if lane!=1: pennon_reserved=false
		queue_redraw()
		changed.emit()
	return true

func waystone_branch(lane:int) -> PackedVector2Array:
	if not waystone_available or lane not in [0,1]: return PackedVector2Array()
	var path:=lane_paths[lane]
	return path.slice(path.find(RouteNetwork.WAYSTONE_FORK),path.find(RouteNetwork.WAYSTONE_MERGE)+1)

func _escort_itinerary() -> int:
	return GateTrail.lane_for(escort_lane(),waystone_lane,roadnet.approach_count)

func escort_path() -> PackedVector2Array:
	return roadnet.paths[_escort_itinerary()]

func carrier_road_lane(party:Dictionary) -> int:
	if mode=="shoe_lane": return party.lane
	if waystone_lane>=0 and float(party.s)>=_fork_distance: return waystone_lane
	return escort_lane()

func waystone_post_ready() -> bool:
	return waystone_available and not towers[10].is_empty()

func can_reserve_pennon() -> bool:
	return phase=="prep" and final_party_id>=0 and waystone_lane==1 and waystone_post_ready()

func set_pennon_reserved(reserved:bool) -> bool:
	if not can_reserve_pennon(): return false
	if pennon_reserved!=reserved:
		pennon_reserved=reserved
		changed.emit()
	return true

func _point(s:float,lane:int=0) -> Vector2:
	return roadnet.at(s,lane)

func place_on_lane(item:Dictionary) -> void:
	roadnet.place(item)

func _process(delta:float) -> void:
	if not is_visible_in_tree() or not can_process(): return
	if first_escort_pause_left>0.0:
		var held:=minf(first_escort_pause_left,delta)
		first_escort_pause_left-=held
		delta-=held
		if first_escort_pause_left>0.000001: return
		dismiss_first_escort_pause()
		if delta<=0.0: return
	if _offer_first_escort_pause(): return
	var dt:=minf(delta,.15)
	if is_home_stretch() or (mode=="shoe_lane" and phase=="running"):
		# Ink passing the shoe bench, like the final walk, shares a fixed clock
		# with the travellers' feet. Keep the fraction when changing pace.
		_escort_remainder+=dt*(ESCORT_HURRY_SCALE if escort_hurry else 1.0)
		var steps:=floori((_escort_remainder+.000000001)/ESCORT_STEP)
		_escort_remainder=maxf(0.0,_escort_remainder-steps*ESCORT_STEP)
		for i in steps:
			_advance_field(ESCORT_STEP)
			if phase!="running": break
	else:
		_advance_field(dt)
		_offer_first_escort_pause()
	if elapsed>=paint_due:
		# Sample fast projectiles more often than the idle map. Align redraws
		# to the clock so a slightly late frame won't delay the next one.
		var hz:=60.0 if phase=="running" or not _construction_ends.is_empty() or not effects.is_empty() or gate_flash>0.0 else 30.0
		paint_due=(floorf(elapsed*hz)+1.0)/hz
		if river_surface: river_surface.set_shader_parameter("flow_time",elapsed)
		queue_redraw()

func _advance_field(dt:float) -> void:
	elapsed+=dt
	gate_flash=maxf(0.0,gate_flash-dt)
	while not _fold_sounds.is_empty() and float(_fold_sounds[0].at)<=elapsed+.000001:
		sound_cue.emit(_fold_sounds.pop_front().cue)
	for i in range(effects.size()-1,-1,-1):
		effects[i].age+=dt
		if effects[i].age>=effects[i].duration: effects.remove_at(i)
	if phase=="running":
		_tick_wave(dt)
		shield_lamp.release_invalid(self)
	if phase=="running" and mode=="story": _battle_echo.observe(self)
	if not _construction_ends.is_empty():
		for index:int in _construction_ends.keys():
			if elapsed>=float(_construction_ends[index]):
				_construction_ends.erase(index)
				if phase in ["prep","running"]: sound_cue.emit("fit_joint")
				if selected==index: changed.emit()
	for effect:Dictionary in effects:
		if effect.has("aim_target") or effect.has("from_hop"):
			_update_aim(effect,dt)

func _escort_is_blocked(carrier:Dictionary) -> bool:
	for ink:Dictionary in shadows:
		if TargetOrders.blocks(ink,carrier): return true
	return false

func _passed_guard(carrier:Dictionary) -> bool:
	for ink:Dictionary in shadows:
		if ink.get("guard_held",false) and TargetOrders.blocks(ink,carrier,true): return true
	return false

func first_escort_waiting_id() -> int:
	if not first_escort_tracked or phase!="running": return -1
	for carrier:Dictionary in caravan:
		if carrier.get("stopped_for_ink",false) and _escort_is_blocked(carrier): return int(carrier.id)
	return -1

func first_escort_can_help() -> bool:
	return faction=="ferry" and can_use_faction_skill() and first_escort_waiting_id()>=0

func _offer_first_escort_pause() -> bool:
	if not first_escort_lesson_enabled or _first_escort_pause_shown or not first_escort_can_help(): return false
	first_escort_pause_id=first_escort_waiting_id()
	first_escort_pause_left=5.0
	_first_escort_pause_shown=true
	return true

func dismiss_first_escort_pause() -> void:
	first_escort_pause_left=0.0
	first_escort_pause_id=-1

func _boat_added_distance(carrier:Dictionary,before:float,speed:float,escort_left:float) -> bool:
	# The caller found a blocking shadow and a longer passage with the ferry
	# than the book tower alone. Ignore steps after either the gate or the jam.
	var book_end:=before+speed*escort_left
	var gate:float=roadnet.distances[int(carrier.lane)][-1]
	if minf(carrier.s,gate)<=book_end: return false
	if escort_left<=0.0: return true
	var without_boat:={"s":book_end,"lane":carrier.lane}
	place_on_lane(without_boat)
	return _escort_is_blocked(without_boat)

func _tick_wave(dt:float) -> void:
	tide_time+=dt
	var tempo:=0.76 if mode=="rush" else 1.0
	var interval:float=[1.55,1.40,1.25][wave]*tempo
	if ink_launched<ink_total and tide_time>=next_ink:
		_spawn_shadow()
		if mode=="dike_post":
			next_ink+=2.1 if ink_launched<=4 else (2.35 if ink_launched%3==0 else .9)
		elif mode=="reed_mail":
			next_ink+=2.65 if ink_launched%3==0 else .65
		else:
			next_ink+=TidePatterns.gap_after(wave,ink_launched)*tempo
	if travelers_launched<route_total and tide_time>=next_traveler:
		var lane:=travelers_launched%2 if mode=="shoe_lane" else _escort_itinerary()
		var carrier:={"s":0.0,"lane":lane,"id":travelers_launched,"waiting":false}
		if mode=="reed_mail": carrier.reed_letter=travelers_launched
		place_on_lane(carrier)
		caravan.append(carrier)
		travelers_launched+=1
		next_traveler+=(ink_total-1)*interval/maxf(1,route_total-1)
		if not _party_states.is_empty():
			_party_states[carrier.id]="traveling"
			if final_party_id>=0 or mode=="reed_mail" or carrier.id==0: changed.emit()
	garrison.step(self,dt)
	for i in towers.size():
		if towers[i].is_empty(): continue
		var tower_dt:=tower_work_time(i,dt)
		if tower_dt<=0: continue
		if faction=="builders" and towers[i].kind==0:
			tower_dt+=minf(tower_dt,skill_left)
		_work_tower(i,tower_dt)
	for i in range(shadows.size()-1,-1,-1):
		var ink:Dictionary=shadows[i]
		Foes.update_special(self,ink,dt)
		ink.slow=maxf(0.0,ink.slow-dt)
		ink.hit=maxf(0.0,ink.hit-dt)
		if ink.has("strokes"):
			for j in range(ink.strokes.size()-1,-1,-1):
				if elapsed-float(ink.strokes[j].at)>=Foes.HIT_TIME: ink.strokes.remove_at(j)
			if ink.strokes.is_empty(): ink.erase("strokes")
		var before_step:float=ink.s
		if not ink.get("guard_held",false): ink.s+=ink.speed*dt*(.46 if ink.slow>0.0 else 1.0)
		place_on_lane(ink)
		if ink.road_left<=0.0:
			shadows.remove_at(i)
			remaining-=1
			_leak(ink,before_step,dt)
			if phase=="lost": return
	var staffed_bend:=waystone_lane==1 and not waystone_sheltered and waystone_post_ready()
	var tail:=HomewardGait.rearmost(caravan) if is_home_stretch() and shadows.is_empty() else {}
	_homeward_step_gap=maxf(0.0,_homeward_step_gap-dt/(ESCORT_HURRY_SCALE if escort_hurry else 1.0))
	var assisted_id:=-1
	var assisted_after:=INF
	for i in range(caravan.size()-1,-1,-1):
		var carrier:Dictionary=caravan[i]
		carrier.waiting=false
		var travel_time:=dt
		var escort_left:float=carrier.get("escort_left",0.0)
		var blocked:=_escort_is_blocked(carrier)
		if blocked:
			var pass_time:=maxf(escort_left,skill_left if faction=="ferry" else 0.0)
			travel_time=minf(dt,pass_time)
			carrier.waiting=travel_time<=0.0
		if shoe_fitting!=null and carrier.id==shoe_fitting.PARTY and shoe_fitting.held:
			shoe_fitting.hold(self,dt)
			carrier.waiting=shoe_fitting.held or carrier.waiting
		if first_escort_tracked: carrier.stopped_for_ink=blocked and carrier.waiting and dt>0.0
		if escort_left>0.0: carrier.escort_left=maxf(0.0,escort_left-dt)
		carrier.brace=move_toward(float(carrier.get("brace",0.0)),1.0 if carrier.waiting else 0.0,dt*4.8)
		if not carrier.waiting:
			var speed:=46.0 if route=="homes" else 41.0
			if faction=="ferry": speed*=1.20
			var before:float=carrier.s
			var pace:=1.26 if remaining==0 else 1.0
			if mode=="dike_post" and not _dike_pass_seen and not blocked and travel_time>0.0 and escort_left<=0.0:
				# Test the actual party's old footprint before advancing it.
				if _passed_guard(carrier):
					_dike_pass_seen=true
					dike_party_helped.emit(int(carrier.id))
			carrier.s+=travel_time*speed*pace
			if shoe_fitting!=null: shoe_fitting.enter(self,carrier,before)
			place_on_lane(carrier)
			if not tail.is_empty() and carrier.id==tail.id and _homeward_step_gap<=0.0:
				var side:=HomewardGait.planted_side(before,carrier,escort_hurry)
				if side>=0:
					_homeward_step_gap=.30
					homeward_step.emit(route,HomewardGait.strength(carrier.road_left),side,carrier.id)
			if first_escort_tracked and blocked:
				if travel_time<dt: carrier.stopped_for_ink=_escort_is_blocked(carrier)
				if first_escort_help_id<0 and faction=="ferry" and skill_used and travel_time>escort_left:
					if (_requested_boat_id<0 or carrier.id==_requested_boat_id) and escort_left<=assisted_after:
						if _boat_added_distance(carrier,before,speed*pace,escort_left):
							assisted_id=carrier.id
							assisted_after=escort_left
			if waystone_lane>=0 and before<_fork_distance and carrier.s>=_fork_distance:
				waystone_passed+=1
			var listening_point:=float(roadnet.distances[int(carrier.get("lane",0))][-1])*LISTEN_MARK
			if before<listening_point and carrier.s>=listening_point:
				carrier_crossed.emit(int(carrier.id))
		var may_collect:=not pennon_reserved or int(carrier.id)==final_party_id
		if staffed_bend and may_collect and not carrier.has("waystone_pennon") and carrier.s>=_fork_distance:
			if Vector2(carrier.p).distance_squared_to(slots[10])<=ESCORT_RADIUS*ESCORT_RADIUS:
				carrier.waystone_pennon=true
				if pennon_reserved:
					pennon_collected=true
					carrier.pennon_pickup_at=elapsed
					changed.emit()
				else:
					_effect("guide",slots[10]-Vector2(0,20),carrier.p,.65)
		if carrier.get("road_left",lane_length-carrier.s)<=0.0:
			caravan.remove_at(i)
			saved+=1
			if route=="homes":
				people+=1
				change_oil(1,"第%d户入堡添油"%[int(carrier.id)+1])
			else:
				books+=1
				if integrity<MAX_INTEGRITY:
					_set_wall(integrity+1,"第%d箱入堡补城"%[int(carrier.id)+1])
					book_repairs+=1
			var arrival:=ConvoyArt.new()
			var lane:int=carrier.lane
			var points:=roadnet.paths[lane]
			arrival.enter(carrier,route=="books",points[-2].direction_to(points[-1]),elapsed)
			add_child(arrival)
			if int(carrier.id)==final_party_id and final_party_status=="traveling" and _gate_recording.is_empty():
				_gate_recording=route
				gate_keepsake=preload("res://gate_threshold_art.gd").new()
				gate_keepsake.place(arrival,route)
				add_child(gate_keepsake)
				gate_chime_at_entry.emit(route)
			_settle_party(int(carrier.id),true)
			changed.emit()
	if assisted_id>=0: first_escort_help_id=assisted_id
	if skill_left>0.0:
		var previous_second:=ceili(skill_left)
		skill_left=maxf(0.0,skill_left-dt)
		if ceili(skill_left)!=previous_second: changed.emit()
	if remaining==0 and saved+missed==route_total:
		_finish(true)

func _spawn_shadow() -> void:
	var first_inside:=shadows.is_empty()
	var kind:=Foes.kind_at(wave,ink_launched,mode)
	var ink:=Foes.make(wave,kind,ink_launched)
	ink.lane=lane_for_enemy(ink_launched)
	place_on_lane(ink)
	shadows.append(ink)
	ink_launched+=1
	if first_inside: changed.emit()

func _base_reach(kind:int,level:int) -> float:
	if kind>=3: return Arsenal.reach(kind,level,false)
	if kind not in [0,1]: return 0.0
	return (139.0 if kind==0 else 108.0)+(18.0 if level==2 else 0.0)

func reach_at(index:int) -> float:
	if index<0 or index>=towers.size() or towers[index].is_empty(): return 0.0
	var tower:Dictionary=towers[index]
	if tower.kind>=3:
		return Arsenal.reach(tower.kind,tower.level,tower.get("alternate",false))+Arsenal.bonus_reach(tower.kind,partner_kinds[index])
	if tower.get("alternate",false):
		if tower.kind==1: return _base_reach(1,tower.level)-25.0
		if tower.kind==2: return ESCORT_RADIUS
	var extra:=BORROWED_REACH if tower.kind==0 and has_link(index,2) else 0.0
	return _base_reach(tower.kind,tower.level)+extra

func forecast_reach(index:int,kind:int) -> float:
	if index<0 or index>=slots.size() or kind<0 or kind>=COSTS.size(): return 0.0
	var mask:=0
	for other in neighbors[index]:
		var neighbor_kind:int=towers[other].get("kind",-1)
		if neighbor_kind>=0: mask|=1<<neighbor_kind
	var extra:=BORROWED_REACH if kind==0 and mask&(1<<2) else 0.0
	return _base_reach(kind,1)+extra+Arsenal.bonus_reach(kind,mask)

func _link_pulse(index:int,other_kind:int) -> void:
	for other:int in partner_sites[index]:
		if towers[other].kind==other_kind:
			_effect("thread",slots[other]-Vector2(0,9),slots[index]-Vector2(0,9),.46)
			if phase=="running" and towers[index].kind==0 and other_kind==1:
				sound_cue.emit("link")
			return

func mark_tower_work(index:int) -> void:
	tower_last_work[index]=elapsed
	if phase=="running": sound_cue.emit(TOWER_CUES[int(towers[index].kind)])

func _send_escort(stand:Vector2) -> bool:
	var lead:Dictionary={}
	for carrier:Dictionary in caravan:
		if stand.distance_squared_to(carrier.p)>ESCORT_RADIUS*ESCORT_RADIUS: continue
		if lead.is_empty() or TargetOrders.ahead(carrier,lead): lead=carrier
	if lead.is_empty(): return false
	lead.escort_left=ESCORT_TIME
	_effect("guide",stand-Vector2(0,20),lead.p,.65)
	return true

func _escorted_party_in_reach(stand:Vector2,radius:float) -> Dictionary:
	var id:=mail_assigned if mode=="reed_mail" else final_party_id
	if party_state(id)!="traveling" or (faction=="ferry" and skill_left>0.0): return {}
	for party:Dictionary in caravan:
		if party.id==id and party.get("escort_left",0.0)<=0.0 and stand.distance_squared_to(party.p)<=radius*radius:
			return party
	return {}

func _work_tower(index:int,dt:float) -> void:
	if towers[index].kind==Garrison.KIND: return
	tower_timers[index]-=dt
	if tower_timers[index]>0: return
	var tower:Dictionary=towers[index]
	var kind:int=tower.kind
	if kind>=3:
		Arsenal.cast(self,index)
		return
	var tier:int=tower.level
	var stand:Vector2=slots[index]
	if kind==2:
		mark_tower_work(index)
		if not tower.get("alternate",false) or not _send_escort(stand):
			change_oil(1,"第%d台书楼添油"%[index+1])
			_effect("oil",stand,stand,1.0)
		tower_timers[index]=8.0 if tier==1 else 5.0
		changed.emit()
		return
	var front:Dictionary={}
	var radius:=reach_at(index)
	var echo:=kind==1 and has_link(index,2)
	var short_chime:bool=kind==1 and tower.get("alternate",false)
	var slow_time:=1.5 if short_chime else (2.3 if tier==1 else 3.0)
	if echo: slow_time+=LONG_ECHO
	var order:int=tower.get("order",0)
	var named_party:=_escorted_party_in_reach(stand,radius) if kind==0 and order==2 else {}
	for ink:Dictionary in shadows:
		if stand.distance_squared_to(ink.p)>radius*radius: continue
		if kind==1:
			if not Foes.can_hit(ink,"bell"): continue
			ink.slow=maxf(ink.slow,slow_time)
			if ink.get("shell",false):
				var delay:=preload("res://battle_fx.gd").wave_delay(stand.distance_to(ink.p),radius,.75)
				Foes.break_shell(self,ink,stand,delay)
		if TargetOrders.prefer(ink,front,order,caravan,named_party):
			front=ink
	if front.is_empty(): return
	mark_tower_work(index)
	if kind==1:
		tower_timers[index]=1.7 if short_chime else (3.6 if tier==1 else 3.1)
		_effect("bell",stand,Vector2(radius,0),.75).alternate=short_chime
		if echo: _link_pulse(index,2)
	else:
		tower_timers[index]=.92 if tier==1 else .76
		var requested:=shield_lamp.take(self,index)
		if not requested.is_empty(): front=requested
		var answers_mail:=mode=="reed_mail" and not named_party.is_empty() and TargetOrders.blocks(front,named_party)
		TidePatterns.shine(self,index,front,named_party,not requested.is_empty())
		if not requested.is_empty(): changed.emit()
		if answers_mail:
			mail_lamp_hits[named_party.id]+=1
			changed.emit()

func _leak(ink:Dictionary,before_step:float=-1.0,dt:float=0.0) -> void:
	if ink.get("kind",-1)==Foes.DROP:
		_split_ledger.settle(ink,"warded" if ward_ready else "breached",-1,-1,-1,roadnet.distances[ink.lane][-1])
	if ward_ready:
		ward_ready=false
		_effect("seal",RouteNetwork.GATE,RouteNetwork.GATE,.95)
		changed.emit()
		return
	var lane:int=ink.lane
	breaches_by_lane[lane]+=1
	var kind:int=ink.get("kind",-1)
	var foe_name:String=Foes.NAMES[kind] if kind>=0 and kind<Foes.NAMES.size() else "墨影"
	_set_wall(maxi(0,integrity-(2 if ink.heavy else 1)),foe_name+"漏进堡门")
	if integrity==0:
		last_breach={"wave":wave,"lane":lane,"kind":int(ink.kind),"breaches":breaches_by_lane[lane]}
		if mode=="story" and ink.has("id") and ink.has("s"): _battle_echo.seal(self,ink,before_step,dt)
	gate_flash=.75
	if not caravan.is_empty() and not waystone_sheltered and caravan.front().get("waystone_pennon",false):
		# The lead party can regroup once. This particular breach still hurts
		# the gate and cannot displace a different household or award an arrival.
		waystone_sheltered=true
		waystone_sheltered_id=int(caravan.front().id)
		_effect("guide",slots[10]-Vector2(0,20),caravan.front().p,.85)
	elif not caravan.is_empty():
		var removed:Dictionary=caravan.pop_front()
		_effect("lost",removed.p,removed.p,.7)
		missed+=1
		_settle_party(int(removed.id),false,removed)
	elif travelers_launched<route_total:
		# A breach can scatter the next party while it still waits at the quay.
		var skipped:=travelers_launched
		travelers_launched+=1
		missed+=1
		if not _party_states.is_empty(): _settle_party(skipped,false)
	changed.emit()
	if integrity==0: _finish(false)

func _settle_party(id:int,inside:bool,carrier:Dictionary={}) -> void:
	if shoe_fitting!=null: shoe_fitting.settle(id,inside)
	if id==mail_assigned: mail_assigned=-1
	if id>=0 and id<_party_states.size():
		_party_states[id]="arrived" if inside else "scattered"
	if id>=0 and id<_trail_marks.size():
		if inside: _trail_marks[id]=GateTrail.GATE
		elif carrier.is_empty(): _trail_marks[id]=GateTrail.QUAY
		else: _trail_marks[id]=GateTrail.road_mark(carrier.s,roadnet.distances[int(carrier.lane)][-1])
	carrier_departed.emit(id,inside)

func _finish(won:bool) -> void:
	if phase!="running": return
	phase="won" if won else "lost"
	_split_ledger.close_watch()
	_fold_sounds.clear()
	escort_hurry=false
	_escort_remainder=0.0
	skill_left=0.0
	ward_ready=false
	queue_redraw()
	changed.emit()
	resolved.emit(won)

func fold_contact(cue:String,delay:float) -> void:
	if phase!="running" or cue not in ["fold_skid","fold_core"]: return
	if delay<=0.0:
		sound_cue.emit(cue)
		return
	var at:=elapsed+delay
	var i:=0
	while i<_fold_sounds.size() and float(_fold_sounds[i].at)<=at: i+=1
	_fold_sounds.insert(i,{"at":at,"cue":cue})

func _effect(kind:String,a:Vector2,b:Vector2,duration:float,delay:float=0.0) -> Dictionary:
	var effect:={"kind":kind,"a":a,"b":b,"age":-delay,"duration":duration}
	effects.append(effect)
	return effect

func _aimed_effect(kind:String,source:Vector2,target:Dictionary,duration:float,contact:float,delay:float=0.0) -> Dictionary:
	var effect:=_effect(kind,source,Foes.aim_point(target),duration,delay)
	if contact>0:
		effect.aim_target=target
		effect.contact=contact
		effect.aim_distance=float(target.s)
	return effect

func _update_aim(effect:Dictionary,dt:float) -> void:
	# Hops are emitted in order. A later hop departs from the previous
	# stroke's final printed point, even if the first enemy is still moving.
	if effect.has("from_hop"):
		var previous:Dictionary=effect.from_hop
		effect.a=previous.b
		if not previous.has("aim_target"): effect.erase("from_hop")
	if not effect.has("aim_target"): return
	var target:Dictionary=effect.aim_target
	var at:=Foes.aim_point(target)
	if target.hp<=0:
		# Damage already removed this foe at its painted death position.
		effect.erase("aim_target")
	elif float(effect.age)+.000001>=float(effect.contact):
		# A long frame may straddle contact. Sample inside that frame so a
		# fast foe cannot drag the trailing impression farther down the lane.
		if dt>0:
			var overshoot:=clampf((float(effect.age)-float(effect.contact))/dt,0,1)
			var contact_s:=lerpf(target.s,effect.aim_distance,overshoot)
			at+=roadnet.at(contact_s,target.get("lane",0))-Vector2(target.p)
		effect.erase("aim_target")
	else:
		effect.aim_distance=float(target.s)
	effect.b=at

func _shape(pen:CanvasItem,points:PackedVector2Array,color:Color) -> void:
	pen.draw_colored_polygon(points,color)

func _line(pen:CanvasItem,points:PackedVector2Array,color:Color,width:float=1.0) -> void:
	pen.draw_polyline(points,color,width,soft_ink_edges)

func _set_map_light() -> void:
	river_paint.self_modulate=WATCH_LIGHT[wave]
	map_paint.self_modulate=WATCH_LIGHT[wave]
	river_surface.set_shader_parameter("flow_time",elapsed)
	river_surface.set_shader_parameter("house_lights",[.4,.94,.52][wave])

func _paint_map(pen:CanvasItem) -> void:
	if mode=="shoe_lane":
		var size:=Vector2(104,104.0*SHOE_WORKSHOP.get_height()/SHOE_WORKSHOP.get_width())
		pen.draw_texture_rect(SHOE_WORKSHOP,Rect2(Vector2(49,402-size.y),size),false)
	roadnet.paint(pen)
	# Place the road's last point in the open passage of the painted gate.
	pen.draw_texture_rect(FORT_ART,FORT_RECT,false)
	var sign:=Rect2(RouteNetwork.GATE+Vector2(20,1),Vector2(43,20))
	pen.draw_rect(sign,Color("#3b4239e0"))
	pen.draw_string(MAP_FONT,sign.position+Vector2(7,15),"堡门",HORIZONTAL_ALIGNMENT_LEFT,-1,14,PAPER)
	pen.draw_rect(FIELD,Color("#657267"),false,1.5,true)

func _moored_skiff(center:Vector2,width:float,angle:float,offset:float) -> void:
	var sway:=sin(elapsed*1.22+offset)
	var bob:=Vector2(sway*.62,sin(elapsed*1.65+offset)*.55)
	var size:=Vector2(width,width*SKIFF_ART.get_height()/SKIFF_ART.get_width())
	draw_set_transform(center+bob,angle+sway*.027,Vector2.ONE)
	draw_texture_rect(SKIFF_ART,Rect2(-size*.5+Vector2(.5,1.25),size),false,Color(.12,.20,.19,.35))
	draw_texture_rect(SKIFF_ART,Rect2(-size*.5,size),false,WATCH_LIGHT[wave])
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw() -> void:
	if towers.is_empty(): return
	_moored_skiff(Vector2(347,273),30,-1.16,.8)
	_moored_skiff(Vector2(246,561),43,-.33,2.6)
	if wave>0:
		for i in range(24 if wave==2 else 13):
			var x:=50+fposmod(i*83.3-elapsed*15.0,810)
			var y:=112+fposmod(i*44.76+elapsed*70.0,515)
			draw_line(Vector2(x,y),Vector2(x-2.3,y+5.8),Color(PAPER,.31 if wave==2 else .19),.85,true)
	for i in 4:
		var fog:=Vector2(60+i*6+sin(elapsed*.63+i)*3,512-i*3+sin(elapsed*1.02+i)*2)
		draw_ellipse(fog,14-i,8+i,Color(INK,.16),true,-1,true)
	var pole:=Vector2(648,213)
	draw_line(pole,pole+Vector2(0,25),Color("#695a47"),1.4,true)
	var breeze:=sin(1.7*elapsed)*2
	var banner:=BRICK
	match faction:
		"ferry": banner=Color("#417f82")
		"scribes": banner=Color("#787095")
		"builders": banner=Color("#b76a39")
	_shape(self,[pole+Vector2(0,1),pole+Vector2(6,-1),pole+Vector2(16,1+breeze),
		pole+Vector2(12,4+breeze),pole+Vector2(15,6+breeze),pole+Vector2(6,5),pole+Vector2(0,7)],banner)
	if ward_ready:
		var seal:Vector2=RouteNetwork.GATE-Vector2(0,24)
		var halo:=.50+.15*sin(elapsed*2.3)
		draw_arc(seal,17,PI,TAU,32,Color(PAPER,halo),1.8,true)
		_shape(self,[seal+Vector2(-5,-4),seal+Vector2(1,-6),seal+Vector2(6,-3),seal+Vector2(5,7),
			seal+Vector2(0,5),seal+Vector2(-5,7)],Color("#eee0ac"))
		draw_line(seal+Vector2(1,-4),seal+Vector2(0,5),BRICK,1.3,true)
	if guide_lane>=0 and guide_lane<lane_paths.size():
		roadnet.paint_guide(self,guide_lane,elapsed)
	if mode=="story" and wave==0: _bridge_handoff()
	_draw_links()
	var visible_kind:=coverage_kind()
	var reach:=0.0
	if visible_kind>=0:
		reach=forecast_reach(selected,visible_kind) if preview_kind>=0 else reach_at(selected)
		coverage.arrange(self,selected,visible_kind,reach)
		coverage.paint(self,phase=="running")
	if reach>0 and visible_kind!=Garrison.KIND:
		# Segmented range arc stops neatly at the paper map's binding.
		var c:Vector2=slots[selected]
		for i in 56:
			var a:=c+Vector2.from_angle(i*TAU/56)*reach
			var b:=c+Vector2.from_angle((i+.56)*TAU/56)*reach
			if FIELD.grow(-2).has_point(a) and FIELD.grow(-2).has_point(b):
				draw_line(a,b,Color(INK,.34),1.15,true)
	for i in slots.size():
		_draw_slot(i)
	if shoe_shop!=null: shoe_shop.stall(self,shoe_fitting)
	if pennon_reserved and not pennon_collected:
		ConvoyArt.pennon(self,slots[10]+POST_FLAG_OFFSET,POST_FLAG_SIZE,elapsed*4.3,POST_FLAG_TINT)
	for item:Dictionary in shadows:
		_draw_shadow(item)
	garrison.paint(self)
	if visible_kind==Garrison.KIND and preview_kind==Garrison.KIND: coverage.paint_muster(self)
	for item:Dictionary in caravan:
		_draw_carrier(item)
	for effect:Dictionary in effects:
		_draw_effect(effect)
	lamp_watch.paint(self)
	if gate_flash>0:
		var p:Vector2=RouteNetwork.GATE
		draw_arc(p-Vector2(0,10),19+(1-gate_flash/.75)*15,0,TAU,42,Color(BRICK,gate_flash/.75),2.3,true)

func _draw_links() -> void:
	for index in partner_sites.size():
		for other:int in partner_sites[index]:
			if other<=index: continue
			var active:=index==selected or other==selected
			var tint:=Color("#bb773e")
			match int(towers[index].kind)+int(towers[other].kind):
				2: tint=Color("#3a7d7c")
				3: tint=Color("#817097")
			_draw_thread(index,other,tint,active)
	if selected<0 or not towers[selected].is_empty(): return
	for other in neighbors[selected]:
		var kind:int=towers[other].get("kind",-1)
		if kind<0 or (preview_kind>=0 and link_name(kind,preview_kind).is_empty()): continue
		_draw_thread(selected,other,GOLD if preview_kind>=0 else INK,preview_kind>=0)

func _draw_thread(a:int,b:int,tint:Color,focus:bool) -> void:
	var first:Vector2=slots[a]-Vector2(0,9)
	var second:Vector2=slots[b]-Vector2(0,9)
	var margin:=first.direction_to(second)*15.0
	draw_dashed_line(first+margin,second-margin,Color(tint,.92 if focus else .40),2.0 if focus else 1.0,5.0)
	if focus: draw_circle((first+second)*.5,2.7,tint,true,-1,true)

func _draw_slot(index:int) -> void:
	var p:Vector2=slots[index]
	var is_selected:bool=selected==index
	var occupied:bool=not towers[index].is_empty()
	if index==1:
		# The second site stands on the river landing, with the steps in the water.
		draw_texture_rect(preload("res://art/field/landing_steps.png"),Rect2(p-Vector2(34,16),Vector2(84,39)),false,WATCH_LIGHT[wave])
	else:
		var foot:=Rect2(p+Vector2(-24,-14),Vector2(48,27))
		draw_texture_rect(preload("res://art/field/site_stones.png"),foot,false,WATCH_LIGHT[wave])
	if is_selected:
		draw_arc(p-Vector2(0,5),26+sin(elapsed*3.1)*1.2,0,TAU,48,Color("#f5df9f"),2.5,true)
		draw_arc(p-Vector2(0,5),28.8,0,TAU,48,Color(INK,.7),1,true)
	if occupied:
		var built:=construction_progress(index)
		if built<1.0:
			Construction.paint(self,p,towers[index],built,elapsed)
		else:
			var ready:=WorkshopArt.preparation(self,index) if phase=="running" else Vector3.ZERO
			draw_tower_body(p,towers[index],elapsed-tower_last_work[index],shuttle_axes[index],ready)
	elif is_selected and preview_kind>=0:
		TowerPlate.ghost(self,p,preview_kind)
	else:
		draw_circle(p-Vector2(0,3),8.2,Color("#697660"),true,-1,true)
		draw_line(p+Vector2(-4,-3),p+Vector2(4,-3),PAPER,1.6,true)
		draw_line(p+Vector2(0,-7),p+Vector2(0,1),PAPER,1.6,true)
	var tag:=p+Vector2(17,4)
	draw_circle(tag,7.3,INK,true,-1,true)
	draw_string(MAP_FONT,tag+Vector2(-6,3.7),str(index+1),HORIZONTAL_ALIGNMENT_CENTER,12,10,PAPER)

func draw_tower_body(p:Vector2,tower:Dictionary,age:float,aim:Vector2,ready:=Vector3.ZERO) -> void:
	var alternate:bool=tower.get("split" if tower.kind==0 else "alternate",false)
	TowerPlate.paint(self,p,int(tower.kind),int(tower.level),alternate,elapsed,age,aim,
		faction=="builders" and skill_left>0,ready)

func _bridge_handoff() -> void:
	var arrive:=smoothstep(.18,1.85,elapsed)
	var set_down:=smoothstep(1.85,2.48,elapsed)
	var return_trip:=smoothstep(2.6,4.3,elapsed)
	var bank:=Vector2(314,465)
	var rail:=Vector2(345,464)
	var guide:=bank.lerp(rail,arrive).lerp(bank,return_trip)
	var stride:=sin(elapsed*10.0)*(1.0 if (arrive>0 and arrive<1) or (return_trip>0 and return_trip<1) else 0.0)
	_walker(guide,stride,Color("#536d79"),.92)
	_line(self,[guide+Vector2(-4,-13),guide+Vector2(0,-15),guide+Vector2(3,-13)],BRICK,1.65)
	var hand:=guide+Vector2(12.8,-6.5)
	if set_down<1:
		_line(self,[guide+Vector2(1,-8),guide+Vector2(6,-4.8),hand],Color("#c9a47d"),1.65)
	var seat:=hand.lerp(Vector2(358,457.2),set_down)-Vector2(0,sin(arrive*PI)*2+sin(set_down*PI)*1.4)
	# The rail carries the lamp. Its faint broken reflection appears beyond the bridge deck.
	draw_line(Vector2(351,458),Vector2(364,458),Color("#a88762"),2.6,true)
	for i in 5:
		var dt:=elapsed*2.15+i*1.7
		var reflected:=Vector2(350-i*1.6+sin(dt)*1.45,494+i*3.2)
		var half_width:=(4.8-i*.6)*(.84+.16*sin(dt))
		draw_line(reflected-Vector2(half_width,0),reflected+Vector2(half_width,0),
			Color(GOLD,set_down*(.55-i*.075)),1.4,true)
	TowerSketch.draw_bridge_light(self,seat,elapsed)

func _draw_carrier(item:Dictionary) -> void:
	var lane:int=item.get("lane",0)
	var along:=_point(item.s-5.0,lane).direction_to(_point(item.s+5.0,lane))
	var p:Vector2=item.p+ConvoyArt.roadside(along)
	var borrowed_boat:bool=first_escort_tracked and first_escort_help_id==item.id and skill_left>0.0 and not item.waiting
	if item.get("escort_left",0.0)>0.0 or borrowed_boat:
		var glow:=.62+.25*sin(elapsed*7+item.id)
		draw_ellipse(p+Vector2(0,1),11.0,3.2,Color(GOLD,glow),false,1.5,true)
	if faction=="ferry" and skill_left>0:
		var forward:=along
		var across:=forward.orthogonal()
		for side in [-1,1]:
			var a:Vector2=p+across*float(side)*3
			_line(self,[a-forward*3,a-forward*8+across*float(side)*2,
				a-forward*(13+sin(elapsed*3+item.id)*2)+across*float(side)*2.5],Color("#b8eee2",.90),1.45)
	if shoe_shop!=null and item.id==shoe_fitting.PARTY:
		shoe_shop.family(self,shoe_fitting,item,p,along)
	else: ConvoyArt.paint(self,p,along,item,route=="books",elapsed)
	ConvoyArt.standard(self,p,along,item,route=="books",elapsed)
	if item.has("waystone_pennon") and not waystone_sheltered:
		var flag:=Rect2(p+Vector2(-12,-26),Vector2(10,14))
		if item.has("pennon_pickup_at"):
			var t:=smoothstep(0.0,0.62,elapsed-float(item.pennon_pickup_at))
			var hem:Vector2=(slots[10]+POST_FLAG_OFFSET).lerp(flag.position,t)-Vector2(0,14*sin(t*PI))
			ConvoyArt.pennon(self,hem,POST_FLAG_SIZE.lerp(flag.size,t),elapsed*4.3,POST_FLAG_TINT)
		else:
			draw_texture_rect(ConvoyArt.PENNON,flag,false,POST_FLAG_TINT)

func _walker(p:Vector2,step:float,coat:Color,k:float) -> void:
	draw_line(p+Vector2(-1,-4)*k,p+Vector2(-1-step,0)*k,INK,1.8*k,true)
	draw_line(p+Vector2(1,-4)*k,p+Vector2(2+step,0)*k,INK,1.8*k,true)
	_shape(self,[p+Vector2(-2,-10)*k,p+Vector2(2,-10)*k,p+Vector2(3,-3)*k,p+Vector2(-3,-3)*k],coat)
	draw_circle(p+Vector2(0,-12)*k,2.5*k,Color("#ceab7b"),true,-1,true)
	draw_arc(p+Vector2(0,-12)*k,2.3*k,PI,TAU,10,INK,1.3*k,true)

func _draw_shadow(item:Dictionary) -> void:
	var kind:int=item.get("kind",0)
	var born_at:float=item.get("unfold_at",-1.0)
	if born_at>elapsed: return
	var ground:=Vector2(item.p)
	var facing:=float(item.get("facing",1.0))
	var radius:float=Foes.FOOTPRINT[kind]*Foes.FIELD_SCALE
	var stride:=Foes.walk_phase(item,elapsed)
	var lane:int=item.get("lane",0)
	var trail:=clampf(radius*1.65,10.0,24.0)
	Foes.draw_wake(self,kind,ground,_point(maxf(0,item.s-trail*.42),lane),_point(maxf(0,item.s-trail),lane),stride)
	draw_ellipse(ground,radius,2.8 if kind!=6 else 4.5,Color("#2f263b85"),true,-1,true)
	if item.slow>0:
		draw_ellipse(ground,radius+2.0,3.5,Color("#285656"),false,2.4,true)
		draw_ellipse(ground,radius+2.0,3.5,Color("#a6e4d2"),false,1.15,true)
	var mending:=clampf((float(item.get("mend_until",-1.0))-elapsed)/.62,0,1)
	var shown_hp:=float(item.hp)
	var trailing_hp:=0.0
	var recent:=Foes.HIT_TIME
	var axis:=Vector2.ZERO
	if item.has("strokes"):
		for stroke:Dictionary in item.strokes:
			var age:=elapsed-float(stroke.at)
			if age<0:
				shown_hp+=float(stroke.damage)
			else:
				trailing_hp+=float(stroke.damage)*(1.0-smoothstep(.045,Foes.HIT_TIME,age))
				if age<=recent:
					recent=age
					axis=stroke.axis
	var t:=recent/Foes.HIT_TIME
	var kick:=smoothstep(0.0,.20,t)-1.16*smoothstep(.20,.64,t)+.16*smoothstep(.64,1.0,t)
	var ink_scale:=Foes.FIELD_SCALE
	var center:=Foes.aim_point(item)
	if kind!=Foes.DROP and item.s<23:
		ink_scale*=Foes.entrance_scale(item.s)
		center=ground+Vector2.UP*float(Foes.CENTER_HEIGHT[kind])*ink_scale
	elif kind==Foes.DROP and born_at>=0 and elapsed-born_at<.19:
		ink_scale*=lerpf(.42,1.0,smoothstep(0.0,.19,elapsed-born_at))
		center=ground+Vector2.UP*float(Foes.CENTER_HEIGHT[kind])*ink_scale
	var shell:bool=Foes.fold_closed(item) or item.get("shell",false) or float(item.get("shell_until",-1.0))>elapsed
	var angry:bool=item.get("striding",false) or (item.get("raging",false) and elapsed>=float(item.get("rage_at",-1.0)))
	Foes.draw_icon(self,kind,center,ink_scale,1.0-smoothstep(0.0,.42,t),stride,
		facing,shell,angry,mending,axis,kick,item.get("fold_open",-1.0),item.get("drop_branch",-1))
	if shown_hp<item.max_hp or kind==6:
		var width:=33.0 if kind==6 else (12.0 if kind==Foes.DROP else 21.0)
		var left:=ground-Vector2(width*.5,Foes.TOP_HEIGHT[kind]*Foes.FIELD_SCALE+2)
		draw_rect(Rect2(left-Vector2(1,1),Vector2(width+2,4)),Color("#332d32"))
		if trailing_hp>0.0:
			draw_rect(Rect2(left,Vector2(width*clampf((shown_hp+trailing_hp)/item.max_hp,0,1),2)),Color("#c48365"))
		draw_rect(Rect2(left,Vector2(width*clampf(shown_hp/item.max_hp,0,1),2)),GOLD)

func _draw_effect(e:Dictionary) -> void:
	if e.age<0: return
	var t:float=e.age/e.duration
	if e.kind=="mend":
		draw_dashed_line(e.a,e.b,Color("#8cc4a2",1.0-t),2.0,4.0)
		draw_arc(e.b,3+t*9,0,TAU,18,Color("#abe0a3",1-t),1.6,true)
		return
	if e.kind=="surge_rings":
		draw_arc(e.a,8+t*23,0,TAU,25,Color("#bc5b44",1-t),2.0,true)
		return
	var a:Vector2=e.a
	var b:Vector2=e.b
	match e.kind:
		"fold_skid","fold_core","fold_pierce":
			Foes.FoldArmour.paint_effect(self,e)
		"drumwave","windring","shuttle","arcflash","surge","ray","bell":
			WorkshopArt.draw_effect(self,e,FIELD)
		"guide":
			var page:=a.lerp(b,t)-Vector2(0,sin(t*PI)*12)
			draw_dashed_line(a,page,Color(GOLD,(1-t)*.8),1.3,4.0)
			_shape(self,[page+Vector2(-4,-3),page+Vector2(2,-4),page+Vector2(5,1),page+Vector2(-1,3)],Color(PAPER,1.0-t*.55))
			draw_line(page+Vector2(-2,-1),page+Vector2(1,-2),BRICK,1.0,true)
		"thread":
			var head:=a.lerp(b,t)
			draw_line(a.lerp(b,maxf(0,t-.26)),head,Color(GOLD,1-t*.65),2.2,true)
			draw_circle(head,2.6,Color(PAPER,1-t*.55),true,-1,true)
		"crack","wash","unravel":
			Foes.draw_remains(self,e)
		"rally":
			for echo in [0.0,.12]:
				var front:float=(t-echo)/(1.0-echo)
				if front<0.0: continue
				var radius:=15.0+front*725
				var ink:=Color(GOLD if echo==0.0 else PAPER,(1-front)*.87)
				for i in 100:
					var p:=a+Vector2.from_angle(i*TAU/100)*radius
					var q:=a+Vector2.from_angle((i+1)*TAU/100)*radius
					if FIELD.has_point(p) and FIELD.has_point(q):
						draw_line(p,q,ink,2.7 if echo==0.0 else 1.25,true)
		"oil":
			draw_string(MAP_FONT,a+Vector2(-8,-33-10*t),"+1",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(GOLD,1-t))
		"wake":
			for side in [-1,1]:
				var end:=a+Vector2(13+19*t,side*(2+5*t))
				draw_line(a+Vector2(3,side*2),end,Color("#b8eee2",1-t),2.1,true)
		"seal":
			var gate:=a-Vector2(0,18)
			for i in 5:
				var v:=Vector2.from_angle(-PI+PI*i/4)
				var p:=gate+v*(4+t*20)
				var paper:=Color(PAPER,1.0-t)
				_shape(self,[p,p+Vector2(4,-1),p+Vector2(3,4),p+Vector2(-1,3)],paper)
		"lost":
			for i in 6:
				var d:=Vector2.from_angle(i*TAU/6+.4)
				var s:=a+d*(5+t*10)-Vector2(0,3+t*2)
				draw_line(s,s+d*(2+2*t),Color(BRICK,1-t),1.5,true)
		"set","arrive":
			draw_arc(a-Vector2(0,4),7+t*19,0,TAU,32,Color(GOLD,(1-t)*.87),2.0,true)
