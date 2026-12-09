extends Control

const Pennon=preload("res://art/field/escort_pennon.png")
const NAMES:=["来路","原哨","近门"]
const HELP:=["向来墨的上游挪一哨，先接过弯的地面墨影。","回到离这座兵营最近的原驻点。","沿路向堡门挪一哨，接应已越过上游的墨影。"]
const INKS:=[Color("#72b6b1"),Color("#e7cba0"),Color("#c9836e")]
const TAB_SIZE:=Vector2(64,30)

var host
var board
var entry:Button
var flags:Array[Button]=[]
var feet:PackedVector2Array=[]
var site:=-1
var hover:=-1
var keyboard:=-1

func setup(game,field) -> void:
	host=game
	board=field
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry=game.button(self,"换哨位",917,416,144,39,toggle,false,17)
	entry.name="ChangePostWatch"
	entry.tooltip_text="G 换哨位。营旗插在守卒实际驻守的道路上。"
	for id in 3:
		var flag:Button=game.button(self,NAMES[id],0,0,TAB_SIZE.x,TAB_SIZE.y,choose.bind(id),false,16)
		flag.alignment=HORIZONTAL_ALIGNMENT_RIGHT
		flag.toggle_mode=true
		flag.tooltip_text=HELP[id]
		var pennant:=TextureRect.new()
		pennant.texture=Pennon
		pennant.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pennant.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pennant.position=Vector2(4,4)
		pennant.size=Vector2(17,22)
		pennant.modulate=INKS[id]
		pennant.mouse_filter=Control.MOUSE_FILTER_IGNORE
		flag.add_child(pennant)
		flag.focus_entered.connect(_focus_flag.bind(id))
		flag.mouse_entered.connect(_point_at.bind(id))
		flag.mouse_exited.connect(_leave_flag.bind(id))
		flags.append(flag)
		flag.hide()
	refresh()

func refresh() -> void:
	var index:int=board.selected
	var camp:bool=board.phase in ["prep","running"] and index>=0 and board.towers[index].get("kind",-1)==board.Garrison.KIND
	entry.visible=camp
	if site>=0 and (not camp or index!=site): close(false)
	if not camp: return
	var current:int=int(board.towers[index].get("post_watch",0))+1
	entry.text="合起营旗" if site>=0 else "换哨位 · "+NAMES[current]
	if site>=0:
		for id in flags.size(): flags[id].set_pressed_no_signal(id==current)
		queue_redraw()

func toggle() -> void:
	if not entry.visible or not can_process(): return
	if site>=0:
		close(true)
		return
	if is_instance_valid(host.guard_roll) and host.guard_roll.site>=0:
		host.guard_roll.close_roll(false)
	site=board.selected
	feet.clear()
	for bearing in [-1,0,1]: feet.append(board.post_watch_point(site,bearing))
	var reserved:Array[Rect2]=[]
	for control:Button in host.page.find_children("*","Button",true,false):
		if not flags.has(control) and control.is_visible_in_tree() and board.FIELD.intersects(control.get_global_rect()):
			reserved.append(control.get_global_rect().grow(2))
	var guide=host.page.get_node("RouteGuide")
	if guide.dispatch.visible: reserved.append(guide.dispatch.get_global_rect().grow(2))
	var current:int=int(board.towers[site].get("post_watch",0))+1
	for id in [1,0,2]:
		var on_road:bool=feet[id].is_finite() and board.FIELD.has_point(feet[id])
		var allowed:bool=id==current or board.can_set_post_watch(site,id-1)
		flags[id].visible=on_road and allowed
		if flags[id].visible:
			var tab:=_tab_for(id,reserved)
			flags[id].position=tab.position
			reserved.append(tab.grow(2))
	flags[current].grab_focus()
	refresh()
	host.update_site_hint()
	if is_instance_valid(host.guard_roll): host.guard_roll.refresh()

