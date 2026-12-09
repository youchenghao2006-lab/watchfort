extends Control

const QUAY := preload("res://art/upper_quay_wide.png")
const EMPTY_QUAY := preload("res://art/contract/empty_quay.webp")
const Face := preload("res://ledger_portrait.gd")
const Bowl:=preload("res://dike_counting_bowl.gd")
const STAGING := {
	"all": "最后一颗石子也从碗里挪进了衣兜。门边的孩子凑过来，等阿砚走两步给他听。",
	"some": "阿砚摸了摸衣兜，把缺了口的小碗挪到屋檐下。有人循着点名声望过来。",
	"none": "门槛外积起一小洼水。阿砚挽起袖子，把点名桌往干处拖了半尺。",
	"clear": "闻溪把簿子摊在膝上。桥那头的守卒弯下腰，把滑到肘边的盾带系回去。",
	"breach": "闻溪在门槛上蹲下来，拿布去揩石缝。她把沾墨的那一角翻给阿砚看。",
	"no_guard": "阿砚在图上添了一面小盾。闻溪按住纸角，等他把笔尖从纸上提起来。",
	"lost": "城门的木闩沉了下去。阿砚还在低头找桌上的碗，闻溪伸手替他接住了。",
}

const VOICES := {
	"all": ["阿砚", "你听，六颗都在我兜里啦。等我把名字念完，石子就给你玩。"],
	"some": ["阿砚", "兜里这几颗，是应过名的。碗里那些先留着，有人回来，我就再拿一颗。"],
	"none": ["阿砚", "碗里的石子一颗也没动。先搁在这儿吧，回头我还认得这张桌。"],
	"clear": ["闻溪", "先听见盾沿磕石头，接着就有人在桥上喊，脚慢点，桥板滑。这两样声音，我都想记下来。"],
	"breach": ["闻溪", "桥弯有人接过墨，我在门里也看见了墨印。下回我得回头看一眼，墨是从哪儿过来的。"],
	"no_guard": ["闻溪", "你画的这面盾，是说这儿能站一个人，还是有人真的接住过墨？咱们把这笔分清。"],
	"lost": ["闻溪", "把碗给我，簿子你拿着。跟紧我，咱们回去时还走这道桥。"],
}

static func all_lines() -> Array:
	return VOICES.values()

var host
var beats:PackedStringArray
var current:=0
var words:Label
var actor:Label
var action:Label
var portrait:Face
var turn:Button
var text_tween:Tween

static func scene_beats(saved:int,total:int,blocks:int,won:bool,leaked:bool) -> PackedStringArray:
	var first:="none" if saved==0 else ("all" if saved==total else "some")
	var second:="clear"
	if not won: second="lost"
	elif blocks==0: second="no_guard"
	elif leaked: second="breach"
	return PackedStringArray([first,second])

func present(game,won:bool,result:Dictionary) -> void:
	host=game
	var saved:int=result.saved
	var missed:int=result.missed
	var total:int=result.route_total
	var blocks:int=result.camp_blocks
	var leaks:=PackedStringArray()
	for lane in host.board.breaches_by_lane.size():
		var count:int=host.board.breaches_by_lane[lane]
		if count>0: leaks.append("%s %d 回"%[host.board.lane_name(lane),count])
	beats=scene_beats(saved,total,blocks,won,not leaks.is_empty())
	var held:=won and saved>=4 and blocks>0
	host.clear("drill_result")
	host.painting(QUAY if won else EMPTY_QUAY,"quay")
	host.page.add_child(self)
	name="DikeHomecoming"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.label(self,"城图推演　／　石塘守隘",59,34,585,42,24,host.GOLD,true)
	var title:String="堡门仍在" if held else ("门槛外的墨" if not won else "簿上留了白")
	var heading:Label=host.label(self,title,54,78,740,91,67,host.PAPER,true)
	heading.add_theme_constant_override("outline_size",4)
	heading.add_theme_color_override("font_outline_color",Color("#263532bf"))

	host.folio(self,42,398,1196,280,"dialogue")
	portrait=Face.new()
	portrait.position=Vector2(82,429)
	portrait.size=Vector2(79,93)
	add_child(portrait)
	actor=host.label(self,"",181,421,380,40,28,host.GOLD,true)
	action=host.label(self,"",181,469,620,62,20,host.PAPER)
	words=host.label(self,"",181,530,612,91,26,host.PAPER)
	var count_line:="进门 %d 户　走散 %d 户"%[saved,missed]
	var pending:=total-saved-missed
	if pending>0: count_line+="　待点 %d 户"%pending
	host.label(self,count_line,833,426,376,40,19,host.GOLD,true).name="Roll"
	_lay_stones(saved,total)
	host.label(self,"营兵接墨 %d 回　城防余 %d 点"%[blocks,int(result.integrity)],833,493,376,32,19,host.PAPER).name="Post"
	var road:="两埠均无漏墨" if leaks.is_empty() else "漏墨　"+"、".join(leaks)
	host.label(self,road,833,526,375,32,17,host.PAPER).name="Road"
	if not held:
		var needed:=PackedStringArray()
		if not won: needed.append("守住堡门")
		if blocks==0: needed.append("营兵接墨一次")
		if saved<4: needed.append("迎回四户")
		host.label(self,"还须"+"、".join(needed),833,559,365,44,17,host.GOLD).name="Unmet"
	turn=host.button(self,"闻溪记下的话",181,620,158,39,_turn,false,18)
	turn.name="Turn"
	host.button(self,"再推一次",833,610,161,47,host.start_drill.bind("dike_post"),not held,20)
	host.button(self,"回到书案",1010,610,171,47,host.title,held,20)
	turn.grab_focus()
	host.music.play("win" if held else "breach")
	_show_beat()

func _lay_stones(saved:int,total:int) -> void:
	var picture:=Rect2(833,454,124,42)
	var vessels:=TextureRect.new()
	vessels.name="TallyVessels"
	vessels.texture=Bowl.VESSELS
	vessels.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	vessels.mouse_filter=Control.MOUSE_FILTER_IGNORE
	vessels.position=picture.position
	vessels.size=picture.size
	add_child(vessels)
	host.label(self,"碗中 %d 颗　衣兜 %d 颗"%[total-saved,saved],971,461,240,32,17,host.PAPER).name="PocketCount"
	for i in range(total):
		var stone:=TextureRect.new()
		stone.name="TallyStone%d"%i
		stone.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		stone.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stone.texture=Bowl.STONE
		stone.size=Bowl.size_of_stone(picture,i)
		stone.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stone.pivot_offset=stone.size*.5
		stone.rotation=Bowl.TILTS[i]
		stone.position=Bowl.peg(picture,i,i<saved)-stone.size*.5
		stone.modulate=Color.WHITE if i<saved else Color(1,1,1,.86)
		add_child(stone)

func _show_beat() -> void:
	var key:=beats[current]
	var line:Array=VOICES[key]
	portrait.present(line[0])
	actor.text=line[0]
	action.text=STAGING[key]
	words.text="“%s”"%line[1]
	turn.text="闻溪记下的话" if current==0 else "阿砚记下的话"

func _turn() -> void:
	host.music.play("page")
	current=1-current
	_show_beat()
	if text_tween: text_tween.kill()
	text_tween=create_tween().set_parallel(true)
	for note:Label in [actor,action,words]:
		note.modulate.a=.28
		text_tween.tween_property(note,"modulate:a",1.0,.22)

