extends Node

const LINE_TIME:=.27
const FIRST_CHOICE:=.35
const STAGGER:=.21
const UNFOLD:=.33

var line:Label
var name_line:Label
var baseline:Vector2
var ghosts:Array[Label]=[]
var line_age:=-1.0
var speaker_changes:=false
var slips:Array[Button]=[]
var destinations:Array[Vector2]=[]
var choice_age:=-1.0
var awaiting_question:=false
var departing:Control
var departure_age:=0.0
var selection:Button
var other_slip:Button
var other_origin:Vector2
var other_alpha:=1.0

func setup(body:Label,person:Label) -> void:
	line=body
	name_line=person
	baseline=line.position
	set_process(false)

# Preserve exactly the text that was on screen while the new sentence begins.
func begin_line(next_name:String) -> void:
	_finish_line()
	speaker_changes=next_name!=name_line.text
	if not line.text.is_empty(): _keep_print(line)
	if speaker_changes and not name_line.text.is_empty(): _keep_print(name_line)
	line_age=0.0
	line.modulate.a=0.0
	line.position=baseline+Vector2(0,3)
	if speaker_changes: name_line.modulate.a=0.0
	set_process(true)

func _keep_print(original:Label) -> void:
	var copy:=original.duplicate(0) as Label
	original.get_parent().add_child(copy)
	copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ghosts.append(copy)

func offer(first:Button,second:Button) -> void:
	slips.assign([first,second])
	destinations.assign([first.position,second.position])
	for slip in slips:
		slip.disabled=true
		slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		slip.focus_mode=Control.FOCUS_NONE
		slip.modulate.a=0.0
		slip.pivot_offset=Vector2(0,slip.size.y*.5)
	awaiting_question=true
	choice_age=-1.0

func start_offer() -> void:
	if not awaiting_question: return
	awaiting_question=false
	choice_age=0.0
	set_process(true)

func withdraw(choices:Control,index:int) -> void:
	selection=slips[index]
	other_slip=slips[1-index]
	other_origin=other_slip.position
	other_alpha=other_slip.modulate.a
	for slip in slips:
		slip.disabled=true
		slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		slip.focus_mode=Control.FOCUS_NONE
	choice_age=-1.0
	slips.clear()
	destinations.clear()
	departing=choices
	departing.mouse_filter=Control.MOUSE_FILTER_STOP
	departure_age=0.0
	set_process(true)

func _process(delta:float) -> void: advance_time(delta)

func advance_time(delta:float) -> void:
	if line_age>=0:
		line_age+=delta
		var arriving:=smoothstep(.045,LINE_TIME,line_age)
		line.modulate.a=arriving
		line.position=baseline+Vector2(0,3.0*(1-arriving))
		if speaker_changes: name_line.modulate.a=arriving
		for ghost in ghosts: ghost.modulate.a=1.0-smoothstep(0,.19,line_age)
		if line_age>=LINE_TIME: _finish_line()
	if choice_age>=0:
		choice_age+=delta
		for i in slips.size():
			var slip:=slips[i]
			var start:=FIRST_CHOICE+i*STAGGER
			var shown:=smoothstep(start,start+UNFOLD,choice_age)
			slip.modulate.a=shown
			slip.position=destinations[i]+Vector2(-12,9)*(1-shown)
			slip.scale=Vector2(.96+.04*shown,.73+.27*shown)
			if shown>=1.0 and slip.disabled:
				slip.disabled=false
				slip.mouse_filter=Control.MOUSE_FILTER_STOP
				slip.focus_mode=Control.FOCUS_ALL
				if i==0 and slip.is_visible_in_tree() and slip.can_process(): slip.grab_focus()
		if choice_age>=FIRST_CHOICE+STAGGER+UNFOLD: choice_age=-1.0
	if is_instance_valid(departing):
		departure_age+=delta
		var recede:=smoothstep(0,.23,departure_age)
		other_slip.modulate.a=other_alpha*(1.0-recede)
		other_slip.position=other_origin+Vector2(0,-6)*recede
		selection.set_seal(smoothstep(0,.14,departure_age))
		selection.scale=Vector2.ONE*(1.0-.014*sin(PI*smoothstep(0,.18,departure_age)))
		selection.modulate.a=1.0-smoothstep(.26,.48,departure_age)
		if departure_age>=.48:
			departing.hide()
			departing.queue_free()
			departing=null
			selection=null
			other_slip=null
	if line_age<0 and choice_age<0 and not is_instance_valid(departing): set_process(false)

func _finish_line() -> void:
	for ghost in ghosts:
		ghost.hide()
		ghost.queue_free()
	ghosts.clear()
	line_age=-1.0
	line.modulate.a=1.0
	line.position=baseline
	name_line.modulate.a=1.0

func finish_motion() -> void:
	advance_time(1.0)
