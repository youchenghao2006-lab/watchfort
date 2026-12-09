extends Control

const Words=preload("res://departure_words.gd")
const Pace=preload("res://reading_pace.gd")
const Mail=preload("res://reed_letters.gd")
const MailSlip=preload("res://reed_mail_slip.gd")
const ART:={"dike_post":"res://art/departure/dike_bowl.webp","reed_mail":"res://art/departure/reed_knots.webp"}
const PLACES:={"dike_post":"石塘守隘","reed_mail":"芦汊送函"}

var host
var id:String
var from_field:=false
var picked:=-1
var lines:Array
var index:=0
var pending:=-1
var fading:=0.0
var age:=0.0
var glyph_wait:=0.0
var still_time:=0.0
var show_whole:=false
var automatic:=false
var signed_age:=-1.0

var furniture:Control
var dialogue:Control
var faces:Control
var choices:Control
var actor:Label
var words:Label
var turn:Button
var skip:Button
var back:Button
var prior:Button
var show_picture:Button
var auto_read:Button
var tabs:Array[Button]=[]

func setup(game,drill_id:String,review:bool) -> void:
	name="DepartureScene"
	host=game
	id=drill_id
	from_field=review
	lines=Words.lines(id)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var art:=TextureRect.new()
	art.name="Still"
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art.texture=load(ART[id])
	furniture=host.layer(self)
	var reading_area:=Button.new()
	reading_area.name="ReadPicture"
	reading_area.flat=true
	reading_area.focus_mode=Control.FOCUS_NONE
	for style in ["normal","pressed","hover","hover_pressed","focus"]:
		reading_area.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	furniture.add_child(reading_area)
	reading_area.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	reading_area.pressed.connect(advance)
	var chapter:Label=host.label(furniture,PLACES[id]+"　／　出埠前",55,29,495,37,22,host.GOLD,true)
	var title:Label=host.label(furniture,"碗沿的缺口" if id=="dike_post" else "留长的绳头",51,68,490,70,49,host.PAPER,true)
	for ink:Label in [chapter,title]:
		ink.add_theme_color_override("font_outline_color",Color("#25261ecf"))
		ink.add_theme_constant_override("outline_size",4)
	dialogue=host.layer(furniture)
	host.folio(dialogue,34,478,1212,211,"dialogue")
	faces=host.layer(dialogue)
	actor=host.label(faces,"",89,501,469,42,28,host.GOLD,true)
	words=host.label(faces,"",89,555,834,98,25,host.PAPER)
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	words.add_theme_constant_override("line_spacing",6)
	back=margin_button(dialogue,"返回汛报" if review else "返回选关",809,494,113,go_back)
	skip=margin_button(dialogue,"回到布防" if review else "直接布防",945,494,113,depart)
	show_picture=margin_button(self,"看整幅画",1081,494,112,toggle_picture)
	turn=host.button(dialogue,"继续",974,550,211,54,advance,true,22)
	prior=margin_button(dialogue,"上一句",962,626,105,previous)
	auto_read=margin_button(dialogue,"连读",1081,626,104,toggle_auto)
	if id=="reed_mail": make_tags()
	display(0)
	turn.grab_focus()

func margin_button(parent:Control,caption:String,x:int,y:int,w:int,action:Callable) -> Button:
	var tab:Button=host.button(parent,caption,x,y,w,37,action,false,17)
	var edge:=StyleBoxFlat.new()
	edge.bg_color=Color("#172b29a6")
	edge.border_color=Color("#cdb27c")
	edge.border_width_bottom=1
	tab.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	tab.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	for key in ["hover","pressed","focus"]:
		tab.add_theme_stylebox_override(key,edge)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		tab.add_theme_color_override(key,host.PAPER)
	tab.add_theme_color_override("font_disabled_color",Color("#a79f8b"))
	tab.add_theme_color_override("font_outline_color",Color("#192222c9"))
	tab.add_theme_constant_override("outline_size",3)
	return tab

