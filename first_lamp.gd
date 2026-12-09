extends Control

const BASIN:=preload("res://art/river_oil_lamp.png")
const HANDOFF:=preload("res://art/river_lamp_handoff.png")
const CROSSING:=preload("res://art/gangplank_wide.png")
const TAPER:=preload("res://art/quay_taper_hand.png")
const BASIN_FRAME:=Rect2(0,-90,1280,853.333)
const HAND_FRAME:=Rect2(0,-25,1280,853.333)
const QUAY_FRAME:=Rect2(0,-71,1280,853.333)
const WICK:=Vector2(1102,232)
const HAND_LIGHT:=Vector2(.627,.566)
enum Stage { READY, LIGHTING, LIT, PASSING, RECEIVED }

const FIRST_LAMP_LINES := {
	"invitation_homes": ["船娘阿缨","“我替你挡着风。把火折凑到碗嘴那截棉芯底下。你听，那孩子正问他婆婆，红绳是不是也能点着呢。”"],
	"invitation_books": ["船娘阿缨","“我先腾一只手托箱。你把火折凑到碗嘴那截棉芯底下。老周正低头找脚边那块滑板，咱给他照一照。”"],
	"lighting": ["阿砚","我掩住河风，把火折送到棉线底下。湿芯先冒出一缕烟，靠着碗沿的那一点才慢慢红起来。"],
	"lit": ["阿砚","盏沿的缺口被火光照亮，阿缨伸过来的手指恰好落在缺口旁。我把碗转了半圈，好让她托住光滑的那一边。"],
	"passing": ["船娘阿缨","“递给我。嗯，手稳着呢。”"],
	"received_homes": ["阿砚","阿缨把灯放低，小杏这才迈上跳板。板头轻轻一沉，她系在上面的红结就晃了晃。往前看，渡桥道的弯里还黑着。我摊开城图，得先去桥头给她接一盏灯。"],
	"received_books": ["阿砚","阿缨俯身举灯。周叔看清脚下那块湿木板，把箱子抬正了。再往前是桑陌，拐弯处看不清路。我摊开城图，得赶在箱子到桥头前把灯接上。"],
}

var host
var stage:=Stage.READY
var age:=0.0
var time:=0.0
var action:Button
var hotspot:Button
var hint:Label
var speaker:Label
var words:Label
var glow:GradientTexture2D
var dialogue_in:=1.0
var narrated_handoff:=false
var current_line:=""
var caption_age:=0.0
var manual_after:=0.0

func setup(game) -> void:
	host=game
	narrated_handoff=host.progress.get("contract_edition",0)==1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0,.18,.52,1])
	gradient.colors=PackedColorArray([Color("#ffd68b8a"),Color("#ffbc5e57"),Color("#efa03a24"),Color("#fbbb6600")])
	glow=GradientTexture2D.new()
	glow.width=128
	glow.height=128
	glow.gradient=gradient
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1,.5)
	var location:Label=host.label(self,"第一更　／　上河埠头",56,24,550,35,20,Color("#eadfc7"))
	var caption:Label=host.label(self,"渡头借火",52,56,450,70,45,Color("#fff0d1"),true)
	for line:Label in [location,caption]:
		line.add_theme_color_override("font_shadow_color",Color("#141d1bed"))
		line.add_theme_constant_override("shadow_offset_x",1)
		line.add_theme_constant_override("shadow_offset_y",2)
	host.button(self,"暂停",1104,34,126,40,host.pause_menu,false,18)
	host.folio(self,42,525,1196,168,"dialogue")
	speaker=host.label(self,"",109,538,780,40,25,Color("#eaca91"),true)
	words=host.label(self,"",106,584,794,94,23,Color("#f5edda"))
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	words.add_theme_constant_override("line_spacing",5)
	action=host.button(self,"点着灯芯",946,583,226,58,act,true,23)
	action.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
	hint=host.label(self,"",912,646,293,28,16,Color("#e1d5ba"))
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hotspot=Button.new()
	add_child(hotspot)
	hotspot.flat=true
	hotspot.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
	hotspot.focus_mode=Control.FOCUS_NONE
	hotspot.position=WICK-Vector2(52,47)
	hotspot.size=Vector2(104,94)
	hotspot.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	hotspot.tooltip_text="把火折凑近灯芯"
	for state in ["normal","hover","pressed","focus"]: hotspot.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hotspot.pressed.connect(act)
	var invitation:String="invitation_"+host.route
	var bookmark=host.progress.get("lamp_line","")
	var first:String=bookmark if bookmark is String and bookmark in ["lighting","lit","passing","received_"+host.route] else invitation
	show_line(first)

