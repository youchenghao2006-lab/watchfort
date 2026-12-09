extends Control

const DESK := preload("res://art/ui/wenxi_desk.webp")
const BOOKMARK := preload("res://desk_bookmark.gd")
const FOLIO := preload("res://folio_art.gd")

# Bound the clickable silhouette to the actual painted object, including the
# spaces between the recorder, notebook and loose cassette.
class ObjectButton extends Button:
	var outline := PackedVector2Array()

	func fit(points: PackedVector2Array) -> void:
		var bounds := Rect2(points[0],Vector2.ZERO)
		for point in points: bounds = bounds.expand(point)
		position = bounds.position
		size = bounds.size
		for point in points: outline.append(point - position)

	func _has_point(point: Vector2) -> bool:
		return Geometry2D.is_point_in_polygon(point,outline)

class BookmarkLeaf extends Button:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var edge := PackedVector2Array([Vector2(1,5),Vector2(w*.46,2),Vector2(w-14,0),
				Vector2(w,14),Vector2(w-2,h-4),Vector2(w*.42,h),Vector2(0,h-2)])
		var shade := PackedVector2Array()
		var fibers := PackedVector2Array()
		for pt in edge:
			shade.append(pt+Vector2(2,5))
			fibers.append(Vector2(.23+pt.x/w*.53,.31+pt.y/h*.34))
		draw_colored_polygon(shade,Color("#080c1466"))
		draw_polygon(edge,PackedColorArray([Color("#f4eacb")]),fibers,FOLIO.PAPER_ART)
		draw_colored_polygon(PackedVector2Array([edge[2],edge[3],Vector2(w-15,14)]),Color("#ad9268"))
		draw_line(Vector2(12,5),Vector2(11,h-5),Color("#93463480"),1.2,true)
		draw_line(Vector2(15,4),Vector2(14,h-5),Color("#93463440"),.8,true)

var host
var weather
var chart: Button
var recorder: Button
var navigation: Array[Button] = []
var captions := {}
var pointer_item := ""
var focus_item := ""
var shown := ""
var caption_motion: Tween

func setup(game,return_to: String) -> void:
	name = "WritingDesk"
	host = game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var plate := TextureRect.new()
	plate.name = "Table"
	plate.texture = DESK
	plate.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(plate)
	plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	weather = preload("res://desk_rain.gd").new()
	add_child(weather)
	weather.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var place: Label = host.label(self,"浙南　／　永昌堡",58,54,350,36,20,host.GOLD)
	place.name = "Place"
	host.label(self,"春字微斜",52,98,404,101,87,host.PAPER,true)
	host.label(self,"“歪的那个春字，我爹刻的。”",61,190,367,40,22,host.GOLD)
	var note := make_bookmark(BOOKMARK.describe(host.progress))
	var saved: bool = not host.progress.is_empty()
	var action: String = "翻开城志"
	if saved: action = "翻看守望录" if host.progress.get("stage")=="end" else "接着守这一更"
	recorder = host.button(self,action,54,414,207,55,host.resume_campaign if saved else host.new_campaign,true,24)
	recorder.name = "Primary"
	recorder.icon = null
	note.accessibility_name = action
	note.pressed.connect(activate.bind(recorder))
	note.mouse_entered.connect(set_pointer.bind("recorder"))
	note.mouse_exited.connect(clear_pointer.bind("recorder"))
	chart = host.button(self,"城图推演",273,414,144,55,open_chart,false,23)
	chart.name = "MapEntry"
	navigation.append_array([recorder,chart])
	var notebook := margin("人物手记","Notebook",55,499,114,host.open_cast_book)
	margin("史料札记","Sources",178,499,114,host.history)
	margin("宁村灯场","Lanterns",301,499,115,host.enter_lights)
	margin("阅读与配乐","Settings",55,553,148,host.settings)
	var replay: Button
	if saved:
		replay = margin("重读序章","Replay",232,553,150,host.replay_prologue)
		replay.tooltip_text = "从闻溪的雨夜采录间重读到渡口交灯，保留当前守城进度。"
	if saved: margin("重新开卷","Restart",55,635,131,host.confirm_restart,17)
	margin("退出","Quit",232 if saved else 55,635,85,host.leave_title,17)
	var last_stop := "水路城图"
	if host.desk_last_drill.begins_with("lesson_"):
		last_stop = "上回推演 · " + ("护书学布防" if host.desk_last_drill=="lesson_books" else "迎人学布防")
	elif host.Drills.DATA.has(host.desk_last_drill):
		last_stop = "上回推演 · "+str(host.Drills.DATA[host.desk_last_drill].name)
	item("recorder","RecorderObject",recorder,"采录机",Vector2(505,142),PackedVector2Array([
			Vector2(474,284),Vector2(629,154),Vector2(791,181),Vector2(802,197),
			Vector2(797,244),Vector2(679,379),Vector2(657,384),Vector2(475,329)]))
	item("chart","ChartObject",chart,last_stop,Vector2(902,215),PackedVector2Array([
			Vector2(664,548),Vector2(825,248),Vector2(852,242),Vector2(1279,304),
			Vector2(1279,374),Vector2(1210,642),Vector2(1148,635)]))
	item("notebook","NotebookObject",notebook,"闻溪的采录簿",Vector2(506,569),PackedVector2Array([
			Vector2(425,443),Vector2(568,410),Vector2(590,413),Vector2(650,524),
			Vector2(637,540),Vector2(465,561),Vector2(445,516)]))
	if saved:
		item("tape","TapeObject",replay,"外婆的磁带",Vector2(513,400),PackedVector2Array([
				Vector2(402,365),Vector2(504,345),Vector2(539,381),Vector2(533,398),
				Vector2(430,425),Vector2(407,393)]))
	for i in navigation.size():
		var control := navigation[i]
		control.focus_next = control.get_path_to(navigation[(i+1)%navigation.size()])
		control.focus_previous = control.get_path_to(navigation[posmod(i-1,navigation.size())])
	var entry := get_node_or_null(return_to) as Button
	(entry if entry else recorder).grab_focus()

