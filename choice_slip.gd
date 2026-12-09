extends Button
## A loose, illustrated dispatch slip laid on the open book.

const Folio=preload("res://folio_art.gd")
const INK:=Color("#29372f")
const UMBER:=Color("#705a3f")
const SEAL:=Color("#984431")
const SLATE:=Color("#3b5a58")

var wording: String
var annotation: String
var keepsake: String
var stock: String
var reply: String
var homes:=true
var face:Font=Folio.TYPE
var ink_wash:=0.0
var seal_pressure:=0.0

func set_seal(pressure:float) -> void:
	seal_pressure=pressure
	queue_redraw()

func configure(caption:String,for_homes:bool,font:Font,spoken_reply:String,object_name:String,available:String,effect:String) -> void:
	wording=caption
	reply=spoken_reply
	homes=for_homes
	face=font
	keepsake=object_name
	stock=available
	annotation=effect
	# Keep the established narrative choice text and its accessible caption.
	# The stock and condition are also available by hovering the original
	# prologue replies, whose composition stays a single spoken line.
	text=caption+"　·　"+(reply if not reply.is_empty() else ("入堡添油" if homes else "入堡补城防"))
	accessibility_description="%s。%s，%s。"%[keepsake,stock,annotation]
	tooltip_text=accessibility_description
	clip_text=true
	flat=true
	focus_mode=Control.FOCUS_ALL
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var clear:=StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		add_theme_stylebox_override(state,clear)
	for shade in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color",
			"font_focus_color","font_disabled_color","font_outline_color"]:
		add_theme_color_override(shade,Color.TRANSPARENT)
	queue_redraw()

func _ready() -> void:
	focus_entered.connect(_wake)
	focus_exited.connect(_wake)
	mouse_entered.connect(_wake)
	mouse_exited.connect(_wake)
	button_down.connect(_wake)
	button_up.connect(_wake)
	set_process(false)

func _wake() -> void:
	set_process(true)
	queue_redraw()

func _process(dt:float) -> void:
	var target:=1.0 if not disabled and (has_focus() or is_hovered()) else 0.0
	ink_wash=move_toward(ink_wash,target,dt*4.8)
	queue_redraw()
	if is_equal_approx(ink_wash,target): set_process(false)

