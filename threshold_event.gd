extends Control

signal finished
signal pause_requested

const BOOK=preload("res://chronicle.gd")
const PAINTING=preload("res://art/contract/gate_still.webp")

var picture:=TextureRect.new()
var words:Label
var paused:=true
var closed:=false

func setup(host:Control) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	picture.texture=PAINTING
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The mother's palm occupies the lower left. Keep the dialogue on the far bank.
	host.folio(self,715,500,522,182,"dialogue")
	host.label(self,BOOK.GATE_VOICE[0],748,515,368,44,26,host.GOLD,true)
	words=host.label(self,BOOK.GATE_VOICE[1],748,565,446,70,23,host.PAPER)
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var next:Button=host.button(self,"继续",1076,631,124,40,finish,false,19)
	host.button(self,"暂歇",1107,31,116,40,pause_requested.emit,false,17)
	next.grab_focus()

func suspend(value:bool) -> void:
	paused=value

func finish() -> void:
	if paused or closed: return
	closed=true
	finished.emit()

func _gui_input(event:InputEvent) -> void:
	if paused or closed: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		finish()

func _unhandled_key_input(event:InputEvent) -> void:
	if paused or closed or not (event is InputEventKey and event.pressed and not event.echo): return
	match event.keycode:
		KEY_ESCAPE: pause_requested.emit()
		KEY_RIGHT,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: finish()
		_: return
	get_viewport().set_input_as_handled()
