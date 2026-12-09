extends Control

const Letters := preload("res://reed_letters.gd")
const Chest := preload("res://reed_chest_art.gd")
const REGISTER := preload("res://art/register_open.webp")
const DRAWING := preload("res://art/reed_shoe_sketch.png")
const WINTER_WINDOW := preload("res://art/reed_winter_window.webp")
const STATUS := {"queued":"在埠等候","traveling":"还在途中","arrived":"已签收","scattered":"途中走散"}
const COVER_NOTES := {
	"queued":"城门落闩时，抬箱人还没领走这只箱子。点交簿上只抄了封皮。",
	"traveling":"收更的钟声响时，这只箱子还在芦汊路上。收讫一栏空着，等人回话。",
	"scattered":"这只箱子在渡路上走散了。阿砚照着出埠前抄的封皮找了一遍，收讫一栏仍空着。",
	"unknown":"这一格的去处没有记清。封皮照原样抄在这里。",
}

class ChestPrint extends Control:
	var box_index:=0
	func _draw() -> void:
		Chest.draw(self,Vector2(21,8),1.0,0.0,box_index,2.05)

var host
var states:Array[String]=[]
var lamp_hits:Array[int]=[]
var selection:=-1
var verso:=false
var choices:Array[Button]=[]
var letter:Control
var ribbon:Label
var address:Label
var greeting:Label
var body:Label
var signature:Label
var reply:Label
var trace:Label
var drawing:TextureRect
var flip:Button
var winter_letter:Button
var winter_scene:Control
var fade:Tween

func present(game,won:bool,result:Dictionary) -> void:
	host=game
	var rolls:Variant=result.get("mail_states",[])
	var hits:Variant=result.get("mail_lamp_hits",[])
	for i in Letters.BOXES.size():
		var state:String=rolls[i] if rolls is Array and i<rolls.size() and rolls[i] in STATUS else "unknown"
		states.append(state)
		var n:=0
		if (hits is Array or hits is PackedInt32Array) and i<hits.size(): n=maxi(0,int(hits[i]))
		lamp_hits.append(n)
	var saved:int=result.saved
	var held:=won and saved>=2
	host.clear("drill_result")
	host.painting(REGISTER,"register")
	host.page.add_child(self)
	name="ReedReceipt"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var heading:="芦汊送函　／　箱中家书"
	var seal:int=host.departure_mail_mark
	if seal>=0 and seal<Letters.MARKS.size(): heading+="　·　临行夹了"+str(Letters.MARKS[seal])
	host.label(self,heading,92,56,645,42,24,host.RED,true)
	host.label(self,"堡门仍在" if held else "门边留签",793,65,375,70,46,host.INK,true)
	host.label(self,"三箱渡信，送到 %d 箱。城防余 %d 点。"%[saved,int(result.integrity)],795,139,376,58,22,host.INK).name="Total"
	var group:=ButtonGroup.new()
	for i in Letters.BOXES.size():
		var tag:String=STATUS.get(states[i],"待核")
		var tab:Button=host.button(self,"%s　%s"%[Letters.MARKS[i],tag],795,218+i*62,354,51,select_box.bind(i),false,22)
		tab.toggle_mode=true
		tab.button_group=group
		tab.tooltip_text=Letters.BOXES[i].cover
		tab.name="Box%d"%i
		var stamp:=ChestPrint.new()
		stamp.box_index=i
		stamp.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stamp.position=Vector2(12,9)
		stamp.size=Vector2(44,32)
		tab.add_child(stamp)
		choices.append(tab)
	if not held:
		var deficit:String="保住堡门，至少两箱抵达，才算交齐这趟差事。"
		if won: deficit="堡门还在。三箱渡信，至少两箱抵达才可交差。"
		host.label(self,deficit,795,403,354,75,19,host.INK)

	letter=host.layer(self)
	ribbon=host.label(letter,"",95,119,585,35,19,host.RED)
	address=host.label(letter,"",90,159,615,65,43,host.INK,true)
	greeting=host.label(letter,"",100,246,571,40,26,host.INK,true)
	body=host.label(letter,"",102,292,550,142,25,host.INK)
	body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	signature=host.label(letter,"",303,413,344,38,21,host.MUTED)
	signature.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	reply=host.label(letter,"",103,463,549,85,21,host.INK)
	trace=host.label(letter,"",104,545,553,33,18,host.RED)
	drawing=TextureRect.new()
	drawing.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	drawing.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	drawing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	drawing.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	drawing.texture=DRAWING
	drawing.position=Vector2(115,247)
	drawing.size=Vector2(507,196)
	letter.add_child(drawing)
	flip=host.button(self,"翻看纸背",100,584,160,42,toggle_back,false,19)
	winter_letter=host.button(self,"冬生的家书",100,584,160,42,open_winter,false,19)
	host.button(self,"再推一次",793,588,165,48,host.start_drill.bind("reed_mail"),not held,20)
	host.button(self,"回到书案",974,588,177,48,host.title,held,20)
	var first:=states.find("arrived")
	select_box(seal if seal>=0 and seal<states.size() else maxi(first,0))
	choices[selection].grab_focus()
	host.music.play("win" if held else "breach")

