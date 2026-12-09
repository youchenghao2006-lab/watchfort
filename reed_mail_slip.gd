extends Control

const Letters=preload("res://reed_letters.gd")
const Chest=preload("res://reed_chest_art.gd")
const Roads=preload("res://route_network.gd")
const Convoy=preload("res://convoy_art.gd")
const Folio=preload("res://folio_art.gd")
const NUMBERS:=["一","二","三"]
const STRETCHES:={Roads.Reach.MILL_LANE:"芦埠小路",Roads.Reach.MULBERRY_BANK:"上桥前",
	Roads.Reach.MILL_DECK:"上桥桥面",Roads.Reach.REED_BANK:"芦汊回弯",
	Roads.Reach.GATE_ORCHARD:"城门外",Roads.Reach.SILL:"门槛前"}

class Mark extends Control:
	var id:=0
	func _draw() -> void:
		Chest.draw(self,Vector2(19,10),1.0,0.0,id,1.45)

var board
var guide
var selected:=0
var tabs:Array[Button]=[]
var command:Button
var heading:Label
var detail:Label
var live:Dictionary={}

func setup(game,field,road_guide) -> void:
	board=field
	guide=road_guide
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading=game.label(self,"",51,655,606,29,21,game.GOLD,true)
	detail=game.label(self,"",51,684,608,28,17,game.PAPER)
	for id in Letters.MARKS.size():
		var tab:Button=game.button(self,Letters.MARKS[id],666+id*116,666,111,40,inspect.bind(id),false,17)
		tab.toggle_mode=true
		tab.alignment=HORIZONTAL_ALIGNMENT_RIGHT
		tab.tooltip_text="查看第%s箱「%s」的位置和下落。要托付照灯，请另点右侧灯签。"%[NUMBERS[id],Letters.MARKS[id]]
		var knot:=Mark.new()
		knot.id=id
		knot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		knot.size=Vector2(36,34)
		knot.position=Vector2(2,3)
		tab.add_child(knot)
		tabs.append(tab)
	command=game.button(self,"",1020,666,198,40,_order,false,18)
	board.changed.connect(refresh)
	refresh()

func inspect(id:int) -> void:
	if id<0 or id>=Letters.MARKS.size(): return
	selected=id
	if board.guide_lane!=board.escort_lane(): guide.turn_sign(board.escort_lane())
	refresh()

func _order() -> void:
	board.assign_mail(-1 if board.mail_assigned==selected else selected)

func refresh() -> void:
	var state:String=board.party_state(selected)
	live={}
	if state=="traveling":
		for party:Dictionary in board.caravan:
			if party.id==selected:
				live=party
				break
	for id in tabs.size(): tabs[id].set_pressed_no_signal(selected==id)
	var assigned:int=board.mail_assigned
	var mine:=assigned==selected
	command.text="收回托付" if mine else ("改托灯照这箱" if assigned>=0 else "托灯照这箱")
	command.disabled=board.phase not in ["prep","running"] or (not mine and state not in ["queued","traveling"])
	command.tooltip_text="撤下这箱的灯签，照灯照常择影。" if mine else "只有拨到「护送优先」的照灯会先清这箱前的墨。可以先托付，再布灯。"
	var line:String="封面「%s」　"%Letters.BOXES[selected].cover
	if assigned>=0: line+="灯托第%s箱 · 应灯%d次。"%[NUMBERS[assigned],board.mail_lamp_hits[assigned]]
	elif state in ["arrived","scattered"]: line+="沿途应灯%d次。"%board.mail_lamp_hits[selected]
	elif board.phase=="prep" and selected==0: line+="五号守弯，七号架梭。「护送优先」照灯接托。"
	else: line+="照灯拨到「护送优先」可接托。"
	detail.text=line
	set_process(not live.is_empty())
	_update_heading(state)
	queue_redraw()

func _update_heading(state:String) -> void:
	var place:=""
	match state:
		"queued": place="埠头候发 · 芦汊邮路过上桥"
		"traveling":
			if not live.is_empty():
				place=STRETCHES.get(live.edge,"芦汊邮路")
				place+=" · 前路受阻" if live.waiting else " · 在途"
		"arrived": place="已送入堡门"
		"scattered": place="走散 · 尚未送到"
	var line:="送函签　第%s箱 %s　·　%s"%[NUMBERS[selected],Letters.MARKS[selected],place]
	if heading.text!=line: heading.text=line

func _process(_delta:float) -> void:
	_update_heading("traveling")
	queue_redraw()

func _draw() -> void:
	if live.is_empty() or not is_instance_valid(board): return
	var along:Vector2=board.roadnet.at(live.s-5.0,live.lane).direction_to(board.roadnet.at(live.s+5.0,live.lane))
	var foot:Vector2=Vector2(live.p)+Convoy.roadside(along)
	var title:String=NUMBERS[selected]+" · "+Letters.MARKS[selected]
	var w:float=Folio.TYPE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var pos:=Vector2(clampf(foot.x-w*.5,board.FIELD.position.x+4,board.FIELD.end.x-w-4),foot.y-39)
	# Leave the box, shoulder pole and yellow swallowtail clear beneath the slip.
	draw_string_outline(Folio.TYPE,pos,title,HORIZONTAL_ALIGNMENT_LEFT,-1,15,4,Color("#253c36"))
	draw_string(Folio.TYPE,pos,title,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#ffe4a4"))
