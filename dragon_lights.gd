extends Control

signal completed

# These lines are original simplified models of the four written characters.
# One line in each character is left to the player's nine-section team.
const SIGNS := ["天","下","太","平"]
const DIRECTIONS := ["横向排开","纵向排开","斜向排开"]
const MISSING := [0,1,3,4]
const ANSWERS := [0,1,2,1]
const STROKES := [
	[[Vector2(25,29),Vector2(76,29)], [Vector2(13,46),Vector2(87,46)],
	 [Vector2(52,28),Vector2(49,47),Vector2(43,62),Vector2(32,77),Vector2(15,88)],
	 [Vector2(50,49),Vector2(60,64),Vector2(74,78),Vector2(88,86)]],
	[[Vector2(13,25),Vector2(90,25)], [Vector2(48,25),Vector2(48,90)],
	 [Vector2(57,43),Vector2(67,50),Vector2(77,59)]],
	[[Vector2(14,43),Vector2(88,43)], [Vector2(53,15),Vector2(50,43),Vector2(44,61),Vector2(32,77),Vector2(15,88)],
	 [Vector2(51,44),Vector2(61,61),Vector2(73,76),Vector2(89,87)],
	 [Vector2(48,73),Vector2(59,84)]],
	[[Vector2(18,22),Vector2(84,22)], [Vector2(27,33),Vector2(36,46)],
	 [Vector2(76,33),Vector2(66,46)], [Vector2(11,58),Vector2(90,58)],
	 [Vector2(51,23),Vector2(51,91)]]
]
const FLOOR_TALK := [
	"领灯人把竹柄递到你手里：“看见粉线两头的金点了吗？你说往哪儿排，我把龙头领过去。”",
	"小满在街边踮脚：“天底下的‘下’，中间还空着呢。叔，把龙尾递过来，我替你扶稳！”",
	"最矮的灯从大灯身后探出来。小满拿指头比了比：“‘太’字底下，还差我这么大的一点。”",
	"领灯人回了头：“看‘平’字的两半。等咱们从中间穿过去，最后提灯的人也站得进来。”",
]
const REPLIES := [
	"龙头先到了，后面的七节陆续停稳。小满蹲下去，给最末那节灯挪开脚边的小石子。",
	"队尾往街心收了两步。“下！”小满是第一个认出来的。楼上纳凉的人也跟着念了一声。",
	"小小的一点落进去了。小满伸手指给领灯人看，说这回在楼上也不会把“太”认成“大”。",
	"领灯人放下竹柄，没急着领掌声，先朝队尾望。小满在那头举起灯：“到了，我也到了！”",
]
const RETRY := [
	"领灯人停下脚：“先别跑。把上边两个金点连起来，再看龙头和龙尾该往哪儿站。”",
	"小满蹲下来，用竹柄描了一次：“‘下’字这一笔，得从顶上一直走到我脚边。”",
	"龙头遮住了“大”字。小满让出一步：“只缺底下那一点，往右下方看。”",
	"队尾还在字外。领灯人指给你看：“从上边的横笔正中穿过去，把最后那节也带进去。”",
]
const BACK := Color("#172f32")
const FLOOR := Color("#243f42")
const CHALK := Color("#83a29a")
const GOLD := Color("#f2cf89")
const PAPER := Color("#f1e5cb")
const FAINT := Color("#9db1a6")
const SILK := [Color("#d88655"),Color("#e7b656"),Color("#7cb8bd"),Color("#93ba91")]
const STAGE_ORIGIN := Vector2(88,184)
const GLYPH_STEP := 287.0
const SCALE_FACTOR := 2.45

var host
var step := 0
var settled := 0
var flight := 0.0
var wrong := -1
var wrong_left := 0.0
var elapsed := 0.0
var redraw_due := 0.0
var title_line:Label
var hint:Label
var stage_note:Label
var silk_motion:=ShaderMaterial.new()
var progress_line:Label
var choices:Array[Button] = []
var replay:Button
var leave:Button