func _tab_for(id:int,reserved:Array[Rect2]) -> Rect2:
	var foot:=feet[id]
	var direction:=Vector2.UP if id==1 else feet[1].direction_to(foot)
	var wished:=foot+direction*36+Vector2(0,-12)
	var bounds:Rect2=board.FIELD.grow(-3)
	var best:=Rect2()
	var score:=INF
	for distance:float in [32.0,51.0,72.0,96.0,124.0,151.0]:
		for angle in 16:
			var center:=foot+Vector2.from_angle(angle*TAU/16)*distance
			var rect:=Rect2((center-TAB_SIZE*.5).round(),TAB_SIZE)
			if not bounds.encloses(rect): continue
			var cost:=center.distance_squared_to(wished)
			if cost>=score or _covers_seat(rect): continue
			var blocked:=false
			for other in reserved:
				if other.intersects(rect): blocked=true; break
			if not blocked:
				best=rect
				score=cost
	# Invalid placements are omitted rather than covering a seat or a route sign.
	if best.size==Vector2.ZERO: flags[id].hide()
	return best

func _covers_seat(rect:Rect2) -> bool:
	for p:Vector2 in board.slots:
		var center:=p+Vector2(0,-7)
		if center.distance_squared_to(center.clamp(rect.position,rect.end))<=28.0*28.0: return true
	return false

func close(refocus:bool) -> void:
	site=-1
	keyboard=-1
	hover=-1
	for flag in flags: flag.hide()
	queue_redraw()
	if refocus and entry.is_visible_in_tree():
		entry.grab_focus()
		refresh()
		host.update_site_hint()
	if is_instance_valid(host.guard_roll): host.guard_roll.refresh()

func choose(id:int) -> void:
	if site<0 or not can_process() or not flags[id].visible: return
	if int(board.towers[site].get("post_watch",0))==id-1:
		close(true)
	elif board.set_post_watch(site,id-1):
		close(true)
		host.record_preparation("post_order")

func handle_key(event:InputEventKey) -> bool:
	if not entry.visible or event.is_command_or_control_pressed() or event.alt_pressed: return false
	if event.keycode==KEY_G:
		toggle()
		return true
	if site<0: return false
	match event.keycode:
		KEY_ESCAPE: close(true)
		KEY_LEFT,KEY_RIGHT:
			var id:=keyboard
			for i in 3:
				id=posmod(id+(-1 if event.keycode==KEY_LEFT else 1),3)
				if flags[id].visible:
					flags[id].grab_focus()
					break
		KEY_KP_ENTER,KEY_ENTER,KEY_SPACE:
			if keyboard<0 or not flags[keyboard].has_focus(): return false
			choose(keyboard)
		_: return false
	return true

func _focus_flag(id:int) -> void:
	keyboard=id
	queue_redraw()

func _point_at(id:int) -> void:
	hover=id
	queue_redraw()

func _leave_flag(id:int) -> void:
	if hover==id: hover=-1
	queue_redraw()

func _unhandled_input(event:InputEvent) -> void:
	if site<0 or not can_process(): return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var at:Vector2=make_input_local(event).position
		# Overlapping a numbered building site always leaves that site clickable.
		if _covers_seat(Rect2(at,Vector2.ZERO)): return
		for id in flags.size():
			if flags[id].visible and feet[id].distance_to(at)<=9:
				choose(id)
				get_viewport().set_input_as_handled()
				return

func _draw() -> void:
	if site<0: return
	var active:=hover if hover>=0 else keyboard
	for id in flags.size():
		if not flags[id].visible: continue
		var foot:=feet[id]
		var edge:Vector2=foot.clamp(flags[id].position,flags[id].position+flags[id].size)
		var ink:Color=INKS[id].lightened(.18 if active==id else .04)
		draw_line(foot,edge,Color("#283832bb"),3.4,true)
		draw_line(foot,edge,ink,1.3,true)
		draw_ellipse(foot,7.5 if active==id else 5.5,3.0,Color("#273b36"),false,3.0,true)
		draw_ellipse(foot,7.5 if active==id else 5.5,3.0,ink,false,1.6,true)
