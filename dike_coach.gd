extends Control

const Marker=preload("res://first_watch_overlay.gd")
const Arsenal=preload("res://arsenal.gd")
const Foes=preload("res://foes.gd")
const Garrison=preload("res://river_garrison.gd")
const NUMBERS:=["一","二","三","四","五","六"]
enum Fate { ON_ROAD, INSIDE, SCATTERED }

var host
var board
var marker:Marker
var strip:Control
var heading:Label
var detail:Label
var toggle:Button
var locate:Button
var bowl:=preload("res://dike_counting_bowl.gd").new()
var enabled:=true
var chose_visibility:=false
var site:=-1
var kind:=-1
var first_post:=-1
var first_kind:=-1
var party:=-1
var fate:=Fate.ON_ROAD

func setup(game,field) -> void:
	host=game
	board=field
	enabled=game.dike_guide_open
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marker=Marker.new()
	marker.placement_only=true
	field.add_child(marker)
	marker.setup(field)
	toggle=game.button(self,"",499,29,111,40,_toggle,false,18)
	toggle.tooltip_text="收放石塘选址和桥头报信，记住下次推演的选择"
	strip=game.layer(self)
	heading=game.label(strip,"",51,655,639,29,21,game.GOLD,true)
	detail=game.label(strip,"",51,684,813,28,18,game.PAPER)
	locate=game.button(strip,"",704,655,154,31,_locate,false,17)
	add_child(bowl)
	bowl.setup(field)
	field.garrison.blocked.connect(_on_blocked)
	field.dike_party_helped.connect(_on_helped)
	field.carrier_departed.connect(_on_departed)
	field.resolved.connect(_on_finished,CONNECT_ONE_SHOT)

func _toggle() -> void:
	enabled=not enabled
	chose_visibility=true
	host.dike_guide_open=enabled
	host.save_preferences()
	host.refresh_board()

func _locate() -> void:
	if not enabled or site<0: return
	board.select_slot(site)
	if not host.build_buttons[kind].disabled: host.build_buttons[kind].grab_focus()

func _on_blocked(post:int,foe:int) -> void:
	if first_post>=0: return
	first_post=post
	first_kind=foe
	refresh()

func _on_helped(id:int) -> void:
	if party>=0: return
	party=id
	refresh()

func _on_departed(id:int,inside:bool) -> void:
	bowl.note_departure(id,inside)
	if id!=party: return
	fate=Fate.INSIDE if inside else Fate.SCATTERED
	refresh()

func _on_finished(won:bool) -> void:
	if won and board.saved>=4 and fate==Fate.INSIDE and enabled and not chose_visibility:
		host.dike_guide_open=false
		host.save_preferences()

func recommends(index:int,tower_kind:int) -> bool:
	return enabled and site==index and kind==tower_kind and site>=0 and board.oil>=board.build_cost(kind)

func refresh() -> void:
	bowl.refresh()
	toggle.text="收起教学" if enabled else "展开教学"
	strip.visible=enabled
	marker.visible=enabled
	site=-1
	kind=-1
	if enabled:
		if board.phase=="prep": _deploy()
		else: _crossing()
	locate.visible=site>=0
	marker.mark_step({"status":"build","site":site,"kind":kind} if site>=0 else {})
	if site<0: return
	locate.text="选第%d台"%[site+1]
	locate.disabled=board.selected==site
	if locate.disabled: locate.text="已选第%d台"%[site+1]

func _deploy() -> void:
	if board.garrison.posts.is_empty() and board.towers[5].is_empty():
		site=5
		kind=Garrison.KIND
		heading.text="阿砚指桥　·　六号台搭兵营"
		detail.text="两股来墨在桥弯会合。看台前的驻点，两名守卒会从营门走到那里，一人接住一道地面墨影。"
	elif board.towers[6].is_empty() and not board.garrison.posts.is_empty():
		site=6
		kind=0
		heading.text="阿砚指桥　·　七号台架照灯"
		detail.text="折甲墨顶上藤盾才露出甲缝。回六号台点「守卒点名」，可借七号灯照进去。"
	else:
		heading.text="阿砚指桥　·　请队伍启程"
		if board.garrison.posts.is_empty():
			detail.text="六号台已有安排。可以在别的空台搭兵营；过关要让守卒接住一道地面墨影，并迎回四户。"
		else:
			detail.text="两名守卒一人守一道墨。还有余油，可在八号台补潮鼓。准备好了就让六户人家过桥。"
	if site>=0 and board.oil<board.build_cost(kind):
		detail.text="这座台还差%d油。可以先启程，等人家进门带回灯油，再挑空台添建。"%(board.build_cost(kind)-board.oil)

func _crossing() -> void:
	if first_post<0:
		heading.text="阿砚守桥　·　等桥头第一声盾响"
	else:
		heading.text="阿砚守桥　·　%d号台守卒先接住了%s"%[first_post+1,Foes.NAMES[first_kind]]
	if party>=0:
		var household:String="第%s户"%NUMBERS[party]
		if fate==Fate.INSIDE:
			detail.text="门房已点到%s。刚才从守卒盾旁走过去的那面黄幡，这会儿进门了。"%household
		elif fate==Fate.SCATTERED:
			detail.text="%s从盾旁过了桥，后来在堡门前走散了。桥头这一步，替不了后面那段路。"%household
		else:
			detail.text="%s的黄幡还在往前。那道本会逼停它的墨影被守卒顶住了；这户还没到门。"%household
	elif first_post>=0:
		detail.text="这是一道实拦。留心近处的黄幡，等哪户从守卒身边走过，门房再点到它。"
	elif board.garrison.posts.is_empty():
		detail.text="路上还没有兵营。点任一空台仍可补建，等守卒贴住墨影，来看是哪户人家从旁走过。"
	else:
		detail.text="守卒会走到驻点。桥上谁先撞到盾，就先记谁；门里已经点到%d户。"%board.saved
