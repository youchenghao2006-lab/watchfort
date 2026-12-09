extends Control
## One ordinary river stone marks the fork. Its white vein is visible even
## after departure, when the preparation slips and their hit areas are gone.

signal lane_requested(lane:int)

const Defense:=preload("res://defense.gd")
const STONE:=preload("res://art/field/veined_pebble.webp")
const PAPER_INK:=Color("#304740")
const MINERAL:=Color("#fae4a9")
const SLIPS:=[Rect2(419,399,88,29),Rect2(482,556,92,29)]
const NEAR_HINT:="从五、六台之间经过，早些抵达城门。"

var board:Defense
var choices:Array[Button]=[]
var legend:Control
var heading:Label
var detail:Label
var branches:Array[PackedVector2Array]=[]
var fork_distances:=PackedFloat32Array()
var outer_sign_foot:=Vector2.ZERO
var hover_lane:=-1
var focus_lane:=-1
var last_choice:=-1
var last_phase:=""
var last_staffed:=false
var last_reserved:=false
var settling:=1.0

func setup(host,field:Defense) -> void:
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)
	visible=board.waystone_available
	if not visible: return
	for lane in 2:
		branches.append(board.waystone_branch(lane))
		var index:=board.lane_paths[lane].find(Defense.RouteNetwork.WAYSTONE_FORK)
		fork_distances.append(board.roadnet.distances[lane][index])
		var rect:Rect2=SLIPS[lane]
		var road:String=Defense.WAYSTONE_BRANCH_NAMES[lane]
		var slip:Button=host.button(self,road,rect.position.x,rect.position.y,rect.size.x,rect.size.y,_request.bind(lane),false,16)
		slip.name="NorthBranch" if lane==0 else "OuterBranch"
		slip.toggle_mode=true
		slip.mouse_entered.connect(_point_at.bind(lane,false,true))
		slip.mouse_exited.connect(_point_at.bind(lane,false,false))
		slip.focus_entered.connect(_point_at.bind(lane,true,true))
		slip.focus_exited.connect(_point_at.bind(lane,true,false))
		choices.append(slip)
	var shore:=branches[1]
	var pin:=Vector2(SLIPS[1].get_center().x,SLIPS[1].position.y)
	outer_sign_foot=shore[0]
	for i in range(1,shore.size()):
		var point:=Geometry2D.get_closest_point_to_segment(pin,shore[i-1],shore[i])
		if pin.distance_squared_to(point)<pin.distance_squared_to(outer_sign_foot): outer_sign_foot=point
	choices[0].focus_neighbor_bottom=choices[0].get_path_to(choices[1])
	choices[1].focus_neighbor_top=choices[1].get_path_to(choices[0])
	legend=host.folio(self,45,587,401,59,"cloth")
	var sample:=TextureRect.new()
	sample.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sample.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sample.texture=STONE
	sample.position=Vector2(16,14)
	sample.size=Vector2(49,31)
	sample.mouse_filter=Control.MOUSE_FILTER_IGNORE
	legend.add_child(sample)
	heading=host.label(legend,"",76,3,313,27,19,host.GOLD,true)
	detail=host.label(legend,"",76,27,316,26,16,host.PAPER)
	last_choice=board.waystone_lane
	refresh()

func refresh() -> void:
	if not is_instance_valid(board) or not board.waystone_available or choices.is_empty(): return
	var current:=board.waystone_lane
	var phase:=board.phase
	var staffed:=board.waystone_post_ready()
	var reserved:=board.pennon_reserved
	if current==last_choice and phase==last_phase and staffed==last_staffed and reserved==last_reserved: return
	var deploying:=phase=="prep"
	legend.visible=deploying and not (board.final_party_id>=0 and current==1)
	for i in choices.size():
		choices[i].visible=deploying
		choices[i].set_pressed_no_signal(current==i)
	var take_back:=" 启程前可改，再点同一张路签收回纹石。"
	choices[0].tooltip_text=NEAR_HINT+take_back
	var welcome:="十一号台已经有人接应。" if staffed else "在十一号台建造任意一座塔，便有人接应。"
	var order:="沿途过台可领旗，先护遇险的持旗队一次。"
	if reserved: order="已把旗留给冬生娘，前队空手过台。" if board.route=="homes" else "已把旗留给装归人簿的末箱，前队空手过台。"
	elif board.final_party_id>=0: order+="也能把旗留给末队。"
	choices[1].tooltip_text="外湾绕得远。"+welcome+order+"漏墨仍会损伤城防。"+take_back
	# Only a fresh placement settles. Loading an existing plan or launching
	# leaves the stone where the player last saw it.
	if deploying and last_phase=="prep" and current>=0 and last_choice!=current:
		settling=0.0
		set_process(true)
	else:
		settling=1.0
		set_process(false)
	if not deploying:
		hover_lane=-1
		focus_lane=-1
	last_choice=current
	last_phase=phase
	last_staffed=staffed
	last_reserved=reserved
	_caption()
	queue_redraw()

