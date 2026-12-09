extends RefCounted
## Field notes for the paid default upgrade and the two free level-two forms.
const Arsenal=preload("res://arsenal.gd")
const Folio=preload("res://folio_art.gd")
const Plate=preload("res://painted_towers.gd")
const GROWTH:=[
	"点照间隔由0.92秒减为0.76秒。",
	"长鸣缓行由2.3秒延至3秒。",
	"添一份油由8秒减至5秒。",
	"环鼓扩大鼓圈，每击更重。",
	"远梭射程加长，能穿到更远的第二影。",
	"跳雷从两道墨影增至三道。",
	"推风将轻墨推回的路程增半。",
	"两名守卒换厚盾，能拦得更久。",
]
const HEADINGS:=["加固后先用","二级可换"]

class Specimen extends Control:
	var kind:=0
	func _draw() -> void:
		Plate.illustration(self,Rect2(Vector2.ZERO,size),kind)

class IndexSlip extends Button:
	var kind:=-1
	var tier:=0
	var form:=0
	var site:=-1
	var building:=false

	func _ready() -> void:
		texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_default_cursor_shape=CURSOR_POINTING_HAND
		flat=true
		for state:StringName in [&"normal",&"hover",&"pressed",&"hover_pressed"]:
			add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var rim:=StyleBoxFlat.new()
		rim.draw_center=false
		rim.set_border_width_all(1)
		rim.border_color=Folio.BRASS
		add_theme_stylebox_override("focus",rim)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func show_tower(at:int,tower:Dictionary,under_construction:bool) -> void:
		var next_form:=Arsenal.form_index(tower)
		if site==at and kind==int(tower.kind) and tier==int(tower.level) and form==next_form and building==under_construction: return
		site=at
		kind=int(tower.kind)
		tier=int(tower.level)
		form=next_form
		building=under_construction
		accessibility_name="第%d台，%s，%s，%s，展开塔式图签"%[site+1,Arsenal.NAMES[kind],rank(),summary()]
		queue_redraw()

	func rank() -> String:
		return ("营造中 · " if building else "")+("一级" if tier==1 else "二级")

	func summary() -> String:
		return "加固后"+str(GROWTH[kind]) if tier==1 else "现用%s，可换%s。"%[Arsenal.FORM_NAMES[kind][form],Arsenal.FORM_NAMES[kind][1-form]]

	func _draw() -> void:
		if kind<0: return
		Plate.illustration(self,Rect2(2,3,57,52),kind)
		var marked:=is_hovered() or has_focus()
		draw_string(Folio.TYPE,Vector2(68,16),"第%d台 · %s"%[site+1,rank()],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#705846"))
		draw_string(Folio.BRUSH,Vector2(66,43),Arsenal.NAMES[kind],HORIZONTAL_ALIGNMENT_LEFT,-1,25,Folio.INK)
		draw_string(Folio.TYPE,Vector2(194,39),"两式图签 ›",HORIZONTAL_ALIGNMENT_RIGHT,99,17,Folio.VERMILION)
		if marked: draw_line(Vector2(217,44),Vector2(293,44),Folio.VERMILION,1.2,true)
		var note:=summary()
		var text_size:=15 if Folio.TYPE.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<=size.x-10 else 14
		draw_string(Folio.TYPE,Vector2(5,76),note,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size,Folio.INK)

class Spread extends Control:
	var host
	var site:=-1
	var take:Button
	var back:Button
	var rank_line:Label
	var first_gain:Label
	var captions:Array[Label]=[]
	var price:Label

	static func account(kind:int,form:int) -> String:
		if kind==5 and form==0: return "一道雷通常可传三影，邻台有钟时还能多传一影。"
		return str(Arsenal.FORM_HELP[kind][form])

	func present(owner_ui,at:int) -> void:
		host=owner_ui
		site=at
		host.open_overlay("塔式图签",false)
		host.overlay.add_child(self)
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		host.panel(self,0,0,1280,720,Color("#122322c9"))
		var leaf:=TextureRect.new()
		leaf.name="Binding"
		leaf.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		leaf.stretch_mode=TextureRect.STRETCH_SCALE
		leaf.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		leaf.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(leaf)
		leaf.position=Vector2(184,70)
		leaf.size=Vector2(911,580)
		leaf.texture=preload("res://art/ui/drill_folio.webp")
		host.label(self,"塔式图签",228,96,320,65,40,host.INK,true)
		host.label(self,"二级可选两式",594,101,408,50,25,host.INK,true)
		var kind:=int(host.board.towers[site].kind)
		host.label(self,Arsenal.NAMES[kind],236,181,330,51,35,host.INK,true)
		rank_line=host.label(self,"",238,230,320,34,19,host.RED)
		var picture:=Specimen.new()
		picture.kind=kind
		picture.position=Vector2(266,277)
		picture.size=Vector2(247,193)
		picture.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(picture)
		for i in 2:
			var y:=186+i*165
			captions.append(host.label(self,"",596,y,425,34,18,host.RED))
			host.label(self,Arsenal.FORM_NAMES[kind][i],593,y+31,427,43,30,host.INK,true)
			host.label(self,account(kind,i),596,y+78,427,72,21,host.INK)
		host.panel(self,596,343,426,1,Folio.RULE)
		first_gain=host.label(self,"",237,477,310,62,18,host.INK)
		price=host.label(self,"",229,531,323,39,17,host.MUTED)
		back=host.button(self,"回到第%d台"%(site+1),230,573,221,46,host.close_overlay,false,19)
		take=host.button(self,"",712,551,307,57,_apply,true,22)
		take.icon=null
		refresh()
		if take.disabled: back.grab_focus()
		else: take.grab_focus()

	func refresh() -> void:
		var board=host.board
		var tower:Dictionary=board.towers[site]
		var tier:=int(tower.level)
		var kind:=int(tower.kind)
		var active:=Arsenal.form_index(tower)
		var oil:int=board.upgrade_cost()
		rank_line.text="第%d台 · 现为%s"%[site+1,"一级" if tier==1 else "二级"]
		first_gain.text=("初式「%s」\n"%Arsenal.FORM_NAMES[kind][0] if tier==2 else "")+str(GROWTH[kind])
		for i in 2:
			captions[i].text=HEADINGS[i] if tier==1 else ("现用塔式" if i==active else "另可换用")
			captions[i].add_theme_color_override("font_color",Folio.VERMILION if i==active else host.MUTED)
		take.disabled=tier==1 and board.oil<oil
		take.focus_mode=Control.FOCUS_NONE if take.disabled else Control.FOCUS_ALL
		take.mouse_filter=Control.MOUSE_FILTER_IGNORE if take.disabled else Control.MOUSE_FILTER_STOP
		if tier==1:
			price.text="现有%d油 · 加固需%d油"%[board.oil,oil]
			if take.disabled: price.text+="，还缺%d油。"%(oil-board.oil)
			take.text="加固至二级 · %d油"%oil
		else:
			price.text="两式均已习得，换式不耗灯油。"
			take.text="换用"+str(Arsenal.FORM_NAMES[kind][1-active])
		take.accessibility_description=price.text

	func _apply() -> void:
		if not is_instance_valid(host.board) or host.board.selected!=site: return
		if host.board.towers[site].is_empty(): return
		var handled:bool=host.board.upgrade(site) if host.board.towers[site].level==1 else host.board.toggle_form(site)
		if handled: host.record_preparation()
		refresh()
