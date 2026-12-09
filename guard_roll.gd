extends Control

const Folio = preload("res://folio_art.gd")
const Figure = preload("res://guard_figure.gd")
const Foes = preload("res://foes.gd")
const NAMES := ["甲卒","乙卒","丙卒"]
const SHORT := {"building":"搭营","ready":"待更","marching":"赴哨","watching":"守哨",
		"closing":"迎墨","holding":"接盾","recovering":"整队","waiting":"候令"}
const SIZE := Vector2(188,62)
const JADE := Color("#99e0d0")
const OCHRE := Color("#ffbb83")

var host
var board
var entry: Button
var lamp: Button
var tabs: Array[Button] = []
var site := -1
var selected := 0
var current: Dictionary = {}
var caption := ""
var stamp_rect := Rect2()
var nearby_signs: Array[Control] = []
var tag_origin := Vector2.INF
var contact_origin := Vector2.INF
var light_note := ""

func setup(game,field) -> void:
	name = "GuardRoll"
	host = game
	board = field
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	entry = game.button(self,"守卒点名　›",917,325,139,30,toggle,false,18)
	entry.name = "OpenRoll"
	entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
	entry.tooltip_text = "看营中各卒所在的位置，以及盾前实拦的那一道墨。"
	for style in ["normal","hover","pressed","hover_pressed"]:
		entry.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	entry.add_theme_color_override("font_color",game.RED)
	entry.add_theme_color_override("font_hover_color",game.INK)
	entry.add_theme_color_override("font_pressed_color",game.RED)
	lamp = game.button(self,"借灯照盾",1063,325,153,30,lamp_action,false,16)
	lamp.name = "ShieldLamp"
	for n in NAMES.size():
		var tab: Button = game.button(self,NAMES[n],917+n*100,359,96,49,select.bind(n),false,19)
		tab.name = "Guard%d"%n
		tab.toggle_mode = true
		tab.add_theme_constant_override("line_spacing",-4)
		tab.add_theme_font_size_override("font_size",16)
		tab.icon = Figure.ART
		tab.expand_icon = true
		tab.add_theme_constant_override("icon_max_width",31)
		tab.add_theme_constant_override("h_separation",4)
		tabs.append(tab)
	var guide = game.page.get_node("RouteGuide")
	for sign in guide.signs: nearby_signs.append(sign)
	nearby_signs.append(guide.dispatch)
	refresh()

func is_camp() -> bool:
	var idx: int = board.selected
	return board.phase in ["prep","running"] and idx>=0 and board.towers[idx].get("kind",-1)==board.Garrison.KIND

func refresh() -> void:
	var camp := is_camp()
	var flags = host.post_watch_flags
	var flags_open: bool = is_instance_valid(flags) and flags.site>=0
	entry.visible = camp and not flags_open
	if site>=0 and (not entry.visible or board.selected!=site):
		close_roll(false)
	elif site>=0:
		host.link_list.hide()
		host.link_title.hide()
		update_rows()
	else:
		lamp.hide()
		for tab in tabs: tab.hide()
		set_process(false)
	if site<0 and camp:
		host.link_title.hide()
		host.link_list.show()

func toggle() -> void:
	if not entry.is_visible_in_tree() or not can_process(): return
	if site>=0:
		close_roll(true)
		return
	site = board.selected
	selected = 0
	tag_origin = Vector2.INF
	host.link_title.hide()
	host.link_list.hide()
	entry.text = "合起营签　‹"
	set_process(true)
	update_rows()
	tabs[0].grab_focus()

func close_roll(refocus: bool) -> void:
	site = -1
	selected = 0
	current = {}
	caption = ""
	light_note = ""
	tag_origin = Vector2.INF
	stamp_rect = Rect2()
	entry.text = "守卒点名　›"
	lamp.hide()
	for tab in tabs: tab.hide()
	set_process(false)
	queue_redraw()
	if is_camp(): host.link_list.show()
	if refocus and entry.visible: entry.grab_focus()

