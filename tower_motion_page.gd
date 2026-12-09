extends Control

const Defense=preload("res://defense.gd")
const Arsenal=preload("res://arsenal.gd")
const REST_AXIS=preload("res://workshop_art.gd").REST_AXIS
const RELEASE:=.34
const END:=1.7
const DETAILS:=[
	"火苗从灯盘里蹿起，黄铜照盘接住这一晃的亮。换上双芯，右边又亮起一簇。",
	"红绳下的木槌贴着钟沿。看铜钟下摆，一声过去，它还在梁下轻轻晃。",
	"看柜台上摊开的簿子。纸从右边揭起来，过了书脊，才在左边落平。",
	"听到鼓响，槌头正在鼓面上。它弹回鼓架，旁边系红布的备用槌还留在原处。",
	"靛布上停着一枚木梭。出梭时露出下面的经线，下一枚才送回布口。",
	"铜叉先接到一道白光，沿桅绕下。看右侧突出的两只瓷件，它们先后亮起来。",
	"看叶尖。出风那一下转得急，风送出去，叶子又渐渐慢下来。",
	"看营门两侧，守卒提盾分开。布在弯道时，后方的灯和飞梭能趁他们拦路继续攻击。",
]

# Only the shared drawing routine runs on this plate. The live field stays
# under the paused page and this illustration has no input or simulation.
class Plate extends Defense:
	const GUARD_ART=preload("res://art/field/ward_guard.png")
	var model:={"kind":0,"level":2}
	var age:=END
	var preparation:=Vector3.ZERO

	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		soft_ink_edges=false
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		set_process(false)
		set_process_unhandled_input(false)

	func _draw() -> void:
		draw_tower_body(Vector2.ZERO,model,age,REST_AXIS,preparation)
		if model.kind==7:
			var count:=3 if model.get("alternate",false) else 2
			var size:=GUARD_ART.get_size()*minf(15.0/GUARD_ART.get_width(),23.0/GUARD_ART.get_height())
			for i in count:
				var spread:=lerpf(0.0,22.0,smoothstep(.05,1.18,elapsed))
				var foot:=Vector2(lerpf(-spread,spread,i/float(count-1)),7+2*(i%2))
				draw_texture_rect(GUARD_ART,Rect2(foot-Vector2(size.x*.5,size.y),size),false)

var host
var table:Control
var opener:Button
var plate:Plate
var title:Label
var form_description:Label
var movement:Label
var hold:Button
var slow:Button
var choices:Array[Button]=[]
var forms:Array[Button]=[]
var clock:=0.0
var playing:=false

func setup(game,summary:Control,entry:Button) -> void:
	host=game
	table=summary
	opener=entry
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()
	set_process(false)

func open() -> void:
	table.hide()
	show()
	var kind:=0
	var form:=0
	var field=host.board
	if not is_instance_valid(plate):
		_make_page()
		if field.selected>=0 and not field.towers[field.selected].is_empty():
			kind=field.towers[field.selected].kind
			form=Arsenal.form_index(field.towers[field.selected])
	else:
		kind=plate.model.kind
		form=Arsenal.form_index(plate.model)
	show_form(kind,form)
	choices[kind].grab_focus()

func close() -> void:
	playing=false
	set_process(false)
	hide()
	table.show()
	opener.grab_focus()

func _make_page() -> void:
	var tower_group:=ButtonGroup.new()
	for i in Arsenal.NAMES.size():
		var pick:Button=host.button(self,Arsenal.NAMES[i],230,231+i*40,141,37,show_form.bind(i,0),false,19)
		pick.toggle_mode=true
		pick.button_group=tower_group
		choices.append(pick)
	host.folio(self,389,237,338,306,"dialogue")
	plate=Plate.new()
	plate.name="TowerPlate"
	add_child(plate)
	plate.position=Vector2(559,500)
	plate.scale=Vector2.ONE*4.4
	title=host.label(self,"",749,237,294,52,36,host.INK,true)
	var form_group:=ButtonGroup.new()
	for i in 2:
		var pick:Button=host.button(self,"",751+i*148,307,140,41,
			func(): show_form(plate.model.kind,i),false,19)
		pick.toggle_mode=true
		pick.button_group=form_group
		forms.append(pick)
	form_description=host.label(self,"",751,358,286,67,20,host.INK)
	host.panel(self,751,438,287,1,host.Folio.RULE)
	movement=host.label(self,"",751,451,286,90,20,host.MUTED)
	host.button(self,"返回塔式",230,567,145,49,close,false,21)
	slow=host.button(self,"慢放",393,567,106,49,_set_speed,false,19)
	slow.tooltip_text="放慢到原速的四成，便于看清起落"
	slow.toggle_mode=true
	slow.set_pressed_no_signal(true)
	hold=host.button(self,"停一停",513,567,138,49,_pause,false,19)
	host.button(self,"再演一次",666,567,165,49,replay,true,21)

func show_form(kind:int,form:int) -> void:
	plate.model={"kind":kind,"level":2,"split":kind==0 and form==1,"alternate":kind!=0 and form==1}
	choices[kind].set_pressed_no_signal(true)
	title.text=Arsenal.NAMES[kind]
	for i in 2:
		forms[i].text=Arsenal.FORM_NAMES[kind][i]
		forms[i].set_pressed_no_signal(form==i)
	form_description.text=Arsenal.FORM_HELP[kind][form]
	movement.text=DETAILS[kind]
	replay()

func replay() -> void:
	clock=0.0
	playing=true
	hold.text="停一停"
	hold.disabled=false
	set_process(true)
	_paint()

func _pause() -> void:
	playing=not playing
	hold.text="停一停" if playing else "接着看"
	set_process(playing)

func _set_speed() -> void:
	if clock>=END: replay()

func _process(delta:float) -> void:
	if not playing or not is_visible_in_tree(): return
	clock=minf(END,clock+delta*(.42 if slow.button_pressed else 1.0))
	_paint()
	if clock>=END:
		playing=false
		hold.text="演毕"
		hold.disabled=true
		set_process(false)

func _paint() -> void:
	plate.elapsed=clock
	plate.age=clock-RELEASE if clock>=RELEASE else END
	plate.preparation=Vector3(REST_AXIS.x,REST_AXIS.y,smoothstep(.04,RELEASE,clock)) if clock<RELEASE else Vector3.ZERO
	plate.queue_redraw()
