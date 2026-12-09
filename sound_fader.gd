extends HSlider

const Folio=preload("res://folio_art.gd")

func _ready() -> void:
	min_value=0
	max_value=1
	step=.01
	var blank:=StyleBoxEmpty.new()
	for state in ["slider","grabber_area","grabber_area_highlight"]:
		add_theme_stylebox_override(state,blank)
	var handle:=ImageTexture.create_from_image(Image.create_empty(18,18,false,Image.FORMAT_RGBA8))
	for icon in ["grabber","grabber_highlight","grabber_disabled"]:
		add_theme_icon_override(icon,handle)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	value_changed.connect(func(_value): queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _draw() -> void:
	var center:=floorf(size.y*.5)
	var left:=10.0
	var right:=size.x-left
	var x:=lerpf(left,right,ratio)
	draw_line(Vector2(left,center+1),Vector2(right,center+1),Folio.RULE,2.0)
	draw_line(Vector2(left,center),Vector2(x,center),Folio.VERMILION,2.0)
	for i in 5:
		var tick:=lerpf(left,right,i*.25)
		draw_line(Vector2(tick,center+4),Vector2(tick,center+7),Folio.RULE,1.0)
	draw_set_transform(Vector2(x,center),-.07)
	draw_rect(Rect2(-7,-7,14,14),Folio.VERMILION)
	draw_rect(Rect2(-4,-4,8,8),Folio.PAPER,false,1)
	if has_focus(): draw_rect(Rect2(-10,-10,20,20),Folio.INK,false,1.5)
	draw_set_transform(Vector2.ZERO)
