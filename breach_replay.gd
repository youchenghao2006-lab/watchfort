extends Control
## A paper viewer of the last recorded footsteps. It never creates a live board.

const Trace=preload("res://battle_echo_trace.gd")
const Field=preload("res://defense.gd")
const Roads=preload("res://route_network.gd")
const Foes=preload("res://foes.gd")
const Convoy=preload("res://convoy_art.gd")
const Folio=preload("res://folio_art.gd")
const NUMBERS:=["一","二","三","四","五","六"]
const MAP_SIZE:=Vector2(1166,414)
const STEP_MS:=200

class TimeRule extends Control:
	signal requested(fraction:float)
	var fraction:=0.0
	var span_ms:=4000
	var dragging:=false

	func _ready() -> void:
		focus_mode=Control.FOCUS_ALL
		mouse_filter=Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func rail_width() -> float: return size.x-32.0

	func _point(x:float) -> void:
		requested.emit(clampf((x-16.0)/rail_width(),0,1))

	func _gui_input(event:InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed
			if dragging:
				grab_focus()
				_point(event.position.x)
			accept_event()
		elif event is InputEventMouseMotion and dragging:
			if event.button_mask&MOUSE_BUTTON_MASK_LEFT: _point(event.position.x)
			else: dragging=false
			accept_event()

	func _draw() -> void:
		var start:=Vector2(16,23)
		var end:=Vector2(size.x-16,23)
		var knob:=start.lerp(end,fraction)
		draw_line(start,end,Color("#ac9273"),2.4,true)
		draw_line(start,knob,Color("#e4be79"),3.8,true)
		for sec in range(1,ceili(span_ms/1000.0)):
			var x:=end.x-rail_width()*sec*1000.0/span_ms
			draw_line(Vector2(x,19),Vector2(x,28),Color("#c2a88a"),1.4,true)
			draw_string(Folio.TYPE,Vector2(x-19,48),"−%d"%sec,HORIZONTAL_ALIGNMENT_CENTER,38,15,Folio.PAPER)
		# The red print has the same uneven edge as the seal on the facing leaf.
		var stamp:=Rect2(knob-Vector2(7,8),Vector2(14,16))
		draw_rect(stamp,Color("#8d4936"),true)
		draw_rect(stamp.grow(-1.0),Color("#f1d399"),false,1.2,true)
		draw_line(knob+Vector2(-3,0),knob+Vector2(3,0),Folio.PAPER,1.2,true)
		draw_line(knob+Vector2(0,-4),knob+Vector2(0,4),Folio.PAPER,1.2,true)
		if has_focus():
			draw_line(start+Vector2(0,5),start+Vector2(0,9),Folio.PAPER,2,true)
			draw_line(end+Vector2(0,5),end+Vector2(0,9),Folio.PAPER,2,true)

var record:Dictionary
var roads
var duration_ms:=0
var cursor_ms:=0.0
var playing:=false
var foe:Dictionary={}
var party:Dictionary={}
var stage:Control
var world:=Node2D.new()
var ground:=Node2D.new()
var figures:=Node2D.new()
var rail:=TimeRule.new()
var play:Button
var leave:Button
var caption:Label
var clock_label:Label

func setup(host,data:Dictionary,close_action:Callable) -> void:
	record=data
	duration_ms=int(record.duration_ms)
	roads=Trace.network(record)
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cloth:=TextureRect.new()
	cloth.texture=Folio.CLOTH_ART
	cloth.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cloth.stretch_mode=TextureRect.STRETCH_SCALE
	cloth.size=Vector2(1280,720)
	cloth.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(cloth)
	host.label(self,"失守前的城图",54,18,495,71,45,host.PAPER,true)
	var road:String=roads.lane_name(record.ink.lane)
	var nameplate:String=["第一更","第二更","第三更"][record.wave]+"　／　"+road+"　／　"+Foes.NAMES[record.ink.kind]
	host.label(self,nameplate,535,36,481,38,22,host.GOLD)
	leave=host.button(self,"合上城图",1036,29,188,48,close_action,false,22)
	host.folio(self,42,96,1196,443,"paper")
	stage=Control.new()
	stage.position=Vector2(57,109)
	stage.size=MAP_SIZE
	stage.clip_contents=true
	stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(stage)
	stage.add_child(world)
	world.add_child(ground)
	world.add_child(figures)
	ground.draw.connect(_terrain)
	figures.draw.connect(_paint_actors)
	_frame_field()
	var gate:Vector2=world.transform*(Roads.GATE+Vector2(16,0))
	var gate_name:Label=host.label(stage,"堡门",gate.x,gate.y-10,66,31,20,Folio.PAPER)
	gate_name.add_theme_color_override("font_outline_color",Folio.CLOTH)
	gate_name.add_theme_constant_override("outline_size",4)
	caption=host.label(self,"",56,541,1000,49,23,host.PAPER)
	clock_label=host.label(self,"",1014,541,205,49,20,host.GOLD,true)
	clock_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	play=host.button(self,"暂停回看",56,604,179,52,toggle,true,22)
	rail.position=Vector2(248,592)
	rail.size=Vector2(972,62)
	rail.span_ms=duration_ms
	rail.tooltip_text="拖动朱印选时刻。左右键每次挪 0.2 秒，空格暂停或续看。"
	add_child(rail)
	rail.requested.connect(func(fraction:float): seek_ms(fraction*duration_ms))
	host.label(self,"拖动朱印回看　·　← → 每格 0.2 秒　·　空格暂停或续看",260,657,938,36,17,host.GOLD)
	rail.grab_focus()
	playing=duration_ms>0
	play.disabled=not playing
	set_process(playing)
	_show_at(0)

func _frame_field() -> void:
	var bounds:=Rect2(Roads.GATE,Vector2.ZERO)
	for actor:Dictionary in [record.ink,record.get("party",{})]:
		for sample in actor.get("samples",[]):
			var foot:Vector2=roads.at(float(sample[1])*.1,int(actor.lane))
			bounds=bounds.expand(foot)
			bounds=bounds.expand(foot+Vector2(0,-40))
	bounds=bounds.grow(21.0)
	var zoom:=minf(2.3,minf(MAP_SIZE.x/bounds.size.x,MAP_SIZE.y/bounds.size.y))
	var window:=MAP_SIZE/zoom
	var origin:=bounds.get_center()-window*.5
	for axis in 2:
		if window[axis]<=Field.FIELD.size[axis]:
			origin[axis]=clampf(origin[axis],Field.FIELD.position[axis],Field.FIELD.end[axis]-window[axis])
		else:
			origin[axis]=Field.FIELD.get_center()[axis]-window[axis]*.5
	world.position=-origin*zoom
	world.scale=Vector2.ONE*zoom

func _terrain() -> void:
	var light:Color=Field.WATCH_LIGHT[record.wave]
	ground.draw_texture_rect(Field.RIVER_ART,Field.FIELD,false,light)
	roads.paint(ground)
	ground.draw_texture_rect(Field.FORT_ART,Field.FORT_RECT,false,light)

func _paint_actors() -> void:
	var clock:=cursor_ms*.001
	if not foe.is_empty():
		var k:int=foe.kind
		var stride:=Foes.walk_phase(foe,clock)
		var end:=float(foe.s)
		Foes.draw_wake(figures,k,foe.p,roads.at(maxf(0,end-5.0),foe.lane),roads.at(maxf(0,end-13.0),foe.lane),stride)
		figures.draw_ellipse(foe.p,Foes.FOOTPRINT[k]*Foes.FIELD_SCALE,3,Color("#30233b88"),true,-1,true)
		var branch:=int(foe.id)%2 if k==Foes.DROP and int(foe.id)>=1000 else -1
		Foes.draw_icon(figures,k,Foes.aim_point(foe),Foes.FIELD_SCALE,0.0,stride,foe.facing,false,false,0.0,Vector2.ZERO,0.0,-1.0,branch)
	if not party.is_empty():
		var p:Vector2=Vector2(party.p)+Convoy.roadside(party.along)
		var books:bool=record.route=="books"
		Convoy.paint(figures,p,party.along,party,books,clock)
		Convoy.standard(figures,p,party.along,party,books,clock)

func _show_at(time_ms:float) -> void:
	cursor_ms=clampf(time_ms,0,duration_ms)
	foe=Trace.actor_at(record.ink,roundi(cursor_ms),roads)
	party=Trace.actor_at(record.party,roundi(cursor_ms),roads) if record.has("party") else {}
	rail.fraction=cursor_ms/float(duration_ms) if duration_ms>0 else 1.0
	rail.queue_redraw()
	figures.queue_redraw()
	clock_label.text="堡门失守" if cursor_ms>=duration_ms else "失守前 %.1f 秒"%((duration_ms-cursor_ms)*.001)
	var text_line:String
	if cursor_ms>=duration_ms: text_line="%s到了门槛。"%Foes.NAMES[record.ink.kind]
	elif foe.is_empty(): text_line="城门前还看不见那道墨。"
	else: text_line="%s正沿%s向堡门来。"%[Foes.NAMES[record.ink.kind],roads.lane_name(record.ink.lane)]
	if not party.is_empty():
		text_line+="　这时路上还有第%s%s的黄幡。"%[NUMBERS[party.id],"箱" if record.route=="books" else "户"]
	caption.text=text_line
	play.text="暂停回看" if playing else ("从头再看" if cursor_ms>=duration_ms else "继续回看")

func seek_ms(time_ms:float) -> void:
	playing=false
	set_process(false)
	_show_at(time_ms)

func toggle() -> void:
	if duration_ms<=0: return
	if playing: seek_ms(cursor_ms); return
	playing=true
	set_process(true)
	_show_at(0 if cursor_ms>=duration_ms else cursor_ms)

func _process(delta:float) -> void:
	if not playing: return
	var next:=cursor_ms+delta*1000.0
	if next>=duration_ms: seek_ms(duration_ms)
	else: _show_at(next)

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or not can_process() or not (event is InputEventKey and event.pressed): return
	if event.is_command_or_control_pressed() or event.alt_pressed: return
	match event.keycode:
		KEY_LEFT: seek_ms(cursor_ms-STEP_MS)
		KEY_RIGHT: seek_ms(cursor_ms+STEP_MS)
		KEY_HOME: seek_ms(0)
		KEY_END: seek_ms(duration_ms)
		KEY_SPACE:
			if event.echo or leave.has_focus(): return
			toggle()
		_: return
	get_viewport().set_input_as_handled()
