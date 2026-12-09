extends Control

const Calls:=preload("res://crossing_calls.gd")
const Chronicle:=preload("res://chronicle.gd")
const Keepsake:=preload("res://branch_keepsake.gd")
const Thumb:=preload("res://art/register_thumbprint.webp")
const EchoWords:=preload("res://echo_words.gd")

var host
var wave:int
var route:String
var traveler:int
var entry:Dictionary
var names:Array[Label]=[]
var quotes:Array[Label]=[]
var replay:Button
var stamp:Button
var thumb:TextureRect
var note:Label
var blank:Label
var old_tab:Button
var now_tab:Button
var showing_old:=false
var receipt:Dictionary
var phrase:=-1
var seconds:=0.0

func setup(game,index:int,which:String,carrier:int,open_memory:bool=false) -> void:
	host=game
	wave=index
	route=which
	traveler=carrier
	entry=Calls.CHAPTERS[index][which]
	receipt=host.crossing_page_state(wave,route)
	showing_old=receipt.memory_id>=0 and (open_memory or receipt.current_id<0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var heading:=str(host.CH_NUM[wave])+"　·　"+str(Chronicle.CHAPTERS[wave][route])
	if host.drill=="lesson": heading+="　／　推演随记"
	host.label(self,heading,234,167,438,43,21,host.RED)
	if receipt.memory_id>=0:
		var pages:=ButtonGroup.new()
		var old_title:="旧簿留印" if receipt.memory_kind=="undated" else "纸上旧声"
		old_tab=host.button(self,old_title,706,168,153,38,switch_page.bind(true),false,18)
		now_tab=host.button(self,"这一趟",870,168,152,38,switch_page.bind(false),false,18)
		for tab:Button in [old_tab,now_tab]:
			tab.toggle_mode=true
			tab.button_group=pages
	host.folio(self,236,236,231,238,"dialogue")
	var keepsake:=Keepsake.new()
	add_child(keepsake)
	keepsake.setup(wave,route)
	keepsake.position=Vector2(244,251)
	keepsake.scale=Vector2.ONE*1.53
	var title:Label=host.label(self,Chronicle.KEEPSAKES[wave][route][0],248,419,209,39,21,host.GOLD)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for i in 2:
		var top:=216+i*99
		names.append(host.label(self,entry.caller if i==0 else entry.respondent,506,top,450,30,19,host.MUTED))
		quotes.append(host.label(self,"“%s”"%[entry.call if i==0 else entry.reply],504,top+27,528,58,29,host.INK))
	host.panel(self,506,422,521,1,host.Folio.RULE)
	note=host.label(self,"",508,429,433,91,20,host.MUTED)
	blank=host.label(self,"",507,225,505,174,25,host.INK)
	blank.name="UnansweredPage"
	thumb=TextureRect.new()
	thumb.texture=Thumb
	thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	thumb.position=Vector2(953,439)
	thumb.size=Vector2(61,61)
	thumb.pivot_offset=thumb.size*.5
	thumb.rotation=-.13
	thumb.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(thumb)
	replay=host.button(self,replay_caption(),234,548,203,54,toggle_playback,false,21)
	stamp=host.button(self,"在练习页落印" if host.drill=="lesson" else "留在归人簿",461,548,210,54,leave_mark,true,21)
	host.button(self,"合上这一页",848,551,192,50,host.close_crossing,false,20)
	show_page()
	if replay.visible: replay.grab_focus()
	set_process(false)

func switch_page(read_old:bool) -> void:
	if showing_old==read_old: return
	finish_playback()
	showing_old=read_old
	show_page()

func show_page() -> void:
	receipt=host.crossing_page_state(wave,route)
	var has_answer:bool=showing_old or receipt.current_id>=0
	if old_tab:
		old_tab.set_pressed_no_signal(showing_old)
		now_tab.set_pressed_no_signal(not showing_old)
	traveler=int(receipt.memory_id if showing_old else receipt.current_id)
	for line:Label in names+quotes: line.visible=has_answer
	blank.visible=not has_answer
	blank.text="这页还空着。等桥上有人应我，我再来记。" if host.screen=="battle" else "这趟没有记下隔岸的应声。先前听见的那一句，还在旁页。"
	note.visible=has_answer
	note.text=entry.note
	if showing_old:
		if receipt.memory_kind=="earlier": note.text="阿砚记　"+EchoWords.words(wave,route)
		else: note.text="旧簿上留着这枚手印。是哪一趟落下的，当时没有写。"
	thumb.visible=showing_old or receipt.current_inked
	thumb.modulate=Color("#c2ac98") if showing_old else Color.WHITE
	stamp.visible=not showing_old and has_answer and not receipt.current_inked
	if old_tab: stamp.text="再落一枚印"
	replay.visible=has_answer
	replay.text=replay_caption()

func leave_mark() -> void:
	if showing_old or not host.mark_crossing(wave,route,traveler): return
	show_page()
	replay.grab_focus()
	thumb.scale=Vector2.ONE*1.20
	thumb.modulate.a=.18
	var ink:=create_tween().set_parallel(true)
	ink.tween_property(thumb,"scale",Vector2.ONE,.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ink.tween_property(thumb,"modulate:a",1.0,.24)

func replay_caption() -> String:
	return "重读旧页" if showing_old else "逐句回看"

func toggle_playback() -> void:
	if phrase>=0:
		finish_playback()
		return
	start_phrase(0)
	replay.text="停在这里"
	set_process(true)

func start_phrase(index:int) -> void:
	phrase=index
	for i in 2:
		names[i].add_theme_color_override("font_color",host.RED if i==index else host.MUTED)
		quotes[i].add_theme_color_override("font_color",host.INK if i==index else host.MUTED)
	note.add_theme_color_override("font_color",host.INK if index==2 else host.MUTED)
	var words:=EchoWords.words(wave,route) if index==2 else str(entry.call if index==0 else entry.reply)
	seconds=maxf(2.1,words.length()*.19)

func _process(delta:float) -> void:
	seconds-=delta
	if seconds>0: return
	if phrase==0: start_phrase(1)
	elif phrase==1 and showing_old and receipt.memory_kind=="earlier": start_phrase(2)
	else: finish_playback()

func finish_playback() -> void:
	phrase=-1
	for i in 2:
		names[i].add_theme_color_override("font_color",host.MUTED)
		quotes[i].add_theme_color_override("font_color",host.INK)
	note.add_theme_color_override("font_color",host.MUTED)
	replay.text=replay_caption()
	set_process(false)
