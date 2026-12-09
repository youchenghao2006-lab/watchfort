extends Control

const Chart:=preload("res://gate_trail_map.gd")
const Trail:=preload("res://gate_trail.gd")
const RollWords:=preload("res://gate_roll_words.gd")
const Words:=preload("res://gate_trail_words.gd")
var host
var map:Chart
var selected:=-1
var route:=""
var state:=""
var place:Label
var words:Label
var cursor_place:Label
var action:Button
var back:Button

func setup(game,account:Dictionary,id:int,borrowed:bool=false) -> void:
	host=game
	selected=id
	route=account.route
	var entry:=RollWords.entry(route,id)
	var recorded:int=account.marks[id]
	state="quay" if recorded==Trail.QUAY else ("arrived" if recorded==Trail.GATE else "scattered")
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.folio(self,225,180,550,370,"cloth")
	map=Chart.new()
	map.name="TrailMap"
	map.position=Vector2(230,185)
	map.size=Vector2(540,540*Chart.Field.FIELD.size.y/Chart.Field.FIELD.size.x)
	add_child(map)
	map.setup(account,id)
	host.label(self,entry.number+"　·　"+("末更借阅卷" if borrowed else "末更"),796,185,245,33,19,host.RED)
	host.label(self,entry.name,793,223,254,51,30,host.INK,true)
	var sign:Label=host.label(self,Words.mark(route,id),796,280,247,73,19,host.MUTED)
	sign.name="Recognition"
	sign.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	host.panel(self,796,362,242,1,host.Folio.RULE)
	host.label(self,{"quay":"离埠前","arrived":"门内点到了","scattered":"最后见幡处"}[state],796,377,245,31,18,host.RED)
	var name_of_place:=Words.place(map.net,map.lane,recorded,route)
	place=host.label(self,name_of_place,794,411,248,41,25,host.INK,true)
	place.name="LastPlace"
	words=host.label(self,Words.caption(route,id,name_of_place,state),796,458,247,98,19,host.INK)
	words.name="Margin"
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	action=host.button(self,"直接看落点",228,563,147,43,turn_ink,false,18)
	action.name="ReplayTrail"
	action.visible=map.end_s>0
	cursor_place=host.label(self,"",392 if action.visible else 229,561,382,48,17,host.MUTED)
	cursor_place.name="OnTheRoad"
	back=host.button(self,"翻回这一行",856,563,187,43,host.close_gate_trail,false,19)
	back.name="BackToEntry"
	if action.visible:
		map.tooltip_text="点按或拖过墨迹查看这一路。方向键左右移幡，Home 回到出发处，End 去最后记录处。"
		map.focus_neighbor_bottom=map.get_path_to(action)
		action.focus_neighbor_top=action.get_path_to(map)
		action.focus_neighbor_right=action.get_path_to(back)
		back.focus_neighbor_left=back.get_path_to(action)
		action.grab_focus()
	else: back.grab_focus()
	map.viewed.connect(_reflect)
	_reflect()

func turn_ink() -> void:
	if map.playing: map.seek(map.end_s)
	else: map.replay()

func _reflect() -> void:
	if map.end_s<=0.0:
		cursor_place.text="这一行还没有脚程可描。" if state=="quay" else "刚启程，最后一笔就在岸口。"
		return
	action.text="直接看落点" if map.playing else "重看脚程"
	if map.shown_s>=map.end_s:
		cursor_place.text="点墨迹可回看　·　← → 移幡"
	else:
		var fraction:=Trail.road_mark(map.shown_s,map.net.distances[map.lane][-1])
		cursor_place.text="幡过"+Words.place(map.net,map.lane,fraction,route)+"　·　← → 移幡"
