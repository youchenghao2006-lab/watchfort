extends Control

const Convoy=preload("res://convoy_art.gd")
const TYPE:=preload("res://fonts/LXGWWenKai-Regular.ttf")
const STAY:=1.82
const ON_THE_ROAD:=[
	{"homes":"举红结的孩子","books":"抬箱的老周"},
	{"homes":"举小像的阿缨","books":"托箱的阿缨"},
	{"homes":"提灯的冬生","books":"护印的冬生"},
]

var _board:Control
var _gates:Dictionary={}
var _id:=-1
var _at_gate:=false
var _start:=0.0
var _foot:=Vector2.ZERO
var _caption:=""
var from_roll:=false
var nearby_signs:Array[Control]=[]

func avoid_guide(guide:Control) -> void:
	nearby_signs.clear()
	for sign:Button in guide.signs: nearby_signs.append(sign)
	nearby_signs.append(guide.dispatch)

func caption_area() -> Rect2:
	var span:=Vector2(ceilf(TYPE.get_string_size(_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+15,23)
	var bounds:Rect2=_board.FIELD.grow(-3.0)
	var best:=Rect2()
	var least:=INF
	for offset in [Vector2(-span.x*.5,13),Vector2(-span.x*.5,-51),Vector2(27,-18),Vector2(-span.x-27,-18)]:
		var pos:Vector2=(_foot+offset).clamp(bounds.position,bounds.end-span)
		var area:=Rect2(pos,span)
		var overlap:=0.0
		for sign in nearby_signs:
			if is_instance_valid(sign) and sign.is_visible_in_tree():
				var local:Rect2=get_global_transform().affine_inverse()*sign.get_global_rect()
				overlap+=area.intersection(local.grow(3)).get_area()
		if overlap==0: return area
		if overlap<least:
			least=overlap
			best=area
	return best

func setup(board:Control) -> void:
	if is_instance_valid(_board) and _board.carrier_departed.is_connected(_departed):
		_board.carrier_departed.disconnect(_departed)
	_board=board
	_gates.clear()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dismiss()
	if not is_instance_valid(_board): return
	_board.carrier_departed.connect(_departed)
	for node in _board.get_children():
		if node is Convoy: _gates[int(node.party.id)]=node.doorway

func _departed(id:int,inside:bool) -> void:
	if inside:
		# The field puts these final painted steps at the doorway reached by
		# this carrier before announcing its actual arrival.
		for node in _board.get_children():
			if node is Convoy and int(node.party.id)==id:
				_gates[id]=node.doorway
				break
	if _id==id and not _at_gate: _dismiss()

func _find_feet(id:int) -> bool:
	for party:Dictionary in _board.caravan:
		if int(party.id)!=id: continue
		var lane:int=party.lane
		var along:Vector2=_board.roadnet.at(party.s-5.0,lane).direction_to(_board.roadnet.at(party.s+5.0,lane))
		_foot=party.p+Convoy.roadside(along)
		return true
	return false

func trace(id:int,arrived:bool,speaker:String="",roll_name:String="") -> bool:
	_dismiss()
	if not is_instance_valid(_board) or id<0: return false
	_at_gate=_gates.has(id)
	if arrived and not _at_gate: return false
	if _at_gate:
		_foot=_gates[id]
		_caption="门里应声" if speaker.is_empty() or not arrived else speaker+"应声"
	else:
		if not _find_feet(id): return false
		_caption=ON_THE_ROAD[_board.wave].get(_board.route,"黄幡下的人") if roll_name.is_empty() else roll_name
	_id=id
	from_roll=not roll_name.is_empty()
	_start=_board.elapsed
	show()
	set_process(true)
	queue_redraw()
	return true

func _dismiss() -> void:
	_id=-1
	from_roll=false
	hide()
	set_process(false)

func _process(_delta:float) -> void:
	if not is_instance_valid(_board) or _board.elapsed-_start>=STAY:
		_dismiss()
		return
	if not _at_gate and not _find_feet(_id):
		_dismiss()
		return
	queue_redraw()

func _stroke(center:Vector2,span:Vector2,start:float,sweep:float,alpha:float) -> void:
	var edge:=PackedVector2Array()
	var inner:=PackedVector2Array()
	for i in 17:
		var u:=i/16.0
		var axis:=Vector2.from_angle(start+sweep*u)
		var normal:=Vector2(axis.x*span.y,axis.y*span.x).normalized()
		var width:=.22+1.38*sin(u*PI)
		var point:=center+axis*span
		edge.append(point+normal*width)
		inner.append(point-normal*.23)
	inner.reverse()
	edge.append_array(inner)
	draw_colored_polygon(edge,Color(.99,.84,.53,alpha))

func _draw() -> void:
	if _id<0 or not is_instance_valid(_board): return
	var age:float=_board.elapsed-_start
	var fade:=1.0-smoothstep(1.29,STAY,age)
	var sole:=_foot+Vector2(0,3)
	for i in 2:
		var t:float=(age-i*.26)/1.14
		if t<=0 or t>=1: continue
		var out:=1.0-pow(1.0-t,2)
		var span:=Vector2(lerpf(8,30,out),lerpf(3.3,10,out))
		var wet:=smoothstep(0,.11,t)*(1.0-smoothstep(.53,1.0,t))
		_stroke(sole,span,.16,1.43,wet*(.93-i*.13))
		_stroke(sole,span,1.76,1.20,wet*(.80-i*.13))
	var opacity:=smoothstep(.02,.21,age)*fade
	if opacity<=0: return
	var area:=caption_area()
	var hem:=sole.clamp(area.position+Vector2(2,2),area.end-Vector2(2,2))
	if hem.distance_to(sole)>8:
		draw_line(hem,sole,Color(.16,.23,.20,.75*opacity),3,true)
		draw_line(hem,sole,Color(.97,.82,.54,.90*opacity),1.2,true)
	var cloth:=preload("res://folio_art.gd").CLOTH_ART
	draw_texture_rect_region(cloth,area,Rect2(cloth.get_size()*Vector2(.27,.35),cloth.get_size()*Vector2(.24,.14)),Color(1,1,1,opacity))
	draw_line(area.position+Vector2(3,area.size.y-1),area.end-Vector2(3,1),Color(.82,.68,.44,.7*opacity),1,true)
	draw_string(TYPE,area.position+Vector2(7,17),_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(1,.93,.73,opacity))
