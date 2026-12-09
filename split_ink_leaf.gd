extends Control

const Foes = preload("res://foes.gd")
const Roads = preload("res://route_network.gd")
const Field = preload("res://defense.gd")
const Arsenal = preload("res://arsenal.gd")
const Folio = preload("res://folio_art.gd")
const STATES := ["traveling","dispersed","warded","breached","unfinished"]
const VERDICTS := {"traveling":"仍在路上","dispersed":"已散","warded":"护卷截住","breached":"漏进堡门","unfinished":"失守时仍在路上"}

var rows: Array[Dictionary] = []
var index := 0
var branch := 0
var map := Rubbing.new()
var title: Label
var finding: Label
var position_note: Label
var tab: Array[Button] = []
var tab_caption: Array[Label] = []
var tab_outcome: Array[Label] = []
var turn_back: Button
var turn_ahead: Button
var road_label: Label

static func whole(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value==floor(value))

static func distance_ok(value: Variant, length: float) -> bool:
	return (value is int or value is float) and is_finite(value) and value>=0 and value<=length+1

static func entries(raw: Variant, wave: int, mode: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if not raw is Array or raw.is_empty() or wave<0 or wave>2: return list
	var roads := Roads.new()
	roads.setup(wave,-1,mode)
	var formation := Foes.formation(wave,mode)
	var seen := {}
	for value in raw:
		if not value is Dictionary or not whole(value.get("parent_id")) or not whole(value.get("lane")): continue
		var id := int(value.parent_id)
		var lane := int(value.lane)
		if id<0 or id>=formation.size() or formation[id]!=4 or seen.has(id) or lane!=roads.lane_for_enemy(id): continue
		var length: float = roads.distances[lane][-1]
		if not distance_ok(value.get("s"),length) or not value.get("drops") is Array or value.drops.size()!=2: continue
		var verified := true
		for b in 2:
			var drop = value.drops[b]
			if not drop is Dictionary or not whole(drop.get("id")) or drop.id!=1000+id*2+b or drop.get("lane")!=lane or drop.get("status") not in STATES or not distance_ok(drop.get("s"),length):
				verified=false
				break
			for key in ["site","tower_kind","guard"]:
				if not whole(drop.get(key)): verified=false
			if not verified: break
			if drop.site < -1 or drop.site>=Field.SITES.size() or drop.tower_kind < -1 or drop.tower_kind>=Arsenal.NAMES.size() or drop.guard < -1 or drop.guard>2:
				verified=false
		if verified:
			list.append(value)
			seen[id]=true
	return list

func setup(host, verified: Array[Dictionary], wave: int, mode: String, chosen: int, back: Callable, from_field: bool) -> void:
	name="SplitInkLeaf"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	rows=verified
	index=rows.size()-1
	for i in rows.size():
		if rows[i].parent_id==chosen: index=i
	host.panel(self,0,0,1280,720,Color("#172723ca"))
	var cloth := TextureRect.new()
	cloth.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cloth.stretch_mode=TextureRect.STRETCH_SCALE
	cloth.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cloth.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(cloth)
	cloth.position=Vector2(184,70)
	cloth.size=Vector2(911,580)
	cloth.texture=preload("res://art/ui/drill_folio.webp")
	host.label(self,"分墨拓记",227,98,343,65,43,host.INK,true)
	title=host.label(self,"",600,103,440,53,32,host.INK,true)
	host.panel(self,228,183,339,229,Color("#4b4a40"))
	map.position=Vector2(230,185)
	map.size=Vector2(335,225)
	add_child(map)
	map.roads.setup(wave,-1,mode)
	map.sites=Field.sites_for(mode)
	road_label=host.label(self,"",230,424,337,44,28,host.INK,true)
	position_note=host.label(self,"",230,479,334,72,19,host.MUTED)
	position_note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var sketch := Print.new()
	sketch.position=Vector2(609,177)
	sketch.size=Vector2(87,94)
	add_child(sketch)
	host.label(self,"一团落地，分作两滴。",712,179,325,43,24,host.INK)
	host.label(self,"两滴沿原路奔向堡门。",713,223,326,31,19,host.MUTED)
	var group := ButtonGroup.new()
	for b in 2:
		var button: Button=host.button(self,"",602+222*b,296,207,81,select.bind(b),false,20)
		button.name="Drop%d"%b
		button.toggle_mode=true
		button.button_group=group
		var figure := Print.new()
		figure.branch=b
		figure.position=Vector2(9,10)
		figure.size=Vector2(60,57)
		button.add_child(figure)
		tab_caption.append(host.label(button,"前滴" if b==0 else "后滴",78,8,115,32,22,host.INK,true))
		tab_outcome.append(host.label(button,"",78,42,120,28,17,host.MUTED))
		tab.append(button)
	finding=host.label(self,"",604,389,431,106,25,host.INK)
	finding.name="Finding"
	finding.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	host.panel(self,603,504,425,1,Color("#bea27c"))
	turn_back=host.button(self,"‹ 上一团",602,531,112,42,turn.bind(-1),false,18)
	turn_ahead=host.button(self,"下一团 ›",730,531,112,42,turn.bind(1),false,18)
	var close: Button=host.button(self,"回到汛报" if from_field else "回到收更",861,528,170,49,back,true,20)
	close.name="Back"
	refresh()
	tab[0].grab_focus()

func turn(by: int) -> void:
	index=clampi(index+by,0,rows.size()-1)
	branch=0
	refresh()
	tab[0].grab_focus()

func select(which: int) -> void:
	branch=which
	refresh()

func refresh() -> void:
	var row := rows[index]
	var drop: Dictionary = row.drops[branch]
	var whom := "前滴" if branch==0 else "后滴"
	title.text="第 %02d 道　聚墨团"%[int(row.parent_id)+1]
	road_label.text=map.roads.lane_name(int(row.lane))
	position_note.text="朱印标开裂处，青签标%s%s。"%[whom,{"traveling":"此刻所在","dispersed":"散处","warded":"遇护卷处","breached":"进门处","unfinished":"失守时所在"}[drop.status]]
	if drop.status=="dispersed" and drop.site>=0 and drop.tower_kind>=0:
		position_note.text+="\n出手的%s画在原台址上。"%Arsenal.NAMES[int(drop.tower_kind)]
	for b in 2:
		tab[b].set_pressed_no_signal(b==branch)
		tab_caption[b].add_theme_color_override("font_color",Folio.PAPER if b==branch else Folio.INK)
		tab_outcome[b].add_theme_color_override("font_color",Color("#f6d9a1") if b==branch else Color("#665240"))
		var status: String = row.drops[b].status
		tab_outcome[b].text="失守时在途" if status=="unfinished" else str(VERDICTS[status])
		tab[b].tooltip_text=("前滴" if b==0 else "后滴")+" · "+str(VERDICTS[row.drops[b].status])
		tab[b].accessibility_name=tab[b].tooltip_text
	match drop.status:
		"traveling": finding.text=whom+"还在路上。合上汛报，便能看它接着往哪儿走。"
		"unfinished": finding.text="堡门失守时，"+whom+"还留在青签所在的路段。"
		"breached": finding.text=whom+"漏进堡门，城防少了一点。"
		"warded": finding.text=whom+"到了门边，被惜字护卷截住。这一滴没有损伤城防。"
		"dispersed":
			finding.text=whom+"在青签处被击散。"
			if drop.site>=0 and drop.tower_kind>=0:
				var actor := "%d 号%s"%[int(drop.site)+1,Arsenal.NAMES[int(drop.tower_kind)]]
				if drop.tower_kind==7 and drop.guard>=0: actor+="的第%d名守卒"%[int(drop.guard)+1]
				finding.text+="\n出手的是%s。"%actor
	turn_back.visible=rows.size()>1
	turn_ahead.visible=rows.size()>1
	turn_back.disabled=index==0
	turn_ahead.disabled=index==rows.size()-1
	map.mark(row,branch)

class Print extends Control:
	var branch := -1

	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var which := 4 if branch<0 else Foes.DROP
		Foes.draw_icon(self,which,size*Vector2(.50,.53),2.65 if branch<0 else 1.85,
			0.0,.4 if branch<1 else 2.7,1.0,false,false,0.0,Vector2.ZERO,0.0,-1.0,branch)

class Rubbing extends Control:
	var roads := Roads.new()
	var sites: Array = []
	var group: Dictionary = {}
	var branch := 0
	var wash := 1.0
	var drying: Tween

	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		clip_contents=true

	func mark(row: Dictionary, which: int) -> void:
		group=row
		branch=which
		if drying: drying.kill()
		wash=.38
		drying=create_tween()
		drying.tween_method(func(a: float): wash=a; queue_redraw(),wash,1.0,.23)
		queue_redraw()

	func _draw() -> void:
		if group.is_empty(): return
		var ratio := size/Field.FIELD.size
		draw_set_transform(-Field.FIELD.position*ratio,0,ratio)
		draw_texture_rect(Field.RIVER_ART,Field.FIELD,false)
		roads.paint(self)
		draw_texture_rect(Field.FORT_ART,Field.FORT_RECT,false)
		var lane := int(group.lane)
		draw_polyline(roads.paths[lane],Color("#3c3129d9"),6,true)
		draw_polyline(roads.paths[lane],Color("#e9ce97"),2.4,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		var selected: Dictionary = group.drops[branch]
		var occupied := Rect2()
		if selected.status=="dispersed" and selected.site>=0 and selected.tower_kind>=0:
			var foot: Vector2 = (sites[int(selected.site)]-Field.FIELD.position)*ratio
			occupied=Rect2(foot-Vector2(16,28),Vector2(32,29))
			draw_ellipse(foot,12,3,Color("#48372988"),true,-1,true)
			Field.TowerPlate.illustration(self,occupied,int(selected.tower_kind))
		var origin := (roads.at(group.s,lane)-Field.FIELD.position)*ratio
		var destination := (roads.at(group.drops[branch].s,lane)-Field.FIELD.position)*ratio
		var ink := Color("#863b31")
		var teal := Color("#254e4b")
		var source_label := _anchor(origin,[Vector2(-15,20),Vector2(-24,-13),Vector2(23,22)],occupied,Rect2())
		var drop_label := _anchor(destination,[Vector2(14,-21),Vector2(26,17),Vector2(-24,-17),Vector2(-17,26)],occupied,Rect2(source_label-Vector2(11,11),Vector2(22,22)))
		_pin(origin,"裂",ink,source_label)
		_pin(destination,"前" if branch==0 else "后",teal,drop_label,wash)

	func _anchor(point: Vector2, options: Array, tower: Rect2, other: Rect2) -> Vector2:
		var best := point
		var least := INF
		for offset: Vector2 in options:
			var center := (point+offset).clamp(Vector2(12,12),size-Vector2(12,12))
			var box := Rect2(center-Vector2(12,12),Vector2(24,24))
			var overlap := box.intersection(tower).get_area()+box.intersection(other).get_area()
			if overlap==0: return center
			if overlap<least:
				least=overlap
				best=center
		return best

	func _pin(point: Vector2, word: String, color: Color, seal: Vector2, opacity: float=1.0) -> void:
		var paper := Color(Color("#fff0c7"),opacity)
		color.a=opacity
		draw_line(point,seal,paper,4,true)
		draw_line(point,seal,color,2,true)
		draw_circle(point,3.2,paper,true,-1,true)
		draw_circle(point,1.8,color,true,-1,true)
		draw_rect(Rect2(seal-Vector2(11,11),Vector2(22,22)),paper)
		draw_rect(Rect2(seal-Vector2(10,10),Vector2(20,20)),color)
		draw_string(Folio.BRUSH,seal+Vector2(-10,6),word,HORIZONTAL_ALIGNMENT_CENTER,20,16,paper)
