extends Control

const BLEND:=preload("res://folio_blend.gdshader")

var duration:=.60
var elapsed:=0.0
var style:="scene"
var progress:=0.0
var _running:=false
var _finish:Callable
var _under:BackBufferCopy
var _ink:ShaderMaterial
var _old_menu:Control
var _old_alpha:=1.0
var _moving_menu:Control
var _menu_parts:Array[Control]=[]
var _rest_positions:=PackedVector2Array()
var _gate_can_skip:=false

# Copy the already-drawn lower layers on the GPU. The next sibling and its
# complete interface draw above them; the shader can now mix the two pictures
# without fading each individual building, letter or paper texture.
func start(kind:String,incoming:Control,retiring:Array,finish:Callable) -> void:
	style=kind
	_finish=finish
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index=1000
	var from_below:=kind in ["menu_close","scene_back","dispatch_back_to_map","chart_to_desk"]
	var boundary:Node=incoming
	if from_below and not retiring.is_empty(): boundary=retiring[0]
	if kind=="menu_replace" and not retiring.is_empty():
		_old_menu=retiring[0]
		_old_alpha=_old_menu.modulate.a
	_under=BackBufferCopy.new()
	_under.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	var parent:=incoming.get_parent()
	parent.add_child(_under)
	parent.move_child(_under,boundary.get_index())
	var motif:=0
	match kind:
		"menu_open","menu_close","menu_replace":
			duration=.25 if kind=="menu_open" else .21
			motif=1
			if kind=="menu_close":
				if not retiring.is_empty(): _moving_menu=retiring[0]
			else: _moving_menu=incoming
		"story_to_lamp","lamp_to_map":
			duration=.77
			motif=2
		"battle_to_report":
			duration=.70
			motif=3
		"dispatch_to_map","dispatch_back_to_map":
			duration=.68
			motif=4
		"desk_to_record":
			duration=.52
			motif=5
		"desk_to_chart","chart_to_desk":
			duration=.42 if kind=="desk_to_chart" else .32
			motif=6
	var veil:=ColorRect.new()
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ink=ShaderMaterial.new()
	_ink.shader=BLEND
	_ink.set_shader_parameter("motif",motif)
	_ink.set_shader_parameter("reveal_below",from_below)
	set_wick(Vector2(.43,.47) if kind=="lamp_to_map" else Vector2(.861,.322))
	veil.material=_ink
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elapsed=0
	progress=0
	_running=true
	set_process(true)

func set_wick(view_position:Vector2) -> void:
	_ink.set_shader_parameter("wick",view_position.clamp(Vector2.ZERO,Vector2.ONE))

func hold_for_ink() -> void:
	elapsed=-.11

func keep_gate_in_view(door:Vector2,time_left:float) -> void:
	# Keep the tiny threshold legible while the rest of the leaf turns on time.
	var begin:=clampf((time_left+elapsed)/duration,0.0,.955)
	var finish:=minf(1.0,begin+.16)
	_ink.set_shader_parameter("gate_at",door/get_viewport_rect().size)
	_ink.set_shader_parameter("gate_blend",Vector2(begin,finish))
	_gate_can_skip=true

func _input(event:InputEvent) -> void:
	if not _running or not _gate_can_skip: return
	var clicked:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	if clicked or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_process(duration-elapsed+.001)

func _lift_menu() -> void:
	if not is_instance_valid(_moving_menu): return
	if _menu_parts.is_empty():
		# The caller constructs the cards synchronously just after start().
		# Leave the full-window dimmer in place while the bound pages lift.
		for child in _moving_menu.get_children():
			if child is Control and child.size!=_moving_menu.size:
				_menu_parts.append(child)
				_rest_positions.append(child.position)
	var lift:=smoothstep(0.0,1.0,progress)
	if style!="menu_close": lift=1.0-lift
	var offset:=Vector2(8,4)*lift
	for i in _menu_parts.size():
		if is_instance_valid(_menu_parts[i]): _menu_parts[i].position=_rest_positions[i]+offset

func _process(delta:float) -> void:
	if not _running: return
	elapsed+=delta
	progress=clampf(elapsed/duration,0,1)
	_ink.set_shader_parameter("amount",progress)
	_lift_menu()
	if is_instance_valid(_old_menu):
		# The new and old cards each have a translucent backdrop. Ease the old
		# one away as its replacement opens, so two backdrops cannot stack.
		_old_menu.modulate.a=_old_alpha*(1.0-smoothstep(.52,.98,progress))
	if progress>=1.0:
		_running=false
		set_process(false)
		hide()
		_release_copy()
		if _finish.is_valid(): _finish.call()
		queue_free()

func _release_copy() -> void:
	if is_instance_valid(_under) and not _under.is_queued_for_deletion():
		_under.copy_mode=BackBufferCopy.COPY_MODE_DISABLED
		_under.queue_free()

func _exit_tree() -> void:
	_release_copy()
