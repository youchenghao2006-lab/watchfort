extends Control
## A loose ticket tucked into the bottom of the field ledger.
signal recorded
signal locate_requested

const Folio=preload("res://folio_art.gd")
const THUMB:=preload("res://art/register_thumbprint.webp")
const SIZE:=Vector2(565,56)
const RED:=Color("#8b3c31")
const SOOT:=Color("#293a35")
const JADE:=Color("#3c5a57")
const ANSWER_WAIT:=9.0

var sheet:Receipt
var caller:Label
var call_line:Label
var respondent:Label
var reply_line:Label
var stamp_button:Button
var key_hint:Label
var stamped:Label
var print_mark:TextureRect
var last_focus:Control
var entry:Dictionary={}
var phase:=""
var opening:=0.0
var phase_age:=0.0
var unattended:=0.0
var closing:=false
var sent:=false
var paper_hovered:=false

class Receipt extends Control:
	var ruling:=0.0

	func _draw() -> void:
		var w:=size.x
		var h:=size.y
		var paper:=PackedVector2Array([Vector2(5,1),Vector2(w*.43,.4),Vector2(w-8,1.4),Vector2(w-1,4),
			Vector2(w-1,h-8),Vector2(w-5,h-2),Vector2(w*.39,h-1.3),Vector2(3,h-2),Vector2(1,h-6),Vector2(2,5)])
		var uv:=PackedVector2Array()
		for point in paper: uv.append(Vector2(.21,.34)+point/Folio.PAPER_ART.get_size()*.85)
		draw_colored_polygon(Transform2D(0.0,Vector2(0,2))*paper,Color("#17211fc9"))
		draw_polygon(paper,PackedColorArray([Color.WHITE]),uv,Folio.PAPER_ART)
		draw_polyline(PackedVector2Array([Vector2(54,5),Vector2(54,h-5)]),Color("#a36e51b8"),1.0,true)
		draw_line(Vector2(59,5),Vector2(59,h-5),Color("#beab83a0"),.75)
		if ruling>0:
			draw_line(Vector2(67,h*.5),Vector2(w-148,h*.5),Color(.60,.53,.42,ruling*.33),.75)
		for y in [14,41]:
			draw_circle(Vector2(6,y),2,Color("#927a5a"),true,-1,true)
			draw_line(Vector2(0,y-2),Vector2(6,y),Color("#916448"),1.55,true)
			draw_line(Vector2(1,y-2),Vector2(5,y-.5),Color("#dbbb8b"),.75,true)

func setup(host) -> void:
	position=Vector2(672,660)
	size=SIZE
	mouse_filter=Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func(): paper_hovered=true)
	mouse_exited.connect(func(): paper_hovered=false)
	sheet=Receipt.new()
	sheet.size=SIZE
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	var tag:Label=host.label(sheet,"隔岸\n应名",11,3,40,49,16,RED,true)
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_constant_override("line_spacing",-3)
	caller=host.label(sheet,"",68,1,76,26,16,RED,true)
	call_line=host.label(sheet,"",145,1,275,26,18,SOOT)
	respondent=host.label(sheet,"",68,28,76,26,16,JADE,true)
	reply_line=host.label(sheet,"",145,28,275,26,18,SOOT)
	for line:Label in [caller,call_line,respondent,reply_line]:
		line.autowrap_mode=TextServer.AUTOWRAP_OFF
	stamp_button=host.button(sheet,"循声找人",424,8,111,40,activate,false,17)
	var press_r:=InputEventKey.new()
	press_r.keycode=KEY_R
	var shortcut:=Shortcut.new()
	shortcut.events=[press_r]
	stamp_button.shortcut=shortcut
	key_hint=host.label(sheet,"R",539,11,18,34,15,RED)
	key_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	print_mark=TextureRect.new()
	print_mark.texture=THUMB
	print_mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	print_mark.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	print_mark.position=Vector2(423,4)
	print_mark.size=Vector2(47,47)
	print_mark.pivot_offset=print_mark.size*.5
	print_mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.add_child(print_mark)
	var practice:bool=not host.drill.is_empty()
	stamped=host.label(sheet,"练习已印" if practice else "已记名",472,8,82,41,18 if practice else 19,RED,true)
	get_viewport().gui_focus_changed.connect(_track_focus)
	_track_focus(get_viewport().gui_get_focus_owner())
	hide()
	set_process(false)

