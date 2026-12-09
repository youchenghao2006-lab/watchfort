extends Control

signal view_changed

const Defense:=preload("res://defense.gd")
const Foes:=preload("res://foes.gd")

var board:Defense
var signs:Array[Button]=[]
var dispatch:Control
var heading:Label
var message:Label
var last_breach:=-1
var until_refresh:=0.0

func setup(host,field:Defense,previous:Dictionary) -> void:
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Hang the quay sign on the bluff, clear of the carriers' feet and their names.
	var locations:=[Vector2(43,461),Vector2(219,288) if board.wave==0 else Vector2(42,380),Vector2(780,618)]
	if board.mode=="shoe_lane": locations=[Vector2(53,550),Vector2(208,283)]
	for lane in board.lane_paths.size():
		var label_text:=board.lane_name(lane)
		var p:Vector2=locations[lane]
		var sign:Button=host.button(self,label_text,p.x,p.y,32+label_text.length()*18,32,turn_sign.bind(lane),false,17)
		sign.toggle_mode=true
		sign.tooltip_text="沿"+label_text+"查看队伍和来墨。再点一次收起。"
		signs.append(sign)
	dispatch=host.folio(self,46,102,367,73,"cloth")
	heading=host.label(dispatch,"",30,7,320,31,21,host.GOLD,true)
	message=host.label(dispatch,"",30,38,320,28,17,host.PAPER)
	if board.mode=="story" and int(previous.get("wave",-1))==board.wave:
		var road:=int(previous.get("lane",-1))
		if road>=0 and road<signs.size(): last_breach=road
	var initial:=board.escort_lane() if board.route_total>0 else 0
	if board.mode=="shoe_lane": initial=board.roadnet.SHOE_BENCH_LANE
	if last_breach<0 and board.waystone_lane>=0:
		dispatch.hide()
	else:
		turn_sign(last_breach if last_breach>=0 else initial)

func turn_sign(lane:int) -> void:
	board.guide_lane=-1 if board.guide_lane==lane else lane
	for i in signs.size():
		signs[i].set_pressed_no_signal(board.guide_lane==i)
	dispatch.visible=board.guide_lane>=0
	if dispatch.visible: refresh()
	board.queue_redraw()
	view_changed.emit()

func _process(delta:float) -> void:
	if not is_instance_valid(board) or not dispatch.visible or board.phase!="running": return
	until_refresh-=delta
	if until_refresh<=0:
		until_refresh=.2
		refresh()

func refresh() -> void:
	var lane:=board.guide_lane
	var split_families:=board.mode=="shoe_lane"
	var on_escort_route:=board.route_total>0 and (split_families or lane==board.escort_lane())
	var diverted:=board.waystone_lane>=0 and board.waystone_lane!=board.escort_lane()
	if diverted and lane==board.waystone_lane: on_escort_route=true
	var role:="城门来路"
	if on_escort_route:
		var unit:="户" if board.route=="homes" else "箱"
		role="护送 %d %s"%[board.route_total/2 if split_families else board.route_total,unit]
		if diverted:
			role=("自此启程" if lane==board.escort_lane() else "岔后护送")+" · %d %s"%[board.route_total,unit]
		if board.phase=="running":
			var held:=0
			var here:=0
			for traveler:Dictionary in board.caravan:
				if (diverted or split_families) and board.carrier_road_lane(traveler)!=lane: continue
				here+=1
				if traveler.waiting: held+=1
			role="在途 %d %s"%[here,unit]
			if held>0: role+="，%d %s受阻"%[held,unit]
	elif board.phase=="running":
		var active:=0
		for ink:Dictionary in board.shadows:
			if ink.lane==lane: active+=1
		role="路上有 %d 道墨影"%active
	if lane==last_breach and board.phase=="prep": role+=" · 上回失守"
	heading.text=board.lane_name(lane)+" · "+role
	var pending:=0
	var next_kind:=-1
	for serial in range(board.ink_launched,board.ink_total):
		if board.lane_for_enemy(serial)!=lane: continue
		pending+=1
		if next_kind<0: next_kind=Foes.kind_at(board.wave,serial,board.mode)
	if board.is_home_stretch():
		message.text="路上的墨散了，等最后一面黄幡入门。" if on_escort_route else "这条路已经清了。"
	elif pending>0:
		message.text="还有 %d 道来墨，下一道是%s。"%[pending,Foes.NAMES[next_kind]]
	else:
		message.text="本路的墨影都已入图。"
