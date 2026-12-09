extends Control

const SHOE_LINES := {
	"bench": ["阿砚","阿禾的鞋样搁在矮凳上，一张朝左，一张朝右。阿满背着妹妹走过来。湿头发老往他眼睛上贴，肩上那只小手就替他往旁边拨。"],
	"ask": ["阿禾","等新鞋的是你呀？哪只脚磨？递过来，我摸摸。"],
	"brother": ["阿满","昨儿我在她鞋里垫了块布。背着的时候还好，一落地，她又叫我拿出来。"],
	"try": ["阿满的妹妹","哥，你蹲着就成。等会儿让我自个儿走到凳子那头，我脚一抬就知道啦。"],
	"lane": ["阿砚","阿禾用脚尖拨开凳旁的一截麻线。两块平石板刚露出来，两边巷口的墨影也拐过来了。"],
	"fit_field": ["阿满的妹妹","是这边！右脚后跟，坐着摸不出来的。"],
	"fit": ["阿禾","你那根手指头先别挪。好，我在右脚的纸样上掐一道。明儿你再来，照着这个地方摸，看我改对了没有。"],
	"held": ["阿禾","今儿先收针。你脚上哪儿磨，我还没摸准。两张鞋样我分开放，等你下次来，自个儿指给我看。"],
	"lost": ["阿砚","阿禾把针插回线团里，腾出手扶住矮凳。阿满背朝妹妹蹲下，两只手往身后一张。"],
}

const OPENING:=["bench","ask","brother","try","lane"]
const BENCH:="res://art/shoe_lane/bench.webp"
const FITTING:="res://art/shoe_lane/fitting.webp"
const Pace=preload("res://reading_pace.gd")
const PatternMemory=preload("res://shoe_pattern_memory.gd")

var host
var actor:Label
var words:Label
var turn:Button
var read_mode:Button
var reading_cloth:Button
var whole_picture:Button
var watching_picture:=false
var key:=""
var cursor:=0
var age:=0.0
var glyph_delay:=0.0
var continuous:=true

static func fitting_record(result:Dictionary) -> Dictionary:
	var record:Variant=result.get("shoe_fitting")
	if not record is Dictionary or record.get("party_id")!=1: return {}
	var count:Variant=record.get("steps")
	if typeof(count) not in [TYPE_INT,TYPE_FLOAT] or count not in [0,1,2,3]: return {}
	if typeof(record.get("interrupted"))!=TYPE_BOOL: return {}
	var status:Variant=record.get("status")
	if status not in ["waiting","trying","missed","fitted"] or (status=="fitted")!=(count==3): return {}
	if status=="waiting" and (count!=0 or record.interrupted): return {}
	return record

static func ending(won:bool,result:Dictionary) -> String:
	if not won: return "lost"
	return "fit" if fitting_record(result).get("status")=="fitted" else "held"

static func field_note(won:bool,record:Dictionary) -> String:
	if record.is_empty(): return ""
	if not won:
		if record.status=="fitted":
			var bench:="凳前遇过墨，她还是走完三步。" if record.interrupted else "她走完三步，凳前没受阻。"
			return bench+"堡门随后失守。下回在两桥合流处补塔。"
		return "凳前遇过墨，堡门也失守了。下回在两桥合流处补一座塔。" if record.interrupted else "堡门失守了。这一更没记到凳前有墨挡路。"
	if record.status=="fitted": return ""
	if record.interrupted: return "墨影到凳边时，她停了脚。下回让北桥前的塔先截住地上的墨。"
	return "这一更守住了堡门，没记到凳前有墨挡路。"

func open(game) -> void:
	host=game
	host.clear("shoe_story")
	set_scene(BENCH,"凳前留一步","推演　／　北桥鞋巷")
	whole_picture=host.button(self,"看整幅画",948,29,139,43,toggle_picture,false,17)
	host.button(self,"暂停",1102,29,128,43,host.pause_menu,false,18)
	host.folio(self,42,495,1196,193,"dialogue")
	reading_cloth=Button.new()
	reading_cloth.flat=true
	reading_cloth.focus_mode=Control.FOCUS_NONE
	reading_cloth.position=Vector2(69,506)
	reading_cloth.size=Vector2(871,157)
	for state in ["normal","hover","pressed","focus"]:
		reading_cloth.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_child(reading_cloth)
	reading_cloth.pressed.connect(read_next)
	add_words()
	turn=host.button(self,"继续",957,573,209,53,read_next,true,21)
	read_mode=host.button(self,"停下连读",971,637,180,31,toggle_reading,false,16)
	turn.grab_focus()
	show_line(OPENING[0])

