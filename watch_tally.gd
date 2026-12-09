extends Control

const Folio=preload("res://folio_art.gd")
const Chip=preload("res://field_key.gd")
const ResourceArt=preload("res://watch_resources_art.gd")
const Foes=preload("res://foes.gd")

var board
var game
var oil: Counter
var wall: Counter
var escort: Chip
var ink: Chip
var annotation: Label
var next_read:=0.0

func setup(host,field) -> void:
	name="WatchTally"
	game=host
	board=field
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	oil=Counter.new()
	oil.name="Oil"
	add_child(oil)
	oil.setup(host,"oil","灯油")
	wall=Counter.new()
	wall.name="Wall"
	add_child(wall)
	wall.position.x=155
	wall.setup(host,"wall","城防")
	escort=Chip.new()
	escort.name="Escort"
	add_child(escort)
	escort.position=Vector2(0,51)
	escort.size=Vector2(146,34)
	escort.pressed.connect(locate_escort)
	ink=Chip.new()
	ink.name="Ink"
	add_child(ink)
	ink.position=Vector2(155,51)
	ink.size=Vector2(147,34)
	ink.pressed.connect(read_ink)
	annotation=host.label(self,"",103,-45,198,34,16,host.RED)
	annotation.name="MarginNote"
	annotation.autowrap_mode=TextServer.AUTOWRAP_OFF
	annotation.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	annotation.hide()
	oil.reading_changed.connect(show_annotation)
	wall.reading_changed.connect(show_annotation)
	refresh()

func _draw() -> void:
	draw_line(Vector2(150,3),Vector2(150,82),Color("#a28b653f"),1,true)
	draw_line(Vector2(4,48),Vector2(141,48),Color("#aa906b73"),1,true)
	draw_line(Vector2(159,48),Vector2(296,48),Color("#aa906b73"),1,true)

func refresh() -> void:
	oil.show_amount(board.oil,0,board.resource_note("oil"))
	wall.show_amount(board.integrity,board.MAX_INTEGRITY,board.resource_note("wall"))
	show_annotation()
	refresh_traffic()

func show_annotation() -> void:
	if not is_instance_valid(game) or game.screen!="battle" or game.board!=board: return
	var reader:Counter
	if wall.hovered: reader=wall
	elif oil.hovered: reader=oil
	elif wall.has_focus(): reader=wall
	elif oil.has_focus(): reader=oil
	annotation.visible=reader!=null
	if reader!=null: annotation.text=reader.reason if not reader.reason.is_empty() else ("每箱可补一点城防" if reader==wall else "布防与加固都要用油")
	if is_instance_valid(game.escort_road_label): game.escort_road_label.visible=reader==null

func _process(dt:float) -> void:
	if not is_instance_valid(board) or board.phase!="running": return
	next_read-=dt
	if next_read<=0.0:
		next_read=.15
		refresh_traffic()

static func nearest(travelers:Array) -> Dictionary:
	var closest:Dictionary={}
	for item:Dictionary in travelers:
		if not item.has("road_left") or not item.has("id"): continue
		if closest.is_empty() or item.road_left<closest.road_left or (item.road_left==closest.road_left and item.id<closest.id):
			closest=item
	return closest

func ink_entry() -> Dictionary:
	if board.ink_launched<board.ink_total:
		var id:int=board.ink_launched
		return {"serial":id,"kind":Foes.kind_at(board.wave,id,board.mode),"branch":-1,"next":true}
	var live:=nearest(board.shadows)
	if live.is_empty(): return {}
	var serial:int=live.get("parent_id",-1) if live.kind==Foes.DROP else live.id
	if serial<0 or serial>=board.ink_total: return {}
	return {"serial":serial,"kind":int(live.kind),"branch":int(live.get("drop_branch",-1)),"next":false}

func refresh_traffic() -> void:
	if board.route_total==0:
		escort.set_mark("gate","三路守闸","","本场守三路堡门，没有护送队伍。",false)
	else:
		var unit:="箱" if board.route=="books" else "户"
		var caption:="入堡 %d/%d%s"%[board.saved,board.route_total,unit]
		var away:="散%d"%board.missed if board.missed>0 else ""
		var closest:=nearest(board.caravan)
		var detail:="已到 %d %s，走散 %d %s。"%[board.saved,unit,board.missed,unit]
		if closest.is_empty():
			detail+="眼下没有队伍在路上。"
		else:
			detail+="点签看离门最近的第 %d %s。"%[int(closest.id)+1,unit]
		escort.set_mark("chest" if board.route=="books" else "flag",caption,away,detail,not closest.is_empty(),closest.get("reed_letter",-1))
	var entry:=ink_entry()
	var pending:int=board.ink_total-board.ink_launched
	var detail:="尚待入图 %d 道，路上 %d 道。"%[pending,board.shadows.size()]
	if not entry.is_empty():
		if entry.next: detail+="点签翻到即将入图的第 %d 道%s。"%[entry.serial+1,Foes.NAMES[entry.kind]]
		elif entry.kind==Foes.DROP: detail+="近门的是小墨滴，点签翻到分出它的第 %d 道聚墨团。"%[entry.serial+1]
		else: detail+="点签查看最靠门的第 %d 道%s。"%[entry.serial+1,Foes.NAMES[entry.kind]]
	ink.set_mark("ink","余墨 %d"%board.remaining,"",detail,not entry.is_empty(),entry.get("kind",-1),entry.get("branch",-1))

