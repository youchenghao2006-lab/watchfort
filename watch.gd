extends Control

const Defense = preload("res://defense.gd")
const Arsenal = preload("res://arsenal.gd")
const TowerFormSheet=preload("res://tower_form_sheet.gd")
const Drills = preload("res://drills.gd")
const TideBook = preload("res://tide_book.gd")
const Orders = preload("res://target_orders.gd")
const Chronicle = preload("res://chronicle.gd")
const ReadingPace = preload("res://reading_pace.gd")
const Factions = preload("res://factions.gd")
const FactionPage = preload("res://faction_page.gd")
const Atmosphere = preload("res://atmosphere.gd")
const Chimes = preload("res://chimes.gd")
const RewindInk = preload("res://rewind_ink.gd")
const CrossingListen = preload("res://crossing_listen.gd")
const CrossingImprints = preload("res://crossing_imprints.gd")
const CrossingCalls = preload("res://crossing_calls.gd")
const CrossingSlip = preload("res://crossing_call_slip.gd")
const CrossingLeaf = preload("res://crossing_leaf.gd")
const WatchNotebook = preload("res://watch_notebook.gd")
const WatchWitness = preload("res://watch_witness.gd")
const FinalRegister = preload("res://final_register.gd")
const GateRoll = preload("res://gate_roll.gd")
const GateRollLeaf = preload("res://gate_roll_leaf.gd")
const GateWords = preload("res://gate_message_words.gd")
const GateTrail = preload("res://gate_trail.gd")
const CrossingTrace = preload("res://crossing_trace.gd")
const COVER := preload("res://art/upper_quay_wide.png")
const STREET := preload("res://art/eaves_at_dawn.png")
const Folio = preload("res://folio_art.gd")
const BODY := Folio.TYPE
var heading_face:=FontVariation.new()
const DARK := Folio.CLOTH
const INK := Folio.INK
const PAPER := Folio.PAPER
const GOLD := Color("#e8c489")
const RED := Folio.VERMILION
const MUTED := Color("#605e50")
const TOWERS := Arsenal.NAMES
const HELP := Arsenal.HELP
const ROUTES := ["homes","books"]
const CH_NUM := ["第一更","第二更","第三更"]
const BOOK_CARGO := ["歪“春”字的门额拓片","季家青布包里的残页","冬生护着的归人簿"]
const LIGHTS_RETURN := ["读卷人","我把写着“天下太平”的那页折回去。纸的另一边，还是那个未亮的早晨，有个孩子正把凳子搬到门边。"]

var screen := ""
var page:Control
var overlay:Control
var old_focus:Control
var music:Chimes
var board:Defense
var progress:Dictionary = {}
var drill := ""
var desk_last_drill := ""
var departure_mail_mark:=-1
var replaying_prologue := false
var replaying_coda := false
var bookmarked_campaign:Dictionary = {}
const STANDARD_SAVE := "user://watch.json"
const STANDARD_SETTINGS := "user://watch-settings.cfg"
const PREVIEW_SAVE := "user://watch-preview.json"
const PREVIEW_SETTINGS := "user://watch-preview-settings.cfg"
var save_path := STANDARD_SAVE
var archive_path := STANDARD_SETTINGS
var reading_rate:=ReadingPace.NORMAL
var settings_from_pause:=false
var score_value:Label
var speaker:Label
var line:Label
var prompt:Label
var read_button:Button
var option_layer:Control
var line_index := 0
var next_glyph_in:=0.0
var spoken:Array
var wave := 0
var route := ""
var faction := ""
var selection := "ferry"
var choice_line := false
var tally:Control
var escort_road_label:Label
var waystone_overlay:Control
var slot_label:Label
var tower_hint:Label
var tower_index:TowerFormSheet.IndexSlip
var link_title:Label
var link_list:Label
var order_button:Button
var wick_button:Button
var build_buttons:Array[Button] = []
var hovered_build:=-1
var focused_build:=-1
var prefer_hovered_build:=true
var upgrade_button:Button
var salvage_button:Button
var launch:Button
var courier_button:Button
var faction_skill_button:Button
var field_note:Label
var crossing_listener
var crossing_slip:Control
var crossing_trace:Control
var crossing_sign_id:=-1
var crossing_hold:=0.0
var crossing_answer_playing:=false
var landing_line:Dictionary={}
var homeward_note:Label
var first_watch_coach:Control
var dike_coach:Control
var shoe_coach:Control
var post_watch_flags:Control
var guard_roll:Control
var dike_guide_open:=true
var shoe_hints_open:=true
var prior_integrity := 8
var lights:Control
var lights_focus:Control
var lights_solved_visit:=false
var lamp_scene:Control
var story_portrait:Control
var dialogue_journal
var dialogue_flow:Node
var quay_scene:Control
var continuous_reading:Button
var reading_hold:=0.0
var page_turn:Control
var overlay_heading:=""
var contract_page:Control
var return_walk:Control
var final_record:Dictionary={}
var coda_edition:=false
var bindery_memory:Control
var story_time:Label
var witness_opening:=false
var first_escort_reading:=false
var second_post_reading:=false
var witness_length:=0
var witness_plate:TextureRect

# Keep the old artwork live underneath the moving leaf. The destination is
# built immediately so its controls can claim focus, but its clock stays still.
func turn_leaf(style:String,incoming:Control,discard:Array,conceal:Array=[]) -> void:
	if is_instance_valid(page_turn): page_turn._process(1.0)
	var previous_mode:=incoming.process_mode
	incoming.process_mode=Node.PROCESS_MODE_DISABLED
	var turning:=preload("res://folio_turn.gd").new()
	page_turn=turning
	add_child(turning)
	var finish:=func():
		for node in discard:
			if is_instance_valid(node):
				node.hide()
				node.queue_free()
		for node in conceal:
			if is_instance_valid(node): node.hide()
		incoming.process_mode=previous_mode
		if page_turn==turning: page_turn=null
		sync_story_context()
	sync_story_context()
	turning.start(style,incoming,discard+conceal,finish)

func sync_story_context() -> void:
	var suspended:=is_instance_valid(page_turn) or is_instance_valid(overlay) or is_instance_valid(lights)
	music.suspend_dialogue(suspended,is_instance_valid(overlay) or is_instance_valid(lights))
	if is_instance_valid(contract_page): contract_page.suspend(suspended)

func lay_out_first_lamp() -> void:
	progress.stage="lamp"
	progress.erase("reading")
	progress.erase("lamp_line")
	write_progress()
	show_first_lamp()

func show_first_lamp() -> void:
	clear("lamp")
	lamp_scene=preload("res://first_lamp.gd").new()
	page.add_child(lamp_scene)
	lamp_scene.setup(self)
	if is_instance_valid(page_turn) and page_turn.style=="story_to_lamp":
		page_turn.set_wick(lamp_scene.transition_wick())

func finish_first_lamp() -> void:
	if screen!="lamp" or progress.stage!="lamp": return
	if replaying_prologue:
		title()
		return
	progress.stage="prep"
	progress.erase("lamp_line")
	write_progress()
	var flame:Vector2=lamp_scene.transition_wick()
	battle()
	if is_instance_valid(page_turn) and page_turn.style=="lamp_to_map":
		page_turn.set_wick(flame)

func _ready() -> void:
	get_window().title="%s　v%s"%[ProjectSettings.get_setting("application/config/name"),ProjectSettings.get_setting("application/config/version")]
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if "--qa-profile" in OS.get_cmdline_user_args():
		save_path="user://watch-qa.json"
		archive_path="user://watch-qa.cfg"
	elif OS.has_feature("watchfort_preview"):
		save_path=PREVIEW_SAVE
		archive_path=PREVIEW_SETTINGS
	theme=Folio.make_theme()
	heading_face.base_font=BODY
	heading_face.variation_embolden=.38
	heading_face.spacing_glyph=1
	music=Chimes.new()
	add_child(music)
	load_preferences()
	progress=load_progress()
	title()

func load_progress() -> Dictionary:
	var source:=save_path
	if source==PREVIEW_SAVE and not FileAccess.file_exists(source) and not FileAccess.file_exists(source+".bak"):
		source=STANDARD_SAVE
	for file in [source,source+".bak"]:
		if not FileAccess.file_exists(file): continue
		var data=JSON.parse_string(FileAccess.get_file_as_string(file))
		if not data is Dictionary or data.get("v")!=1: continue
		if not data.get("stage","") in ["contract","story","gate","lamp","prep","lost","report","coda","end"]: continue
		if not int(data.get("wave",-1)) in [0,1,2] or not data.get("base") is Dictionary: continue
		if data.stage in ["lamp","prep","lost","report"] and not data.get("route","") in ROUTES: continue
		if data.stage in ["report","coda","end"] and not data.get("result") is Dictionary: continue
		if data.stage=="contract" and int(data.wave)!=0: continue
		if data.stage in ["gate","coda"] and int(data.wave)!=2: continue
		return data
	return {}

func write_progress() -> void:
	if not drill.is_empty() or replaying_prologue or replaying_coda: return
	var target:=ProjectSettings.globalize_path(save_path)
	var file:=FileAccess.open(target+".tmp",FileAccess.WRITE)
	if file==null: return
	file.store_string(JSON.stringify(progress))
	file.flush()
	var err:=file.get_error()
	file.close()
	if err!=OK: return
	if FileAccess.file_exists(target):
		if FileAccess.file_exists(target+".bak"): DirAccess.remove_absolute(target+".bak")
		if DirAccess.rename_absolute(target,target+".bak")!=OK: return
	DirAccess.rename_absolute(target+".tmp",target)

func layer(parent:Node) -> Control:
	var box:=Control.new()
	parent.add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return box

func panel(parent:Control,x:float,y:float,w:float,h:float,color:Color) -> ColorRect:
	var rect:=ColorRect.new()
	rect.position=Vector2(x,y)
	rect.size=Vector2(w,h)
	rect.color=color
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect

func folio(parent:Control,x:float,y:float,w:float,h:float,surface:String) -> Folio:
	var mount:=Folio.new()
	mount.kind=surface
	mount.position=Vector2(x,y)
	mount.size=Vector2(w,h)
	mount.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(mount)
	return mount

func label(parent:Control,txt:String,x:float,y:float,w:float,h:float,pt:int,ink:Color,heading:bool=false) -> Label:
	var l:=Label.new()
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.language="zh_CN"
	var face:Font=BODY
	if heading:
		face=Folio.BRUSH if pt>=32 else heading_face
	l.add_theme_font_override("font",face)
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",ink)
	l.add_theme_constant_override("line_spacing",3)
	l.position=Vector2(x,y)
	l.size=Vector2(w,h)
	l.text=txt
	parent.add_child(l)
	return l

func button(parent:Control,txt:String,x:float,y:float,w:float,h:float,act:Callable,primary:bool=false,pt:int=21) -> Button:
	var b:=Folio.Action.new()
	parent.add_child(b)
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.text=txt
	b.theme_type_variation=&"SealAction" if primary else &"FolioAction"
	b.add_theme_font_override("font",heading_face if primary and pt>=22 else BODY)
	b.add_theme_font_size_override("font_size",pt)
	if primary and w>=195 and txt.length()*pt+77<w:
		b.add_boat_print(mini(51,int(h*.84)))
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(act)
	return b

func clear(kind:String) -> void:
	var from_departure:=overlay_heading=="出埠前" and kind=="battle"
	var from_desk_record:=screen=="title" and not is_instance_valid(overlay) and kind in ["contract","story","gate","lamp","battle","lost","report","ending","factions"]
	if is_instance_valid(contract_page):
		contract_page.suspend(true)
		contract_page=null
	if screen!="battle" or kind not in ["report","drill_result"]: landing_line={}
	music.set_scene_theme(false)
	if is_instance_valid(page_turn): page_turn._process(1.0)
	var retired:Array=[]
	if is_instance_valid(overlay):
		overlay.process_mode=Node.PROCESS_MODE_DISABLED
		retired.append(overlay)
	overlay=null
	overlay_heading=""
	var show_last_impact:=is_instance_valid(board) and board.phase in ["won","lost"] and kind in ["report","lost","drill_result"]
	var gate_beat:Node2D=board.gate_keepsake if show_last_impact and kind=="report" else null
	if is_instance_valid(page):
		page.process_mode=Node.PROCESS_MODE_DISABLED
		retired.append(page)
		if show_last_impact: board.process_mode=Node.PROCESS_MODE_ALWAYS
	board=null
	waystone_overlay=null
	escort_road_label=null
	crossing_listener=null
	crossing_slip=null
	crossing_trace=null
	crossing_sign_id=-1
	crossing_hold=0.0
	crossing_answer_playing=false
	first_watch_coach=null
	dike_coach=null
	shoe_coach=null
	post_watch_flags=null
	guard_roll=null
	lamp_scene=null
	story_portrait=null
	dialogue_flow=null
	quay_scene=null
	return_walk=null
	final_record={}
	coda_edition=false
	bindery_memory=null
	witness_plate=null
	witness_length=0
	witness_opening=false
	first_escort_reading=false
	second_post_reading=false
	story_time=null
	continuous_reading=null
	read_button=null
	option_layer=null
	build_buttons.clear()
	hovered_build=-1
	focused_build=-1
	prefer_hovered_build=true
	courier_button=null
	var previous_screen:=screen
	screen=kind
	page=layer(self)
	if not retired.is_empty():
		var style:="scene"
		if from_desk_record: style="desk_to_record"
		if from_departure: style="dispatch_to_map"
		if previous_screen=="story" and kind=="lamp": style="story_to_lamp"
		if previous_screen=="lamp" and kind=="battle": style="lamp_to_map"
		if previous_screen=="battle" and kind in ["report","lost","drill_result"]: style="battle_to_report"
		turn_leaf(style,page,retired)
		if show_last_impact: page_turn.hold_for_ink()
		if is_instance_valid(gate_beat) and gate_beat.age()<gate_beat.paper_after:
			page_turn.keep_gate_in_view(gate_beat.global_position,gate_beat.paper_after-gate_beat.age())

func painting(texture:Texture2D,kind:String) -> void:
	var plate:=TextureRect.new()
	plate.texture=texture
	plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.size=Vector2(1280,720)
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(plate)
	var atmosphere:=Atmosphere.new()
	atmosphere.kind=kind
	page.add_child(atmosphere)

func restore_campaign_bookmark() -> void:
	progress=bookmarked_campaign
	bookmarked_campaign={}
	drill=""
	departure_mail_mark=-1
	replaying_prologue=false
	replaying_coda=false

func title() -> void:
	var return_to := "Primary"
	if not drill.is_empty():
		desk_last_drill = "lesson_" + route if drill == "lesson" else drill
		return_to = "MapEntry"
	elif replaying_prologue:
		return_to = "Replay"
	if not drill.is_empty() or replaying_prologue or replaying_coda:
		restore_campaign_bookmark()
	clear("title")
	var desk=preload("res://writing_desk.gd").new()
	page.add_child(desk)
	desk.setup(self,return_to)

