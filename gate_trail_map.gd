extends Control
## The ground is the same painted castle as the field. Only the distance
## actually recorded for the selected party can be inspected.
signal viewed

const Field:=preload("res://defense.gd")
const Road:=preload("res://route_network.gd")
const Trail:=preload("res://gate_trail.gd")
const Convoy:=preload("res://convoy_art.gd")
const INK:=Color("#834032")
const EDGE:=Color("#ffebbc")
var net:=Road.new()
var lane:=0
var mark:=Trail.QUAY
var end_s:=0.0
var shown_s:=0.0
var playing:=false
var ground:=Node2D.new()
var track:=PackedVector2Array()
var dragging:=false
var ink_time:=0.0
var duration:=0.0

func setup(account:Dictionary,id:int) -> void:
	var entrance:=0 if account.route=="homes" else 1
	net.setup(2,entrance)
	lane=Trail.lane_for(entrance,account.branch,net.approach_count)
	mark=account.marks[id]
	end_s=net.distances[lane][-1]*maxi(0,mark)/float(Trail.GATE)
	track=_prefix(end_s)
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL if end_s>0 else Control.FOCUS_NONE
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if end_s>0 else Control.CURSOR_ARROW
	ground.show_behind_parent=true
	ground.position=-Field.FIELD.position*_scale()
	ground.scale=Vector2.ONE*_scale()
	add_child(ground)
	ground.draw.connect(_paint_ground)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	replay()

func _scale() -> float:
	return size.x/Field.FIELD.size.x

func _paint_ground() -> void:
	ground.draw_texture_rect(Field.RIVER_ART,Field.FIELD,false)
	net.paint(ground)
	ground.draw_texture_rect(Field.FORT_ART,Field.FORT_RECT,false)
	ground.draw_rect(Field.FIELD,Color("#e7cd962a"))

func _prefix(to_s:float) -> PackedVector2Array:
	var end_segment:=net.segment_at(to_s,lane)
	var result:=net.paths[lane].slice(0,end_segment+1)
	var last:=net.at(to_s,lane)
	if last!=result[-1]: result.append(last)
	return result

func tip() -> Vector2:
	return net.at(shown_s,lane)

func seek(distance:float) -> void:
	playing=false
	set_process(false)
	shown_s=clampf(distance,0.0,end_s)
	queue_redraw()
	viewed.emit()

func replay() -> void:
	shown_s=0.0
	ink_time=0.0
	duration=clampf(end_s/340.0,.65,2.8)
	playing=end_s>0.0
	set_process(playing)
	queue_redraw()
	viewed.emit()

func _process(delta:float) -> void:
	ink_time=minf(ink_time+delta,duration)
	shown_s=end_s*smoothstep(0.0,duration,ink_time)
	if ink_time>=duration:
		seek(end_s)
	else:
		queue_redraw()
		viewed.emit()

func _inspect(local:Vector2) -> bool:
	var where:=Field.FIELD.position+local/_scale()
	var nearby:=pow(13.0/_scale(),2)
	var found_s:=-1.0
	var arc:=net.distances[lane]
	for i in range(1,track.size()):
		var nearest:=Geometry2D.get_closest_point_to_segment(where,track[i-1],track[i])
		var gap:=where.distance_squared_to(nearest)
		if gap<nearby:
			nearby=gap
			found_s=arc[i-1]+track[i-1].distance_to(nearest)
	if found_s<0: return false
	seek(found_s)
	return true

func _gui_input(event:InputEvent) -> void:
	if end_s<=0.0: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging=_inspect(event.position)
			if dragging: grab_focus()
		else: dragging=false
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		if event.button_mask&MOUSE_BUTTON_MASK_LEFT: _inspect(event.position)
		else: dragging=false
		accept_event()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END]:
		match event.keycode:
			KEY_LEFT: seek(shown_s-30.0)
			KEY_RIGHT: seek(shown_s+30.0)
			KEY_HOME: seek(0)
			KEY_END: seek(end_s)
		accept_event()

func _draw() -> void:
	if track.is_empty(): return
	var zoom:=_scale()
	draw_set_transform(-Field.FIELD.position*zoom,0,Vector2.ONE*zoom)
	if track.size()>1: draw_polyline(track,Color("#794f3559"),3.0,true)
	if shown_s>0.0:
		var ink:=_prefix(shown_s)
		if ink.size()>1:
			draw_polyline(ink,EDGE,6.5,true)
			draw_polyline(ink,INK,3.5,true)
	var p:=tip()
	if mark==Trail.QUAY:
		draw_texture_rect(Field.SKIFF_ART,Rect2(p-Vector2(17,8),Vector2(49,21)),false)
	else:
		draw_circle(p,5.8,Color("#55332b"),true,-1,true)
		draw_circle(p,3.1,EDGE,true,-1,true)
		draw_line(p+Vector2(0,-2),p+Vector2(0,-31),Color("#49352b"),2.5,true)
		Convoy.pennon(self,p+Vector2(0,-34),Vector2(23,27),ink_time*6)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	draw_rect(Rect2(Vector2.ONE,size-2*Vector2.ONE),EDGE if has_focus() else Color("#716245"),false,2.0 if has_focus() else 1.0)