func select(n: int) -> void:
	if site<0 or n<0 or n>=tabs.size() or not tabs[n].visible: return
	if selected!=n: tag_origin=Vector2.INF
	selected = n
	update_rows()
	tabs[n].grab_focus()

func handle_key(event: InputEventKey) -> bool:
	if site<0: return false
	if event.keycode==KEY_ESCAPE:
		close_roll(true)
		return true
	if event.keycode==KEY_L and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		if not lamp.disabled: lamp_action()
		return true
	if event.keycode not in [KEY_LEFT,KEY_RIGHT] or not tabs.has(get_viewport().gui_get_focus_owner()): return false
	var count := 3 if tabs[2].visible else 2
	select(posmod(selected+(-1 if event.keycode==KEY_LEFT else 1),count))
	return true

func lamp_action() -> void:
	if site<0: return
	var offer: Dictionary = board.shield_lamp.offer(board,site,selected)
	if offer.pending: board.shield_lamp.cancel(board,site,selected)
	elif offer.can_request: board.shield_lamp.request(board,site,selected)
	update_rows()
	if lamp.disabled: tabs[selected].grab_focus()

func _process(_dt: float) -> void:
	if site<0 or host.screen!="battle" or is_instance_valid(host.overlay): return
	if site!=board.selected or not is_camp():
		close_roll(false)
		return
	update_rows()

func update_rows() -> void:
	var rows: Array = board.garrison.roll(board,site)
	if rows.is_empty():
		close_roll(false)
		return
	var lost_seat := selected>=rows.size()
	selected = mini(selected,rows.size()-1)
	current = rows[selected]
	var w := 147 if rows.size()==2 else 97
	for i in tabs.size():
		var tab := tabs[i]
		tab.visible = i<rows.size()
		if not tab.visible: continue
		tab.position.x = 917+i*(w+5)
		tab.size.x = w
		tab.text = NAMES[i]+"\n"+SHORT[rows[i].state]
		tab.accessibility_name = "%s，%s，定位这名守卒"%[NAMES[i],rows[i].label]
		tab.set_pressed_no_signal(i==selected)
	if lost_seat: tabs[selected].grab_focus()
	var offer: Dictionary = board.shield_lamp.offer(board,site,selected)
	lamp.show()
	lamp.disabled = not offer.pending and not offer.can_request
	if lamp.disabled and lamp.has_focus(): tabs[selected].grab_focus()
	lamp.text = "撤回灯签 · L" if offer.pending else "借%d台灯 · L"%[offer.lamp+1] if offer.can_request else "借灯照盾"
	lamp.tooltip_text = str(offer.reason)+" 在点名时按 L 可递签或撤回。"
	lamp.accessibility_name = lamp.text
	lamp.accessibility_description = lamp.tooltip_text
	var prior: Dictionary = offer.last
	light_note = ""
	if offer.pending: light_note="等%d号台下一灯"%[offer.lamp+1]
	elif not prior.is_empty() and board.elapsed-float(prior.time)<2.6:
		light_note="%d号台已照%s"%[prior.lamp+1,Foes.NAMES[prior.enemy_kind]]
	elif offer.can_request: light_note="可借%d号台下一灯"%[offer.lamp+1]
	elif board.phase=="prep": light_note="开更接盾后可借邻灯"
	elif current.state=="holding": light_note=str(offer.reason).trim_suffix("。")
	var state: String = current.state
	if state=="holding": caption="接盾 · "+Foes.NAMES[current.enemy_kind]
	elif state=="recovering": caption="回营整队 · 还需%d秒"%maxi(1,ceili(current.recover))
	elif state=="closing": caption="迎墨 · 尚未接盾"
	elif state in ["ready","building","waiting"]: caption=current.label+" · "+["来路哨","原哨","近门哨"][int(current.bearing)+1]
	else: caption=current.label+" · "+board.lane_name(current.station_lane)
	entry.accessibility_description=NAMES[selected]+"，"+caption+"。"+light_note
	var foot: Vector2=current.foot
	var contact: Vector2=current.enemy_foot
	if foot.distance_squared_to(tag_origin)>36 or contact.is_finite()!=contact_origin.is_finite() or (contact.is_finite() and contact.distance_squared_to(contact_origin)>36):
		stamp_rect=place_stamp(foot,contact)
		tag_origin=foot
		contact_origin=contact
	queue_redraw()