func leave_title() -> void:
	if screen!="title" or is_instance_valid(overlay): return
	screen="closing_title"
	set_process_input(false)
	page.process_mode=Node.PROCESS_MODE_DISABLED
	music.stop_score()
	var shade:=ColorRect.new()
	shade.name="ClosingDesk"
	shade.color=Color("#101512")
	shade.modulate.a=0.0
	shade.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fade:=shade.create_tween().set_ignore_time_scale(true)
	fade.tween_property(shade,"modulate:a",1.0,.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_callback(get_tree().quit)

func open_departure(id:String,review:bool=false) -> void:
	if id not in ["dike_post","reed_mail"]: return
	if review:
		if screen!="battle" or drill!=id or not is_instance_valid(board) or board.phase!="prep" or overlay_heading!="守更汛报": return
	elif screen!="title" or overlay_heading!="城图推演": return
	open_overlay("出埠前",false)
	var stage:=preload("res://departure_scene.gd").new()
	overlay.add_child(stage)
	stage.setup(self,id,review)

func close_departure(id:String,review:bool) -> void:
	if overlay_heading!="出埠前": return
	if review:
		open_tidebook()
		var again:=overlay.find_child("ReopenDeparture",true,false) as Button
		if again: again.grab_focus()
	else: Drills.choices(self,id)

func finish_departure(id:String,review:bool,tag:int) -> void:
	if overlay_heading!="出埠前": return
	if review: close_overlay()
	else: start_drill(id)
	if id=="reed_mail" and tag>=0 and tag<preload("res://reed_letters.gd").MARKS.size():
		var slip=page.get_node_or_null("ReedMailSlip")
		if slip:
			slip.inspect(tag)
			departure_mail_mark=tag
			slip.tabs[tag].grab_focus()

func start_drill(id:String,practice_route:String="homes") -> void:
	if not Drills.DATA.has(id): return
	departure_mail_mark=-1
	var open_bench:=id=="shoe_lane" and drill!=id
	if drill.is_empty(): bookmarked_campaign=progress
	drill=id
	var spec:Dictionary=Drills.DATA[id]
	wave=spec.wave
	route=practice_route if id=="lesson" and practice_route in ["homes","books"] else spec.get("route","homes")
	faction=spec.faction
	progress={"stage":"prep","wave":wave,"route":route,"faction":faction,"base":{"oil":spec.oil}}
	if open_bench: preload("res://shoe_lane_story.gd").new().open(self)
	else: battle()

func replay_prologue() -> void:
	if screen!="title" or progress.is_empty(): return
	bookmarked_campaign=progress
	replaying_prologue=true
	new_campaign()

func new_campaign() -> void:
	progress={"v":1,"wave":0,"stage":"contract","contract_edition":1,"base":{},"route":"","plans":[],"faction":"ferry","quay_invitation":"open","rewinds":[0,0,0]}
	write_progress()
	resume_campaign()

func resume_campaign() -> void:
	wave=int(progress.wave)
	route=progress.get("route","")
	faction=str(progress.get("faction",""))
	if not Factions.DATA.has(faction):
		faction=""
		if wave==0 and progress.stage in ["contract","story"]:
			faction="ferry"
			progress.faction=faction
			progress.quay_invitation="open"
			write_progress()
		elif progress.stage!="end" and not (progress.stage=="report" and wave==2):
			open_company_book()
			return
	match progress.stage:
		"contract": open_contract()
		"story": story()
		"gate": open_threshold_event()
		"coda": story()
		"lamp": show_first_lamp()
		"prep": battle()
		"lost": lost_page()
		"report": report()
		"end": ending()

func open_contract() -> void:
	clear("contract")
	contract_page=preload("res://contract_prologue.gd").new()
	page.add_child(contract_page)
	contract_page.bookmark_changed.connect(func(cursor:int):
		if progress.get("contract_page",0)!=cursor:
			progress.contract_page=cursor
			write_progress())
	contract_page.pause_requested.connect(pause_menu)
	contract_page.finished.connect(func():
		if screen!="contract": return
		progress.erase("contract_page")
		progress.stage="story"
		write_progress()
		story(), CONNECT_ONE_SHOT)
	var cursor=progress.get("contract_page",0)
	contract_page.setup(self,int(cursor) if cursor is float or cursor is int else 0)
	sync_story_context()

func open_threshold_event() -> void:
	clear("gate")
	contract_page=preload("res://threshold_event.gd").new()
	page.add_child(contract_page)
	contract_page.pause_requested.connect(pause_menu)
	contract_page.finished.connect(func():
		if screen!="gate": return
		progress.stage="story"
		var mark:Dictionary=progress.get("reading",{}).duplicate()
		mark.line=int(mark.get("line",0))+1
		progress.reading=mark
		write_progress()
		story(), CONNECT_ONE_SHOT)
	contract_page.setup(self)
	sync_story_context()

func open_company_book() -> void:
	var at_quay:bool=wave==0 and progress.stage=="report" and progress.get("quay_invitation","")=="open"
	clear("factions")
	selection=faction if Factions.DATA.has(faction) else "ferry"
	var book:=FactionPage.new()
	page.add_child(book)
	book.setup(self,at_quay)

func join_faction() -> void:
	if screen!="factions" or not Factions.DATA.has(selection): return
	progress.faction=selection
	if wave==0 and progress.stage=="report" and progress.get("quay_invitation","")=="open":
		progress.quay_invitation="joined"
	write_progress()
	music.play("page")
	resume_campaign()

func chapter_name() -> String:
	if not drill.is_empty(): return Drills.DATA[drill].name
	return CH_NUM[wave]+" · "+str(Chronicle.CHAPTERS[wave].title)

func top_buttons() -> void:
	if Factions.DATA.has(faction):
		button(page,Factions.DATA[faction].name,852,29,166,40,faction_info,false,18)
	button(page,"史料",1034,29,91,40,history,false,18)
	button(page,"暂停",1138,29,96,40,pause_menu,false,18)

func story() -> void:
	clear("story")
	var in_coda:bool=progress.stage=="coda"
	var testimony:Array=[]
	if wave>0 and not in_coda and progress.get("contract_edition",0)==1:
		var bookmark=progress.get("reading",{})
		# An open old chapter keeps its numbered sentences, even after another save.
		witness_opening=not bookmark is Dictionary or bookmark.is_empty() or bookmark.get("witness_version",0)==1
		if witness_opening:
			first_escort_reading=wave==1 and (not bookmark is Dictionary or bookmark.is_empty() or bookmark.get("first_escort_version",0)==1)
			testimony=WatchWitness.passage(wave,progress,first_escort_reading)
			if wave==2 and not testimony.is_empty() and (not bookmark is Dictionary or bookmark.is_empty() or bookmark.get("second_post_version",0)==1):
				var post_lines:Array=preload("res://second_post_memory.gd").passage(progress)
				second_post_reading=not post_lines.is_empty()
				testimony.append_array(post_lines)
		witness_length=testimony.size()
	if wave==0:
		quay_scene=preload("res://quay_story.gd").new()
		page.add_child(quay_scene)
	elif in_coda:
		return_walk=preload("res://return_walk.gd").new()
		page.add_child(return_walk)
	else:
		painting(preload("res://art/menders_room.png") if wave==1 else STREET,"bindery" if wave==1 else "story")
		if wave==1 and progress.get("contract_edition",0)==1:
			bindery_memory=preload("res://bindery_memory.gd").new()
			page.add_child(bindery_memory)
		if witness_length>0:
			witness_plate=TextureRect.new()
			witness_plate.name="WitnessStill"
			witness_plate.texture=preload("res://art/contract/witness_quay.webp") if wave==1 else preload("res://art/contract/witness_desk.webp")
			witness_plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			witness_plate.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			witness_plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
			page.add_child(witness_plate)
			witness_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			witness_plate.hide()
	dialogue_journal=preload("res://dialogue_journal.gd").new()
	var chapter:Dictionary=Chronicle.CHAPTERS[wave]
	if wave==0:
		var place:=label(page,"%s　·　%s"%[chapter.title,chapter.time],59,31,595,44,23,PAPER)
		place.add_theme_constant_override("outline_size",4)
		place.add_theme_color_override("font_outline_color",Color("#273732aa"))
	else:
		top_buttons()
		dialogue_journal.attach(self)
		var caption:=label(page,"尾声　我在后头" if in_coda else chapter_name(),52,21,800,58,39,PAPER,true)
		story_time=label(page,"上河旧埠　·　天将亮" if in_coda else chapter.time,54,79,780,37,20,GOLD)
		for heading:Label in [caption,story_time]:
			heading.add_theme_constant_override("outline_size",4)
			heading.add_theme_color_override("font_outline_color",Color("#22312fd9"))
	folio(page,48,490,1184,185,"dialogue")
	read_button=Button.new()
	page.add_child(read_button)
	read_button.flat=true
	read_button.position=Vector2(0,117)
	read_button.size=Vector2(1280,603)
	read_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for key in ["normal","hover","pressed","focus"]: read_button.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	read_button.pressed.connect(advance)
	if wave>0 and not in_coda:
		story_portrait=preload("res://ledger_portrait.gd").new()
		story_portrait.position=Vector2(82,500)
		story_portrait.size=Vector2(60,70)
		page.add_child(story_portrait)
	speaker=label(page,"",117 if wave==0 else 158,506,858,46,28,GOLD,true)
	line=label(page,"",117,566,1038,69,24,PAPER)
	dialogue_flow=preload("res://dialogue_flow.gd").new()
	page.add_child(dialogue_flow)
	dialogue_flow.setup(line,speaker)
	prompt=label(page,"点击继续　›",91,631,1035,31,17,GOLD)
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	if wave==0:
		continuous_reading=reading_link("连读",106,100,toggle_continuous_reading)
		dialogue_journal.attach(self,true)
		if Factions.DATA.has(faction):
			reading_link(Factions.DATA[faction].name,287,105,faction_info)
		reading_link("史料",402,63,history)
		reading_link("暂停",475,63,pause_menu)
	else:
		continuous_reading=button(page,"连读",89,633,96,31,toggle_continuous_reading,false,16)
	continuous_reading.toggle_mode=true
	continuous_reading.tooltip_text="自动往下读，遇到抉择会停下来"
	restore_reading_mode()
	choice_line=false
	line_index=0
	if in_coda:
		spoken=Chronicle.CONTRACT_CODA.duplicate()
		var mark=progress.get("reading",{})
		coda_edition=not mark is Dictionary or mark.is_empty() or mark.get("coda_version",0)==1
		if coda_edition:
			final_record=FinalRegister.record(progress)
			return_walk.recorded_route=return_walk.attested_take(progress)
			var memory:Array=FinalRegister.coda_lines(final_record)
			var message:=gate_message_recording()
			if not message.is_empty(): memory.append(["闻溪",message])
			spoken=spoken.slice(0,-1)+memory+spoken.slice(-1)
		restore_story_position(chapter)
		read_button.grab_focus()
		return
	var chapter_lines:Array=Chronicle.contract_opener(wave,chapter.opener) if progress.get("contract_edition",0)==1 else chapter.opener
	spoken=chapter_lines.duplicate()
	var with_company:bool=wave>0 and Factions.DATA.has(faction)
	if with_company:
		var company:Dictionary=Factions.DATA[faction]
		spoken.append([company.leader,company.wave_lines[wave]])
	if witness_opening:
		if wave==2 and progress.get("lantern_visit","")=="whole": testimony.append(LIGHTS_RETURN)
		spoken=testimony+spoken
	elif wave>0:
		var prev:Dictionary=progress.base
		if int(prev.get("missed",0))>0:
			var missing_line:="上一更有几个格子没按上手印。我把那页折了一个角，等有消息，再替他们添回来。"
			if prev.get("route")=="books": missing_line="上一更没到的书箱，我在箱号旁按了个手印。哪天补齐，翻这沾了朱砂的一角，就能找着。"
			spoken.push_front(["阿砚",missing_line])
		elif prev.get("route")=="homes":
			spoken.push_front(["船娘阿缨","刚才回到家的街坊，把用剩的油都匀给了咱们。你看，那一排灯还亮着。"])
		else:
			spoken.push_front(["阿砚","上一更送到的箱子已经打开了。靠门的孩子念出一个字，门外就有人跟着应一声。"])
		if wave==1 and prev.get("route","") in ROUTES:
			spoken.insert(1,Chronicle.BINDERY_ARRIVAL[prev.route])
		if wave==2 and progress.get("lantern_visit","")=="whole":
			spoken.insert(1,LIGHTS_RETURN)
	var prefix_size:=spoken.size()-chapter_lines.size()-int(with_company)
	restore_story_position(chapter,prefix_size)
	if read_button.visible: read_button.grab_focus()

func reading_link(caption:String,x:float,w:float,action:Callable,y:float=635,pt:int=16,parent:Control=null) -> Button:
	var tab:=Button.new()
	tab.text=caption
	tab.position=Vector2(x,y)
	tab.size=Vector2(w,30 if y==635 else 41)
	if screen=="title": tab.alignment=HORIZONTAL_ALIGNMENT_LEFT
	tab.flat=true
	tab.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tab.add_theme_font_override("font",BODY)
	tab.add_theme_font_size_override("font_size",pt)
	tab.add_theme_color_override("font_color",Color("#ddd2bc") if screen=="title" else GOLD)
	for state in ["font_hover_color","font_pressed_color","font_focus_color"]:
		tab.add_theme_color_override(state,PAPER)
	for state in ["normal","pressed","hover","hover_pressed"]:
		tab.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var focus:=StyleBoxFlat.new()
	focus.draw_center=false
	focus.border_color=GOLD
	focus.border_width_bottom=1
	tab.add_theme_stylebox_override("focus",focus)
	(parent if parent else page).add_child(tab)
	tab.pressed.connect(action)
	return tab

func restore_reading_mode() -> void:
	var automatic:bool=progress.get("prologue_auto",true)==true if wave==0 else progress.get("watch_auto",false)==true
	continuous_reading.set_pressed_no_signal(automatic)
	continuous_reading.text="停下连读" if automatic else "连读"

func quay_beat() -> int:
	if choice_line or progress.get("contract_edition",0)!=1: return line_index
	var entry:Array=spoken[line_index]
	var base:Array=Chronicle.CHAPTERS[0].opener
	var beat:=base.find(entry)
	if beat>=0: return beat
	if Chronicle.CONTRACT_PASSAGES.quay_work.has(entry): return 3
	var boat_line:int=Chronicle.CONTRACT_PASSAGES.quay.find(entry)
	return base.size()+boat_line if boat_line>=0 else base.size()+1

func show_sentence() -> void:
	if is_instance_valid(quay_scene): quay_scene.follow(quay_beat(),choice_line,route,spoken[line_index][0])
	dialogue_flow.begin_line(spoken[line_index][0])
	speaker.text=spoken[line_index][0]
	if is_instance_valid(story_portrait): story_portrait.present(speaker.text)
	line.size.x=914 if choice_line else 1038
	start_reading(spoken[line_index][1])
	follow_return_walk()
	remember_sentence("departure" if choice_line else "opener")

func follow_return_walk() -> void:
	if not is_instance_valid(return_walk): return
	var memory:Texture2D
	if line_index>=Chronicle.CONTRACT_CODA.size()-1 and line_index<Chronicle.CONTRACT_CODA.size()-1+FinalRegister.coda_lines(final_record).size() and final_record.get("identity","")=="arrived":
		memory=return_walk.FAMILY if final_record.route=="homes" else return_walk.REGISTER
	return_walk.follow(line_index,line.text.left(line.visible_characters),memory)
	if memory!=null: story_time.text="录音里的第三更　·　堡门内"
	elif return_walk.current.texture==return_walk.ROOM: story_time.text="温州上河　·　2026 年，清晨"
	elif return_walk.current.texture==return_walk.STEPS: story_time.text="上河渡阶　·　两个人的脚步"
	else: story_time.text="上河旧埠　·　天将亮"
	if line.visible_characters>=line.text.length():
		var detail:String=return_walk.gate_caption(speaker.text,line.text)
		if not detail.is_empty(): story_time.text=detail

func remember_sentence(part:String) -> void:
	var mark:={"part":part,"line":line_index}
	if progress.stage=="story" and progress.get("contract_edition",0)==1: mark.cast_script_version=1
	if wave==0: mark.script_version=2
	if witness_opening: mark.witness_version=1
	if first_escort_reading: mark.first_escort_version=1
	if second_post_reading: mark.second_post_version=1
	if coda_edition: mark.coda_version=1
	if progress.get("reading",{})==mark: return
	progress.reading=mark
	write_progress()

func restore_story_position(chapter:Dictionary,chapter_start:int=-1) -> void:
	var mark=progress.get("reading",{})
	if not mark is Dictionary: mark={}
	var part=mark.get("part","opener")
	var saved_line=mark.get("line",0)
	var cursor:=int(saved_line) if saved_line is float or saved_line is int else 0
	if wave==0 and not mark.is_empty() and not mark.has("script_version") and part!="offer":
		# Match the old bookmark to the same incident in the expanded conversation.
		var beats:=[0,3,4,4,5,6,9,11,14,15,16,17,18,20,21,25,26,27,28,31,31]
		if part=="departure":
			beats=[0,1,2,3,4,5,7] if route=="homes" else [0,1,4,5,6,6,7]
		cursor=beats[clampi(cursor,0,beats.size()-1)]
	if chapter_start>=0 and cursor>=chapter_start and part=="opener" and not mark.is_empty() and progress.get("contract_edition",0)==1 and mark.get("cast_script_version",0)==0:
		var legacy:Array=Chronicle.contract_opener(wave,chapter.opener,false)
		var revised:Array=Chronicle.contract_opener(wave,chapter.opener)
		var offset:=cursor-chapter_start
		if offset>=legacy.size():
			cursor+=revised.size()-legacy.size()
		else:
			var same_line:=revised.find(legacy[offset])
			if same_line>=0: cursor=chapter_start+same_line
	if part=="offer" or (part=="departure" and route in ROUTES):
		for entry in spoken: dialogue_journal.note(entry[0],entry[1])
		if part=="offer":
			line_index=spoken.size()-1
			show_route_question(chapter)
			return
		dialogue_journal.note(chapter.asker,chapter.question)
		dialogue_journal.note("你的选择",chapter[route])
		start_departure(chapter,cursor)
		return
	line_index=clampi(cursor,0,spoken.size()-1)
	for i in line_index: dialogue_journal.note(spoken[i][0],spoken[i][1])
	show_sentence()

func toggle_continuous_reading() -> void:
	continuous_reading.text="停下连读" if continuous_reading.button_pressed else "连读"
	if wave==0:
		progress.prologue_auto=continuous_reading.button_pressed
	else:
		progress.watch_auto=continuous_reading.button_pressed
	write_progress()
	reading_hold=0.0
	if line.visible_characters==line.text.length():
		prompt.text="连读中" if continuous_reading.button_pressed else "点击继续　›"
	read_button.grab_focus()

func start_reading(words:String) -> void:
	if is_instance_valid(bindery_memory):
		bindery_memory.present(words)
		story_time.text="明 · 嘉靖三十八年（1559），永昌堡将成" if bindery_memory.scene=="wall" else Chronicle.CHAPTERS[wave].time
	if is_instance_valid(witness_plate):
		if not choice_line and not is_instance_valid(option_layer) and line_index<witness_length:
			witness_plate.show()
			story_time.text="二更 · 补书房外的水阶" if wave==1 else "破晓前 · 门边的记名桌"
		else:
			if wave==2: story_time.text=Chronicle.CHAPTERS[wave].time
			var departing:=witness_plate
			witness_plate=null
			if departing.visible:
				var dissolve:=departing.create_tween()
				dissolve.tween_property(departing,"modulate:a",0.,.25).set_trans(Tween.TRANS_SINE)
				dissolve.tween_callback(departing.queue_free)
			else: departing.queue_free()
	dialogue_journal.note(speaker.text,words)
	line.text=words
	line.visible_characters=1
	next_glyph_in=.13
	reading_hold=0.0
	prompt.text="点一下读完　›"

func _process(delta:float) -> void:
	if is_instance_valid(lights) or is_instance_valid(page_turn): return
	if is_instance_valid(overlay): return
	if screen=="battle" and crossing_listener!=null and board.phase=="running":
		listen_at_crossing(delta)
		return
	if screen!="story" or not is_instance_valid(line): return
	var count:=line.text.length()
	if line.visible_characters>=count or line.visible_characters<0:
		if is_instance_valid(continuous_reading) and continuous_reading.button_pressed and not is_instance_valid(option_layer):
			reading_hold+=delta
			var rest:=clampf(count*.086,2.1,6.5) if reading_rate==ReadingPace.WHOLE_LINE else clampf(count*.053,1.8,4.8)
			if wave==0:
				# A line stays on stage after the ink settles; allow time to look up at the listener.
				var seconds_per_glyph:float=[.135,.104,.07,.15][reading_rate]
				rest=clampf(count*seconds_per_glyph,2.2,10.0)
				if not choice_line and quay_beat() in [10,13,16,23,25]:
					rest+=.75
			if reading_hold>=rest: advance()
		return
	next_glyph_in=ReadingPace.tick(line,next_glyph_in,delta,reading_rate)
	follow_return_walk()
	if line.visible_characters==count: complete_reading()

func complete_reading() -> void:
	line.visible_characters=line.text.length()
	follow_return_walk()
	if is_instance_valid(option_layer):
		reveal_offer()
	else: prompt.text="连读中" if continuous_reading.button_pressed else "点击继续　›"

func reveal_offer() -> void:
	read_button.hide()
	prompt.text=""
	dialogue_flow.start_offer()

func advance() -> void:
	if screen!="story" or is_instance_valid(overlay): return
	if line.visible_characters<line.text.length():
		dialogue_flow.finish_motion()
		complete_reading()
	elif is_instance_valid(option_layer):
		return
	elif not choice_line and wave==2 and progress.stage=="story" and progress.get("contract_edition",0)==1 and line.text==Chronicle.GATE_RETURN_LINE:
		progress.stage="gate"
		write_progress()
		open_threshold_event()
	elif line_index+1<spoken.size():
		line_index+=1
		show_sentence()
		if wave==0 and not choice_line and quay_beat()==28: music.play("seal")
	elif progress.stage=="coda":
		if replaying_coda:
			restore_campaign_bookmark()
			ending()
			return
		progress.stage="end"
		progress.erase("reading")
		write_progress()
		ending()
	elif choice_line:
		if wave==0: lay_out_first_lamp()
		else:
			progress.stage="prep"
			progress.erase("reading")
			write_progress()
			battle()
	else:
		show_route_question(Chronicle.CHAPTERS[wave])

func show_route_question(chapter:Dictionary) -> void:
	continuous_reading.set_pressed_no_signal(false)
	continuous_reading.text="连读"
	continuous_reading.hide()
	if is_instance_valid(quay_scene): quay_scene.establish()
	option_layer=layer(page)
	prompt.text=""
	dialogue_flow.begin_line(chapter.asker)
	speaker.text=chapter.asker
	if is_instance_valid(story_portrait): story_portrait.present(chapter.asker)
	start_reading(chapter.question)
	var first:=make_choice(chapter.homes,true,222)
	var second:=make_choice(chapter.books,false,297)
	dialogue_flow.offer(first,second)
	remember_sentence("offer")

func make_choice(caption:String,homes:bool,y:float) -> Button:
	var slip=preload("res://choice_slip.gd").new()
	option_layer.add_child(slip)
	# Leave the open channel and the people under the eaves in sight.
	slip.position=Vector2(414 if wave==0 else (744 if wave==1 else 67),y)
	slip.size=Vector2(468,60)
	var answer:=""
	if wave==0: answer="小杏，把手给阿缨。我来搭板。" if homes else "周叔，我们先接你肩上的箱子。"
	var carried:Dictionary=progress.get("prep",progress.get("base",{}))
	var integrity:=clampi(int(carried.get("integrity",Defense.MAX_INTEGRITY)),1,Defense.MAX_INTEGRITY)
	var stock:="现有灯油 %d 份"%maxi(0,int(carried.get("oil",9)))
	var effect:="每户添油 1 份"
	var keepsake:=str(Chronicle.KEEPSAKES[wave].homes[0])
	if not homes:
		keepsake=BOOK_CARGO[wave]
		stock="城防 %d/%d"%[integrity,Defense.MAX_INTEGRITY]
		effect="每箱补城防 1 点"
		if integrity==Defense.MAX_INTEGRITY:
			stock+=" · 已满"
			effect="受损后每箱补 1 点"
	slip.configure(caption,homes,BODY,answer,keepsake,stock,effect)
	slip.focus_entered.connect(dialogue_journal.remember_choice.bind(slip))
	slip.pressed.connect(choose_route.bind("homes" if homes else "books"))
	return slip

func choose_route(which:String) -> void:
	if not is_instance_valid(option_layer) or which not in ROUTES: return
	route=which
	progress.route=route
	dialogue_flow.withdraw(option_layer,0 if which=="homes" else 1)
	option_layer=null
	var chapter:Dictionary=Chronicle.CHAPTERS[wave]
	dialogue_journal.note("你的选择",chapter[route])
	start_departure(chapter,0)
	music.play("oar" if wave==0 else "seal")

func start_departure(chapter:Dictionary,cursor:int) -> void:
	spoken=chapter.home_departure if route=="homes" else chapter.book_departure
	if progress.get("contract_edition",0)==1: spoken=Chronicle.contract_departure(wave,route,spoken)
	line_index=clampi(cursor,0,spoken.size()-1)
	choice_line=true
	for i in line_index: dialogue_journal.note(spoken[i][0],spoken[i][1])
	continuous_reading.show()
	restore_reading_mode()
	read_button.show()
	read_button.grab_focus()
	show_sentence()
	var keepsake:=preload("res://branch_keepsake.gd").new()
	keepsake.name="BranchKeepsake"
	keepsake.position=Vector2(1064,507)
	keepsake.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(keepsake)
	keepsake.setup(wave,route)

func battle() -> void:
	clear("battle")
	# A running defense resumes from deployment, even after an ordinary quit.
	# Its signed voice is a memory until someone answers on this crossing.
	if CrossingImprints.retire(progress,wave,route): write_progress()
	var cloth:=TextureRect.new()
	cloth.texture=Folio.CLOTH_ART
	cloth.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cloth.stretch_mode=TextureRect.STRETCH_SCALE
	cloth.size=Vector2(1280,720)
	cloth.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(cloth)
	board=Defense.new()
	board.mode=drill if not drill.is_empty() and drill!="lesson" else "story"
	page.add_child(board)
	var allow_waystone:bool=drill.is_empty() and progress.get("contract_edition",0)==1 and wave in [1,2]
	board.setup(wave,route,progress.get("prep",progress.base),faction,allow_waystone,allow_waystone and wave==2,
		wave==0 and (drill=="lesson" or (drill.is_empty() and progress.get("contract_edition")==1)))
	var homeward_guide:=preload("res://homeward_guide.gd").new()
	board.add_child(homeward_guide)
	homeward_guide.setup(board)
	var route_guide:=preload("res://route_guide.gd").new()
	route_guide.name="RouteGuide"
	page.add_child(route_guide)
	route_guide.setup(self,board,progress.get("breach_note",{}))
	if board.waystone_available:
		waystone_overlay=preload("res://waystone_overlay.gd").new()
		waystone_overlay.name="WaystoneOverlay"
		page.add_child(waystone_overlay)
		waystone_overlay.setup(self,board)
		waystone_overlay.lane_requested.connect(choose_waystone)
		route_guide.view_changed.connect(waystone_overlay.queue_redraw)
	if board.final_party_id>=0:
		var post:=preload("res://pennon_post.gd").new()
		post.name="PennonPost"
		page.add_child(post)
		post.setup(self,board)
		var party_flag:=preload("res://final_party_flag.gd").new()
		party_flag.name="FinalPartyFlag"
		page.add_child(party_flag)
		party_flag.setup(self,board)
	panel(page,35,25,4,42,RED)
	var chapter_heading:=label(page,chapter_name(),51,17,438,60,35,PAPER,true)
	if drill.is_empty() and crossing_page_state(wave,route).memory_id>=0:
		var left:=361 if wave==0 else 486
		chapter_heading.size.x=left-chapter_heading.position.x-8
		var echo:=button(page,"翻看旧印",left,29,124,40,open_crossing.bind(wave,route,false,true),false,18)
		echo.tooltip_text="翻开先前盖过印的那一页，听一听桥头留下的声音。"
	var manual:=button(page,"守城手册",622,29,115,40,open_tower_manual,false,18)
	manual.name="TowerManualButton"
	if board.final_party_id>=0 and gate_message_editable():
		chapter_heading.size.x=292
		chapter_heading.autowrap_mode=TextServer.AUTOWRAP_OFF
		var measured:=chapter_heading.get_theme_font("font").get_string_size(chapter_heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x
		if measured>288: chapter_heading.add_theme_font_size_override("font_size",floori(35*288.0/measured))
		courier_button=button(page,"捎句口信",352,29,125,40,follow_gate_message,false,18)
		courier_button.name="GateMessageShortcut"
	manual.tooltip_text="查看八种设施的图解、用法与推荐位置"
	var intel:=button(page,"汛报",748,29,90,40,open_tidebook,false,18)
	intel.tooltip_text="停下城图，查看来墨顺序、塔台连携和本更约定"
	top_buttons()
	folio(page,896,90,344,565,"paper")
	label(page,"守城簿",916,100,154,44,30,INK,true)
	panel(page,917,146,298,1,Folio.RULE)
	if board.route_total>0:
		escort_road_label=label(page,"",1061,106,155,35,17,RED)
		escort_road_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	tally=preload("res://watch_tally.gd").new()
	page.add_child(tally)
	tally.position=Vector2(915,148)
	tally.size=Vector2(303,85)
	tally.setup(self,board)
	panel(page,916,236,301,1,Color("#ae9674"))
	slot_label=label(page,"",916,241,298,36,24,INK,true)
	tower_hint=label(page,"",917,278,299,48,18,MUTED)
	tower_hint.mouse_filter=Control.MOUSE_FILTER_PASS
	tower_index=TowerFormSheet.IndexSlip.new()
	tower_index.name="TowerFormIndex"
	tower_index.position=Vector2(917,241)
	tower_index.size=Vector2(300,82)
	page.add_child(tower_index)
	tower_index.pressed.connect(open_tower_forms)
	tower_index.hide()
	for i in TOWERS.size():
		var build:=preload("res://tower_build_slip.gd").new()
		page.add_child(build)
		build.position=Vector2(917+(i%2)*153,326+floori(i/2.0)*47)
		build.size=Vector2(147,44)
		build.setup(i)
		build.pressed.connect(build_here.bind(i))
		build_buttons.append(build)
		build.mouse_entered.connect(_build_interest.bind(i,build,true,true))
		build.mouse_exited.connect(_build_interest.bind(i,build,true,false))
		build.focus_entered.connect(_build_interest.bind(i,build,false,true))
		build.focus_exited.connect(_build_interest.bind(i,build,false,false))
	link_title=label(page,"台间连携",917,326,298,27,18,RED,true)
	link_list=label(page,"",917,353,298,49,17,INK)
	order_button=button(page,"",917,416,144,39,turn_order,false,17)
	wick_button=button(page,"",1069,416,148,39,turn_wick,false,17)
	order_button.tooltip_text="切换择影顺序。领头看谁最靠近城门，重墨先照厚影，护送先照拦住队伍的墨影。"
	order_button.tooltip_text+="\n开更后选中照灯，城图上的灯签会指出它实际照中的墨影。双芯照中第二道影时，才会出现「副芯」签。"
	if board.final_party_id>=0:
		order_button.tooltip_text+="末更两队同时受阻时，选「护送优先」的照灯会先照射程内拦住末队的墨影。"
	order_button.accessibility_description=order_button.tooltip_text
	upgrade_button=button(page,"",917,467,164,39,upgrade_here,false,17)
	salvage_button=button(page,"",1090,467,127,39,reclaim_here,false,17)
	salvage_button.tooltip_text="只在布防时可拆。退回建造所用灯油的一半，向下取整。升级用油不退。"
	panel(page,917,517,300,1,Color("#ae9674"))
	faction_skill_button=button(page,"",917,528,300,43,use_company_skill,false,20)
	homeward_note=label(page,"",918,521,297,55,20,RED,true)
	homeward_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	launch=button(page,"请队伍启程",917,582,300,51,watch_action,true,23)
	panel(page,34,674,4,22,RED)
	field_note=label(page,"",49,659,1167,50,19,PAPER)
	if wave==0 and board.mode=="story":
		first_watch_coach=preload("res://first_watch_coach.gd").new()
		page.add_child(first_watch_coach)
		first_watch_coach.setup(self,board)
	elif drill=="dike_post":
		dike_coach=preload("res://dike_coach.gd").new()
		page.add_child(dike_coach)
		dike_coach.setup(self,board)
	elif drill=="shoe_lane":
		shoe_coach=preload("res://shoe_lane_coach.gd").new()
		shoe_coach.name="ShoeLaneCoach"
		page.add_child(shoe_coach)
		shoe_coach.setup(self,board)
	elif drill=="reed_mail":
		var letter_slip:=preload("res://reed_mail_slip.gd").new()
		letter_slip.name="ReedMailSlip"
		page.add_child(letter_slip)
		letter_slip.setup(self,board,route_guide)
		field_note.hide()
	crossing_trace=CrossingTrace.new()
	board.add_child(crossing_trace)
	crossing_trace.setup(board)
	crossing_trace.avoid_guide(route_guide)
	if drill in ["","lesson"]:
		crossing_listener=CrossingListen.new()
		crossing_listener.bind_board(board)
		crossing_slip=CrossingSlip.new()
		page.add_child(crossing_slip)
		crossing_slip.setup(self)
		crossing_slip.recorded.connect(stamp_on_the_road)
		crossing_slip.locate_requested.connect(locate_crossing)
		crossing_slip.visibility_changed.connect(fit_crossing_note)
	if board.first_escort_tracked and board.faction=="ferry":
		var ferry:=preload("res://first_ferry.gd").new()
		ferry.name="FirstFerry"
		page.add_child(ferry)
		ferry.setup(self,board)
	post_watch_flags=preload("res://post_watch_flags.gd").new()
	post_watch_flags.name="PostWatchFlags"
	page.add_child(post_watch_flags)
	post_watch_flags.setup(self,board)
	guard_roll=preload("res://guard_roll.gd").new()
	page.add_child(guard_roll)
	guard_roll.setup(self,board)
	board.changed.connect(refresh_board)
	board.resolved.connect(finish_wave,CONNECT_ONE_SHOT)
	prior_integrity=board.integrity
	if drill=="dike_post": board.select_slot(5)
	refresh_board()
	if drill=="dike_post" and dike_guide_open:
		build_buttons[7].grab_focus()
	elif is_instance_valid(shoe_coach) and shoe_coach.strip.visible:
		shoe_coach.visits[0].grab_focus()
	elif is_instance_valid(first_watch_coach) and first_watch_coach.strip.visible and first_watch_coach.locate.visible:
		first_watch_coach.locate.grab_focus()
	else: launch.grab_focus()

func toggle_first_watch() -> void:
	if not is_instance_valid(first_watch_coach): return
	progress.lesson_folded=not progress.get("lesson_folded",false)
	write_progress()
	refresh_board()

func fit_crossing_note() -> void:
	if is_instance_valid(field_note) and is_instance_valid(crossing_slip):
		field_note.size.x=595 if crossing_slip.visible else 1167

func listen_at_crossing(delta:float) -> void:
	# Keep the ferry directions on screen before the next crossing caption.
	if board.first_escort_pause_left>0.0: return
	crossing_hold=maxf(0,crossing_hold-delta)
	if crossing_sign_id>=0 and crossing_listener.carrier_id!=crossing_sign_id and crossing_listener.record().is_empty():
		crossing_slip.dismiss()
		crossing_sign_id=-1
	var cue:Dictionary=crossing_listener.take_cue(crossing_hold<=0)
	if cue.is_empty(): return
	crossing_sign_id=int(cue.carrier_id)
	var entry:Dictionary=CrossingCalls.CHAPTERS[wave][route]
	crossing_slip.present(entry,"calling" if cue.kind=="call" else "answered")
	crossing_answer_playing=cue.kind=="reply"
	if not crossing_trace.from_roll:
		crossing_trace.trace(crossing_sign_id,cue.kind=="reply",cue.speaker)
	crossing_hold=maxf(2.1,str(cue.words).length()*.19)

func locate_crossing() -> void:
	if screen!="battle" or crossing_listener==null or crossing_listener.carrier_id!=crossing_sign_id: return
	var entry:Dictionary=CrossingCalls.CHAPTERS[wave][route]
	if not crossing_listener.record().is_empty():
		crossing_trace.trace(crossing_sign_id,true,entry.respondent)
	else:
		crossing_trace.trace(crossing_sign_id,false,entry.caller)

func current_crossing_id(index:int,which:String) -> int:
	if screen=="battle" and index==wave and which==route:
		if crossing_listener!=null and crossing_answer_playing:
			return CrossingImprints.carrier(crossing_listener.record().get("carrier_id"),which)
		return -1
	var latest=progress.get("wave",-1)
	if typeof(latest) not in [TYPE_INT,TYPE_FLOAT] or index>latest: return -1
	if index==latest and progress.get("stage") not in ["report","coda","end"] and not (drill=="lesson" and screen=="drill_result"): return -1
	return CrossingImprints.confirmed(progress,index,which)

func crossing_page_state(index:int,which:String) -> Dictionary:
	return CrossingImprints.page(progress,index,which,current_crossing_id(index,which))

func crossing_is_inked(index:int,which:String) -> bool:
	var record:=crossing_page_state(index,which)
	return record.memory_id>=0 or record.current_inked

func crossing_id_in_book(index:int,which:String) -> int:
	var record:=crossing_page_state(index,which)
	return record.current_id if record.current_id>=0 else record.memory_id

func mark_crossing(index:int,which:String,traveler:int) -> bool:
	if drill not in ["","lesson"]: return false
	if not CrossingImprints.stamp(progress,index,which,current_crossing_id(index,which),traveler): return false
	write_progress()
	music.play("seal")
	return true

func stamp_on_the_road() -> void:
	if screen!="battle" or not is_instance_valid(board) or board.phase!="running" or crossing_listener==null: return
	var witness:Dictionary=crossing_listener.record()
	if witness.is_empty() or int(witness.carrier_id)!=crossing_sign_id: return
	if mark_crossing(wave,route,int(witness.carrier_id)):
		crossing_slip.present(CrossingCalls.CHAPTERS[wave][route],"inked")

func open_crossing(index:int,which:String,from_notebook:bool=false,open_memory:bool=false) -> void:
	var record:=crossing_page_state(index,which)
	var witness:int=record.memory_id if open_memory or record.current_id<0 else record.current_id
	if witness<0 or which not in ROUTES or index<0 or index>=CH_NUM.size(): return
	open_overlay("隔岸应名")
	overlay.set_meta("return_to_watch",index if from_notebook else -1)
	var leaf:=CrossingLeaf.new()
	overlay.add_child(leaf)
	leaf.setup(self,index,which,witness,open_memory)

func close_crossing() -> void:
	var index:=int(overlay.get_meta("return_to_watch",-1))
	if index>=0: preload("res://watch_notebook.gd").show_page(self,index,true)
	else: close_overlay()

func open_tower_manual() -> void:
	if screen!="battle" or is_instance_valid(overlay): return
	var kind:=board.preview_kind
	if board.selected>=0 and not board.towers[board.selected].is_empty():
		kind=board.towers[board.selected].kind
	preload("res://tower_manual.gd").open(self,kind)

func refresh_board() -> void:
	if screen!="battle" or not is_instance_valid(board): return
	if is_instance_valid(courier_button):
		var entrusted:=gate_message_choice()>=0
		courier_button.visible=board.phase=="prep" or entrusted
		if board.phase=="prep":
			courier_button.text="已托的口信" if entrusted else "捎句口信"
			courier_button.tooltip_text="翻开门边点名簿，挑一句话让闻溪带回录音室。"
		else:
			courier_button.text="看这户人" if route=="homes" else "看这只箱"
			courier_button.tooltip_text="在城图上寻找托了口信的队伍。"
	if is_instance_valid(waystone_overlay): waystone_overlay.refresh()
	if is_instance_valid(escort_road_label):
		escort_road_label.text=(Defense.WAYSTONE_BRANCH_NAMES[board.waystone_lane] if board.waystone_lane>=0 else board.lane_name(board.escort_lane()))+"护送"
		if board.mode=="shoe_lane": escort_road_label.text="两桥分走 · 各三户"
	tally.refresh()
	var idx:int=board.selected
	var placed:Dictionary=board.towers[idx] if idx>=0 else {}
	if is_instance_valid(post_watch_flags): post_watch_flags.refresh()
	if is_instance_valid(dike_coach):
		dike_coach.refresh()
		field_note.visible=not dike_coach.enabled
	if is_instance_valid(shoe_coach):
		shoe_coach.refresh()
		field_note.visible=not shoe_coach.strip.visible
	if is_instance_valid(first_watch_coach):
		first_watch_coach.refresh(not progress.get("lesson_folded",false))
		field_note.visible=not first_watch_coach.strip.visible
	slot_label.text="请选择台址" if idx<0 else "第 %d 台　%s"%[idx+1,"空台" if placed.is_empty() else TOWERS[int(placed.kind)]]
	link_title.visible=not placed.is_empty()
	link_list.visible=link_title.visible
	if link_list.visible:
		var pairs:=link_names(idx,int(placed.kind))
		if placed.kind==7:
			link_title.text="守卒点名"
			link_list.text="守卒在营门候令。" if board.construction_progress(idx)<1.0 else board.garrison_status(idx)
			if not pairs.is_empty(): link_list.text+="\n"+"、".join(pairs)
		else:
			link_title.text="台间连携"
			link_list.text="、".join(pairs) if not pairs.is_empty() else "独立运作。汛报内可查看匹配的设施。"
	if is_instance_valid(guard_roll): guard_roll.refresh()
	order_button.visible=placed.get("kind",-1)==0
	wick_button.visible=not placed.is_empty()
	if order_button.visible:
		order_button.text="择影 · "+Orders.NAMES[int(placed.get("order",0))]
	if wick_button.visible:
		var kind:=int(placed.kind)
		var next_form:=1-Arsenal.form_index(placed)
		wick_button.text="换用 · "+str(Arsenal.FORM_NAMES[kind][next_form])
		wick_button.tooltip_text=TowerFormSheet.Spread.account(kind,next_form)
		wick_button.disabled=int(placed.level)<2
		var half_row:bool=order_button.visible or placed.kind==7
		if wick_button.disabled:
			wick_button.text="二级可换芯" if order_button.visible else ("二级换塔式" if placed.kind==7 else "升级到二级可换塔式")
			wick_button.tooltip_text="加固至二级，即可在两种塔式之间免费切换。"
		wick_button.position.x=1069 if half_row else 917
		wick_button.size.x=148 if half_row else 300
	for i in TOWERS.size():
		var b:=build_buttons[i]
		b.visible=placed.is_empty()
		var cost:int=board.build_cost(i)
		var first_choice:bool=is_instance_valid(first_watch_coach) and first_watch_coach.recommends(idx,i)
		var recommended:=first_choice
		if is_instance_valid(dike_coach): recommended=dike_coach.recommends(idx,i)
		if is_instance_valid(shoe_coach): recommended=shoe_coach.recommends(idx,i)
		b.update_order(cost,board.oil,idx>=0,recommended,idx if first_choice else -1)
		b.tooltip_text=HELP[i] if idx<0 else ""
		b.disabled=idx<0 or not placed.is_empty() or board.oil<cost
	_sync_build_preview()
	var upgrade_price:int=board.upgrade_cost()
	upgrade_button.visible=not placed.is_empty()
	salvage_button.visible=upgrade_button.visible
	salvage_button.disabled=board.phase!="prep"
	salvage_button.text="拆台 · 返%d油"%board.reclaim_value(idx) if board.phase=="prep" else "战中禁拆"
	upgrade_button.text="已加固至二级" if int(placed.get("level",0))==2 else "加固此台　·　%d 油"%upgrade_price
	upgrade_button.disabled=placed.is_empty() or int(placed.get("level",0))>=2 or board.oil<upgrade_price
	var company:Dictionary=Factions.DATA[faction]
	var status:="每更一次"
	if board.ward_ready: status="护卷生效中"
	elif board.skill_left>0.0: status="剩 %d 秒"%ceili(board.skill_left)
	elif board.skill_used: status="本更已用"
	elif board.phase=="prep": status="启程后可用"
	elif faction=="builders" and not board.can_use_faction_skill(): status="需先建照灯"
	faction_skill_button.text=company.skill+"　·　"+status
	if board.first_escort_pause_left>0.0:
		faction_skill_button.text="并舟赶渡　·　按 F 接应"
	faction_skill_button.tooltip_text=company.effect
	faction_skill_button.disabled=not board.can_use_faction_skill()
	var returning:=board.is_home_stretch()
	faction_skill_button.visible=not returning
	homeward_note.visible=returning
	launch.disabled=board.phase!="prep" and not board.can_rally()
	launch.text="请队伍启程" if board.phase=="prep" else ("这一更已鸣钟" if board.rallied else "鸣更救急　·　一次")
	if drill=="siege" and board.phase=="prep": launch.text="开闸迎潮"
	launch.tooltip_text="墨影进场后可以亲自鸣更一次，让城图上的墨影同时缓行。" if board.phase=="running" else "开始这一更的护送"
	if returning:
		var left:=board.route_total-board.saved-board.missed
		homeward_note.text="门灯候着最后一户" if route=="homes" else "门灯候着最后一箱"
		if left>1: homeward_note.text="门外还有 %d %s"%[left,"户人家" if route=="homes" else "箱书"]
		launch.text="放慢脚步" if board.escort_hurry else "送队快行"
		launch.disabled=false
		launch.tooltip_text="恢复平常的脚程" if board.escort_hurry else "加快这段平安路，等队伍逐一进门。可随时恢复原速。"
		music.set_scene_theme(false)
	if board.phase=="prep":
		field_note.text=Chronicle.AFTER_REWIND[wave] if rewind_count(wave)>0 else ["渡桥和桑陌在堡前会合。人家与书箱各走一条路，照灯要能照到本次的队伍。","纸坊巷另有来墨。留一座能照空中的台，成对的地面墨影则交给鼓波。","东堤也起了墨。雷桅能照过一串密影，缮墨客还在时，先照替它们补墨的那个。"][wave]
		if board.waystone_available:
			match board.waystone_lane:
				0: field_note.text="阿砚把簿子翻到空页。北岸离门近，第一面黄幡拐过来，门里的人就能看见。"
				1:
					field_note.text="十一台已经有人守。外湾的黄幡经过台下，若遇漏墨，可替其中一队挡一次走散。城防仍会受损。" if board.waystone_post_ready() else "纹石压住外湾。在十一台建一座塔，可以接应绕过台下的队伍，让其中一队在漏墨时免于走散一次。"
					if board.pennon_reserved:
						field_note.text="阿禾把鞋样掖进衣襟。她这户要空手过台，旗留给断后的冬生娘。漏墨仍会损伤城防。" if route=="homes" else "水痕册在第二箱。台上的人收住手，等装归人簿的第三箱到跟前，再把旗递出去。漏墨仍会损伤城防。"
				_:
					field_note.text="精卫把白纹石搁在两道车辙之间。点一张路签给黄幡指路，也可以沿原路启程。" if wave==1 else "系红线的石头还压在门槛上。精卫另衔来那颗白纹石，等你替黄幡指路。"
		if not drill.is_empty(): field_note.text=Drills.DATA[drill].tip
	elif returning:
		field_note.text="阿砚　／　先别闩门，我还没听见后头那户的脚步。" if route=="homes" else "阿砚　／　门轴上垫块布，慢慢推。最后那箱纸还要从这儿过。"
	elif drill=="siege":
		field_note.text="三路围城　／　守住堡门，留心三条路上的空中目标和能为同伴补墨的缮墨客。"
	elif drill in ["dike_post","reed_mail"]:
		field_note.text=Drills.DATA[drill].live
		if drill=="dike_post" and board.garrison.total_blocks>0:
			field_note.text="营兵已拦下 %d 道地面墨。城门还要接人，留意后队脚下的路。"%board.garrison.total_blocks
	elif board.missed>0:
		field_note.text="阿砚　／　队尾少了一个记号。快把门前的灯照亮，后头还有人在走。"
	elif board.saved>0:
		field_note.text="船娘　／　人到一户，就留一份油。你听，门里已经有人应声了。" if route=="homes" else "阿砚　／　一箱已经到岸了。纸页摊开，城图上褪色的线又显了出来。"
	else:
		field_note.text="船娘　／　举燕尾黄幡的是咱们的人。幡要是低下去，就看队伍前头，是哪道墨影拦了路。"
	if is_instance_valid(dike_coach) and not dike_coach.enabled:
		field_note.text="守隘目标　／　至少迎回四户（已到 %d 户）　·　守卒已拦 %d 道　·　城防 %d / 8"%[board.saved,board.garrison.total_blocks,board.integrity]
	if board.shoe_fitting!=null: field_note.text=board.shoe_fitting.note(board.elapsed)
	if board.integrity<prior_integrity: music.play("breach")
	prior_integrity=board.integrity

func link_names(index:int, kind:int) -> PackedStringArray:
	var names:=PackedStringArray()
	for neighbor:int in board.link_partners(index,kind):
		var title_text:String=board.link_name(kind,int(board.towers[neighbor].kind))
		if not names.has(title_text): names.append(title_text)
	return names

func _build_interest(kind:int,source:Button,pointer:bool,entered:bool) -> void:
	# A previous leaf can still emit its final focus signal during a page turn.
	if kind>=build_buttons.size() or build_buttons[kind]!=source: return
	if pointer:
		if entered: hovered_build=kind
		elif hovered_build==kind: hovered_build=-1
	else:
		if entered: focused_build=kind
		elif focused_build==kind: focused_build=-1
	if entered: prefer_hovered_build=pointer
	_sync_build_preview()

func _sync_build_preview() -> void:
	if screen!="battle" or not is_instance_valid(board) or board.coverage_suspended: return
	var kind:=hovered_build if prefer_hovered_build else focused_build
	if kind<0: kind=focused_build if prefer_hovered_build else hovered_build
	if kind>=build_buttons.size() or (kind>=0 and not build_buttons[kind].visible): kind=-1
	board.set_link_preview(kind)
	for slip in build_buttons: slip.survey(board.preview_kind==slip.kind)
	update_site_hint()

func _restore_build_preview() -> void:
	if screen!="battle" or not is_instance_valid(board) or is_instance_valid(overlay): return
	focused_build=build_buttons.find(get_viewport().gui_get_focus_owner())
	hovered_build=build_buttons.find(get_viewport().gui_get_hovered_control())
	_sync_build_preview()

func update_site_hint() -> void:
	if not is_instance_valid(tower_hint): return
	tower_hint.tooltip_text=""
	var idx:int=board.selected
	var commanding:bool=is_instance_valid(post_watch_flags) and post_watch_flags.site>=0
	var has_tower:bool=idx>=0 and not board.towers[idx].is_empty()
	tower_index.visible=has_tower and not commanding
	tower_hint.visible=not tower_index.visible
	slot_label.visible=tower_hint.visible
	if tower_index.visible:
		tower_index.show_tower(idx,board.towers[idx],board.construction_progress(idx)<1.0)
		return
	if commanding:
		tower_hint.text="点营旗换哨，或用 ← → 选旗、回车落旗。Esc 收起。"
		return
	if idx<0:
		tower_hint.text="点台址，再选设施。用 [ 和 ] 也可逐台选址。"
	elif board.preview_kind>=0:
		var names:=link_names(idx,board.preview_kind)
		var usage:String=board.coverage_hint(idx,board.preview_kind)
		tower_hint.text=usage
		tower_hint.tooltip_text=HELP[board.preview_kind]
		if not names.is_empty():
			tower_hint.text+="可接%s。"%names[0] if names.size()==1 else "可接%s等%d项。"%[names[0],names.size()]
			tower_hint.tooltip_text+="可接"+"、".join(names)+"。"
	else:
		if is_instance_valid(first_watch_coach) and first_watch_coach.recommends(idx,first_watch_coach.step.kind):
			var step:Dictionary=first_watch_coach.step
			tower_hint.text="阿缨推荐在这里建%s。看下方的「阿缨荐」签。"%TOWERS[step.kind]
			if step.status=="low_oil": tower_hint.text="阿缨荐%s，尚缺%d油。也可按已有布防启程。"%[TOWERS[step.kind],step.cost-board.oil]
		else: tower_hint.text="指向设施或用 Tab 选签，可预看它守哪一段路。"

func turn_order() -> void:
	if board.cycle_order(board.selected): record_preparation()

func open_tower_forms() -> void:
	if screen!="battle" or is_instance_valid(overlay) or not is_instance_valid(tower_index) or not tower_index.visible: return
	tower_index.grab_focus()
	var sheet:=TowerFormSheet.Spread.new()
	sheet.name="TowerFormSheet"
	sheet.present(self,board.selected)

func turn_wick() -> void:
	if board.toggle_form(board.selected): record_preparation()

func open_tidebook(tab:int=0,serial:int=-1) -> void:
	if screen!="battle": return
	open_overlay("守更汛报")
	TideBook.populate(self,overlay,tab)
	if serial>=0 and tab==0:
		var strip=overlay.find_child("TideStrip",true,false)
		strip.choose(serial)
		strip.grab_focus()
	if board.phase=="prep" and not breach_recording().is_empty():
		button(overlay,"重看上回失守",653,567,190,49,open_breach_replay,false,19).name="PreviousBreachReplay"

func inspect_split(serial:int) -> void:
	if screen!="battle" or overlay_heading!="守更汛报" or not is_instance_valid(board): return
	if board.split_report(serial).is_empty(): return
	show_split_leaf(board.split_reports(),wave,board.mode,serial,true)

func show_split_leaf(raw:Variant,watch_index:int,layout:String,serial:int,from_field:bool) -> void:
	var leaf:=preload("res://split_ink_leaf.gd").new()
	var entries:=leaf.entries(raw,watch_index,layout)
	if entries.is_empty():
		leaf.free()
		return
	open_overlay("分墨拓记",false)
	overlay.set_meta("from_field",from_field)
	if from_field: overlay.set_meta("tide_serial",serial)
	overlay.add_child(leaf)
	leaf.setup(self,entries,watch_index,layout,serial,close_split_leaf,from_field)

func close_split_leaf() -> void:
	if overlay_heading!="分墨拓记": return
	if not overlay.get_meta("from_field",false):
		close_overlay()
		return
	var serial:int=overlay.get_meta("tide_serial")
	open_tidebook()
	var strip=overlay.find_child("TideStrip",true,false)
	strip.choose(serial)
	overlay.find_child("InspectSplit",true,false).grab_focus()

func add_split_button(parent:Control,data:Dictionary,layout:String,at:Vector2) -> void:
	var raw:Variant=data.get("split_reports",[])
	if preload("res://split_ink_leaf.gd").entries(raw,wave,layout).is_empty(): return
	var link:=button(parent,"看两滴去向",at.x,at.y,164,42,show_split_leaf.bind(raw,wave,layout,-1,false),false,19)
	link.name="InspectSplit"

func toggle_pledge() -> void:
	if screen!="battle" or board.phase!="prep" or not drill.is_empty(): return
	progress.pledged=not progress.get("pledged",false)
	write_progress()
	open_tidebook()

func use_company_skill() -> void:
	if board.use_faction_skill(): music.play("watch")
	refresh_board()

func build_here(kind:int) -> void:
	if board.selected<0: return
	var guided:bool=is_instance_valid(first_watch_coach) and first_watch_coach.recommends(board.selected,kind)
	if board.build(board.selected,kind):
		record_preparation()
		if guided: first_watch_coach.offer_next()
		elif order_button.visible: order_button.grab_focus()
		elif kind==7: post_watch_flags.entry.grab_focus()
		elif not upgrade_button.disabled: upgrade_button.grab_focus()
		else: page.get_node("TowerManualButton").grab_focus()

func upgrade_here() -> void:
	if board.selected<0: return
	if board.upgrade(board.selected):
		record_preparation()
		wick_button.grab_focus()

func reclaim_here() -> void:
	if board.selected<0 or board.towers[board.selected].is_empty(): return
	var previous:int=board.towers[board.selected].kind
	if board.reclaim(board.selected):
		record_preparation()
		if not build_buttons[previous].disabled: build_buttons[previous].grab_focus()
		else: page.get_node("TowerManualButton").grab_focus()

func choose_waystone(lane:int) -> void:
	if screen!="battle" or not is_instance_valid(board) or is_instance_valid(overlay) or is_instance_valid(page_turn): return
	if board.set_waystone_lane(lane):
		record_preparation()
		var guide=page.get_node("RouteGuide")
		if guide.dispatch.visible: guide.turn_sign(board.guide_lane)

func plan_pennon() -> void:
	if screen!="battle" or not is_instance_valid(board) or is_instance_valid(overlay) or is_instance_valid(page_turn): return
	if board.phase!="prep" or board.final_party_id<0 or board.waystone_lane!=1: return
	if not board.waystone_post_ready():
		board.select_slot(10)
		for build in build_buttons:
			if build.visible and not build.disabled:
				build.grab_focus()
				break
	elif board.set_pennon_reserved(not board.pennon_reserved):
		record_preparation("seal")

func record_preparation(cue:String="build") -> void:
	music.play(cue)
	if board.phase=="prep":
		progress.prep=board.snapshot()
		write_progress()
	refresh_board()

func watch_action() -> void:
	if board.phase=="prep":
		music.play("watch")
		board.start_wave()
		music.set_scene_theme(true)
	elif board.is_home_stretch():
		board.set_escort_hurry(not board.escort_hurry)
	elif board.rally():
		music.play("watch")
	refresh_board()

func finish_wave(won:bool) -> void:
	var witness:Dictionary=crossing_listener.record() if crossing_listener!=null else {}
	if won and not witness.is_empty() and int(witness.carrier_id)==crossing_sign_id:
		landing_line={"speaker":witness.reply_speaker,"words":witness.reply}
	if not drill.is_empty():
		var result:=board.snapshot()
		if drill=="lesson" and not witness.is_empty():
			progress.watch_counts={str(wave):{"route":route,"crossing_id":int(witness.carrier_id)}}
		if won and result.has("first_escort"):
			var account:Dictionary=progress.get("watch_counts",{}).get(str(wave),{}).duplicate()
			account.merge({"route":route,"saved":result.saved,"missed":result.missed,"first_escort":result.first_escort.duplicate()})
			progress.watch_counts={str(wave):account}
		drill_result(won,result)
		return
	if won:
		progress.erase("breach_note")
		progress.erase("breach_replay")
		progress.result=board.snapshot()
		if not progress.get("watch_counts") is Dictionary: progress.watch_counts={}
		progress.watch_counts[str(wave)]={"route":route,"saved":board.saved,"missed":board.missed}
		if progress.result.has("first_escort"):
			progress.watch_counts[str(wave)].first_escort=progress.result.first_escort.duplicate()
		if progress.result.has("final_party"):
			progress.watch_counts[str(wave)].final_party=progress.result.final_party.duplicate(true)
		if progress.result.has("gate_roll"):
			progress.watch_counts[str(wave)].gate_roll=progress.result.gate_roll.duplicate()
		if progress.result.has("gate_trail"):
			progress.watch_counts[str(wave)].gate_trail=progress.result.gate_trail.duplicate(true)
		if progress.result.has("waystone_passed"):
			progress.watch_counts[str(wave)].waystone_lane=progress.result.waystone_lane
			progress.watch_counts[str(wave)].waystone_passed=progress.result.waystone_passed
			if progress.result.get("pennon_reserved",false):
				progress.watch_counts[str(wave)].pennon_reserved=true
				if progress.result.get("pennon_collected",false):
					progress.watch_counts[str(wave)].pennon_collected=true
			if progress.result.get("waystone_sheltered",false):
				progress.watch_counts[str(wave)].waystone_sheltered_id=progress.result.waystone_sheltered_id
		if not witness.is_empty(): progress.watch_counts[str(wave)].crossing_id=int(witness.carrier_id)
		if progress.get("pledged",false):
			var kept:=TideBook.met(wave,progress.result)
			progress.result.pledge_met=kept
			if kept and wave<2: progress.result.oil+=2
		progress.stage="report"
	else:
		CrossingImprints.retire(progress,wave,route)
		progress.breach_note=board.last_breach.duplicate()
		var splits:=board.split_reports()
		if not splits.is_empty(): progress.breach_note.split_reports=splits
		var echo:Dictionary=board.loss_replay()
		if echo.is_empty(): progress.erase("breach_replay")
		else: progress.breach_replay=echo
		progress.stage="lost"
	write_progress()
	music.play("win" if won else "breach")
	if won: report()
	else: lost_page()

func drill_result(won:bool, result:Dictionary) -> void:
	_draw_drill_result(won,result)
	match drill:
		"shoe_lane": add_split_button(page.get_node("ShoeLaneStory"),result,drill,Vector2(902,29))
		"reed_mail": add_split_button(page.get_node("ReedReceipt"),result,drill,Vector2(792,526))
		"dike_post": add_split_button(page.get_node("DikeHomecoming"),result,drill,Vector2(365,620))
		_: add_split_button(page,result,drill,Vector2(726,528))

func _draw_drill_result(won:bool, result:Dictionary) -> void:
	if drill=="shoe_lane":
		preload("res://shoe_lane_story.gd").new().close_watch(self,won,result)
		return
	if drill=="dike_post":
		preload("res://dike_homecoming.gd").new().present(self,won,result)
		return
	if drill=="reed_mail":
		preload("res://reed_receipt.gd").new().present(self,won,result)
		return
	var spec:Dictionary=Drills.DATA[drill]
	var held:=won and (drill!="rush" or int(result.saved)>=4)
	clear("drill_result")
	painting(COVER,"cover")
	label(page,"城图推演　／　"+str(spec.name),67,79,810,52,29,GOLD,true)
	label(page,"渡口已清" if held and drill=="rush" else ("堡门仍在" if held else "再看一眼阵图"),65,175,880,108,70,PAPER,true)
	var line_text:="六户人家送到 %d 户，城防剩余 %d 点。"%[int(result.saved),int(result.integrity)] if drill=="rush" else "收更时城防剩余 %d 点。"%int(result.integrity)
	if drill=="lesson":
		line_text="%s送到 %d / %d，城防剩余 %d 点。"%["人家" if route=="homes" else "书箱",int(result.saved),int(result.route_total),int(result.integrity)]
	label(page,line_text+"\n"+str(spec.goal),71,325,640,125,25,PAPER)
	music.play("win" if held else "breach")
	button(page,"再推一次",70,520,223,61,start_drill.bind(drill,route),true,24).grab_focus()
	button(page,"回到书案",316,526,161,48,title)
	if drill=="lesson" and crossing_id_in_book(wave,route)>=0:
		button(page,"翻看这页练习",499,526,200,48,open_crossing.bind(wave,route),false,19)
	if not landing_line.is_empty():
		label(page,"%s　“%s”"%[landing_line.speaker,landing_line.words],71,617,840,48,20,PAPER)

func report() -> void:
	var data:Dictionary=progress.result
	clear("report")
	painting(preload("res://art/register_open.webp"),"register")
	label(page,chapter_name(),94,78,580,45,24,RED,true)
	label(page,"这一更，守住了",88,129,610,89,59,INK,true)
	var noun:="户人家" if route=="homes" else "箱书"
	var final_watch:bool=wave==2 and progress.get("contract_edition",0)==1
	var arrivals:Dictionary=data
	if final_watch: arrivals=FinalRegister.record(progress)
	elif wave==2 and route=="books": arrivals=WatchNotebook.third_book_record(progress)
	var saved:=int(arrivals.get("saved",-1))
	var missed:=int(arrivals.get("missed",-1))
	var text:="这一更，%d %s进了堡。"%[saved,noun] if saved>=0 else "这一更的护送数目，在旧簿里缺了一笔。"
	if missed>0: text+="还有 %d %s，在墨潮里失了消息。"%[missed,noun]
	var passage:="home" if route=="homes" else "book"
	var suffix:="_line"
	if saved==0: suffix="_empty"
	elif missed>0: suffix="_partial"
	var passage_text:=str(Chronicle.CHAPTERS[wave][passage+suffix])
	if saved<0:
		passage_text="冬生把随身的油纸展在膝头。末行给谁留着，他一直记得。" if wave==2 and route=="books" else "这一页的墨迹淡了，守过的那一更还记在簿里。"
	if final_watch: passage_text=FinalRegister.report_words(arrivals,route)
	var receipt:=""
	if route=="books" and saved>=0 and data.has("book_repairs"):
		var restored:=int(data.book_repairs)
		if saved==0: receipt="书箱未到，这一更没有补回城防。"
		else:
			var cargo:=str(BOOK_CARGO[wave]) if missed==0 else "送到的书箱"
			if restored>0: receipt="%s入堡，合计补回 %d 点城防。"%[cargo,restored]
			else: receipt="%s入堡时，城防已满。"%cargo
	label(page,text,98,224 if not receipt.is_empty() else 231,570,72,25,INK)
	if not receipt.is_empty(): label(page,receipt,98,294,568,30,19,RED)
	label(page,passage_text,98,327 if not receipt.is_empty() else 308,568,90 if not receipt.is_empty() else 109,24,INK)
	if wave==0 and progress.has("quay_invitation"):
		if progress.quay_invitation=="open":
			label(page,"埠头换班",805,106,365,66,40,INK,true)
			label(page,"阿缨把跳板搁上岸。季师傅来收簿子，阿棠蹲下去替她钉牢松动的板头。下一更，阿缨还替你留着船头的位置。",807,186,355,145,22,INK)
			button(page,"与街坊结伴",805,358,256,48,open_company_book,false,20)
		else:
			var company:Dictionary=Factions.DATA[faction]
			label(page,company.leader,805,106,365,66,40,INK,true)
			label(page,company.join_line,807,186,355,161,23,INK)
	elif wave==1:
		label(page,"纸背的十字街",805,106,365,66,40,INK,true)
		var note:=label(page,"",807,186,355,145,22,INK)
		note.name="PaperRouteNote"
		button(page,"循纸背路记去宁村",805,358,270,48,enter_lights,false,20)
		refresh_lights_note()
	else:
		var keepsake:Array=Chronicle.KEEPSAKES[wave][route]
		label(page,keepsake[0],805,106,365,66,40,INK,true)
		var memory:String=FinalRegister.keepsake_words(arrivals,route) if final_watch else WatchNotebook.keepsake_words(wave,route,arrivals)
		label(page,memory,807,186,355,145,22,INK)
		var object:=preload("res://branch_keepsake.gd").new()
		page.add_child(object)
		object.position=Vector2(883,326)
		object.setup(wave,route)
	if crossing_id_in_book(wave,route)>=0:
		var only_memory:bool=crossing_page_state(wave,route).current_id<0
		var margin:=button(page,"翻看旧印" if only_memory else "翻看隔岸应名",805,436,228,43,open_crossing.bind(wave,route),false,19)
		margin.tooltip_text="翻回那枚旧印留下的话" if only_memory else "翻看两岸的问答，也可在归人簿上落印"
	if final_watch and not GateRoll.filed(progress).is_empty():
		var has_message:=not gate_message_recording().is_empty()
		button(page,"门边点名簿",805,492,168 if has_message else 228,43,open_gate_roll,false,19)
		if has_message: button(page,"捎回的口信",986,492,177,43,open_gate_recording,false,19)
	var post_account:=WatchNotebook._record(progress,wave,route) if final_watch else data
	var margin_note:=WatchNotebook.waystone_entry(post_account,route)
	if wave==0: margin_note=preload("res://first_escort_words.gd").report_note(progress,route)
	var shelter_note:=WatchNotebook.post_entry(progress,wave,route,post_account,arrivals)
	if final_watch and post_account.get("pennon_reserved",false) and not shelter_note.is_empty():
		margin_note="外湾过了%d%s。"%[int(post_account.waystone_passed),"户人家" if route=="homes" else "箱书"]
	if not shelter_note.is_empty(): margin_note+=(" " if not margin_note.is_empty() else "")+shelter_note
	if rewind_count(wave)>0:
		margin_note+=("\n" if not margin_note.is_empty() else "")+"阿砚等到墨干，才把拇指从那枚朱印上挪开。"
	if not margin_note.is_empty(): label(page,margin_note,98,417,565,66,18,MUTED)
	var next:=button(page,"翻到下一更" if wave<2 else "合卷，读守望录",95,559,215,55,next_chapter,true,22)
	button(page,"回到书案",543,566,121,43,title,false,18)
	button(page,"翻看三更手记",335,566,176,43,open_watch_notes,false,18)
	if data.has("pledge_met"):
		var entry:="更约未成　·　"+TideBook.task_description(wave,route)
		if data.pledge_met:
			entry="更约已成　·　街坊添了两份灯油，留待下一更。" if wave<2 else "更约已成　·　归簿题记「一个都到了。」"
			if final_watch: entry="归簿题记"+final_pledge_inscription(arrivals)
		label(page,entry,98,484,568,52,18,RED)
	if not landing_line.is_empty():
		label(page,"%s　“%s”"%[landing_line.speaker,landing_line.words],97,621,565,35,18,MUTED)
	add_split_button(page,data,"story",Vector2(805,556))
	next.grab_focus()

func refresh_lights_note() -> void:
	if not is_instance_valid(page): return
	var note:=page.get_node_or_null("PaperRouteNote") as Label
	if not note: return
	match str(progress.get("lantern_visit","")):
		"whole":
			note.text="合上灯场这一页，耳边还留着末一声“到了”。再看季家画的小脚，才发觉，走在前面的人也在听后面的脚步。"
		"part":
			note.text="暂别灯场，领队还替你留着提灯的位置。纸背的小人回头望着，第三更的灯也在等。"
			if screen=="ending": note.text="练灯的人还在十字街上。一旁有人招手，再走一遍吗？你翻回纸背，很快又认出了那条路。"
		_:
			note.text="季家的纸背画着去宁村的路。顺着十字街翻到今日，那儿正有人排灯。队尾空着一处，等人搭把手。"

func rewind_count(index:int) -> int:
	var counts=progress.get("rewinds",[])
	if counts is Array and index<counts.size():
		return maxi(0,int(counts[index]))
	return 0

func lost_page() -> void:
	clear("lost")
	var modern:bool=progress.get("contract_edition")==1
	if modern:
		painting(preload("res://lost_register.gd").WET_PAGE,"register")
		label(page,chapter_name(),61,47,527,42,25,GOLD,true)
		label(page,"墨还没有干",57,94,542,85,62,PAPER,true)
		var voices:=preload("res://lost_register.gd").new()
		page.add_child(voices)
		voices.setup(self,rewind_count(0)+rewind_count(1)+rewind_count(2)>0)
	else:
		panel(page,0,0,1280,720,Color("#192e32"))
		label(page,chapter_name(),62,48,640,48,29,GOLD,true)
		label(page,"墨还没有干",58,117,665,98,69,PAPER,true)
		label(page,Chronicle.LAST_LIGHT[wave],65,231,602,107,25,PAPER)
		var memory:="原来，归人簿也记住了落印的时辰。只要墨还没干，按回这枚印，河水和人都会退回开更那一刻。按印的那个人，却还记得后来发生的事。"
		if rewind_count(wave)>0: memory="对岸的人忘了上一回的黑夜。阿砚记得。那枚开更的朱印还在，他把拇指对准自己的指纹。"
		label(page,memory,65,353,602,127,23,Color("#dbd1b9"))
	var marginalia:=preload("res://breach_note.gd").lines(progress.get("breach_note",{}),wave)
	var ink:=RewindInk.new()
	ink.position=Vector2(861,43) if modern else Vector2(708,89 if not marginalia.is_empty() else 114)
	ink.size=Vector2(365,320) if modern else Vector2(494,434)
	page.add_child(ink)
	var seal:=Button.new()
	var paper_scale:=ink.size/RewindInk.PAGE_SIZE
	seal.size=Vector2(64,72)*paper_scale
	seal.position=ink.position+RewindInk.STAMP*paper_scale-seal.size*.5
	seal.flat=true
	seal.focus_mode=Control.FOCUS_NONE
	seal.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	seal.tooltip_text="按下更印"
	for key in ["normal","hover","pressed","disabled"]:
		seal.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	seal.pressed.connect(start_rewind.bind(ink))
	page.add_child(seal)
	if not marginalia.is_empty():
		var x:=853 if modern else 706
		var y:=365 if modern else 510
		var width:=367 if modern else 505
		folio(page,x,y,width,184,"paper")
		label(page,"阿砚的页边记",x+30,y+10,width-55,33,23,RED,true)
		label(page,marginalia[0],x+30,y+48,width-52,52,19,INK)
		label(page,marginalia[1],x+30,y+99,width-52,74,18,MUTED)
	if not breach_recording().is_empty():
		var replay:=button(page,"回看最后几息",65,477,203,45,open_breach_replay,false,20)
		replay.name="BreachReplay"
	if progress.get("breach_note") is Dictionary:
		add_split_button(page,progress.breach_note,"story",Vector2(282,478))
	var cost:Label=label(page,"灯油、城防和台址回到本更布防前。此前守住的更次仍记在簿上。",65,531,435 if modern else 604,61,19,GOLD)
	cost.add_theme_constant_override("outline_size",3)
	cost.add_theme_color_override("font_outline_color",Color("#1c2926dd"))
	var press:=button(page,"按下更印，回到更初",65,602,307,59,start_rewind.bind(ink),true,23)
	press.name="RewindSeal"
	button(page,"回到书案",389,607,137,48,title,false,19)
	if crossing_is_inked(wave,route):
		reading_link("墨还记得那一声",67,210,open_crossing.bind(wave,route),666,17)
	press.grab_focus()

func breach_recording() -> Dictionary:
	if not drill.is_empty() or progress.get("stage") not in ["lost","prep"]: return {}
	var note=progress.get("breach_note")
	if not note is Dictionary: return {}
	return preload("res://battle_echo_trace.gd").validated(progress.get("breach_replay"),wave,route,note)

func open_breach_replay() -> void:
	var from_tide:=screen=="battle" and is_instance_valid(board) and board.phase=="prep" and overlay_heading=="守更汛报"
	if not from_tide and (screen!="lost" or is_instance_valid(overlay)): return
	var record:=breach_recording()
	if record.is_empty(): return
	if from_tide:
		if is_instance_valid(page_turn): page_turn._process(1)
		var tide:=overlay
		# Keep the exact open spread, including nested tower/foe tabs and focus.
		# The battle page owns it while tucked away, so it also retires on exit.
		tide.reparent(page,false)
		tide.process_mode=Node.PROCESS_MODE_DISABLED
		overlay=layer(self)
		overlay_heading="失守前的城图"
		overlay.mouse_filter=Control.MOUSE_FILTER_STOP
		overlay.set_meta("tide_spread",tide)
		turn_leaf("menu_replace",overlay,[],[tide])
	else:
		open_overlay("失守前的城图",false)
	var replay:=preload("res://breach_replay.gd").new()
	overlay.add_child(replay)
	replay.setup(self,record,close_breach_replay)

func close_breach_replay() -> void:
	if overlay_heading!="失守前的城图" or not is_instance_valid(overlay): return
	if screen=="battle" and overlay.has_meta("tide_spread"):
		if is_instance_valid(page_turn): page_turn._process(1)
		var replay:=overlay
		replay.process_mode=Node.PROCESS_MODE_DISABLED
		overlay=replay.get_meta("tide_spread")
		overlay.reparent(self,false)
		overlay.show()
		overlay.process_mode=Node.PROCESS_MODE_INHERIT
		overlay_heading="守更汛报"
		turn_leaf("menu_replace",overlay,[replay])
		overlay.get_node("PreviousBreachReplay").grab_focus()
		return
	if screen!="lost": return
	old_focus=page.get_node("RewindSeal")
	close_overlay()

func start_rewind(ink:RewindInk) -> void:
	if screen!="lost" or progress.stage!="lost" or is_instance_valid(overlay): return
	var counts:=[rewind_count(0),rewind_count(1),rewind_count(2)]
	counts[wave]+=1
	progress.rewinds=counts
	progress.erase("prep")
	progress.stage="prep"
	write_progress()
	screen="rewinding"
	for b in page.find_children("*","Button",true,false): b.disabled=true
	music.play("rewind")
	ink.turned.connect(battle,CONNECT_ONE_SHOT)
	ink.turn_back()

func reset_prep() -> void:
	progress.erase("prep")
	progress.stage="prep"
	write_progress()
	battle()

func next_chapter() -> void:
	if progress.stage!="report": return
	progress.plans.append(route)
	if wave==2:
		progress.stage="coda" if progress.get("contract_edition",0)==1 else "end"
		progress.erase("reading")
		progress.erase("watch_auto")
		write_progress()
		resume_campaign()
		return
	progress.base=progress.result.duplicate(true)
	progress.erase("quay_invitation")
	progress.erase("reading")
	progress.erase("watch_auto")
	progress.erase("pledged")
	progress.erase("prep")
	progress.erase("result")
	progress.wave=wave+1
	progress.route=""
	progress.stage="story"
	write_progress()
	resume_campaign()

func ending() -> void:
	clear("ending")
	painting(STREET,"cover")
	var stats:Dictionary=progress.result
	var people:=int(stats.people)
	var books:=int(stats.books)
	var has_company:=Factions.DATA.has(faction)
	label(page,"三更已过　／　"+(str(Factions.DATA[faction].name) if has_company else "守望录"),70,65,680,48,24,GOLD)
	label(page,"天亮，开城",63,155,795,106,76,PAPER,true)
	var coda:="天光刚到，孩子们把布包解开，替认不得字的街坊，一户一户念回家的名字。"
	if books==0: coda="册里没来得及抄全的地方，你挨家去问。有人给你挪来一张凳，有人说，我记得。"
	elif people==0: coda="你把晾干的书页贴在城门内，请后来进城的人在空白处添上自家的名字。"
	label(page,"你这一卷记下了 %d 户人家、%d 箱书。\n%s"%[people,books,coda],72,261,601,136,25,PAPER)
	if has_company:
		label(page,Factions.DATA[faction].ending,73,399,608,92,22,GOLD)
	var plans:=PackedStringArray()
	for priority in progress.get("plans",[]): plans.append("迎人" if priority=="homes" else "护书")
	button(page,"翻看三更手记",73,494,202,44,open_watch_notes)
	label(page,"　·　".join(plans),293,495,442,42,20,GOLD)
	if progress.get("contract_edition",0)==1:
		var account:=FinalRegister.record(progress)
		if not GateRoll.filed(progress).is_empty():
			button(page,"门边点名簿",550,494,201,44,open_gate_roll,false,19)
		var story_route:=str(account.get("route",progress.get("route","")))
		var has_recording:=not FinalRegister.coda_lines(account).is_empty()
		folio(page,792,65,416,146,"paper")
		label(page,"末更手记" if has_recording else "末更旧账",816,76,204,46,28,INK,true)
		label(page,FinalRegister.ending_words(account,story_route),817,125,366,69,19,INK)
		if has_recording:
			button(page,"重读末更",1048,80,134,39,replay_final_recording,false,18)
		if not gate_message_recording().is_empty():
			button(page,"捎回的口信",804,433,196,34,open_gate_recording,false,18)
	folio(page,792,225,416,204,"paper")
	label(page,"纸背的宁村",817,240,355,49,28,INK,true)
	var note:=label(page,"",818,293,358,110,20,INK)
	note.name="PaperRouteNote"
	refresh_lights_note()
	if stats.get("pledge_met",false):
		panel(page,810,470,392,125,Color("#183234ee"))
		label(page,"归簿题记",831,479,331,41,24,GOLD,true)
		var inscription:="「一个都到了。」"
		if progress.get("contract_edition",0)==1:
			inscription=final_pledge_inscription(FinalRegister.record(progress))
		label(page,inscription,829,522,337,52,29,PAPER)
	var closing_routes:Array=progress.get("plans",[])
	for i in range(mini(3,closing_routes.size())-1,-1,-1):
		var road:=str(closing_routes[i])
		if road in ROUTES and crossing_is_inked(i,road):
			var voice:Dictionary=CrossingCalls.CHAPTERS[i][road]
			label(page,"合上簿子，还记得%s那句：“%s”"%[voice.respondent,voice.reply],74,610,1084,37,19,GOLD)
			break
	if rewind_count(0)+rewind_count(1)+rewind_count(2)>0:
		label(page,"冬生问你拇指怎么这样红。你说，替几个人多等了一更。",74,640,710,43,20,PAPER)
	var b:=button(page,"翻阅史料札记",73,555,221,56,history,true,23)
	button(page,"回到书案",316,560,171,47,title)
	button(page,"去今日宁村拼龙灯",510,560,241,47,enter_lights)
	b.grab_focus()

func final_pledge_inscription(entry:Dictionary) -> String:
	if entry.is_empty() or entry.missed!=0: return "「留待日后核名。」"
	return "「三箱都到了。」" if entry.route=="books" else "「六户都应过了。」"

func replay_final_recording() -> void:
	if screen!="ending" or progress.get("stage","")!="end" or is_instance_valid(overlay): return
	if FinalRegister.coda_lines(FinalRegister.record(progress)).is_empty(): return
	bookmarked_campaign=progress
	progress=progress.duplicate(true)
	replaying_coda=true
	progress.stage="coda"
	progress.watch_auto=false
	progress.reading={"part":"opener","line":Chronicle.CONTRACT_CODA.size()-1,"coda_version":1}
	story()

func open_watch_notes() -> void:
	WatchNotebook.show_page(self)

func open_cast_book() -> void:
	var from_pause:=overlay_heading=="暂歇"
	open_overlay("人物手记")
	overlay.set_meta("from_pause",from_pause)
	preload("res://cast_leaf.gd").populate(self)

func gate_message_choice() -> int:
	if not drill.is_empty() or replaying_prologue or screen=="title": return -1
	if progress.get("contract_edition")!=1 or progress.get("wave")!=2 or route not in ROUTES or progress.get("route")!=route: return -1
	var entry=progress.get("gate_message")
	if not entry is Dictionary or entry.get("route")!=route: return -1
	var id=entry.get("id")
	if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(id)) or id<0 or id>=preload("res://gate_roll_words.gd").ROLL[route].size() or id!=int(id): return -1
	return int(id)

func gate_message_editable() -> bool:
	return screen=="battle" and drill.is_empty() and not replaying_prologue and not replaying_coda and progress.get("contract_edition")==1 and progress.get("wave")==2 and progress.get("stage")=="prep" and progress.get("route")==route and is_instance_valid(board) and board.final_party_id>=0 and board.phase=="prep"

func set_gate_message_choice(id:int) -> void:
	if not gate_message_editable(): return
	if id== -1: progress.erase("gate_message")
	elif not GateWords.line(route,id).is_empty(): progress.gate_message={"route":route,"id":id}
	else: return
	write_progress()
	refresh_board()

func gate_message_recording() -> String:
	var id:=gate_message_choice()
	if id<0 or progress.get("stage") not in ["report","coda","end"]: return ""
	var states:=GateRoll.filed(progress)
	if id>=states.size(): return ""
	return GateWords.recording(route,id,states[id])

func follow_gate_message() -> void:
	if screen!="battle" or is_instance_valid(overlay) or not is_instance_valid(board): return
	var id:=gate_message_choice()
	if board.phase!="prep" and id<0: return
	if board.phase=="running" and board.party_state(id)=="traveling":
		var entry:=preload("res://gate_roll_words.gd").entry(route,id)
		if crossing_trace.trace(id,false,"",entry.name): return
	open_gate_roll(maxi(0,id))

func open_gate_recording() -> void:
	if screen not in ["report","ending"] or is_instance_valid(overlay): return
	var words:=gate_message_recording()
	if words.is_empty(): return
	open_overlay("捎回的口信")
	preload("res://gate_recording.gd").populate(self,route,gate_message_choice(),words)

func open_gate_roll(initial_row:int=0) -> void:
	var origin:=overlay_heading
	var from_map:=origin=="行路图"
	if from_map: origin=str(overlay.get_meta("roll_origin",""))
	var tide_tab:=int(overlay.get_meta("tide_tab",0)) if origin=="守更汛报" else 0
	var dispatch:Array=[]
	var signed_trail:Dictionary={}
	var road:=route
	var borrowed:=screen=="title" and origin=="城图推演"
	if borrowed:
		var example:=preload("res://gate_trail_example.gd")
		signed_trail=example.TRAIL
		dispatch=example.ROLL
		road=signed_trail.route
	elif screen=="battle" and origin in ["","守更汛报"] and is_instance_valid(board) and board.final_party_id>=0:
		if origin=="": origin="城图口信"
		for id in board.route_total: dispatch.append(board.party_state(id))
	elif screen in ["report","ending"] and origin in ["","三更手记"]:
		dispatch=GateRoll.filed(progress)
		road=FinalRegister.record(progress).get("route","")
		signed_trail=GateTrail.filed(progress)
	if dispatch.is_empty(): return
	open_overlay("门边点名簿")
	overlay.set_meta("roll_origin",origin)
	overlay.set_meta("roll_trail",signed_trail)
	if origin=="守更汛报": overlay.set_meta("tide_tab",tide_tab)
	var back:="回到收更页" if screen=="report" else "回到守望录"
	if origin=="守更汛报": back="翻回汛报"
	elif origin=="城图口信": back="回到城图"
	elif origin=="三更手记": back="翻回手记"
	elif borrowed: back="翻回城图推演"
	var leaf:=GateRollLeaf.new()
	leaf.name="GateRollLeaf"
	overlay.add_child(leaf)
	var has_trail:=not signed_trail.is_empty()
	leaf.setup(self,road,dispatch,back,has_trail,clampi(initial_row,0,dispatch.size()-1),borrowed)
	if from_map and has_trail: leaf.trail.grab_focus()

func open_gate_trail(id:int) -> void:
	if overlay_heading!="门边点名簿": return
	var account:Dictionary=overlay.get_meta("roll_trail",{})
	if account.is_empty() or id<0 or id>=account.marks.size(): return
	var origin:=str(overlay.get_meta("roll_origin",""))
	open_overlay("行路图")
	overlay.set_meta("roll_origin",origin)
	overlay.set_meta("trail_row",id)
	var leaf:=preload("res://gate_trail_leaf.gd").new()
	leaf.name="GateTrailLeaf"
	overlay.add_child(leaf)
	leaf.setup(self,account,id,origin=="城图推演")

func close_gate_trail() -> void:
	if overlay_heading=="行路图": open_gate_roll(int(overlay.get_meta("trail_row",0)))

func close_gate_roll() -> void:
	if overlay_heading!="门边点名簿": return
	match str(overlay.get_meta("roll_origin","")):
		"守更汛报": open_tidebook(int(overlay.get_meta("tide_tab",0)))
		"三更手记": WatchNotebook.show_page(self,2)
		"城图推演":
			Drills.choices(self)
			overlay.get_node("BorrowGateTrail").grab_focus()
			return
		_:
			close_overlay()
			return
	var opener:=overlay.find_child("OpenGateRoll",true,false) as Button
	if opener: opener.grab_focus()

func locate_roll_entry(id:int) -> void:
	if screen!="battle" or overlay_heading!="门边点名簿" or not is_instance_valid(board) or board.party_state(id)!="traveling": return
	var entry:=preload("res://gate_roll_words.gd").entry(route,id)
	if crossing_trace.trace(id,false,"",entry.name): close_overlay()

func open_overlay(heading:String,paper_mount:bool=true) -> void:
	if is_instance_valid(page_turn): page_turn._process(1.0)
	var retired:Array=[]
	var same_leaf:=heading==overlay_heading and is_instance_valid(overlay)
	if is_instance_valid(overlay):
		overlay.process_mode=Node.PROCESS_MODE_DISABLED
		retired.append(overlay)
	else:
		old_focus=get_viewport().gui_get_focus_owner()
		if screen=="battle" and is_instance_valid(board): board.suspend_coverage(true)
		page.process_mode=Node.PROCESS_MODE_DISABLED
	overlay_heading=heading
	overlay=layer(self)
	sync_story_context()
	overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	if same_leaf:
		retired[0].hide()
		retired[0].queue_free()
	elif retired.is_empty() and screen=="title" and heading=="城图推演":
		turn_leaf("desk_to_chart",overlay,retired)
	else: turn_leaf("menu_open" if retired.is_empty() else "menu_replace",overlay,retired)
	if not paper_mount: return
	panel(overlay,0,0,1280,720,Color("#122322bd"))
	folio(overlay,184,70,911,580,"paper")
	panel(overlay,207,98,4,45,RED)
	label(overlay,heading,225,87,800,66,37,INK,true)
	panel(overlay,225,157,821,1,Folio.RULE)
	panel(overlay,225,160,821,1,Color("#d5c3a1"))

func close_overlay() -> void:
	if not is_instance_valid(overlay): return
	if overlay_heading=="人物手记" and overlay.get_meta("from_pause",false):
		pause_menu()
		overlay.get_node("OpenCastBook").grab_focus()
		return
	if is_instance_valid(page_turn): page_turn._process(1.0)
	var retired:=overlay
	var from_departure:=overlay_heading=="出埠前" and screen=="battle"
	var to_chart_on_desk:=overlay_heading=="城图推演" and screen=="title"
	retired.process_mode=Node.PROCESS_MODE_DISABLED
	overlay=null
	overlay_heading=""
	page.process_mode=Node.PROCESS_MODE_INHERIT
	var style:="chart_to_desk" if to_chart_on_desk else "menu_close"
	turn_leaf("dispatch_back_to_map" if from_departure else style,page,[retired])
	if is_instance_valid(old_focus) and old_focus.is_visible_in_tree(): old_focus.grab_focus()
	if screen=="battle" and is_instance_valid(board):
		board.suspend_coverage(false)
		_restore_build_preview.call_deferred()

func history() -> void:
	open_overlay("史料札记")
	for i in Chronicle.HISTORY.size():
		var entry:Array=Chronicle.HISTORY[i]
		label(overlay,entry[0],228,169+107*i,800,38,25,RED,true)
		label(overlay,entry[1],230,204+107*i,814,62,20,INK)
	label(overlay,"永昌堡建于 1558 至 1559 年。精卫衔石出自《山海经·北山经》，录音定路、凭契闭门与墨潮为本作虚构。",229,491,818,66,18,MUTED)
	button(overlay,"合上札记",230,566,187,51,close_overlay,true).grab_focus()
	button(overlay,"翻到宁村",440,566,184,51,folk_notes)
	button(overlay,"人物衣着",648,566,184,51,costume_notes)

func costume_notes() -> void:
	open_overlay("人物衣着")
	label(overlay,"嘉靖三十八年　／　城墙将成",229,172,813,40,25,RED,true)
	label(overlay,"渡妇要用脚跟抵住跳板，运灰的人要涉水。画里的袖口与下摆随动作收束。明代市井人物参考国博藏《南都繁会图》卷。",230,215,809,68,20,INK)
	label(overlay,"康熙九年　／　街坊回埠",229,293,813,40,25,RED,true)
	label(overlay,"周叔的布便帽随他上岸，季师傅伏案时也戴素帽。少年阿砚穿布裤奔走，冬生还留着小发束。《康熙南巡图》提供了稍晚的江南图像参照，各人的衣色和补丁依剧情设定。",230,336,809,92,20,INK)
	label(overlay,"今日上河与宁村　／　采录和排灯",229,439,813,40,25,RED,true)
	label(overlay,"闻溪穿工作外套，带着耳机穿过旧埠。宁村这一幕是今日排灯，队员穿日常便服。展演的服装随队伍和场次而异。",230,483,809,70,20,INK)
	button(overlay,"翻回史料",230,566,184,51,history,true).grab_focus()
	button(overlay,"合上札记",439,566,184,51,close_overlay)

func folk_notes() -> void:
	open_overlay("宁村的汤和信俗")
	label(overlay,"宁村十字街",229,179,800,44,27,RED,true)
	label(overlay,"龙湾宁村的汤和庙坐落在十字街口。当地春祭在正月初九，秋祭在农历七月十五。守夜故事发生在永昌堡，书页背面写下的是去宁村的路。",230,229,811,92,22,INK)
	label(overlay,"人怎样把灯舞成字？",229,337,804,44,27,RED,true)
	label(overlay,"龙头、七节龙身、龙尾各自独立。舞者调整彼此的距离，能在街上排出“天下太平”等字。你可以到今日宁村的灯场，试着指挥一遍。",230,390,810,94,22,INK)
	label(overlay,"取材于素材包《抵御倭患第一人 汤和》与龙湾汤和信俗文化节展演报道。归人簿回溯为游戏原创。",230,486,807,58,17,MUTED)
	button(overlay,"去灯场拼字",230,566,202,51,enter_lights,true).grab_focus()
	button(overlay,"永昌堡札记",454,566,184,51,history)
	button(overlay,"合上札记",663,566,164,51,close_overlay)

func enter_lights() -> void:
	if is_instance_valid(lights): return
	if is_instance_valid(page_turn): page_turn._process(1.0)
	lights_focus=get_viewport().gui_get_focus_owner()
	lights_solved_visit=false
	var conceal:Array=[page]
	page.process_mode=Node.PROCESS_MODE_DISABLED
	if is_instance_valid(overlay):
		conceal.append(overlay)
		overlay.process_mode=Node.PROCESS_MODE_DISABLED
	lights=preload("res://dragon_lights.gd").new()
	add_child(lights)
	lights.setup(self)
	lights.completed.connect(func(): lights_solved_visit=true)
	turn_leaf("scene",lights,[],conceal)

func leave_lights() -> void:
	if not is_instance_valid(lights): return
	if is_instance_valid(page_turn): page_turn._process(1.0)
	var departed:=lights
	departed.process_mode=Node.PROCESS_MODE_DISABLED
	lights=null
	if drill.is_empty() and screen in ["report","ending"]:
		if progress.get("lantern_visit","")!="whole":
			progress.lantern_visit="whole" if lights_solved_visit else "part"
			write_progress()
		refresh_lights_note()
	page.show()
	var returning:=page
	if is_instance_valid(overlay):
		overlay.show()
		overlay.process_mode=Node.PROCESS_MODE_INHERIT
		returning=overlay
	else: page.process_mode=Node.PROCESS_MODE_INHERIT
	turn_leaf("scene_back",returning,[departed])
	if is_instance_valid(lights_focus) and lights_focus.is_visible_in_tree(): lights_focus.grab_focus()

func faction_info() -> void:
	if not Factions.DATA.has(faction): return
	var entry:Dictionary=Factions.DATA[faction]
	open_overlay(entry.name)
	var p:=TextureRect.new()
	p.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	p.texture=FactionPage.portrait(faction)
	p.position=Vector2(227,184)
	p.size=Vector2(202,352)
	p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(p)
	label(overlay,entry.leader,460,184,549,48,30,RED,true)
	label(overlay,entry.motto,463,238,548,60,23,INK)
	label(overlay,"随队本领",461,320,115,44,24,INK,true)
	label(overlay,entry.passive,585,315,440,55,20,INK)
	label(overlay,entry.skill,461,386,115,44,24,RED,true)
	label(overlay,entry.effect,585,379,444,91,20,INK)
	button(overlay,"继续守城",461,549,197,51,close_overlay,true).grab_focus()

func settings() -> void:
	settings_from_pause=overlay_heading=="暂歇"
	open_overlay("阅读与配乐")
	label(overlay,"对白速度",232,175,150,49,26,INK,true)
	folio(overlay,230,232,816,70,"dialogue")
	var sample:=label(overlay,"远处有人答了一声。我搁下笔，听见第二声从桥那头传过来。",278,240,722,52,22,PAPER)
	var player:=ReadingPace.new()
	overlay.add_child(player)
	player.replay(sample,reading_rate)
	var group:=ButtonGroup.new()
	for i in ReadingPace.NAMES.size():
		var choose:=func():
			reading_rate=i
			player.replay(sample,i)
			save_preferences()
		var pace:=button(overlay,ReadingPace.NAMES[i],392+i*164,176,146,45,choose,false,21)
		pace.toggle_mode=true
		pace.button_group=group
		pace.set_pressed_no_signal(i==reading_rate)
	label(overlay,"背景配乐",232,346,150,46,26,INK,true)
	var volume:=preload("res://sound_fader.gd").new()
	volume.name="ScoreLevel"
	volume.accessibility_name="背景配乐音量"
	volume.position=Vector2(392,351)
	volume.size=Vector2(380,37)
	overlay.add_child(volume)
	volume.set_value_no_signal(music.score_gain)
	volume.tooltip_text="拖动或用左右方向键调节配乐音量"
	score_value=label(overlay,"%d%%"%roundi(music.score_gain*100),791,347,74,44,20,MUTED)
	volume.value_changed.connect(change_score)
	var sound:=button(overlay,"配乐　"+("开" if music.enabled else "关"),879,346,162,45,toggle_sound,false,20)
	sound.name="SoundToggle"
	panel(overlay,231,427,811,1,Folio.RULE)
	label(overlay,"空格或回车推进对白。城图上用 [ 和 ] 切换台址。",232,451,809,51,20,MUTED)
	button(overlay,"返回",858,544,185,51,leave_settings,true).grab_focus()

func toggle_sound() -> void:
	music.enabled=not music.enabled
	overlay.get_node("SoundToggle").text="配乐　"+("开" if music.enabled else "关")
	save_preferences()

func change_score(value:float) -> void:
	music.set_score_gain(value)
	score_value.text="%d%%"%roundi(music.score_gain*100)
	save_preferences()

func load_preferences() -> void:
	var opts:=ConfigFile.new()
	var source:=archive_path
	if source==PREVIEW_SETTINGS and not FileAccess.file_exists(source) and not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".bak"):
		source=STANDARD_SETTINGS
	if opts.load(source)!=OK: return
	if source!=archive_path: opts.save(archive_path)
	dike_guide_open=opts.get_value("teaching","dike_open",true)!=false
	shoe_hints_open=opts.get_value("teaching","shoe_hints",true)!=false
	music.enabled=opts.get_value("sound","on",true)==true
	music.set_score_gain(read_gain(opts,"score",Chimes.DEFAULT_SCORE))
	var saved_rate=opts.get_value("reading","pace",ReadingPace.NORMAL)
	reading_rate=saved_rate if saved_rate is int and saved_rate>=0 and saved_rate<ReadingPace.NAMES.size() else ReadingPace.NORMAL

