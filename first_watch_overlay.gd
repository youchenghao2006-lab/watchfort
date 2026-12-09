extends Control
signal site_located
## Survey pennant on an empty seat; a narrow gilded shoulder shows the stretch
## of the escort road that would actually fall inside this tower's reach.

const Folio=preload("res://folio_art.gd")
const Plate=preload("res://painted_towers.gd")
const Coverage=preload("res://watch_coverage.gd")
const FLAG_SIZE:=Vector2(111,33)
const EDGE:=Color("#4c4234")
const GOLD:=Color("#ffdb89")
const THREAD:=Color("#9d503b")

var board
var flag_hit:Button
var site:=-1
var kind:=-1
var flag:=Rect2()
var lit_road:Array[PackedVector2Array]=[]
var reach:=0.0
var seen:Dictionary={}
var callout:=""
var callout_site:=-1
var callout_until:=0.0
var placement_only:=false
var flag_offset:=Vector2.INF
var flag_size:=FLAG_SIZE
var show_reach:=true

func setup(field) -> void:
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	flag_hit=Button.new()
	flag_hit.name="SurveyPennant"
	flag_hit.focus_mode=Control.FOCUS_NONE
	flag_hit.flat=true
	flag_hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		flag_hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_child(flag_hit)
	flag_hit.hide()
	flag_hit.pressed.connect(_select_flag)

func mark_step(step:Dictionary) -> void:
	var new_site:=-1
	var new_kind:=-1
	if board.phase=="prep" and step.get("status","") in ["build","low_oil"]:
		new_site=int(step.site)
		new_kind=int(step.kind)
	if site!=new_site or kind!=new_kind:
		site=new_site
		kind=new_kind
		if site>=0:
			flag=_flag_rect(site,flag_size)
			flag_hit.position=flag.position
			flag_hit.size=flag.size
			flag_hit.tooltip_text="选中第%d台，布置%s"%[site+1,board.Arsenal.NAMES[kind]]
			flag_hit.accessibility_name=flag_hit.tooltip_text
		flag_hit.visible=site>=0
	if site>=0:
		reach=board.forecast_reach(site,kind)
		if show_reach: _trace_road()
	queue_redraw()

func _select_flag() -> void:
	if site>=0 and board.phase=="prep":
		board.select_slot(site)
		site_located.emit()

func _flag_rect(index:int,extent:Vector2) -> Rect2:
	var point:Vector2=board.slots[index]
	if flag_offset.is_finite(): return Rect2(point+flag_offset,extent)
	var right:=Rect2(point+Vector2(11,-62),extent)
	var left:=Rect2(point+Vector2(-11-extent.x,-62),extent)
	# Stay clear of the upstream route sign and the fort-side cluster of seats.
	return left if index==8 or index==6 else right

func _trace_road() -> void:
	lit_road.clear()
	var center:Vector2=board.slots[site]
	var track:PackedVector2Array=board.lane_paths[board.escort_lane()]
	for span in Coverage.circle_sections(track,center,reach):
		lit_road.append(Coverage.road_shoulder(span))

func _process(_delta:float) -> void:
	if not is_instance_valid(board) or not is_visible_in_tree(): return
	if not placement_only and board.phase=="running" and board.elapsed>=callout_until: _read_action()
	if site>=0 or not callout.is_empty(): queue_redraw()

func _read_action() -> void:
	if not callout.is_empty():
		callout=""
		queue_redraw()
	# A lit thread is emitted by the simulation when a pair's actual bonus
	# applies. Merely building two neighbours must never announce a hit.
	for effect:Dictionary in board.effects:
		if effect.kind!="thread": continue
		var first:int=board.slots.find(Vector2(effect.a)+Vector2(0,9))
		var second:int=board.slots.find(Vector2(effect.b)+Vector2(0,9))
		if first<0 or second<0: continue
		var title:String=board.link_name(board.towers[first].kind,board.towers[second].kind)
		if title!="" and not seen.has(title):
			_show_action(title,second,title+"生效")
			return
	for i in board.towers.size():
		var tower:Dictionary=board.towers[i]
		if tower.is_empty() or seen.has(int(tower.kind)): continue
		if board.elapsed-board.tower_last_work[i]>.19: continue
		var action:String=["灯光点照","钟声缓行","书楼运作","鼓震地面","飞梭点射","桅顶落雷","扇楼起风","守卒交手"][int(tower.kind)]
		if tower.kind==2:
			action="书楼添油"
			for effect:Dictionary in board.effects:
				if effect.kind=="guide" and Vector2(effect.a)==Vector2(board.slots[i])-Vector2(0,20):
					action="书楼护送"
					break
		_show_action(int(tower.kind),i,action)
		return