func place_stamp(foot: Vector2,contact: Vector2) -> Rect2:
	var bounds: Rect2=board.FIELD.grow(-4)
	var reserved: Array[Rect2]=[]
	for sign in nearby_signs:
		if is_instance_valid(sign) and sign.is_visible_in_tree(): reserved.append(sign.get_global_rect().grow(3))
	for p: Vector2 in board.slots: reserved.append(Rect2(p-Vector2(21,27),Vector2(42,45)))
	reserved.append(Rect2(foot-Vector2(19,34),Vector2(38,42)))
	if contact.is_finite(): reserved.append(Rect2(contact-Vector2(22,28),Vector2(44,39)))
	var best:=Rect2()
	var least:=INF
	for dy in [-85,23,-132,61]:
		for dx in [27,-SIZE.x-29,-SIZE.x*.5]:
			var pos: Vector2=(foot+Vector2(dx,dy)).clamp(bounds.position,bounds.end-SIZE).round()
			var rect:=Rect2(pos,SIZE)
			var score:=0.0
			for obstruction in reserved: score+=rect.intersection(obstruction).get_area()
			if score==0: return rect
			if score<least: least=score;best=rect
	return best

func _draw() -> void:
	if current.is_empty() or not stamp_rect.has_area(): return
	var foot: Vector2=current.foot
	var edge: Vector2=foot.clamp(stamp_rect.position+Vector2.ONE,stamp_rect.end-Vector2.ONE)
	draw_line(foot,edge,Color("#20302ad9"),3,true)
	draw_line(foot,edge,JADE,1.2,true)
	draw_ellipse(foot+Vector2(0,2),9,3.2,Color("#12362b"),false,3.2,true)
	draw_ellipse(foot+Vector2(0,2),9,3.2,JADE,false,1.5,true)
	if current.enemy_id>=0:
		var enemy: Vector2=current.enemy_foot
		draw_arc(enemy,14,-1.2,1.2,15,Color("#512d21"),3.5,true)
		draw_arc(enemy,14,-1.2,1.2,15,OCHRE,1.7,true)
	var p:=stamp_rect.position
	draw_texture_rect_region(Folio.CLOTH_ART,stamp_rect,Rect2(Folio.CLOTH_ART.get_size()*Vector2(.25,.31),Folio.CLOTH_ART.get_size()*Vector2(.45,.27)))
	draw_line(p+Vector2(3,SIZE.y-1),stamp_rect.end-Vector2(3,1),Folio.BRASS,1.4,true)
	var at:=p+Vector2(21,45)
	var pose:=Figure.posture(current.state=="holding",current.state=="recovering",current.state in ["closing","marching"])
	Figure.draw(self,at,1,pose,.42,1.0)
	var first:String=NAMES[selected]+" · "+str(site+1)+"号台"
	draw_string(Folio.TYPE,p+Vector2(43,20),first,HORIZONTAL_ALIGNMENT_LEFT,-1,16,JADE)
	draw_string(Folio.TYPE,p+Vector2(43,40),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16,OCHRE if current.enemy_id>=0 else Folio.PAPER)
	if not light_note.is_empty():
		var pt:=14 if Folio.TYPE.get_string_size(light_note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<143 else 13
		draw_string(Folio.TYPE,p+Vector2(7 if light_note.length()>10 else 43,57),light_note,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Folio.BRASS)
