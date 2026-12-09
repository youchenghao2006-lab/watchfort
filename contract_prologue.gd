extends Control

signal bookmark_changed(cursor: int)
signal finished
signal pause_requested

const Folio = preload("res://folio_art.gd")
const Flow = preload("res://dialogue_flow.gd")
const Pace = preload("res://reading_pace.gd")
const STUDIO = preload("res://art/contract/studio_still.webp")
const SIGNING_PATH := "res://art/contract/signing_still.webp"
const THRESHOLD = preload("res://art/contract/threshold_still.webp")
const LANDING = preload("res://art/prologue/quay.webp")
const EVENT_PAGE := 10
const SIGNING_CAPTION := "乔宁终于跨上了桥。他脚跟抬起，身后那一级石阶连同脚印，白了一块。"

# Page indices are also reading bookmarks. The silent signing plate retains page 10.
const LINES := [
	["乔宁", "闻溪，今晚收早一点。我去桥头拿话筒。你把磁带找出来，我想听听你外婆的声音。"],
	["闻溪", "我刚从抽屉里摸到带子，就看见乔宁第三次经过同一扇窗。头一趟他还朝我挥手。这回，水已经没过了他的膝盖。"],
	["乔宁", "别下来。我没在走。我一直站在这级石头上。你还看得见我吗？"],
	["闻溪", "窗闩响了两下。精卫落在我手边，白喙熟练地翻过那颗扁石。我跑乡里给人录口述，它替我记路。这些年，我只和它立过契。"],
	["闻溪", "我把石头摆上街坊借的渡口抄页。精卫用喙一推，它又滚回我手心。图是康熙九年的，背面还有旧户名。可谁走过这段路，得听那个人自己讲。"],
	["外婆", "小溪，你往外挪挪，桥边滑。到桥头先别走，听听后头……"],
	["闻溪", "咔嗒。是我按停的。十四岁那年，我嫌外婆讲得慢。后来换了几次录音机，这盘带子也只到这里。"],
	["乔宁", "左脚底下这块石头松了。我把话筒举高，你听我换只脚。踩实了我会告诉你。要是待会儿听不到我……"],
	["闻溪", "耳机里响起一串水泡。我知道，这头开路，旧图那头也得照着接人。可我怕再等一口气，连他的水声也听不着了。我在担保那一栏签了字。"],
	["闻溪", "照旧籍接人，末户归来即闭门。"],
	[],
	["冬生", "我娘刚从这儿过去。怎么我还在这边？"],
	["闻溪", "我先朝话筒喊了一声乔宁。回答我的是那个孩子，又叫了一声娘。我摘下一边耳机。刚才还压在纸上的手，这会儿摸着了泡软的船板。"],
	["阿砚", "喂，拿簿子的！先搭把手，别让船头顶上石阶。我叫阿砚，待会儿你站我边上听。"],
]

var host
var cursor := 0
var picture: TextureRect
var departing_picture: TextureRect
var reading_ui: Control
var dialogue_mount: Control
var event_caption: Label
var place: Label
var speaker: Label
var line: Label
var back: Button
var next: Button
var flow: Node
var next_glyph := 0.0
var suspended := false
var closed := false

func setup(owner_ui, saved_cursor: int = 0) -> void:
	host = owner_ui
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	picture = _picture()
	departing_picture = _picture()
	departing_picture.hide()
	reading_ui = host.layer(self)
	place = host.label(reading_ui, "", 57, 29, 655, 50, 25, Folio.PAPER, true)
	place.add_theme_constant_override("outline_size", 4)
	place.add_theme_color_override("font_outline_color", Color("#17232b"))
	dialogue_mount = host.layer(reading_ui)
	host.folio(dialogue_mount, 48, 502, 1184, 187, "dialogue")
	speaker = host.label(dialogue_mount, "", 110, 515, 810, 42, 27, host.GOLD, true)
	line = host.label(dialogue_mount, "", 110, 558, 1062, 73, 24, Folio.PAPER)
	flow = Flow.new()
	dialogue_mount.add_child(flow)
	flow.setup(line, speaker)
	event_caption = host.label(reading_ui, SIGNING_CAPTION, 100, 575, 1080, 50, 23, Folio.PAPER)
	event_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_caption.add_theme_constant_override("outline_size", 5)
	event_caption.add_theme_color_override("font_outline_color", Color("#18252ae8"))
	back = _link(reading_ui, "上一句", Rect2(103, 637, 108, 33), previous)
	_link(reading_ui, "暂歇", Rect2(220, 637, 80, 33), _request_pause)
	next = _link(reading_ui, "继续　›", Rect2(1015, 637, 148, 33), advance)
	_show_page(clampi(saved_cursor, 0, LINES.size() - 1))