func _show_action(key,index:int,title:String) -> void:
	seen[key]=true
	callout_site=index
	callout=title
	callout_until=board.elapsed+2.05
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(board): return
	if board.phase=="prep" and site>=0:
		var point:Vector2=board.slots[site]
		var examine:bool=board.selected<0 or board.selected==site
		if show_reach and not board.coverage_suspended and board.coverage_kind()<0:
			if kind==board.Garrison.KIND:
				var post:Vector2=board.garrison.muster_point(board,site).p
				draw_dashed_line(point,post,Color("#ead89f"),1.5,4,true)
				draw_ellipse(post,10,4,Color("#d2e1ad"),false,1.8,true)
			else: _draw_reach(point,examine and board.preview_kind<0)
		var breeze:=sin(board.elapsed*2.2)*1.1
		var paper:=Rect2(flag.position+Vector2(0,breeze),flag.size)
		_draw_tether(point,paper)
		_draw_paper(paper)
		Plate.illustration(self,Rect2(paper.position+Vector2(8,2),Vector2(28,29)),kind)
		var caption:String="%d号 %s"%[site+1,"兵营" if kind==board.Garrison.KIND else board.Arsenal.NAMES[kind]]
		draw_string(Folio.TYPE,paper.position+Vector2(37,23),caption,HORIZONTAL_ALIGNMENT_CENTER,paper.size.x-45,16,Folio.INK)
		var ring:=Color(GOLD,.78+.16*sin(board.elapsed*3))
		draw_arc(point-Vector2(0,4),19,0,TAU,42,Color(EDGE,.8),3,true)
		draw_arc(point-Vector2(0,4),19,0,TAU,42,ring,1.6,true)
	elif board.phase=="running" and not callout.is_empty():
		var remaining:float=callout_until-board.elapsed
		var opacity:=smoothstep(0,.22,remaining)*smoothstep(0,.18,2.05-remaining)
		var foot:Vector2=board.slots[callout_site]
		var width:=ceilf(Folio.TYPE.get_string_size(callout,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)+19
		var corner:=foot+Vector2(-width*.5,-73+5*(1-opacity))
		var plate:=Rect2(corner,Vector2(width,25))
		draw_rect(plate,Color(Folio.CLOTH,.94*opacity))
		draw_line(plate.position,plate.position+Vector2(0,25),Color(GOLD,.9*opacity),2)
		draw_string(Folio.TYPE,corner+Vector2(1,18.5),callout,HORIZONTAL_ALIGNMENT_CENTER,width-2,17,Color(Folio.PAPER,opacity))

func _draw_reach(center:Vector2,include_circle:bool) -> void:
	Coverage.draw_shoulders(self,lit_road,false)
	if not include_circle: return
	# Thin broken ink around the real reach, stopping at the map binding.
	var bounds:Rect2=board.FIELD.grow(-3)
	for i in 56:
		var a:=center+Vector2.from_angle(TAU*i/56)*reach
		var b:=center+Vector2.from_angle(TAU*(i+.38)/56)*reach
		if bounds.has_point(a) and bounds.has_point(b):
			draw_line(a,b,Color("#5148379c"),2.5,true)
			draw_line(a,b,Color("#f6da91c2"),1.0,true)

func _draw_tether(foot:Vector2,paper:Rect2) -> void:
	var right:bool=paper.position.x>foot.x
	var hanging:=Vector2(paper.position.x+5 if right else paper.end.x-5,paper.position.y+5)
	var peg:=foot+Vector2(0,-5)
	draw_line(peg+Vector2(1,1),hanging+Vector2(1,2),Color(EDGE,.85),3,true)
	draw_line(peg,hanging,Color("#c8a373"),1.8,true)
	draw_circle(peg,2.8,THREAD,true,-1,true)

func _draw_paper(paper:Rect2) -> void:
	var w:=paper.size.x
	var h:=paper.size.y
	var outline:=PackedVector2Array([Vector2(0,1),Vector2(w-9,0),Vector2(w-2,2),
		Vector2(w-4,11),Vector2(w,h-3),Vector2(w-9,h),Vector2(2,h-1)])
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for p in outline:
		points.append(paper.position+p)
		uv.append(Vector2(.22+.42*p.x/w,.39+.07*p.y/h))
	draw_colored_polygon(Transform2D(0.0,Vector2(1.3,2.1))*points,Color("#322e28a0"))
	draw_polygon(points,PackedColorArray([Color.WHITE]),uv,Folio.PAPER_ART)
	points.append(points[0])
	draw_polyline(points,Color(EDGE,.93),1.25,true)
	draw_line(paper.position+Vector2(4,3),paper.position+Vector2(5,h-3),THREAD,2,true)