func show_line(key:String) -> void:
	if key==current_line: return
	current_line=key
	caption_age=0
	if stage!=Stage.RECEIVED: age=0
	dialogue_in=0
	var entry:Array=FIRST_LAMP_LINES[key]
	speaker.text=entry[0]
	words.text=entry[1]
	match key:
		"lighting":
			stage=Stage.LIGHTING
			set_action("正在点火","火折挨着棉芯。",false)
		"lit":
			stage=Stage.LIT
			set_action("把灯递给阿缨","阿砚转过灯盏，等她伸手。")
		"passing":
			stage=Stage.PASSING
			set_action("正在递灯","阿缨伸手托住盏底。",false)
		"received_homes","received_books":
			stage=Stage.RECEIVED
			var next:String="回到书案" if host.replaying_prologue else "跟她去桥头"
			var rest:String="阿缨站稳，便合上这一页。" if host.replaying_prologue else "阿缨站稳，便随她动身。"
			set_action(next,rest if narrated_handoff else "")
		_:
			stage=Stage.READY
			set_action("点着灯芯","稍候点火，也可轻点灯芯。" if narrated_handoff else "也可点画面中的灯芯。")
	hotspot.visible=stage==Stage.READY
	if stage in [Stage.LIT,Stage.RECEIVED]: manual_after=time+.30
	if stage!=Stage.READY and str(host.progress.get("lamp_line",""))!=key:
		host.progress.lamp_line=key
		host.write_progress()

func set_action(caption:String,note:String,available:=true) -> void:
	action.text=caption
	action.tooltip_text=note
	hint.text=note
	action.disabled=not available
	if available: action.grab_focus()

func _input(event:InputEvent) -> void:
	if is_instance_valid(host.overlay) or is_instance_valid(host.page_turn): return
	if event is InputEventKey and event.echo and event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
		if action.get_global_rect().has_point(event.position) or (hotspot.visible and hotspot.get_global_rect().has_point(event.position)):
			get_viewport().set_input_as_handled()

func act() -> void:
	if time<manual_after or is_instance_valid(host.overlay) or is_instance_valid(host.page_turn): return
	advance()

func advance() -> void:
	match stage:
		Stage.READY:
			show_line("lighting")
		Stage.LIT:
			show_line("lit" if current_line=="lighting" else "passing")
		Stage.RECEIVED:
			if current_line=="passing":
				show_line("received_"+host.route)
			else:
				host.finish_first_lamp()
	queue_redraw()

func line_finished() -> bool:
	var seconds_per_character:float=[.22,.17,.13,.17][host.reading_rate]
	return caption_age>=maxf(2.2,.7+words.text.length()*seconds_per_character)

func _process(delta:float) -> void:
	time+=delta
	age+=delta
	caption_age+=delta
	dialogue_in=minf(1,dialogue_in+delta*5)
	words.modulate.a=.25+.75*smoothstep(0,1,dialogue_in)
	if stage==Stage.LIGHTING and age-delta<.34 and age>=.34:
		host.music.play("wick")
	if stage==Stage.PASSING and age-delta<.48 and age>=.48:
		host.music.play("ceramic")
	if stage==Stage.LIGHTING and age>=1.05:
		stage=Stage.LIT
		age=0
		set_action("看一眼盏沿","停一停，阿砚会接着讲。")
	elif stage==Stage.PASSING and age>=.78:
		stage=Stage.RECEIVED
		age=0
		set_action("望向跳板","停一停，阿缨会放低灯。")
	elif stage in [Stage.LIT,Stage.RECEIVED,Stage.READY] and (narrated_handoff or stage==Stage.LIT or current_line=="passing") and line_finished():
		advance()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(BASIN,BASIN_FRAME,false)
	if not glow: return
	var flame_power:=smoothstep(.34,.89,age) if stage==Stage.LIGHTING else (1.0 if stage>=Stage.LIT else 0.0)
	if flame_power>0:
		paint_flame(WICK,flame_power)
	if stage<=Stage.LIGHTING:
		var approach:=smoothstep(0,.42,age) if stage==Stage.LIGHTING else 0.0
		var withdraw:=smoothstep(.61,.99,age) if stage==Stage.LIGHTING else 0.0
		var tip:=WICK+Vector2(30,25+sin(time*2.8)*1.4)*(1.0-approach)+Vector2(198,74)*withdraw
		var tilt:=lerpf(.37,.27,approach)+withdraw*.14
		# Pivot about the painted ember, so the paper touches the cotton exactly.
		var hand_size:=Vector2(277,138.5)
		draw_set_transform(tip,tilt,Vector2.ONE)
		draw_texture_rect(TAPER,Rect2(-hand_size*Vector2(.018,.269),hand_size),false,Color("#cfd5d7"))
		if flame_power>0 and withdraw<.7:
			draw_texture_rect(glow,Rect2(22,-19,78,56),false,Color(1,.74,.46,.55*flame_power))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		draw_texture_rect(glow,Rect2(tip-Vector2(12,12),Vector2(24,24)),false)
		paint_smoke(tip,(1.0-withdraw)*.60)
		if stage==Stage.LIGHTING and age>.34 and age<.66:
			var spark_power:=sin(PI*(age-.34)/.32)
			draw_circle(WICK,1.8+1.2*spark_power,Color(1,.59,.28,spark_power),true,-1,true)
	if stage>=Stage.PASSING:
		var hands:=smoothstep(0,.76,age) if stage==Stage.PASSING else 1.0
		var hand_view:=handoff_frame()
		draw_texture_rect(HANDOFF,hand_view,false,Color(1,1,1,hands))
		var hand_flame:=hand_view.position+hand_view.size*HAND_LIGHT
		var pulse:=.65+.18*sin(time*7.1)+.11*sin(time*11.7)
		draw_texture_rect(glow,Rect2(hand_flame-Vector2(45,47),Vector2(90,94)),false,Color(1,.83,.61,hands*pulse))
		if stage==Stage.RECEIVED and current_line!="passing":
			var across:=smoothstep(1.05,2.7,caption_age)
			var view:=crossing_frame()
			draw_texture_rect(CROSSING,view,false,Color(1,1,1,across))
			var candle:=view.position+view.size*Vector2(.430,.480)
			var r:=12+sin(time*5.2)*1.2
			draw_texture_rect(glow,Rect2(candle-Vector2.ONE*r,Vector2.ONE*2*r),false,Color(1,1,1,across*.63))
	# The top edge is a photographic wash, leaving lettering readable over either shore.
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1280,0),Vector2(1280,157),Vector2(0,157)]),
		PackedColorArray([Color("#101e21a9"),Color("#101e216f"),Color("#101e2100"),Color("#101e2100")]))