func setup(game) -> void:
	host=game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var rehearsal:=TextureRect.new()
	rehearsal.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rehearsal.texture=preload("res://art/dragon_rehearsal.png")
	rehearsal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rehearsal.position=Vector2(550,3)
	rehearsal.size=Vector2(506,166)
	rehearsal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	silk_motion.shader=preload("res://lantern_silk.gdshader")
	rehearsal.material=silk_motion
	add_child(rehearsal)
	host.label(self,"今日宁村　／　七月十五灯场",51,19,620,31,18,host.GOLD)
	host.label(self,"拼字龙灯",48,49,485,68,50,host.PAPER,true)
	stage_note=host.label(self,"",49,108,502,60,18,host.PAPER)
	leave=host.button(self,"离开灯场",1083,44,143,43,host.leave_lights,false,19)
	progress_line=host.label(self,"",884,111,340,45,20,host.GOLD)
	progress_line.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	host.folio(self,36,484,1208,203,"dialogue")
	title_line=host.label(self,"",88,502,1100,47,29,host.GOLD,true)
	hint=host.label(self,"",89,553,1090,52,21,host.PAPER)
	for i in DIRECTIONS.size():
		var b:Button=host.button(self,DIRECTIONS[i],87+i*182,622,166,51,_choose.bind(i),false,22)
		b.tooltip_text="数字键 %d"%(i+1)
		choices.append(b)
	replay=host.button(self,"再排一遍",1047,632,171,43,_reset,false,19)
	host.label(self,"也可按 1、2、3 选方向",626,626,370,48,17,host.GOLD)
	_reset()

func _reset() -> void:
	step=0
	settled=0
	flight=0.0
	wrong=-1
	wrong_left=0.0
	elapsed=0.0
	for b in choices:
		b.show()
		b.disabled=false
	replay.show()
	if host.screen=="report" or host.screen=="ending":
		stage_note.text="翻过那张画着小脚的纸，到了今日宁村。十字街口，扎红头绳的小满正守着一节龙尾。"
	else:
		stage_note.text="今日宁村的十字街口，队伍正在为汤和节排灯。小满站在队尾，手里那一节龙尾还没人接。"
	_show_instruction()
	choices[0].grab_focus()
	queue_redraw()

func _show_instruction() -> void:
	progress_line.text="入阵　%d / 4"%(step+1)
	title_line.text="给「%s」补一笔"%SIGNS[step]
	hint.text=FLOOR_TALK[step]

func _choose(direction:int) -> void:
	if step>=SIGNS.size() or flight>0: return
	if direction!=ANSWERS[step]:
		wrong=direction
		wrong_left=0.9
		title_line.text="灯尾偏出了粉线"
		hint.text=RETRY[step]
		queue_redraw()
		return
	wrong=-1
	wrong_left=0.0
	flight=0.85
	title_line.text="「%s」的灯到位了"%SIGNS[step]
	hint.text=REPLIES[step]
	host.music.play("page")
	for b in choices: b.disabled=true
	queue_redraw()

func _process(delta:float) -> void:
	if not is_instance_valid(host) or not is_visible_in_tree(): return
	elapsed+=delta
	silk_motion.set_shader_parameter("beat",elapsed)
	if wrong_left>0:
		wrong_left=maxf(0.0,wrong_left-delta)
		if wrong_left==0: wrong=-1
	if flight>0:
		flight=maxf(0.0,flight-delta)
		if flight==0:
			settled+=1
			step+=1
			if step==SIGNS.size():
				progress_line.text="四字成阵"
				title_line.text="天下太平"
				stage_note.text="街口静了一瞬，四面屋檐底下的人从第一个字念到最后一个。队尾的小满念得最大声。"
				hint.text=REPLIES.back()
				for b in choices: b.hide()
				leave.grab_focus()
				host.music.play("win")
				completed.emit()
			else:
				stage_note.text=REPLIES[step-1]
				_show_instruction()
				for b in choices: b.disabled=false
				choices[0].grab_focus()
	redraw_due+=delta
	if redraw_due>=0.045:
		redraw_due=0.0
		queue_redraw()

