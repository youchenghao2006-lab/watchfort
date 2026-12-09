extends Control

const Marker=preload("res://first_watch_overlay.gd")
const TOWERS:=[
	{"site":0,"kind":3,"name":"一号 · 潮鼓台","offset":Vector2(-102,16),"why":"一号台挨着两桥分岔。鼓波能震到刚从聚墨团里分出来的小墨滴。"},
	{"site":2,"kind":4,"name":"三号 · 飞梭坊","offset":Vector2(-19,-69),"why":"三号台的飞梭够得着北桥鞋凳前的路，也能拦下从上空飞过的纸鸢。"},
]

var host
var board
var strip:Control
var toggle:Button
var reason:Label
var tags:Array[Marker]=[]
var visits:Array[Button]=[]

func setup(game,field) -> void:
	host=game
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	toggle=host.button(self,"",499,29,111,40,_toggle,false,18)
	toggle.tooltip_text="收放北桥的战前选址建议"
	strip=host.layer(self)
	host.label(strip,"阿满背着妹妹走北桥，鞋凳在过桥前。",51,655,722,29,21,host.GOLD,true)
	reason=host.label(strip,"",51,684,730,29,18,host.PAPER)
	for i in TOWERS.size():
		var order:Dictionary=TOWERS[i]
		var tag:=Marker.new()
		tag.placement_only=true
		tag.show_reach=false
		tag.flag_offset=order.offset
		tag.flag_size=Vector2(134,33)
		field.add_child(tag)
		tag.setup(field)
		tag.flag_hit.pressed.connect(_focus_tower.bind(i))
		tags.append(tag)
		var visit:Button=host.button(strip,order.name,806+i*210,664,200,44,_locate.bind(i),false,20)
		visit.tooltip_text="查看塔位与作用。"+str(order.why)
		visits.append(visit)
	refresh()

func refresh() -> void:
	var prep:bool=board.phase=="prep"
	toggle.visible=prep
	strip.visible=prep and host.shoe_hints_open
	toggle.text="收起指路" if host.shoe_hints_open else "查看指路"
	reason.text="一号鼓能同时打到岔口的一群墨滴，三号梭护住鞋凳，也打得到纸鸢。"
	for i in TOWERS.size():
		var order:Dictionary=TOWERS[i]
		var tower:Dictionary=board.towers[order.site]
		var selected:bool=board.selected==order.site
		visits[i].theme_type_variation=&"SealAction" if selected else &"FolioAction"
		visits[i].text=order.name if tower.is_empty() else "%d号 · 已建%s"%[int(order.site)+1,board.Arsenal.NAMES[tower.kind]]
		if selected: reason.text=order.why if tower.is_empty() or tower.kind==order.kind else "这处台址已经有了%s，可以照现在的布置启程。"%board.Arsenal.NAMES[tower.kind]
		tags[i].visible=strip.visible
		tags[i].mark_step({"status":"build","site":order.site,"kind":order.kind} if strip.visible and tower.is_empty() else {})

func recommends(site:int,kind:int) -> bool:
	if not strip.visible: return false
	for order:Dictionary in TOWERS:
		if order.site==site and order.kind==kind: return true
	return false

func _toggle() -> void:
	host.shoe_hints_open=not host.shoe_hints_open
	host.save_preferences()
	host.refresh_board()

func _locate(i:int) -> void:
	board.select_slot(TOWERS[i].site)
	_focus_tower(i)

func _focus_tower(i:int) -> void:
	var button:Button=host.build_buttons[TOWERS[i].kind]
	if not button.disabled: button.grab_focus()
