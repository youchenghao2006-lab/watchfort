extends Button

const Folio=preload("res://folio_art.gd")
const VESSELS=preload("res://art/field/dike_tally_vessels.webp")
const STONE=preload("res://art/field/veined_pebble.webp")
const COUNT:=6
const FLIGHT:=.72
const PICTURE:=Rect2(2,2,156,52)
const BOWL:=[Vector2(.138,.33),Vector2(.238,.235),Vector2(.333,.29),Vector2(.175,.48),Vector2(.26,.45),Vector2(.345,.47)]
const POCKET:=[Vector2(.664,.24),Vector2(.739,.18),Vector2(.817,.21),Vector2(.695,.35),Vector2(.771,.32),Vector2(.844,.31)]
const TILTS:=[-.22,.19,-.06,.25,-.31,.09]
const ORDINALS:=["一","二","三","四","五","六"]

var board
var arrived:=0
var scattered:=0
# The bowl begins as six unnumbered counters. Only an actual arrival assigns
# its next counter to the pocket; an interrupted watch leaves the others in it.
var lifted:Dictionary={}
var departure_ids:Dictionary={}
var latest:="一户应名，挪一颗石子。"
var reading:=false

func setup(field) -> void:
	board=field
	name="DikeCountingBowl"
	position=Vector2(873,657)
	size=Vector2(363,57)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	focus_mode=FOCUS_ALL
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	toggle_mode=true
	for style in ["normal","focus","pressed","hover","hover_pressed","disabled"]:
		add_theme_stylebox_override(style,StyleBoxEmpty.new())
	pressed.connect(func(): reading=button_pressed;queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	set_process(false)
	refresh()

static func peg(picture:Rect2,slot:int,inside:bool) -> Vector2:
	return picture.position+picture.size*(POCKET[slot] if inside else BOWL[slot])

static func size_of_stone(picture:Rect2,slot:int) -> Vector2:
	var width:=picture.size.x*(.075+.003*(slot%3))
	return Vector2(width,width*.63)

func count_line() -> String:
	return "入门 %d　走散 %d　待点 %d"%[arrived,scattered,COUNT-arrived-scattered]

func note_departure(id:int,inside:bool) -> void:
	if id<0 or id>=COUNT or departure_ids.has(id): return
	if inside:
		if board.saved<=arrived: return
		departure_ids[id]=true
		lifted[arrived]=board.elapsed
		latest="第%s户应过名了。"%ORDINALS[id]
		set_process(true)
	else:
		if board.missed<=scattered: return
		departure_ids[id]=false
		latest="第%s户走散，石子留碗。"%ORDINALS[id]
		scattered=board.missed
	refresh()

func refresh() -> void:
	# A gate breach can scatter a household before it even leaves the quay.
	# This stage does not send a named departure in that case. Keep the real
	# total, without inventing a household identity or moving its counter.
	if board.missed>scattered: latest="有户人家走散，石子留碗。"
	scattered=board.missed
	arrived=board.saved
	accessibility_name="阿砚的点名碗。"+count_line()
	accessibility_description="碗中%d颗，衣兜%d颗。%s按回车翻看刚才的点名。"%[COUNT-arrived,arrived,latest]
	tooltip_text="阿砚每听到一户应名，便从碗里取一颗河石放进衣兜。\n%s。%s"%[count_line(),latest]
	queue_redraw()

func _process(_dt:float) -> void:
	if not is_instance_valid(board): return
	for slot:int in lifted.keys():
		if board.elapsed-float(lifted[slot])>=FLIGHT: lifted.erase(slot)
	queue_redraw()
	if lifted.is_empty(): set_process(false)

func _draw() -> void:
	if not is_instance_valid(board): return
	draw_texture_rect(VESSELS,PICTURE,false)
	for slot in COUNT:
		var center:=peg(PICTURE,slot,slot<arrived)
		var scale_factor:=1.0
		if lifted.has(slot):
			var t:=clampf((board.elapsed-float(lifted[slot]))/FLIGHT,0,1)
			center=peg(PICTURE,slot,false).lerp(peg(PICTURE,slot,true),smoothstep(.08,.94,t))
			center.y-=sin(t*PI)*16.0
			scale_factor+=.16*sin(t*PI)
		var span:=size_of_stone(PICTURE,slot)*scale_factor
		draw_set_transform(center,TILTS[slot],Vector2.ONE)
		draw_texture_rect(STONE,Rect2(-span*.5,span),false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var caption:=latest if reading else "阿砚的点名碗"
	draw_string(Folio.BRUSH,Vector2(163,24),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17 if reading else 20,Folio.PAPER)
	draw_string(Folio.TYPE,Vector2(163,47),count_line(),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#dfc896"))
	if has_focus() or is_hovered() or reading:
		draw_line(Vector2(163,27),Vector2(245 if not reading else 294,27),Folio.BRASS,1.0,true)
