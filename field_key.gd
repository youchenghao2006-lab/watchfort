extends Button

const Convoy=preload("res://convoy_art.gd")
const Foes=preload("res://foes.gd")
const Folio=preload("res://folio_art.gd")
const Fort=preload("res://art/field/fort.png")

var mark:=""
var caption:=""
var short_note:=""
var foe:=-1
var branch:=-1

func _ready() -> void:
	flat=true
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for key in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(key,StyleBoxEmpty.new())
	for event:Signal in [focus_entered,focus_exited,mouse_entered,mouse_exited]:
		event.connect(queue_redraw)

func set_mark(which:String,words:String,aside:String,detail:String,active:bool,kind:int=-1,side:int=-1) -> void:
	if tooltip_text!=detail:
		tooltip_text=detail
		accessibility_description=detail
	if disabled==active or mark.is_empty():
		disabled=not active
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if active else Control.CURSOR_ARROW
		focus_mode=FOCUS_ALL if active else FOCUS_NONE
	if mark==which and caption==words and short_note==aside and foe==kind and branch==side: return
	mark=which
	caption=words
	short_note=aside
	foe=kind
	branch=side
	accessibility_name=words+("，走散"+aside.trim_prefix("散") if not aside.is_empty() else "")
	queue_redraw()

func _draw() -> void:
	if not disabled and (is_hovered() or has_focus()):
		draw_rect(Rect2(Vector2(1,2),size-Vector2(2,4)),Color("#a7874a25"))
		draw_line(Vector2(2,size.y-2),Vector2(size.x-2,size.y-2),Folio.VERMILION,1,true)
		if has_focus(): draw_rect(Rect2(Vector2(1,2),size-Vector2(2,4)),Folio.VERMILION,false,1)
	match mark:
		"flag": Convoy.pennon(self,Vector2(4,3),Vector2(21,26),.7)
		"gate": draw_texture_rect(Fort,Rect2(0,5,30,23),false)
		"chest":
			if foe>=0:
				Convoy.ReedChest.draw(self,Vector2(14,8),1.0,0.0,foe,1.55)
			else:
				draw_set_transform(Vector2(14,8),0,Vector2(1.7,1.7))
				Convoy._book_chest(self,Vector2.ZERO,1.0,0.0)
				draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		"ink":
			if foe>=0:
				var scale_factor:=minf(.88,23.0/Foes.TOP_HEIGHT[foe])
				Foes.draw_icon(self,foe,Vector2(14,17),scale_factor,0.0,.4,1.0,false,false,0,Vector2.ZERO,0,-1,branch)
			else: draw_string(Folio.BRUSH,Vector2(3,24),"清",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("#507266"))
	var left:=29.0
	var right:=size.x-15.0 if not disabled else size.x-2.0
	if not short_note.is_empty():
		var advance:=Folio.TYPE.get_string_size(short_note,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		draw_string(Folio.TYPE,Vector2(right-advance,23),short_note,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Folio.VERMILION)
		right-=advance+5.0
	var pt:=17
	while pt>14 and Folio.TYPE.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>right-left:
		pt-=1
	draw_string(Folio.TYPE,Vector2(left,23),caption,HORIZONTAL_ALIGNMENT_LEFT,right-left,pt,Folio.INK)
	if not disabled:
		draw_string(Folio.TYPE,Vector2(size.x-12,22),"›",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#745838"))