func make_bookmark(copy: Dictionary) -> Button:
	var note := BookmarkLeaf.new()
	note.name = "DeskBookmark"
	note.position = Vector2(55,249)
	note.size = Vector2(347,143)
	note.focus_mode = FOCUS_NONE
	for state in ["normal","hover","pressed","focus","hover_pressed"]:
		note.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	note.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	note.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(note)
	host.label(note,copy.kicker,27,10,309,30,17,host.RED).name = "Kicker"
	host.label(note,copy.heading,26,40,312,44,30,host.INK,true).name = "Heading"
	host.label(note,copy.detail,27,83,307,54,19,host.INK).name = "Detail"
	return note

func open_chart() -> void:
	host.Drills.choices(host,host.desk_last_drill)

func margin(caption: String,id: String,x: int,y: int,w: int,action: Callable,pt: int=20) -> Button:
	var tab: Button = host.reading_link(caption,x,w,action,y,pt,self)
	tab.name = id
	tab.add_theme_stylebox_override("hover",tab.get_theme_stylebox("focus"))
	navigation.append(tab)
	return tab

func item(id: String,node_name: String,control: Button,caption: String,where: Vector2,shape: PackedVector2Array) -> void:
	var spot := ObjectButton.new()
	spot.name = node_name
	spot.focus_mode = FOCUS_NONE
	spot.accessibility_name = caption
	spot.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state in ["normal","focus","hover","pressed","hover_pressed"]:
		spot.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_child(spot)
	move_child(spot,2)
	spot.fit(shape)
	spot.pressed.connect(activate.bind(control))
	var tag: Label = host.label(self,caption,where.x,where.y,245,32,19,Color("#ffe3aa"))
	tag.add_theme_constant_override("outline_size",5)
	tag.add_theme_color_override("font_outline_color",Color("#222321ef"))
	tag.hide()
	captions[id] = tag
	for surface: Button in [spot,control]:
		surface.mouse_entered.connect(set_pointer.bind(id))
		surface.mouse_exited.connect(clear_pointer.bind(id))
		surface.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseMotion and pointer_item!=id: set_pointer(id))
	control.focus_entered.connect(set_focus_item.bind(id))
	control.focus_exited.connect(clear_focus_item.bind(id))

func activate(control: Button) -> void:
	control.grab_focus()
	control.pressed.emit()

func set_pointer(id: String) -> void:
	pointer_item = id
	update_caption()

func clear_pointer(id: String) -> void:
	if pointer_item==id: set_pointer("")

func set_focus_item(id: String) -> void:
	focus_item = id
	update_caption()

func clear_focus_item(id: String) -> void:
	if focus_item==id: set_focus_item("")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not pointer_item.is_empty():
		set_pointer("")

func update_caption() -> void:
	var current := pointer_item if not pointer_item.is_empty() else focus_item
	if current==shown: return
	if caption_motion: caption_motion.kill()
	if captions.has(shown): captions[shown].hide()
	shown = current
	weather.set_item(current)
	if not captions.has(current): return
	var tag: Label = captions[current]
	tag.show()
	tag.modulate.a = 0
	caption_motion = tag.create_tween()
	caption_motion.tween_property(tag,"modulate:a",1.0,.18)