func _unhandled_key_input(event:InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	var keys:=[KEY_1,KEY_2,KEY_3,KEY_KP_1,KEY_KP_2,KEY_KP_3]
	var i:=keys.find(event.keycode)
	if i>=0 and step<SIGNS.size():
		_choose(i%3)
		get_viewport().set_input_as_handled()

func _point_on(points:PackedVector2Array, fraction:float) -> Vector2:
	var total:=0.0
	for i in range(1,points.size()): total+=points[i-1].distance_to(points[i])
	var remaining:=clampf(fraction,0,1)*total
	for i in range(1,points.size()):
		var span:=points[i-1].distance_to(points[i])
		if remaining<=span: return points[i-1].lerp(points[i],remaining/span)
		remaining-=span
	return points[-1]

func _lamp(at:Vector2, angle:float, section:int, silk:Color, scale_factor:float) -> void:
	draw_set_transform(at,angle,Vector2.ONE*scale_factor)
	if section==0:
		# Horn, open jaw, and long whisker identify the independently carried head.
		draw_colored_polygon(PackedVector2Array([Vector2(-5,-3),Vector2(0,-5),Vector2(6,-2),Vector2(10,0),Vector2(7,3),Vector2(0,2),Vector2(-4,5)]),silk)
		draw_polyline(PackedVector2Array([Vector2(-1,-3),Vector2(-5,-8),Vector2(-8,-9)]),GOLD,1.7,true)
		draw_polyline(PackedVector2Array([Vector2(7,1),Vector2(13,2),Vector2(16,0)]),GOLD,1.0,true)
		draw_circle(Vector2(2,-2),1.5,PAPER)
	elif section==8:
		draw_colored_polygon(PackedVector2Array([Vector2(4,-3),Vector2(4,3),Vector2(-3,2),Vector2(-10,-3),Vector2(-5,-1)]),silk)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-4,0),Vector2(-2,-3.5),Vector2(2,-3.5),Vector2(4,0),Vector2(2,3.5),Vector2(-2,3.5)]),silk)
		draw_line(Vector2(-1,-2),Vector2(1,1),GOLD,1.3,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw_glyph(index:int) -> void:
	var offset:=STAGE_ORIGIN+Vector2(GLYPH_STEP*index,0)
	var done:=index<settled
	var current:=index==step
	var silk:Color=SILK[index]
	for j in STROKES[index].size():
		var points:=PackedVector2Array()
		for point:Vector2 in STROKES[index][j]:
			points.append(offset+point*SCALE_FACTOR)
		var gap:bool=current and j==MISSING[index]
		var visible_ink:Color=silk.darkened(0.18) if done else (CHALK if current else Color("#4d6868"))
		if gap:
			for k in 13:
				var pos:=_point_on(points,k/12.0)
				draw_circle(pos,2.3+0.5*sin(elapsed*3.0+k*0.3),GOLD)
		else:
			draw_polyline(points,visible_ink,4.0 if done else 2.0,true)
		if done or (gap and flight>0):
			if gap:
				draw_polyline(points,Color(silk,0.45*(1.0-flight/0.85)),3.0,true)
			var span:=points[0].distance_to(points[-1])
			var lamp_scale:=clampf(span/95.0,0.35,0.92)
			for k in 9:
				var fraction:=1.0-k/8.0
				var target:=_point_on(points,fraction)
				var local_angle:=(_point_on(points,minf(1,fraction+0.02))-_point_on(points,maxf(0,fraction-0.02))).angle()
				var loc:=target
				if gap:
					var advance:=smoothstep(0.0,1.0,1.0-flight/0.85)
					loc=(offset+Vector2(48+k*16,252+sin(k)*5)).lerp(target,advance)
				draw_circle(loc,6.4*lamp_scale,Color(silk,0.12+0.04*sin(elapsed*2.0+k)))
				_lamp(loc,local_angle,k,silk,lamp_scale)
		elif current and not gap:
			for k in 8: draw_circle(_point_on(points,k/7.0),2.6,CHALK)
	if current and wrong>=0:
		var middle:=_point_on(_target_points(index),0.5)
		var axis:Vector2=[Vector2.RIGHT,Vector2.DOWN,Vector2(0.7,0.7)][wrong]
		for k in 9:
			var loc:=middle+axis*(k-4)*9.0
			_lamp(loc,axis.angle(),8-k,Color("#d58068"),0.76)

func _target_points(index:int) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for p:Vector2 in STROKES[index][MISSING[index]]:
		points.append(STAGE_ORIGIN+Vector2(GLYPH_STEP*index,0)+p*SCALE_FACTOR)
	return points

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),BACK)
	draw_rect(Rect2(45,173,1190,309),FLOOR)
	draw_rect(Rect2(45,173,1190,309),Color("#738178"),false,1)
	for i in 4:
		var start:=STAGE_ORIGIN+Vector2(i*GLYPH_STEP,0)
		if i>0: draw_line(start+Vector2(-23,22),start+Vector2(-23,262),Color("#455f5e"),1)
		if i==step: draw_line(start+Vector2(23,264),start+Vector2(223,264),GOLD,2)
		_draw_glyph(i)
	draw_line(Vector2(60,607),Vector2(1220,607),Color("#64716a"),1)