func read_gain(opts:ConfigFile,key:String,fallback:float) -> float:
	var stored=opts.get_value("sound",key,fallback)
	if (stored is int or stored is float) and is_finite(float(stored)): return clampf(float(stored),0,1)
	return fallback

func save_preferences() -> void:
	var opts:=ConfigFile.new()
	opts.load(archive_path)
	opts.set_value("sound","on",music.enabled)
	opts.set_value("sound","score",music.score_gain)
	opts.set_value("reading","pace",reading_rate)
	opts.set_value("teaching","dike_open",dike_guide_open)
	opts.set_value("teaching","shoe_hints",shoe_hints_open)
	opts.save(archive_path)

func leave_settings() -> void:
	if settings_from_pause:
		pause_menu()
	else: close_overlay()

func confirm_restart() -> void:
	open_overlay("重新开卷")
	label(overlay,"这会从第一更重新开始，并替换本机这一卷的进度。",229,207,790,97,25,INK)
	button(overlay,"保留此卷",230,526,213,53,close_overlay,true).grab_focus()
	button(overlay,"从头开始",468,526,215,53,new_campaign)

func pause_menu() -> void:
	open_overlay("暂歇")
	var notice:="城图和队伍已停在这一刻。回到书案后，将从最近的布防或幕间存档继续。"
	if screen=="story": notice="书页夹在这一句。回到书案后，点“接着守这一更”就能从这里读下去。"
	if screen=="lamp": notice="灯边的话夹在这一句。回到书案后，可以从这里接着听。"
	if screen in ["contract","gate"]: notice="这幅画会等你。回到书案后，可以从当前的对白或插画继续读。"
	if replaying_prologue: notice="正在重读序章。合上这段往事，就会回到书案上的原卷。"
	if replaying_coda: notice="正在重读末更手记。读完回到守望录，也可以从这里回书案。"
	if not drill.is_empty(): notice="本场推演已经暂停。回到书案将结束这一次推演，主线进度另存。"
	label(overlay,notice,229,183,805,100,24,INK)
	button(overlay,"继续",230,333,214,53,close_overlay,true).grab_focus()
	button(overlay,"阅读与配乐",468,333,215,53,settings)
	if screen=="battle": button(overlay,"重排本幕灯台",705,333,247,53,reset_prep)
	button(overlay,"回到书案",230,459,214,48,title)
	button(overlay,"退出游戏",468,459,215,48,func(): get_tree().quit())
	button(overlay,"人物手记",705,459,214,48,open_cast_book).name="OpenCastBook"