func make_tags() -> void:
	choices=host.layer(dialogue)
	choices.name="Seals"
	host.label(choices,"布防时先看",91,622,119,40,18,host.GOLD)
	var group:=ButtonGroup.new()
	for n in Mail.MARKS.size():
		var tab:Button=host.button(choices,Mail.MARKS[n],214+n*186,619,170,42,select_tag.bind(n),false,20)
		tab.name="Seal%d"%n
		tab.toggle_mode=true
		tab.button_group=group
		tab.alignment=HORIZONTAL_ALIGNMENT_CENTER
		tab.tooltip_text=Mail.BOXES[n].cover+"。入城图后先看这只箱的封签。"
		tab.accessibility_description=tab.tooltip_text
		var mark:=MailSlip.Mark.new()
		tab.add_child(mark)
		mark.id=n
		mark.position=Vector2(5,4)
		mark.size=Vector2(36,34)
		mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tabs.append(tab)
	choices.hide()

func display(which:int) -> void:
	index=which
	pending=-1
	age=0.0
	glyph_wait=.06
	still_time=0.0
	signed_age=-1.0
	actor.text=lines[index][0]
	words.text=lines[index][1]
	words.visible_characters=words.text.length() if host.reading_rate==Pace.WHOLE_LINE else 1
	faces.modulate.a=.44
	prior.disabled=index==0
	var last:=index==lines.size()-1
	turn.text=("回到布防" if from_field else "去城图布防") if last else "继续"
	auto_read.visible=not last
	if last: automatic=false
	auto_read.text="停下连读" if automatic else "连读"
	if choices:
		choices.hide()
		# Leave room for the three seals before the last line starts to appear.
		actor.position.y=491 if last else 501
		words.position.y=537 if last else 555
		words.size.y=77 if last else 98

func ready_to_read() -> bool:
	return not show_whole and pending<0 and age>=.2 and not is_instance_valid(host.page_turn)

func advance() -> void:
	if not ready_to_read(): return
	if words.visible_characters<words.text.length():
		words.visible_characters=words.text.length()
		begin_tags()
	elif index+1<lines.size(): change_line(index+1)
	elif not choices or signed_age>=.24: depart()

func previous() -> void:
	if index>0 and ready_to_read():
		automatic=false
		change_line(index-1)

func change_line(which:int) -> void:
	pending=which
	fading=.13
	if choices: choices.hide()

func begin_tags() -> void:
	if not choices or index!=lines.size()-1 or signed_age>=0.0 or age<.2: return
	signed_age=0
	choices.modulate.a=0.0
	choices.show()
	for tab in tabs: tab.disabled=true

func select_tag(n:int) -> void:
	if not choices.visible or signed_age<.24 or show_whole: return
	picked=n
	for i in tabs.size(): tabs[i].set_pressed_no_signal(i==n)

func toggle_auto() -> void:
	if show_whole or index==lines.size()-1 or is_instance_valid(host.page_turn): return
	automatic=not automatic
	still_time=0
	auto_read.text="停下连读" if automatic else "连读"
	turn.grab_focus()

func toggle_picture() -> void:
	if is_instance_valid(host.page_turn): return
	show_whole=not show_whole
	furniture.visible=not show_whole
	show_picture.text="回到对白" if show_whole else "看整幅画"
	show_picture.position.y=650 if show_whole else 494
	if show_whole: show_picture.grab_focus()
	else: turn.grab_focus()

func go_back() -> void:
	if is_instance_valid(host.page_turn): return
	if show_whole: toggle_picture()
	else: host.close_departure(id,from_field)

func depart() -> void:
	if show_whole or is_instance_valid(host.page_turn): return
	host.finish_departure(id,from_field,picked)

func _process(dt:float) -> void:
	if show_whole or not is_instance_valid(host) or is_instance_valid(host.page_turn): return
	if pending>=0:
		fading=maxf(0,fading-dt)
		faces.modulate.a=fading/.13
		if fading<=0: display(pending)
		return
	age+=dt
	faces.modulate.a=lerpf(.44,1.0,smoothstep(0,.2,age))
	if words.visible_characters<words.text.length():
		glyph_wait=Pace.tick(words,glyph_wait,dt,host.reading_rate)
		return
	begin_tags()
	if signed_age>=0 and signed_age<.25:
		signed_age=minf(.25,signed_age+dt)
		choices.modulate.a=smoothstep(0,.24,signed_age)
		if signed_age>=.24:
			for tab in tabs: tab.disabled=false
	if automatic and index+1<lines.size():
		still_time+=dt
		if still_time>=maxf(2.2,float(words.text.length())*.09): change_line(index+1)