func locate_escort() -> void:
	if game.screen!="battle" or is_instance_valid(game.overlay) or board.phase!="running": return
	var live:=nearest(board.caravan)
	if live.is_empty(): return
	var unit:="箱" if board.route=="books" else "户"
	var road:String=board.lane_name(board.carrier_road_lane(live))
	var who:="第%d%s"%[int(live.id)+1,unit]
	if live.has("reed_letter"): who=preload("res://reed_letters.gd").MARKS[int(live.reed_letter)]
	elif board.mode=="shoe_lane" and live.id==1: who="阿满兄妹"
	elif board.final_party_id>=0: who=preload("res://gate_roll_words.gd").entry(board.route,int(live.id)).get("name",who)
	game.crossing_trace.trace(int(live.id),false,"",who+" · "+road)

func read_ink() -> void:
	if game.screen!="battle" or is_instance_valid(game.overlay): return
	var entry:=ink_entry()
	if not entry.is_empty(): game.open_tidebook(0,entry.serial)

class Counter extends Control:
	signal reading_changed
	var art: ResourceArt
	var number: Label
	var change: Label
	var kind: String
	var reason:=""
	var hovered:=false
	var last:=-1
	var left:=0.0
	const WET_TIME:=1.35

	func setup(host,which:String,caption:String) -> void:
		kind=which
		size=Vector2(147,47)
		mouse_filter=Control.MOUSE_FILTER_PASS
		focus_mode=Control.FOCUS_ALL
		mouse_default_cursor_shape=Control.CURSOR_HELP
		mouse_entered.connect(_hover.bind(true))
		mouse_exited.connect(_hover.bind(false))
		focus_entered.connect(_reading)
		focus_exited.connect(_reading)
		set_process(false)
		art=ResourceArt.new()
		art.name="Art"
		add_child(art)
		art.position=Vector2(0,5)
		art.size=Vector2(44,35)
		host.label(self,caption,47,-1,49,22,16,host.MUTED)
		number=host.label(self,"",47,17,99,30,24,host.INK,true)
		number.name="Value"
		number.autowrap_mode=TextServer.AUTOWRAP_OFF
		change=host.label(self,"",95,0,47,20,16,host.RED)
		change.name="Change"
		change.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		change.autowrap_mode=TextServer.AUTOWRAP_OFF
		change.hide()

	func _hover(on:bool) -> void:
		hovered=on
		_reading()

	func _reading() -> void:
		queue_redraw()
		reading_changed.emit()

	func _gui_input(event:InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			grab_focus()
			accept_event()

	func _draw() -> void:
		if has_focus(): draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Folio.VERMILION,false,1)
		elif hovered: draw_line(Vector2(46,45),Vector2(size.x-6,45),Folio.RULE,1,true)

	func show_amount(amount:int,maximum:int,cause:String) -> void:
		if last<0 or cause!=reason:
			reason=cause
			var help:="城防降到零即失守。书箱平安到门，可补一点受损城防。" if kind=="wall" else "建造、加固要用油。书楼能添油，每进一户或每击散三道墨，也得一份。"
			tooltip_text=help+("\n上一笔　"+reason if not reason.is_empty() else "")
			accessibility_description=tooltip_text
		if amount==last: return
		var difference:=amount-last if last>=0 else 0
		last=amount
		number.text="%d / %d"%[amount,maximum] if maximum>0 else str(amount)
		number.add_theme_color_override("font_color",Folio.VERMILION if kind=="wall" and amount<=2 else Folio.INK)
		var name_text:="城防" if kind=="wall" else "灯油"
		accessibility_name=name_text+" "+number.text
		art.present(kind,amount,maximum,difference,difference!=0)
		if difference==0: return
		change.text="%+d"%difference
		change.add_theme_color_override("font_color",Color("#295d52") if difference>0 else Folio.VERMILION)
		change.modulate.a=1.0
		change.position.y=0
		change.show()
		left=WET_TIME
		set_process(true)

	func _process(dt:float) -> void:
		left=maxf(0.0,left-dt)
		change.modulate.a=smoothstep(0,.30,left)
		change.position.y=-2.0*(1.0-clampf(left/.3,0,1))
		if left<=0:
			change.hide()
			set_process(false)