func _input(event:InputEvent) -> void:
	if is_instance_valid(page_turn):
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if screen=="battle" and not is_instance_valid(overlay) and not is_instance_valid(lights) and is_instance_valid(guard_roll) and guard_roll.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if screen=="battle" and not is_instance_valid(overlay) and not is_instance_valid(lights) and is_instance_valid(post_watch_flags) and post_watch_flags.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if event.keycode==KEY_F and screen=="battle" and not is_instance_valid(overlay) and not is_instance_valid(lights):
		if board.first_escort_pause_left>0.0 and board.first_escort_can_help() and not event.is_command_or_control_pressed() and not event.alt_pressed:
			use_company_skill()
			get_viewport().set_input_as_handled()
		return
	if screen in ["contract","gate"] and not is_instance_valid(overlay): return
	if event.keycode==KEY_ESCAPE:
		if is_instance_valid(lights): leave_lights()
		elif screen=="rewinding": pass
		elif overlay_heading=="阅读与配乐": leave_settings()
		elif overlay_heading=="隔岸应名": close_crossing()
		elif overlay_heading=="门边点名簿": close_gate_roll()
		elif overlay_heading=="行路图": close_gate_trail()
		elif overlay_heading=="分墨拓记": close_split_leaf()
		elif overlay_heading=="出埠前": overlay.get_node("DepartureScene").go_back()
		elif overlay_heading=="失守前的城图": close_breach_replay()
		elif is_instance_valid(overlay): close_overlay()
		elif screen=="title": settings()
		else: pause_menu()
	else: return
	get_viewport().set_input_as_handled()