func _request(lane:int) -> void:
	if board.phase!="prep" or not can_process(): return
	lane_requested.emit(-1 if board.waystone_lane==lane else lane)
	# A host can decline the request while another page takes focus.
	for i in choices.size():
		choices[i].set_pressed_no_signal(board.waystone_lane==i)

func _point_at(lane:int,keyboard:bool,entered:bool) -> void:
	if keyboard:
		if entered or focus_lane==lane: focus_lane=lane if entered else -1
	else:
		if entered or hover_lane==lane: hover_lane=lane if entered else -1
	_caption()
	queue_redraw()

func _preview() -> int:
	return hover_lane if hover_lane>=0 else focus_lane

func _caption() -> void:
	if not is_instance_valid(heading) or not legend.visible: return
	var lane:=_preview()
	var selected:=board.waystone_lane
	if selected>=0:
		heading.text="已定"+Defense.WAYSTONE_BRANCH_NAMES[selected]+" · 再点收回"
	else:
		heading.text="精卫定路"
	if lane<0: lane=selected
	if lane==0:
		detail.text=NEAR_HINT
	elif lane==1:
		detail.text="十一台有人，接旗可护一队免于走散。" if last_staffed else "若在十一台建塔，接旗可护一队免于走散。"
	else:
		detail.text="点路签落石。北岸路近，外湾可接应。"

func _process(delta:float) -> void:
	settling=minf(1.0,settling+delta*4.4)
	queue_redraw()
	if settling>=1.0: set_process(false)

func _chalk_itinerary(trail:PackedVector2Array) -> void:
	if trail.size()<2: return
	draw_polyline(trail,Color("#31524ab0"),3.6,true)
	draw_polyline(trail,Color("#f7e3a0bf"),1.55,true)
	# Space the arrows by distance, including across an elbow. Keeping them
	# off the gate sill leaves the actual finish and its lantern readable.
	var next:=51.0
	for i in range(1,trail.size()):
		var span:=trail[i-1].distance_to(trail[i])
		var along:=trail[i-1].direction_to(trail[i])
		var side:=Vector2(-along.y,along.x)*3.0
		while next<span:
			if i<trail.size()-1 or next<span-14:
				var tip:=trail[i-1]+along*next
				var arrow:=PackedVector2Array([tip-along*4+side,tip+along,tip-along*4-side])
				draw_polyline(arrow,Color("#345145bb"),3.0,true)
				draw_polyline(arrow,MINERAL,1.4,true)
			next+=95.0
		next-=span

func _draw() -> void:
	if not is_instance_valid(board) or branches.is_empty(): return
	var selected:=board.waystone_lane
	if board.phase=="prep":
		# The leader of the outside slip returns to the real curve. The short
		# slip sits immediately above the road it names.
		var pin:=Vector2(SLIPS[1].get_center().x,SLIPS[1].position.y)
		draw_line(pin,outer_sign_foot,Color("#374a42ce"),2.3,true)
		draw_line(pin,outer_sign_foot,Color("#f8dca5"),1.0,true)
		var look:=_preview()
		if selected>=0 and board.guide_lane<0 and (look<0 or look==selected):
			_chalk_itinerary(board.escort_path())
		elif look>=0:
			var trail:=branches[look]
			draw_polyline(trail,Color("#234e47bd"),4.5,true)
			draw_polyline(trail,Color("#ffe8acdb"),1.65,true)
	if selected<0 or board.phase not in ["prep","running"]: return
	var at_s:=fork_distances[selected]+32.0
	var bed:=board.roadnet.at(at_s,selected)
	var along:=board.roadnet.at(at_s-2,selected).direction_to(board.roadnet.at(at_s+2,selected))
	var bank:=Vector2(-along.y,along.x)
	var seat:=bed+bank*13.5
	# A short trail shows which way the quartz leads, tucked to the bank
	# so no stone or route paint covers a traveler on the road itself.
	var nib:=bed+bank*7.0+along*18
	var arrow:=PackedVector2Array([nib-along*5+bank*2.8,nib,nib-along*5-bank*2.8])
	draw_polyline(arrow,PAPER_INK,3.9,true)
	draw_polyline(arrow,MINERAL,1.7,true)
	var lift:=6.0*(1.0-settling)*(1.0-settling)
	var size_stone:=Vector2(31,19)
	var place:=Rect2(seat-size_stone*.5-Vector2(0,lift),size_stone)
	draw_texture_rect(STONE,Rect2(place.position+Vector2(1.3,2.3+lift),size_stone),false,Color("#233a356b"))
	draw_texture_rect(STONE,place,false)