func _picture() -> TextureRect:
	var plate := TextureRect.new()
	add_child(plate)
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate.size = Vector2(1280, 720)
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	return plate

func _link(parent: Control, caption: String, bounds: Rect2, action: Callable) -> Button:
	var tab := Button.new()
	tab.text = caption
	tab.flat = true
	tab.position = bounds.position
	tab.size = bounds.size
	tab.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	tab.add_theme_font_override("font", Folio.TYPE)
	tab.add_theme_font_size_override("font_size", 18)
	tab.add_theme_color_override("font_color", host.GOLD)
	tab.add_theme_color_override("font_focus_color", Folio.PAPER)
	tab.add_theme_color_override("font_hover_color", Folio.PAPER)
	tab.add_theme_color_override("font_outline_color", Color("#16252c"))
	tab.add_theme_constant_override("outline_size", 4)
	for key: String in ["normal", "pressed", "hover", "hover_pressed"]:
		tab.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = host.GOLD
	focus.border_width_bottom = 1
	tab.add_theme_stylebox_override("focus", focus)
	parent.add_child(tab)
	tab.pressed.connect(action)
	return tab

func _show_page(index: int) -> void:
	cursor = index
	bookmark_changed.emit(cursor)
	var event := cursor == EVENT_PAGE
	var shot: Texture2D = STUDIO
	if event: shot = load(SIGNING_PATH) as Texture2D
	elif cursor == EVENT_PAGE + 1: shot = THRESHOLD
	elif cursor > EVENT_PAGE: shot = LANDING
	_show_picture(shot)
	place.text = "温州 · 上河采录间　2026" if cursor <= EVENT_PAGE else "上河 · 旧埠　康熙九年"
	event_caption.visible = event
	dialogue_mount.visible = not event
	back.disabled = cursor == 0
	next.text = "随阿砚上岸　›" if cursor == LINES.size() - 1 else "继续　›"
	next.grab_focus()
	if event:
		flow.finish_motion()
		speaker.text = ""
		line.text = SIGNING_CAPTION
		line.visible_characters = line.text.length()
	else:
		var actor: String = LINES[cursor][0]
		var words: String = LINES[cursor][1]
		var name_on_page := "门外的孩子" if actor == "冬生" else actor
		if line.text == SIGNING_CAPTION: line.text = ""
		flow.begin_line(name_on_page)
		speaker.text = name_on_page
		line.text = words
		line.visible_characters = words.length() if host.reading_rate == Pace.WHOLE_LINE else 1
		next_glyph = .09
	set_process(departing_picture.visible or line.visible_characters < line.text.length())

func _show_picture(shot: Texture2D) -> void:
	if picture.texture == shot: return
	if picture.texture != null:
		var alpha := 1.0
		if departing_picture.visible and departing_picture.texture == shot:
			alpha -= departing_picture.modulate.a
		departing_picture.texture = picture.texture
		departing_picture.modulate.a = alpha
		departing_picture.visible = alpha > 0.0
	picture.texture = shot

func advance() -> void:
	if suspended or closed: return
	if line.visible_characters < line.text.length():
		line.visible_characters = line.text.length()
		return
	if cursor == LINES.size() - 1:
		closed = true
		finished.emit()
	else:
		_show_page(cursor + 1)

func previous() -> void:
	if suspended or closed or cursor <= 0: return
	_show_page(cursor - 1)

func _request_pause() -> void:
	if not closed and not suspended: pause_requested.emit()

func suspend(value: bool) -> void:
	suspended = value

func _process(delta: float) -> void:
	if suspended or closed: return
	if line.visible_characters < line.text.length():
		next_glyph = Pace.tick(line, next_glyph, delta, host.reading_rate)
	if departing_picture.visible:
		departing_picture.modulate.a = move_toward(departing_picture.modulate.a, 0.0, 4.0 * delta)
		if departing_picture.modulate.a == 0.0: departing_picture.hide()
	set_process(departing_picture.visible or line.visible_characters < line.text.length())

func _gui_input(event: InputEvent) -> void:
	if suspended or closed: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()

func _input(event: InputEvent) -> void:
	# Horizontal arrows turn the page even while a footer link has keyboard focus.
	if suspended or closed or not is_instance_valid(host) or not is_visible_in_tree(): return
	if is_instance_valid(host.page_turn) or is_instance_valid(host.overlay): return
	if not event is InputEventKey or event.echo: return
	if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == next or focused == self or focused == null:
			if event.pressed: advance()
			get_viewport().set_input_as_handled()
		return
	if not event.pressed: return
	match event.keycode:
		KEY_ESCAPE: _request_pause()
		KEY_LEFT, KEY_BACKSPACE:
			previous()
		KEY_RIGHT:
			advance()
		_: return
	get_viewport().set_input_as_handled()
