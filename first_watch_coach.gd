extends Control

const Lesson=preload("res://first_watch_lesson.gd")
const Marker=preload("res://first_watch_overlay.gd")
const Arsenal=preload("res://arsenal.gd")

var board
var game
var marker
var strip:Control
var title:Label
var why:Label
var locate:Button
var toggle:Button
var step:Dictionary

func setup(host,field) -> void:
	game=host
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	marker=Marker.new()
	board.add_child(marker)
	marker.setup(board)
	marker.site_located.connect(_focus_order)
	toggle=host.button(self,"收起教学",499,29,111,40,host.toggle_first_watch,false,18)
	toggle.tooltip_text="切换首更选址指引，可随时自由建塔和启程"
	strip=host.layer(self)
	title=host.label(strip,"",51,656,941,29,21,host.GOLD,true)
	why=host.label(strip,"",51,685,974,28,18,host.PAPER)
	locate=host.button(strip,"",1025,666,194,40,locate_site,false,18)

func refresh(enabled:bool) -> void:
	board.first_escort_lesson_enabled=enabled and board.first_escort_tracked and board.faction=="ferry"
	step=Lesson.next_step(board)
	toggle.text="收起教学" if enabled else "展开教学"
	strip.visible=enabled and board.phase=="prep"
	marker.visible=enabled
	marker.mark_step(step if strip.visible else {})
	locate.visible=step.status in ["build","low_oil"]
	if not strip.visible: return
	if locate.visible:
		var selected:bool=board.selected==step.site
		title.text="阿缨教布防　%d / 3　　%s · 第 %d 台　%s（%d 油）"%[step.step,step.place,step.site+1,Arsenal.NAMES[step.kind],step.cost]
		why.text=step.why
		locate.text="定位第 %d 台"%[step.site+1]
		if selected:
			locate.text="去看%s签"%Arsenal.NAMES[step.kind] if step.status=="build" else "已选第 %d 台"%[step.site+1]
		locate.disabled=selected and step.status=="low_oil"
		locate.accessibility_name="%s，第%d步共三步"%[locate.text,step.step]
		locate.accessibility_description="%s。只选台址，建造由你落签。%s"%[step.place,step.why]
	else:
		title.text="阿缨教布防　·　灯阵已就位" if step.status=="complete" else "阿缨教布防　·　按自己的阵势守一更"
		why.text=step.why

func recommends(site:int,kind:int) -> bool:
	return strip.visible and step.get("status") in ["build","low_oil"] and site==step.site and kind==step.kind and board.towers[site].is_empty()

func locate_site() -> void:
	if not strip.visible or not locate.visible: return
	board.select_slot(step.site)
	_focus_order()

func _focus_order() -> void:
	if not strip.visible or not locate.visible or board.selected!=step.site: return
	var build:Button=game.build_buttons[step.kind]
	if not build.disabled: build.grab_focus()

func offer_next() -> void:
	if strip.visible and locate.visible and not locate.disabled: locate.grab_focus()
	else: game.launch.grab_focus()