func close_watch(game,won:bool,result:Dictionary) -> void:
	host=game
	var finish:=ending(won,result)
	var record:=fitting_record(result)
	var place:="收更　／　凳前留一步"
	if host.screen=="battle" and host.drill=="shoe_lane" and is_instance_valid(host.board) and (host.board.phase=="won" if won else host.board.phase=="lost"):
		if not record.is_empty() and record==host.board.shoe_fitting.snapshot() and PatternMemory.keep(host.archive_path,finish,record):
			place+="　·　见人物手记「末更迎人」"
	host.clear("drill_result")
	var heading:={"fit":"鞋样上的一道痕","held":"先收针","lost":"巷口失守"}
	set_scene(FITTING if finish=="fit" else BENCH,heading[finish],place)
	whole_picture=host.button(self,"看整幅画",1090,29,140,43,toggle_picture,false,17)
	var detail:=field_note(won,record)
	var top:=300 if detail.is_empty() else 242
	host.folio(self,32,top,420,668-top,"dialogue")
	actor=host.label(self,"",70,top+25,340,41,26,host.GOLD,true)
	words=host.label(self,"",69,top+84,338,142,21,host.PAPER)
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	words.add_theme_constant_override("line_spacing",5)
	var note:String="城防　%d / 8"%int(result.get("integrity",0))
	if not detail.is_empty():
		note="凳前试走　%d / 3 步　　"%int(record.steps)+note
		var report:Label=host.label(self,detail,69,512,338,70,18,host.PAPER)
		report.name="FittingNote"
		report.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var tally:Label=host.label(self,note,69,top+235,338,30,18,host.GOLD)
	tally.name="FittingTally"
	var again:Button=host.button(self,"再推一次",67,591,158,45,host.start_drill.bind("shoe_lane"),not won,19)
	var back:Button=host.button(self,"回到书案",244,591,158,45,host.title,won,19)
	if won: back.grab_focus()
	else: again.grab_focus()
	host.music.play("win" if won else "breach")
	show_line(finish)

func set_scene(texture_path:String,heading:String,location:String) -> void:
	host.painting(load(texture_path),"register")
	host.page.add_child(self)
	name="ShoeLaneStory"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var place:Label=host.label(self,location,55,29,565,38,21,host.GOLD)
	var title:Label=host.label(self,heading,52,68,730,69,49,host.PAPER,true)
	for label:Label in [place,title]:
		label.add_theme_color_override("font_outline_color",Color("#242820c9"))
		label.add_theme_constant_override("outline_size",4)

func add_words() -> void:
	actor=host.label(self,"",101,512,785,47,28,host.GOLD,true)
	words=host.label(self,"",101,572,790,91,24,host.PAPER)
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	words.add_theme_constant_override("line_spacing",5)

func show_line(next_key:String) -> void:
	key=next_key
	var entry:Array=SHOE_LINES[key]
	actor.text=entry[0]
	words.text=entry[1]
	age=0
	glyph_delay=.05
	words.visible_characters=words.text.length() if host.reading_rate==Pace.WHOLE_LINE else 1
	if turn!=null: turn.text="去巷口布防" if key=="lane" else "继续"

func toggle_reading() -> void:
	continuous=not continuous
	read_mode.text="停下连读" if continuous else "连读"
	turn.grab_focus()

func toggle_picture() -> void:
	watching_picture=not watching_picture
	for child in get_children():
		if child is CanvasItem and child!=whole_picture: child.visible=not watching_picture
	whole_picture.text="回到对白" if watching_picture else "看整幅画"
	whole_picture.grab_focus()

func read_next() -> void:
	if age<.22 or host.screen!="shoe_story" or is_instance_valid(host.overlay) or is_instance_valid(host.page_turn): return
	if words.visible_characters<words.text.length():
		words.visible_characters=words.text.length()
		return
	if cursor==OPENING.size()-1:
		host.battle()
		return
	cursor+=1
	show_line(OPENING[cursor])

func _process(delta:float) -> void:
	if key.is_empty() or watching_picture: return
	age+=delta
	words.modulate.a=lerpf(.45,1.0,smoothstep(0,.18,age))
	if words.visible_characters<words.text.length():
		glyph_delay=Pace.tick(words,glyph_delay,delta,host.reading_rate)
	elif host.screen=="shoe_story" and continuous and cursor<OPENING.size()-1:
		var glyph_seconds:float=[.21,.16,.12,.16][host.reading_rate]
		if age>=maxf(2.3,.8+words.text.length()*glyph_seconds): read_next()

func _input(event:InputEvent) -> void:
	if is_instance_valid(host.overlay) or is_instance_valid(host.page_turn): return
	if watching_picture and event.is_action_pressed("ui_cancel"):
		toggle_picture()
		get_viewport().set_input_as_handled()
		return
	if host.screen!="shoe_story" or watching_picture: return
	if event is InputEventKey and event.echo and event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.double_click and event.button_index==MOUSE_BUTTON_LEFT and (turn.get_global_rect().has_point(event.position) or reading_cloth.get_global_rect().has_point(event.position)):
		get_viewport().set_input_as_handled()