func select_box(index:int) -> void:
	if index<0 or index>=Letters.BOXES.size() or index==selection: return
	var opening:=selection<0
	selection=index
	verso=false
	choices[selection].set_pressed_no_signal(true)
	_update_letter()
	if not opening: _turn_paper()

func _update_letter() -> void:
	var note:Dictionary=Letters.BOXES[selection]
	var state:=states[selection]
	var delivered:=state=="arrived"
	ribbon.text=note.mark+("　／　信背" if verso else ("　／　内页" if delivered else "　／　封皮"))
	address.text=note.cover
	greeting.text=note.salutation if delivered else "点交簿记"
	body.text=note.body if delivered else COVER_NOTES[state]
	signature.text=note.from if delivered else ""
	reply.text=note.after if delivered else ""
	trace.text="这只箱在途中应灯 %d 次。"%lamp_hits[selection] if lamp_hits[selection]>0 else ""
	greeting.visible=not verso
	body.visible=not verso
	signature.visible=not verso
	drawing.visible=verso
	flip.visible=delivered and selection==1
	flip.text="回到信面" if verso else "翻看纸背"
	winter_letter.visible=delivered and selection==2

func _turn_paper() -> void:
	host.music.play("page")
	if fade: fade.kill()
	letter.modulate.a=.32
	fade=create_tween()
	fade.tween_property(letter,"modulate:a",1,.20)

func toggle_back() -> void:
	if selection!=1 or states[selection]!="arrived": return
	verso=not verso
	_update_letter()
	_turn_paper()

func open_winter() -> void:
	if selection!=2 or states[selection]!="arrived" or is_instance_valid(winter_scene): return
	hide()
	winter_scene=host.layer(host.page)
	winter_scene.name="WinterLetter"
	winter_scene.mouse_filter=Control.MOUSE_FILTER_STOP
	host.panel(winter_scene,0,0,1280,720,Color("#202e2a"))
	var view:=TextureRect.new()
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.texture=WINTER_WINDOW
	view.size=Vector2(1280,574)
	winter_scene.add_child(view)
	host.folio(winter_scene,30,560,1220,151,"dialogue")
	host.label(winter_scene,"冬生　／　念给娘的信",81,575,753,35,24,host.GOLD,true)
	host.label(winter_scene,Letters.READING[1],82,617,855,76,24,host.PAPER)
	var back:Button=host.button(winter_scene,"回到函签",992,644,193,47,close_winter,true,21)
	back.grab_focus()
	winter_scene.modulate.a=.25
	winter_scene.create_tween().tween_property(winter_scene,"modulate:a",1,.24)

func close_winter() -> void:
	if not is_instance_valid(winter_scene): return
	winter_scene.hide()
	winter_scene.queue_free()
	winter_scene=null
	show()
	winter_letter.grab_focus()

func _input(event:InputEvent) -> void:
	if not is_instance_valid(winter_scene) or is_instance_valid(host.overlay): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_BACKSPACE]:
		close_winter()
		get_viewport().set_input_as_handled()

