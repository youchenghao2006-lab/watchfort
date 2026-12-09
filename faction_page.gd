extends Control

const Factions = preload("res://factions.gd")
const TRIPTYCH := preload("res://art/faction_guilds.png")
const CLOTH := Color("#243b3c")
const LIGHT := Color("#f2e4c4")

var host
var portraits:Array[TextureRect] = []
var nameplates:Array[ColorRect] = []
var card_buttons:Array[Button] = []
var detail:Control

static func portrait(id:String) -> AtlasTexture:
	var crop:=AtlasTexture.new()
	var cell:=Vector2(TRIPTYCH.get_width()/3.0,TRIPTYCH.get_height())
	crop.atlas=TRIPTYCH
	crop.region=Rect2(Vector2(Factions.ORDER.find(id)*cell.x,0),cell)
	crop.filter_clip=true
	return crop

func setup(game,at_quay:bool=false) -> void:
	host=game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.panel(self,0,0,1280,720,CLOTH)
	host.label(self,"第一更收更　／　上河埠头" if at_quay else "永昌堡　／　守城阵营",54,24,650,34,18,host.GOLD)
	host.label(self,"下一更，和谁同行？" if at_quay else "与谁一同守城？",49,72,658,74,50,host.PAPER,true)
	host.button(self,"回到收更" if at_quay else "回到书案",1117,33,118,38,host.report if at_quay else host.title,false,17)
	for i in Factions.ORDER.size():
		var id:String=Factions.ORDER[i]
		var x:=51+i*190
		var frame:ColorRect=host.panel(self,x,169,182,365,host.GOLD)
		nameplates.append(frame)
		var p:=TextureRect.new()
		p.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		p.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		p.texture=portrait(id)
		p.position=Vector2(x+3,172)
		p.size=Vector2(176,295)
		p.mouse_filter=Control.MOUSE_FILTER_IGNORE
		p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(p)
		portraits.append(p)
		var b:Button=host.button(self,Factions.DATA[id].name,x+3,470,176,61,preview.bind(id),false,25)
		b.add_theme_font_override("font",host.heading_face)
		b.toggle_mode=true
		card_buttons.append(b)
		# The full painted portrait and its caption are both selection targets.
		var hit:=Button.new()
		hit.position=p.position
		hit.size=p.size
		hit.flat=true
		hit.focus_mode=Control.FOCUS_NONE
		hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		hit.tooltip_text=Factions.DATA[id].name
		for key in ["normal","hover","pressed"]: hit.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		hit.pressed.connect(preview.bind(id))
		add_child(hit)
	host.panel(self,51,581,560,1,Color("#61716a"))
	var invitation:="阿缨在船头留了个座。季师傅等在书案边，阿棠也背起了灯箱。你点谁的名，谁就陪你走后两更。" if at_quay else "结伴后，这一家会陪你守完本卷。每更仍可自由决定先迎人，还是先护书。"
	host.label(self,invitation,54,592,549,83,21,LIGHT)
	preview(host.selection)

func preview(id:String) -> void:
	host.selection=id
	card_buttons[Factions.ORDER.find(id)].grab_focus()
	for i in portraits.size():
		var selected:bool=Factions.ORDER[i]==id
		portraits[i].modulate=Color.WHITE if selected else Color("#c6c6b9")
		nameplates[i].color=host.GOLD if selected else Color("#556562")
		card_buttons[i].set_pressed_no_signal(selected)
	if is_instance_valid(detail):
		detail.hide()
		detail.queue_free()
	detail=host.layer(self)
	var f:Dictionary=Factions.DATA[id]
	host.folio(detail,646,98,589,575,"paper")
	host.label(detail,f.name,670,116,535,75,53,host.INK,true)
	host.label(detail,f.leader+"　／　"+f.motto,676,198,531,60,20,host.RED)
	host.label(detail,f.intro,676,268,525,94,23,host.INK)
	host.panel(detail,676,378,524,1,Color("#ae9d7a"))
	host.label(detail,"随队本领",675,394,130,36,23,host.INK,true)
	host.label(detail,f.passive,812,393,387,41,19,host.INK)
	host.label(detail,f.skill,675,451,130,36,24,host.RED,true)
	host.label(detail,f.effect,812,438,384,82,19,host.INK)
	host.button(detail,"与他们守城",676,576,520,57,host.join_faction,true,25)
