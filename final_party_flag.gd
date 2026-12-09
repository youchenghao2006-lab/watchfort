extends Control
## Follow the household or chest registered for the last place in the convoy.

const Field=preload("res://defense.gd")
const Convoy=preload("res://convoy_art.gd")
const GATE_PORTRAIT=preload("res://art/contract/gate_still.webp")

var board:Field
var status:Label
var party:Dictionary={}
var short_name:=""

func setup(host,field:Field) -> void:
	board=field
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	visible=board.final_party_id>=0
	set_process(false)
	if not visible: return
	var homes:=board.route=="homes"
	short_name="冬生娘" if homes else "归人簿"
	var card:Control=host.folio(self,453,587,261,59,"cloth")
	var portrait:=AtlasTexture.new()
	portrait.atlas=GATE_PORTRAIT
	portrait.region=Rect2(620,6,400,445) if homes else Rect2(1040,187,406,452)
	portrait.filter_clip=true
	var face:=TextureRect.new()
	face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	face.texture=portrait
	face.position=Vector2(13,8)
	face.size=Vector2(38,43)
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(face)
	host.label(card,"第六户 · 冬生娘" if homes else "第三箱 · 归人簿",61,3,191,27,19,host.GOLD,true)
	status=host.label(card,"",61,29,194,23,16,host.PAPER)
	board.changed.connect(refresh)
	refresh()

func refresh() -> void:
	if not is_instance_valid(board): return
	var homes:=board.route=="homes"
	match board.final_party_status:
		"queued": status.text="还在埠头，排在队尾" if homes else "冬生在埠头守着这箱书"
		"traveling":
			for group:Dictionary in board.caravan:
				if group.id==board.final_party_id:
					party=group
					break
		"arrived": status.text="已进堡门" if homes else "簿箱已进堡门"
		"scattered": status.text="墨潮里走散，簿上留空" if homes else "簿箱失散，尚未入堡"
	var on_road:=board.final_party_status=="traveling"
	if not on_road: party={}
	set_process(on_road)
	if on_road: _process(0.0)
	else: queue_redraw()

func _process(_delta:float) -> void:
	if party.is_empty(): return
	var message:="黄幡停了，前面有墨" if party.waiting else ("正随黄幡进城" if board.route=="homes" else "冬生跟着簿箱进城")
	if status.text!=message: status.text=message
	queue_redraw()

func _draw() -> void:
	if party.is_empty(): return
	var lane:int=party.lane
	var along:=board.roadnet.at(party.s-5.0,lane).direction_to(board.roadnet.at(party.s+5.0,lane))
	var foot:=Vector2(party.p)+Convoy.roadside(along)
	var at:=foot+Vector2(0,-40)
	var span:=Field.MAP_FONT.get_string_size(short_name,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	at.x=clampf(at.x-span*.5,Field.FIELD.position.x+4,Field.FIELD.end.x-span-4)
	draw_string_outline(Field.MAP_FONT,at,short_name,HORIZONTAL_ALIGNMENT_LEFT,-1,16,4,Color("#203734"))
	draw_string(Field.MAP_FONT,at,short_name,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#ffe6a6"))
