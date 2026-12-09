extends Control
## Aying puts down her pole when a real convoy comes to a stop. The field
## owns the short observation window and keeps the ordinary skill in charge.

const Field:=preload("res://defense.gd")
const Words:=preload("res://first_escort_words.gd")
const Convoy:=preload("res://convoy_art.gd")
const NUMBERS:=["一","二","三","四","五","六"]
var host
var board:Field
var card:Control
var heading:Label
var detail:Label
var counter:Label
var locate:Button
var skip:Button
var skiff:TextureRect
var subject:=-1
var last_waiter:=-1
var mode:=""
var settled_at:=-1.0
var point:=Vector2.ZERO
var mark_text:=""

func setup(game,field:Field) -> void:
	host=game
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	card=host.folio(self,45,583,701,64,"cloth")
	skiff=TextureRect.new()
	skiff.texture=Field.SKIFF_ART
	skiff.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	skiff.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skiff.position=Vector2(12,15)
	skiff.size=Vector2(71,33)
	skiff.pivot_offset=skiff.size*.5
	skiff.rotation=-.15
	skiff.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(skiff)
	heading=host.label(card,"",98,3,352,30,20,host.GOLD,true)
	heading.name="Heading"
	detail=host.label(card,"",98,32,451,26,17,host.PAPER)
	detail.name="Detail"
	counter=host.label(card,"",425,5,120,29,16,host.PAPER)
	counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	locate=host.button(card,"循幡找人" if board.route=="homes" else "循幡找箱",555,12,133,40,locate_party,false,17)
	locate.name="Locate"
	skip=host.button(card,"继续守桥",555,12,133,40,skip_pause,false,17)
	skip.name="Skip"
	skip.tooltip_text="让城图继续走。船帮的本更能力仍可照常使用。"
	board.changed.connect(refresh)
	refresh()

func _process(_delta:float) -> void:
	refresh()

func refresh() -> void:
	if not board.first_escort_lesson_enabled or board.phase!="running":
		card.hide()
		if mode=="waiting":
			_clear_marker()
		mode=""
		return
	var waiting:=board.first_escort_pause_left>0.0
	var id:=0
	if waiting:
		last_waiter=board.first_escort_pause_id
		id=last_waiter
	elif board.first_escort_help_id>=0: id=board.first_escort_help_id
	elif last_waiter>=0: id=last_waiter
	var state:=board.party_state(id)
	var helped:=board.first_escort_help_id==id
	var next:="waiting" if waiting else (("help_" if helped else "")+state)
	if mode!=next or subject!=id:
		if mode=="waiting":
			_clear_marker()
		mode=next
		subject=id
		settled_at=board.elapsed if state in ["arrived","scattered"] else -1.0
		_show_state(state,helped,waiting)
	if waiting:
		counter.text="%d 秒后续行"%ceili(board.first_escort_pause_left)
		queue_redraw()
	if settled_at>=0 and board.elapsed-settled_at>=4.0: card.hide()

func _name_of(id:int) -> String:
	if id==0: return "小杏家的头船" if board.route=="homes" else "周叔的第一箱"
	return "第"+NUMBERS[id]+("户人家" if board.route=="homes" else "箱拓纸")

func _show_state(state:String,helped:bool,waiting:bool) -> void:
	card.show()
	var name_text:=_name_of(subject)
	heading.text=name_text
	skip.visible=waiting
	counter.visible=waiting
	locate.visible=not waiting and state=="traveling"
	if waiting:
		heading.text=name_text+" · 受阻停步"
		detail.text=Words.callout(board.route)
		for party:Dictionary in board.caravan:
			if int(party.id)!=subject: continue
			var lane:int=party.lane
			var along:=board.roadnet.at(party.s-5,lane).direction_to(board.roadnet.at(party.s+5,lane))
			point=Vector2(party.p)+Convoy.roadside(along)
			mark_text="这户被拦住了" if board.route=="homes" else "这箱被拦住了"
			break
		host.faction_skill_button.theme_type_variation=&"SealAction"
		host.faction_skill_button.text="并舟赶渡　·　按 F 接应"
		skiff.rotation=-.26
	elif state=="arrived":
		detail.text="这队借过阿缨的船，已经进门。" if helped else "门里接到了，这一笔可以记下。"
	elif state=="scattered":
		detail.text="借船走出一段，后来还是走散了。" if helped else "这一队还没到门，先把这行留着。"
	elif helped:
		detail.text="阿缨并上来了，这队在墨影旁又往前走了。"
		skiff.position.x=6
		create_tween().tween_property(skiff,"position:x",12.0,.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if is_instance_valid(host.crossing_trace): host.crossing_trace.trace(subject,false,"",name_text+" · 借船前行")
	elif subject==0:
		detail.text="认孩子举着的红结。小杏和他在最前头。" if board.route=="homes" else "老周护着门额的拓纸，先走桑陌的弯道。"
	else:
		detail.text="黄幡还在路上，留心堡门前那段路。"

func _clear_marker() -> void:
	mark_text=""
	skiff.rotation=-.15
	host.faction_skill_button.theme_type_variation=&"FolioAction"
	if not board.skill_used and board.phase=="running":
		host.faction_skill_button.text="并舟赶渡　·　每更一次"
	queue_redraw()

func locate_party() -> void:
	if card.is_visible_in_tree() and board.party_state(subject)=="traveling" and is_instance_valid(host.crossing_trace):
		host.crossing_trace.trace(subject,false,"",_name_of(subject))

func skip_pause() -> void:
	if not card.is_visible_in_tree() or not can_process() or board.first_escort_pause_left<=0: return
	board.dismiss_first_escort_pause()
	refresh()
	if host.faction_skill_button.is_visible_in_tree() and not host.faction_skill_button.disabled: host.faction_skill_button.grab_focus()

func _draw() -> void:
	if mark_text.is_empty() or not card.visible: return
	var phase:=5.0-board.first_escort_pause_left
	var spread:=14.0+2.3*sin(phase*3.1)
	draw_set_transform(point+Vector2(0,3),0,Vector2(1,.40))
	draw_arc(Vector2.ZERO,spread,0,TAU,36,Color("#23382e"),5.5,true)
	draw_arc(Vector2.ZERO,spread,0,TAU,36,Color("#ffe3a5"),2.8,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var width:=Field.MAP_FONT.get_string_size(mark_text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var at:=Vector2(clampf(point.x-width*.5,Field.FIELD.position.x+5,Field.FIELD.end.x-width-5),point.y+27)
	draw_string_outline(Field.MAP_FONT,at,mark_text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,4,Color("#24372f"))
	draw_string(Field.MAP_FONT,at,mark_text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#ffe7ae"))