func _track_focus(control:Control) -> void:
	if is_instance_valid(control) and not is_ancestor_of(control): last_focus=control

func _release_button() -> void:
	if not stamp_button.has_focus(): return
	if is_instance_valid(last_focus) and last_focus.is_visible_in_tree() and last_focus.focus_mode!=Control.FOCUS_NONE:
		if not (last_focus is BaseButton and last_focus.disabled):
			last_focus.grab_focus()
			return
	stamp_button.release_focus()

func present(next_entry:Dictionary,next_phase:String) -> void:
	if next_phase not in ["calling","answered","inked"] or next_entry.is_empty():
		dismiss()
		return
	if next_entry==entry and next_phase==phase: return
	var fresh:=not visible or closing or next_entry!=entry
	entry=next_entry.duplicate()
	phase=next_phase
	phase_age=0.0
	unattended=0.0
	closing=false
	sent=false
	if fresh: opening=0.0
	caller.text=str(entry.get("caller",""))
	call_line.text=str(entry.get("call",""))
	respondent.text=str(entry.get("respondent",""))
	reply_line.text=str(entry.get("reply",""))
	respondent.visible=phase!="calling"
	reply_line.visible=respondent.visible
	if phase=="inked": _release_button()
	stamp_button.text="循声找人" if phase=="calling" else "落个手印"
	stamp_button.theme_type_variation=&"FolioAction" if phase=="calling" else &"SealAction"
	stamp_button.tooltip_text="点击或按 R，寻找喊话的那户人。" if phase=="calling" else "点击或按 R，把这句应声记进守城簿。"
	stamp_button.visible=phase!="inked"
	stamp_button.disabled=not stamp_button.visible
	key_hint.visible=stamp_button.visible
	print_mark.visible=phase=="inked"
	stamped.visible=print_mark.visible
	show()
	_paint_motion()
	set_process(true)

func activate() -> void:
	if closing or sent or not is_visible_in_tree() or not can_process(): return
	if phase=="calling":
		locate_requested.emit()
		return
	if phase!="answered": return
	sent=true
	recorded.emit()

func dismiss() -> void:
	if not visible or closing: return
	# Allow wet ink to settle even when the controller has already filed this entry.
	if phase=="inked" and phase_age<1.12: return
	closing=true
	_release_button()
	stamp_button.disabled=true
	set_process(true)

func _process(dt:float) -> void:
	phase_age+=dt
	if phase=="answered" and not closing:
		var reading:=stamp_button.has_focus() or stamp_button.is_hovered() or paper_hovered
		unattended=0.0 if reading else unattended+dt
	opening=move_toward(opening,0.0 if closing else 1.0,dt*(4.2 if closing else 3.3))
	if closing or opening<1.0 or phase_age<.47 or phase=="inked" or sheet.modulate.a<1:
		_paint_motion()
	if closing and opening<=0:
		hide()
		paper_hovered=false
		set_process(false)
	elif phase=="inked" and phase_age>=1.12:
		dismiss()
	elif phase=="answered" and unattended>=ANSWER_WAIT:
		dismiss()
	elif not closing and opening>=1 and phase_age>.4 and phase=="calling":
		set_process(false)

func _paint_motion() -> void:
	var reveal:=smoothstep(0,1,opening)
	sheet.position=Vector2((1-reveal)*27,(1-reveal)*4)
	sheet.modulate.a=reveal
	var answer:=0.0 if phase=="calling" else (smoothstep(0,.27,phase_age) if phase=="answered" else 1.0)
	sheet.ruling=answer
	sheet.queue_redraw()
	for line:Label in [caller,call_line]: line.position.y=1+(1-answer)*13
	if phase=="answered":
		for line:Label in [respondent,reply_line]:
			line.modulate.a=answer
			line.position.y=28+(1-answer)*3
	elif phase=="inked":
		for line:Label in [respondent,reply_line]:
			line.modulate.a=1.0
			line.position.y=28
		var pressure:=smoothstep(0,.18,phase_age)
		print_mark.modulate.a=pressure*.94
		print_mark.scale=Vector2.ONE*lerpf(1.28,1.0,pressure)
		print_mark.rotation=lerpf(-.15,-.045,pressure)
		stamped.modulate.a=smoothstep(.09,.26,phase_age)