func handoff_frame() -> Rect2:
	var elapsed:=age if stage==Stage.PASSING else .78+age
	var rock:=sin(elapsed*6.3)*exp(-elapsed*2.7)
	var view:=HAND_FRAME.grow(4)
	view.position+=Vector2(3.2,-2.8)*rock
	return view

func crossing_frame() -> Rect2:
	var zoom:=1.0-smoothstep(1.05,5.5,caption_age)
	return QUAY_FRAME.grow_individual(12*zoom,8*zoom,12*zoom,8*zoom)

func transition_wick() -> Vector2:
	var frame_size:=Vector2(1280,720)
	if stage<Stage.PASSING: return WICK/frame_size
	var hand_view:=handoff_frame()
	var light:=hand_view.position+hand_view.size*HAND_LIGHT
	if stage==Stage.PASSING: return WICK.lerp(light,smoothstep(0,.76,age))/frame_size
	if current_line=="passing": return light/frame_size
	var view:=crossing_frame()
	var distant:=view.position+view.size*Vector2(.430,.480)
	return light.lerp(distant,smoothstep(1.05,2.7,caption_age))/frame_size

func paint_smoke(tip:Vector2,strength:float) -> void:
	var curl:=PackedVector2Array()
	var haze:=PackedColorArray()
	for i in 15:
		var rise:=i/14.0
		var drift:=(sin(rise*5-time*2.1)*3.7+rise*11)*rise
		curl.append(tip+Vector2(drift,-37*rise))
		haze.append(Color(.88,.82,.70,.48*(1-rise)*strength))
	draw_polyline_colors(curl,haze,1.3,true)

func paint_flame(base:Vector2,power:float) -> void:
	if power<.04: return
	var sway:=sin(time*5.7)*2.1+sin(time*9.1)*.7
	var height:=29.0+sin(time*6.4)*2
	var light_size:=Vector2(155,129)*power*(.98+.025*sin(time*6.4))
	draw_texture_rect(glow,Rect2(base-light_size,light_size*2),false)
	draw_set_transform(base,0,Vector2.ONE*power)
	draw_colored_polygon(PackedVector2Array([Vector2(0,.4),Vector2(-3,-1),Vector2(-5,-4),Vector2(-5.6,-9),
		Vector2(-4.5,-height*.47),Vector2(-1.5+sway*.5,-height*.72),Vector2(sway,-height),
		Vector2(sway+1.5,-height*.7),Vector2(3.8,-height*.47),Vector2(5.1,-7),Vector2(4.2,-3),Vector2(2,-1)]),Color("#ffc26b"))
	draw_colored_polygon(PackedVector2Array([Vector2(-2.5,-1.5),Vector2(-3.1,-5),Vector2(-1.9,-9.2),
		Vector2(sway*.35,-height*.65),Vector2(.7,-height*.39),Vector2(2.8,-6.1),Vector2(2.5,-2)]),Color("#ffefbb"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var reflection:=base+Vector2(-50,28)
	draw_set_transform(reflection,-.36,Vector2.ONE)
	draw_texture_rect(glow,Rect2(-64,-11,128,22),false,Color(1,.83,.46,.62*power))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