func _draw() -> void:
	if size.x<230 or wording.is_empty(): return
	var w:=size.x
	var h:=size.y
	var down:=get_draw_mode()==BaseButton.DRAW_PRESSED
	draw_set_transform(Vector2(0,1) if down else Vector2.ZERO,0,Vector2.ONE)
	var paper:=PackedVector2Array([Vector2(8,1),Vector2(w-13,1),Vector2(w-2,7),
		Vector2(w-4,h*.54),Vector2(w-2,h-6),Vector2(w-9,h-2),Vector2(3,h-2),
		Vector2(1,h-7),Vector2(3,6)])
	var shadow:=Transform2D(0.0,Vector2(1.5,3))*paper
	draw_colored_polygon(shadow,Color("#17251fb5"))
	# Sample unprinted paper from the actual ledger leaf rather than tinting
	# the landscape behind the menu. Both the title and its reward stay opaque.
	var uv:=PackedVector2Array()
	for p in paper:
		uv.append(Vector2(.16+p.x/w*.66,.38+p.y/h*.056))
	draw_polygon(paper,PackedColorArray([Color.WHITE]),uv,Folio.PAPER_ART)
	var rim:=paper.duplicate()
	rim.append(paper[0])
	draw_polyline(rim,Color("#785e41").lerp(SEAL,ink_wash),1.55,true)
	if not reply.is_empty():
		var tone:=INK.lerp(SEAL,maxf(ink_wash,seal_pressure))
		draw_string(face,Vector2(18,_baseline(face,23,h)),reply,HORIZONTAL_ALIGNMENT_CENTER,w-36,23,tone)
		if has_focus() or ink_wash>0.01 or seal_pressure>0.01:
			var width:=face.get_string_size(reply,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
			draw_line(Vector2((w-width)*.5,h-9),Vector2((w+width)*.5,h-9),Color(SEAL,.77),1.3,true)
		return
	var line_tint:=Color("#a88e65")
	draw_line(Vector2(10,h-5),Vector2(w-13,h-5),Color(line_tint,.72),.8,true)
	var print_box:=Rect2(12,7,minf(w*.17,89.0),h-15)
	if homes: _ferry(print_box)
	else:
		_book(print_box)
		draw_set_transform(Vector2(0,1) if down else Vector2.ZERO,0,Vector2.ONE)
	var title_x:=print_box.end.x+15
	var note_w:=147.0
	var divider:=w-note_w-17
	draw_line(Vector2(divider,13),Vector2(divider,h-14),Color("#b6a07d"),1.0,true)
	var title_size:=24
	var available:=divider-title_x-8.0
	while title_size>16 and face.get_string_size(wording,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>available:
		title_size-=1
	draw_string(face,Vector2(title_x,_baseline(face,title_size,h)-8),wording,
		HORIZONTAL_ALIGNMENT_LEFT,available,title_size,INK)
	draw_string(face,Vector2(title_x,_baseline(face,15,h)+13),keepsake,
		HORIZONTAL_ALIGNMENT_LEFT,available,15,UMBER)
	draw_string(Folio.TYPE,Vector2(divider+4,_baseline(Folio.TYPE,17,h)-9),stock,
		HORIZONTAL_ALIGNMENT_CENTER,note_w+7,17,INK)
	draw_string(Folio.TYPE,Vector2(divider+4,_baseline(Folio.TYPE,16,h)+12),annotation,
		HORIZONTAL_ALIGNMENT_CENTER,note_w+7,16,SEAL if homes else SLATE)
	if seal_pressure>0:
		var ink:=Color(SEAL,.90*seal_pressure)
		draw_set_transform(Vector2(divider-23,h*.5-1),-.09,Vector2.ONE*lerpf(1.15,1.0,seal_pressure))
		draw_rect(Rect2(-12,-12,24,24),ink)
		draw_rect(Rect2(-10,-10,20,20),Color(1,.91,.73,.61*seal_pressure),false,.8)
		draw_string(Folio.BRUSH,Vector2(-10,6),"记",HORIZONTAL_ALIGNMENT_CENTER,20,17,Color(1,.94,.82,seal_pressure))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if ink_wash>0.001:
		var delta:=minf(58,available*.42)*ease(ink_wash,.55)
		var baseline:=h-7.0
		draw_colored_polygon(PackedVector2Array([Vector2(title_x,baseline),
			Vector2(title_x+delta*.46,baseline-1.6),Vector2(title_x+delta,baseline-.4),
			Vector2(title_x+delta*.76,baseline+.5),Vector2(title_x+1,baseline+.9)]),
			Color(SEAL,ink_wash*.85))
	if has_focus() and not disabled:
		# A dark outside lip and cinnabar thumbmark remain visible on light or dark artwork.
		draw_polyline(PackedVector2Array([Vector2(3,12),Vector2(4,6),Vector2(10,2),Vector2(27,2)]),SEAL,2.2,true)
		draw_polyline(PackedVector2Array([Vector2(w-27,h-2),Vector2(w-10,h-2),Vector2(w-3,h-7)]),SEAL,2.2,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _baseline(font:Font,pt:int,h:float) -> float:
	return floorf((h-font.get_height(pt))*.5+font.get_ascent(pt))

func _ferry(r:Rect2) -> void:
	var outer:=PackedVector2Array([Vector2(.03,.11),Vector2(.79,.02),Vector2(.98,.12),
		Vector2(.95,.86),Vector2(.79,.97),Vector2(.01,.89)])
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	for at in outer:
		points.append(r.position+at*r.size)
		uvs.append(Vector2(.18,.820)+at*Vector2(.49,.143))
	draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,Folio.PAPER_ART)

func _book(r:Rect2) -> void:
	# A little folded volume, drawn in the same umber as the printed ferry.
	var scale_factor:=minf(r.size.x/89.0,r.size.y/43.0)
	draw_set_transform(r.get_center()+Vector2(0,1),-.055,Vector2.ONE*scale_factor)
	var left:=PackedVector2Array([Vector2(-32,-12),Vector2(-22,-14),Vector2(-12,-13),
		Vector2(-2,-9),Vector2(0,14),Vector2(-12,10),Vector2(-24,9),Vector2(-34,11)])
	var right:=PackedVector2Array([Vector2(-2,-9),Vector2(10,-13),Vector2(21,-14),
		Vector2(31,-13),Vector2(35,9),Vector2(23,8),Vector2(11,10),Vector2(0,14)])
	draw_colored_polygon(PackedVector2Array([Vector2(-34,-10),Vector2(-1,-8),
		Vector2(33,-12),Vector2(38,12),Vector2(16,13),Vector2(0,17),Vector2(-17,13),Vector2(-36,14)]),SLATE)
	for leaf in [left,right]:
		draw_colored_polygon(leaf,Color("#efdeb8"))
		var edge:PackedVector2Array=leaf.duplicate()
		edge.append(edge[0])
		draw_polyline(edge,UMBER,1.25,false)
	draw_polyline(PackedVector2Array([Vector2(-33,12),Vector2(-23,11),Vector2(-13,12),Vector2(-1,15),
		Vector2(12,12),Vector2(25,10),Vector2(34,10)]),Color("#c5a478"),1.0,false)
	for i in 4:
		var x:float=-25+i*5.2
		var y:float=-8+i*.65
		for j in 3:
			var start:=Vector2(x+j*.25,y+j*3)
			draw_line(start,start+Vector2(1.6+(i+j)%2,.5),UMBER,.85,false)
		var xx:float=7+i*4.7
		for j in 3:
			var start:=Vector2(xx+j*.2,-7-i*.6+j*3)
			draw_line(start,start+Vector2(1.7,.7),Color("#967555"),.85,false)
	draw_colored_polygon(PackedVector2Array([Vector2(3,-10),Vector2(8,-11),Vector2(9,4),
		Vector2(6,2),Vector2(4,4)]),SEAL)
	draw_rect(Rect2(23,1.5,4,3.5),SEAL,false,.85)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
