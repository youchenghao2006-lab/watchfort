extends Control
## Names are present at departure. The margin can describe an outcome only
## when the field actually settles the corresponding party.

const Words:=preload("res://gate_roll_words.gd")
const MessageWords:=preload("res://gate_message_words.gd")
const DESK:=preload("res://art/contract/witness_desk.webp")
const QUAY:=preload("res://art/contract/empty_quay.webp")
const FAMILY:=preload("res://art/contract/last_household.webp")
const REGISTER:=preload("res://art/contract/last_register.webp")
const STATES:={"queued":"在埠头","traveling":"在路上","arrived":"已进门","scattered":"未到门"}

var host
var route:String
var states:Array
var selected:=-1
var rows:Array[Button]=[]
var statuses:Array[Label]=[]
var page_detail:Control
var scene:TextureRect
var desk_crop:AtlasTexture
var person:Label
var status:Label
var words:Label
var locate:Button
var trail:Button
var change:Tween
var message_editable:=false
var message_choice:=-1
var message_action:Button
var message_speaker:Label
var message_line:Label
var message_mark:Label
var message_note:Label

func setup(game,road:String,dispatch:Array,return_caption:String,has_trail:bool=false,initial_row:int=0,borrowed:bool=false) -> void:
	host=game
	route=road
	states=dispatch
	if not borrowed:
		message_editable=host.gate_message_editable()
		message_choice=host.gate_message_choice()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var homes:=route=="homes"
	var chapter:="末更迎人 · 六户人家" if homes else "末更护书 · 三只书箱"
	host.label(self,("借阅卷　" if borrowed else "")+chapter,228,178,330,37,23,host.INK,true)
	var group:=ButtonGroup.new()
	for id in states.size():
		var slip:=Words.entry(route,id)
		var y:=226+id*50
		var row:Button=host.button(self,"　"+slip.number+"　"+slip.name,228,y,319,44,read_row.bind(id),false,18)
		row.name="Entry%d"%id
		row.alignment=HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode=true
		row.button_group=group
		row.focus_entered.connect(read_row.bind(id))
		rows.append(row)
		var note:Label=host.label(self,STATES[states[id]],473,y,65,44,16,host.MUTED)
		note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		statuses.append(note)
	for i in range(1,rows.size()):
		rows[i].focus_neighbor_top=rows[i].get_path_to(rows[i-1])
		rows[i-1].focus_neighbor_bottom=rows[i-1].get_path_to(rows[i])
	host.panel(self,563,186,1,346,host.Folio.RULE)
	page_detail=host.layer(self)
	scene=TextureRect.new()
	scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.mouse_filter=Control.MOUSE_FILTER_IGNORE
	scene.position=Vector2(589,183)
	scene.size=Vector2(453,151)
	page_detail.add_child(scene)
	status=host.label(page_detail,"",589,347,453,31,18,host.RED)
	status.name="SelectedState"
	person=host.label(page_detail,"",586,379,457,51,34,host.INK,true)
	person.name="SelectedName"
	words=host.label(page_detail,"",589,438,450,100,22,host.INK)
	words.name="DetailText"
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var caption:="去城图找人" if homes else "去城图看箱"
	if has_trail: caption="看这户人" if homes else "看这只箱"
	locate=host.button(self,caption,589,559,121 if has_trail else 188,46,locate_party,false,19)
	if has_trail:
		trail=host.button(self,"看行路图",720,559,126,46,open_trail,false,19)
		trail.name="OpenTrail"
	var back:Button=host.button(self,return_caption,857,559,186,46,host.close_gate_roll,false,20)
	if message_editable or message_choice>=0:
		# Leave the inks of the personal entry and its spoken message apart.
		scene.size.y=132
		# Frame both A-Yan's face and the ledger in the shallow illustration.
		desk_crop=AtlasTexture.new()
		desk_crop.atlas=DESK
		var source_size:=DESK.get_size()
		desk_crop.region=Rect2(0,source_size.y*.15,source_size.x,source_size.x*scene.size.y/scene.size.x)
		status.position.y=318
		person.position.y=343
		words.position.y=397
		words.size.y=70
		message_speaker=host.label(page_detail,"",589,469,453,27,17,host.MUTED)
		message_speaker.name="GateMessageSpeaker"
		message_line=host.label(page_detail,"",589,501,453,49,21,host.RED)
		message_line.name="GateMessageLine"
		message_line.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		message_mark=host.label(self,"捎",437,226,34,44,19,host.RED,true)
		message_mark.name="GateMessageMark"
		message_mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		message_note=host.label(self,"",228,549,325,66,18,host.MUTED)
		message_note.name="GateMessageNote"
		if message_editable:
			message_action=host.button(self,"捎上这句话",589,559,189,46,choose_message,true,20)
			message_action.name="GateMessageAction"
			for row:Button in rows: row.focus_neighbor_right=row.get_path_to(message_action)
			message_action.focus_neighbor_right=message_action.get_path_to(back)
			back.focus_neighbor_left=back.get_path_to(message_action)
	read_row(initial_row)
	rows[initial_row].grab_focus()

func read_row(id:int) -> void:
	if id==selected: return
	var first:=selected<0
	selected=id
	var slip:=Words.entry(route,id)
	var state:String=states[id]
	rows[id].set_pressed_no_signal(true)
	for i in statuses.size():
		statuses[i].add_theme_color_override("font_color",host.PAPER if i==id else host.MUTED)
	status.text=STATES[state]
	person.text=slip.name
	words.text=slip.get(state,slip.departure)
	scene.texture=QUAY if state=="scattered" else DESK
	if scene.texture==DESK and desk_crop: scene.texture=desk_crop
	if state=="arrived" and id==states.size()-1: scene.texture=FAMILY if route=="homes" else REGISTER
	locate.visible=state=="traveling"
	if is_instance_valid(trail): trail.position.x=720 if locate.visible else 589
	refresh_message()
	if not first:
		if change: change.kill()
		page_detail.modulate.a=.48
		change=create_tween()
		change.tween_property(page_detail,"modulate:a",1.0,.19).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func refresh_message() -> void:
	if message_line==null: return
	message_mark.visible=message_choice>=0
	if message_mark.visible:
		message_mark.position.y=rows[message_choice].position.y
		message_mark.add_theme_color_override("font_color",host.PAPER if message_choice==selected else host.RED)
	message_line.visible=message_editable or selected==message_choice
	message_line.text=MessageWords.line(route,selected) if message_line.visible else ""
	message_speaker.visible=message_line.visible
	message_speaker.text=Words.messenger(route,selected)+"托闻溪捎话" if message_line.visible else ""
	if message_choice>=0:
		message_note.text="闻溪记下了%s的口信。"%Words.messenger(route,message_choice)
	else:
		message_note.text="闻溪的磁带还空着一句。启程前，可以挑一句捎走。"
	if message_action!=null:
		message_action.text="暂不捎话" if message_choice==selected else ("改捎这句话" if message_choice>=0 else "捎上这句话")
		message_action.theme_type_variation=&"FolioAction" if message_choice==selected else &"SealAction"
		message_action.focus_neighbor_left=message_action.get_path_to(rows[selected])

func choose_message() -> void:
	if not message_editable: return
	host.set_gate_message_choice(-1 if message_choice==selected else selected)
	message_choice=host.gate_message_choice()
	refresh_message()

func locate_party() -> void:
	host.locate_roll_entry(selected)

func open_trail() -> void:
	host.open_gate_trail(selected)
