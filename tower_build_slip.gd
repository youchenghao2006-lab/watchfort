extends Button
## A small hardware study, an inked name, and the oil owed on this order.
## Keep the native button's complete text for keyboard search and accessibility.
const Folio=preload("res://folio_art.gd")
const Arsenal=preload("res://arsenal.gd")
const Plate=preload("res://painted_towers.gd")
const BELL=preload("res://art/towers/bell_body.png")
const ROTOR=preload("res://art/towers/fan_rotor.png")
var kind:=0
var cost:=0
var short_by:=0
var recommended:=false
var lesson_site:=-1
var lesson_oil:=-1
var surveying:=false
var brush:=0.0
var device:Texture2D
var crop:=Rect2()

func setup(tower:int) -> void:
	kind=tower
	# Use complete painted silhouettes. At this scale the bell itself reads
	# better than its mounting frame; the mast is identified by its coiled cap.
	match kind:
		1: device=BELL
		6: device=ROTOR
		_: device=Plate._texture(kind)
	var normalized:=Rect2(.09,.01,.81,.63) if kind==5 else Rect2(0,0,1,1)
	crop=Rect2(normalized.position*device.get_size(),normalized.size*device.get_size())
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	clip_text=true
	for state:StringName in [&"font_color",&"font_hover_color",&"font_focus_color",&"font_pressed_color",&"font_hover_pressed_color",&"font_disabled_color",&"font_outline_color"]:
		add_theme_color_override(state,Color.TRANSPARENT)
	set_process(false)

func update_order(price:int,oil:int,selected_site:bool,advised:bool,guide_site:int=-1) -> void:
	var shortage:=maxi(0,price-oil) if selected_site else 0
	var available:=oil if guide_site>=0 else -1
	if price==cost and shortage==short_by and recommended==advised and lesson_site==guide_site and lesson_oil==available: return
	cost=price
	short_by=shortage
	recommended=advised
	lesson_site=guide_site
	lesson_oil=available
	theme_type_variation=&"SealAction" if recommended else &"FolioAction"
	text=Arsenal.BUILD_LABELS[kind]+" · %d 油"%cost
	accessibility_name="%s，%s，%d油"%[Arsenal.NAMES[kind],Arsenal.ROLES[kind],cost]
	if shortage>0: accessibility_name+="，还缺%d油"%shortage
	if lesson_site>=0: accessibility_name+="，阿缨推荐，第%d台空台"%[lesson_site+1]
	elif recommended: accessibility_name+="，推荐布置"
	accessibility_description=Arsenal.HELP[kind]
	if lesson_site>=0:
		var payment:="还缺%d油。可另选台址或启程。"%short_by if short_by>0 else "按一下建造，耗%d油。"%cost
		accessibility_description="第%d台尚未建塔，现有%d油。%s%s"%[lesson_site+1,lesson_oil,payment,accessibility_description]
	queue_redraw()

func survey(active:bool) -> void:
	if active==surveying: return
	surveying=active
	set_process(true)
	queue_redraw()

func _process(dt:float) -> void:
	var target:=1.0 if surveying else 0.0
	brush=move_toward(brush,target,dt*8.5)
	queue_redraw()
	if is_equal_approx(brush,target): set_process(false)

func _draw() -> void:
	if not device: return
	var pressed:=get_draw_mode() in [DRAW_PRESSED,DRAW_HOVER_PRESSED]
	var sealed:=(recommended or pressed) and not disabled
	var ink:=Color("#fff0cd") if sealed else (Color("#555c54") if disabled else Folio.INK)
	var money:=Color("#ffdf9f") if sealed else (Color("#80402d") if short_by>0 else Color("#69492d"))
	var note:=Color("#f5d8aa") if sealed else Color("#595747")
	var tint:=Color("#a8a89cde") if disabled else Color.WHITE
	var box:=Vector2(40,36)
	var fit:=crop.size*minf(box.x/crop.size.x,box.y/crop.size.y)
	var center:=Vector2(25,size.y*.49)
	draw_texture_rect_region(device,Rect2(center-fit*.5,fit),crop,tint,false,true)
	var start:=48.0
	draw_string(Folio.BRUSH,Vector2(start,21),Arsenal.NAMES[kind],HORIZONTAL_ALIGNMENT_LEFT,-1,20,ink)
	draw_string(Folio.TYPE,Vector2(start,size.y-7),Arsenal.ROLES[kind],HORIZONTAL_ALIGNMENT_LEFT,-1,14,note)
	var payment:="%d油"%cost if short_by==0 else "%d油·缺%d"%[cost,short_by]
	draw_string(Folio.TYPE,Vector2(76,size.y-7),payment,HORIZONTAL_ALIGNMENT_RIGHT,size.x-84,14,money)
	if lesson_site>=0:
		_draw_lesson_seal()
	elif brush>.01:
		# This proof mark is also visible when an unaffordable design is
		# inspected. Buying it still requires the full oil amount.
		var mark:=Color("#ffe5a7") if sealed else Folio.VERMILION
		var origin:=Vector2(size.x-18,4)
		draw_set_transform(origin,-.045*brush,Vector2.ONE)
		draw_rect(Rect2(0,0,13,14),Color(mark,brush*.88),false,1.0,true)
		draw_string(Folio.BRUSH,Vector2(.2,12),"试",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(mark,brush))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw_lesson_seal() -> void:
	# A slip of the same paper as the map pennant, threaded under its top edge.
	var corner:=Vector2(size.x-50,4)
	draw_set_transform(corner,-.035,Vector2.ONE)
	var rim:=PackedVector2Array([Vector2(0,1),Vector2(45,0),Vector2(44,9),Vector2(46,18),Vector2(1,19)])
	var uv:=PackedVector2Array()
	for p:Vector2 in rim: uv.append(Vector2(.27+p.x*.008,.37+p.y*.018))
	draw_colored_polygon(Transform2D(0.0,Vector2(.7,1))*rim,Color("#33261288"))
	draw_polygon(rim,PackedColorArray([Color.WHITE]),uv,Folio.PAPER_ART)
	draw_line(Vector2(3,3),Vector2(4,16),Folio.VERMILION,1.5,true)
	draw_string(Folio.BRUSH,Vector2(6,15),"阿缨荐",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Folio.VERMILION)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
