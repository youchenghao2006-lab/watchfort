extends RefCounted

const Foes = preload("res://foes.gd")
const Arsenal = preload("res://arsenal.gd")
const Roads = preload("res://route_network.gd")
const InkCard=preload("res://incoming_ink_card.gd")
const NAMES := Foes.NAMES
const TowerPlate = preload("res://painted_towers.gd")
const LINKS := [
	["照灯 × 鸣钟", "听钟照影", "照灯击中正在缓行的墨影，每击多消去 0.7 点墨。"],
	["照灯 × 书楼", "借墨延灯", "书楼为身旁的照灯续墨，照灯射程延长 26。"],
	["鸣钟 × 书楼", "余韵回廊", "书楼为钟声添一道回响，鸣钟造成的缓行延长 1.2 秒。"],
	["照灯 × 飞梭坊", "灯引穿梭", "照灯指路，飞梭的射程多出 24。"],
	["潮鼓台 × 风扇楼", "借风传鼓", "风送鼓声，鼓波范围扩大 20。"],
	["鸣钟 × 引雷桅", "鸣钟引雷", "跳雷多跳一次；蓄雷照中缓行目标时多消去 1 点墨。"],
	["鸣钟 × 守望兵营", "鸣金换班", "鸣钟召集后备守卒，退回营中的守卒从六秒缩短到四秒再次出阵。"],
]

static func task_description(wave:int,route:String) -> String:
	match wave:
		0: return "护送至少两箱书入堡。" if route=="books" else "护送至少四户人家入堡。"
		1: return "至少送达一箱书，收更时留下四点城防。" if route=="books" else "至少送达一户人家，收更时留下四点城防。"
		_: return "护住本更的三箱书，让每一箱都进堡。" if route=="books" else "照齐本更的六户人家，让每一户都进堡。"

static func met(wave:int,data:Dictionary) -> bool:
	var saved:=int(data.get("saved",0))
	match wave:
		0: return saved>=(2 if data.get("route","homes")=="books" else 4)
		1: return saved>0 and int(data.get("integrity",0))>=4
		2:
			var expected:=int(data.get("route_total",0))
			return expected>0 and saved==expected
	return false

static func populate(host,overlay:Control,tab:int=0) -> void:
	var forecast:Control=host.layer(overlay)
	var links:Control=host.layer(overlay)
	var forms:Control=host.layer(overlay)
	var creatures:Control=host.layer(overlay)
	var dossier:=_draw_forecast(host,forecast)
	_draw_links(host,links)
	_draw_forms(host,forms)
	var foe_buttons:=_draw_foes(host,creatures)
	var pages:Array[Control]=[forecast,links,forms,creatures]
	var captions:=["来墨次序","台间连携","塔式","墨谱"]
	var tabs:=ButtonGroup.new()
	var tabs_by_page:Array[Button]=[]
	tab=clampi(tab,0,pages.size()-1)
	overlay.set_meta("tide_tab",tab)
	for i in pages.size():
		pages[i].visible=i==tab
		var b:Button=host.button(overlay,captions[i],228+i*170,178,157,41,_open_tab.bind(overlay,pages,i),false,19)
		b.toggle_mode=true
		b.button_group=tabs
		tabs_by_page.append(b)
		if i==tab:
			b.button_pressed=true
			b.grab_focus()
	var strip:Control=forecast.get_node("TideStrip")
	tabs_by_page[0].focus_next=tabs_by_page[0].get_path_to(strip)
	strip.focus_previous=strip.get_path_to(tabs_by_page[0])
	strip.focus_next=strip.get_path_to(dossier.turn)
	dossier.turn.focus_previous=dossier.turn.get_path_to(strip)
	dossier.open_plate.connect(func(kind:int):
		_open_tab(overlay,pages,3)
		tabs_by_page[3].button_pressed=true
		foe_buttons[kind].button_pressed=true
		foe_buttons[kind].pressed.emit()
		foe_buttons[kind].grab_focus())
	host.button(overlay,"回到城图",862,567,183,49,host.close_overlay,false,21)
	if host.board.final_party_id>=0:
		var roll:Button=host.button(overlay,"门边点名簿",898,178,148,41,host.open_gate_roll,false,18)
		roll.name="OpenGateRoll"

static func _open_tab(overlay:Control,pages:Array[Control],index:int) -> void:
	overlay.set_meta("tide_tab",index)
	_switch_page(pages,index)

static func _switch_page(pages:Array[Control],current:int) -> void:
	for i in pages.size(): pages[i].visible=i==current

static func _draw_forecast(host,page:Control) -> InkCard:
	var board=host.board
	var launched:int=board.ink_launched
	var total:int=board.ink_total
	var heading:="共 %d 道墨影"%total
	if board.phase=="running": heading="已入图 %d / %d"%[launched,total]
	host.label(page,heading,229,232,239,35,22,host.INK,true)
	host.label(page,"点墨牌 · 方向键选",389,234,145,31,15,host.MUTED)
	var ribbon:=TideStrip.new()
	ribbon.name="TideStrip"
	ribbon.position=Vector2(230,271)
	ribbon.size=Vector2(816,94)
	for lane in board.lane_paths.size():
		var name:String=board.lane_name(lane)
		ribbon.road_names.append(name)
		host.panel(page,530+lane*172,244,17,4,Roads.PIGMENTS[lane])
		host.label(page,name,551+lane*172,230,129,34,18,host.INK)
	for index in total:
		ribbon.kinds.append(Foes.kind_at(board.wave,index,board.mode))
		ribbon.lanes.append(board.lane_for_enemy(index))
	ribbon.deployed=launched
	ribbon.font=host.BODY
	page.add_child(ribbon)
	var dossier:=InkCard.new()
	dossier.name="IncomingInk"
	page.add_child(dossier)
	dossier.setup(host,board)
	ribbon.chosen.connect(func(i:int): dossier.show_entry(i,ribbon.kinds[i],ribbon.lanes[i],ribbon.deployed))
	ribbon.read_plate.connect(func(i:int): dossier.open_plate.emit(ribbon.kinds[i]))
	ribbon.choose(clampi(launched,0,total-1))
	var tip:String=[
		"桥头设钟能拖住疾墨；照灯改照重墨，便能趁它缓行时多照几回。",
		"本更双影同来，相隔 0.45 秒；两对之间隔 2.35 秒，试着让钟声同时罩住一对。",
		"末更重墨披壳。照灯第一击只剥壳，先让钟声震开外壳，再用灯照。",
	][board.wave]
	var escort_note:String="黄幡走"+board.lane_name(board.escort_lane())+"。"
	if board.waystone_lane>=0:
		escort_note="黄幡从%s出发，岔口走%s。"%[board.lane_name(board.escort_lane()),board.WAYSTONE_BRANCH_NAMES[board.waystone_lane]]
	if board.mode=="siege": escort_note="本场三路来墨，无护送队。"
	elif board.mode=="shoe_lane": escort_note="南北桥各走三户，阿满背着妹妹走北桥鞋巷。"
	elif board.mode=="rush": tip="双口短潮，成对的疾墨和空中的纸鸢都需要照应。"
	elif board.mode=="dike_post": tip="头四道墨给营兵留出列队的空当，随后每组三道压向石塘。六号营守桥弯，七号灯和八号鼓接应。"
	elif board.mode=="reed_mail": tip="三道墨为一潮，中间留有空当。对岸的纸鸢要留给能对空的照灯、飞梭或引雷。"
	var route_note:Label=host.label(page,escort_note,229,535,813,26,17,host.MUTED)
	route_note.mouse_filter=Control.MOUSE_FILTER_PASS
	route_note.tooltip_text=tip
	host.panel(page,228,449,818,1,Color("#bda984"))
	if board.mode!="story":
		host.label(page,"本场目标",229,462,207,40,25,host.RED,true)
		host.label(page,host.Drills.DATA[board.mode].goal,230,499,810,34,22,host.INK)
		if board.phase=="prep" and board.mode in ["dike_post","reed_mail"]:
			host.button(page,"再看出埠",229,567,180,49,host.open_departure.bind(board.mode,true),false,20).name="ReopenDeparture"
		return dossier
	var signed_up:bool=host.progress.get("pledged",false)
	host.label(page,"本更之约",229,458,200,42,26,host.RED,true)
	var reward:="成约添二份灯油" if board.wave<2 else "成约留一则归簿题记"
	var note:Label=host.label(page,reward,681,459,363,38,19,host.MUTED)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	host.label(page,task_description(board.wave,board.route),230,499,810,34,22,host.INK)
	if board.phase=="prep":
		host.button(page,"撤下更约" if signed_up else "立下更约",229,567,190,49,host.toggle_pledge,true,21)
		host.label(page,"启程前可以改主意。",439,568,383,45,18,host.MUTED)
	else:
		host.label(page,"已立约，收更时核验。" if signed_up else "本更已启程，未立更约。",230,566,560,45,20,host.MUTED)
	return dossier

static func _draw_links(host,page:Control) -> void:
	host.label(page,"把不同设施建在彼此 170 范围内，即可连携。",229,241,817,51,25,host.INK,true)
	for i in LINKS.size():
		var y:=287+i*37
		var link:Array=LINKS[i]
		host.panel(page,228,y,817,1,Color("#c5b390"))
		host.label(page,link[0],230,y,180,40,18,host.MUTED)
		host.label(page,link[1],418,y,130,40,21,host.RED,true)
		host.label(page,link[2],554,y,492,40,17,host.INK)
	host.label(page,"同种效果只算一次。",230,553,445,39,18,host.MUTED)

static func _draw_forms(host,page:Control) -> void:
	var table:Control=host.layer(page)
	var common:Control=host.layer(table)
	var workshop:Control=host.layer(table)
	workshop.hide()
	host.label(table,"二级设施可随时换式，免耗灯油。",229,233,480,45,22,host.INK,true)
	var sheets:Array[Control]=[common,workshop]
	var group:=ButtonGroup.new()
	for i in sheets.size():
		var b:Button=host.button(table,["灯钟书营","工坊四塔"][i],728+i*158,237,150,36,_switch_page.bind(sheets,i),false,17)
		b.toggle_mode=true
		b.button_group=group
		b.button_pressed=i==0
	for j in 4:
		var k:=j+3
		var y:=281+j*68
		var emblem:=TowerEmblem.new()
		emblem.kind=k
		emblem.position=Vector2(240,y+3)
		emblem.size=Vector2(68,60)
		workshop.add_child(emblem)
		host.panel(workshop,228,y,817,1,Color("#c5b390"))
		host.label(workshop,Arsenal.NAMES[k],316,y+7,126,49,25,host.RED,true)
		host.label(workshop,Arsenal.FORM_NAMES[k][0]+"　"+Arsenal.FORM_HELP[k][0],441,y+2,600,31,17,host.INK)
		host.label(workshop,Arsenal.FORM_NAMES[k][1]+"　"+Arsenal.FORM_HELP[k][1],441,y+31,600,35,17,host.INK)
	var entries:=[
		["照灯","聚芯全力照一影。","双芯每束照去原来 72% 的墨，可分照距首影 55 以内的另一影。"],
		["鸣钟","长鸣传得远，缓行 3 秒。两式都能震开墨壳。","短叩射程少 25，每 1.7 秒一响，缓行 1.5 秒。"],
		["书楼","添油每 5 秒积一份油。","护送每 5 秒助 105 范围内最靠门的一队穿墨 2.5 秒。无队便添油。"],
		["守望兵营",Arsenal.FORM_HELP[7][0],Arsenal.FORM_HELP[7][1]],
	]
	for i in entries.size():
		var y:=281+i*68
		var icon:=TowerEmblem.new()
		icon.kind=7 if i==3 else i
		icon.position=Vector2(240,y+3)
		icon.size=Vector2(68,60)
		common.add_child(icon)
		host.panel(common,228,y,817,1,Color("#c5b390"))
		host.label(common,entries[i][0],316,y+7,125,49,24,host.RED,true)
		host.label(common,entries[i][1],441,y+2,601,32,17,host.INK)
		host.label(common,entries[i][2],441,y+31,601,35,17,host.INK)
	var motion:=preload("res://tower_motion_page.gd").new()
	page.add_child(motion)
	var entry:Button=host.button(table,"看塔动作",229,567,180,49,motion.open,true,21)
	motion.setup(host,table,entry)

static func _draw_foes(host,page:Control) -> Array[Button]:
	var cards:Array[Control]=[]
	var field_marks:=["裂白面具，墨衣拖尾","长耳后掠，颈系红巾","背负砚甲，四足贴地","燕形竹骨，双尾悬空",
		"朱绳束身，两折相叠","背纸卷，执长笔","双角朱面，肩覆重甲","前滴拖尾，后滴翘尾","折纸如瓦，低头藏肩","鹭形长脚，压身跨步"]
	var poses:={2:["披壳","碎壳"],4:["束结","分裂"],5:["行走","补墨"],6:["披甲","盛怒"],7:["前滴","后滴"],8:["合甲","露隙"],9:["涉水","跨步"]}
	for i in NAMES.size():
		var card:Control=host.layer(page)
		card.visible=i==0
		cards.append(card)
		var emblem:=EnemySketch.new()
		emblem.kind=i
		emblem.position=Vector2(570,375)
		card.add_child(emblem)
		host.label(card,NAMES[i],699,256,339,63,43,host.INK,true)
		var mark:Label=host.label(card,field_marks[i],701,325,338,32,20,host.RED)
		host.panel(card,700,370,334,1,Color("#c5b390"))
		host.label(card,Foes.DESCRIPTIONS[i],700,385,337,130,21,host.INK)
		if poses.has(i):
			var pose_group:=ButtonGroup.new()
			for p in 2:
				var pose:Button=host.button(card,poses[i][p],465+p*107,501,100,38,emblem.show_pose.bind(p),false,18)
				pose.toggle_mode=true
				pose.button_group=pose_group
				pose.button_pressed=p==0
				if i==4: pose.pressed.connect(mark.set_text.bind("前滴拖尾，后滴翘尾" if p==1 else field_marks[i]))
	var group:=ButtonGroup.new()
	var buttons:Array[Button]=[]
	for i in NAMES.size():
		var b:Button=host.button(page,NAMES[i],229+(i/5)*112,251+(i%5)*53,105,44,_switch_page.bind(cards,i),false,19)
		b.toggle_mode=true
		b.button_group=group
		b.button_pressed=i==0
		buttons.append(b)
	return buttons

class TowerEmblem extends Control:
	var kind:=0

	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		TowerPlate.illustration(self,Rect2(Vector2.ZERO,size),kind)

class EnemySketch extends Node2D:
	var kind:=0
	var alternative:=false
	var clock:=0.0
	var next_paint:=0.0

	func _ready() -> void:
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func show_pose(index:int) -> void:
		alternative=index==1
		clock=0.0
		next_paint=0.0
		queue_redraw()

	func _process(delta:float) -> void:
		if not is_visible_in_tree(): return
		clock+=delta
		if clock>=next_paint:
			next_paint=clock+1.0/24.0
			queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO,98,Color("#d9c7a6"),true,-1,true)
		draw_circle(Vector2.ZERO,92,Color("#e4d4b6"),true,-1,true)
		draw_arc(Vector2.ZERO,96.0,0,TAU,96,Color("#b8a47d"),1.1,true)
		var k:=4.35
		var step:=clock*(7.4 if kind==1 else 3.8)
		var foot_y:float=Foes.CENTER_HEIGHT[kind]*k
		if kind==4 and alternative:
			for i in 2:
				var center:=Vector2(-41+i*81,.0+i*8.0)
				var pair_scale:=3.85
				draw_ellipse(center+Vector2(0,Foes.CENTER_HEIGHT[Foes.DROP]*pair_scale),23,3,Color("#b5a482"),true,-1,true)
				Foes.draw_icon(self,Foes.DROP,center,pair_scale,0.0,step+i*2,1.0,false,false,0.0,Vector2.ZERO,0.0,-1.0,1-i)
			return
		draw_ellipse(Vector2(0,minf(85,foot_y)),32 if kind==3 else 43,4.1,Color("#b5a482"),true,-1,true)
		var mend:=clampf(sin(clock*3.0)*1.6+.5,0,1) if kind==5 and alternative else 0.0
		Foes.draw_icon(self,kind,Vector2.ZERO,k,0.0,step,1.0,kind in [2,6] and not alternative,kind in [6,Foes.REED_STRIDER] and alternative,mend,Vector2.ZERO,0.0,1.0 if alternative and kind==Foes.FOLD_SHELL else -1.0,1 if kind==Foes.DROP and alternative else 0)

class TideStrip extends Control:
	signal chosen(index:int)
	signal read_plate(index:int)
	var kinds:Array[int]=[]
	var lanes:Array[int]=[]
	var road_names:Array[String]=[]
	var deployed:=0
	var selected:=-1
	var font:Font
	const COLUMNS:=10
	const WIDTH:=81
	const HEIGHT:=30

	func _ready() -> void:
		focus_mode=Control.FOCUS_ALL
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		accessibility_name="来墨次序"
		accessibility_description="方向键选择墨牌，按回车翻到对应图谱"
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func choose(index:int) -> void:
		if index<0 or index>=kinds.size() or index==selected: return
		selected=index
		chosen.emit(index)
		queue_redraw()

	func cell_at(at:Vector2) -> int:
		var col:=floori(at.x/WIDTH)
		var row:=floori(at.y/HEIGHT)
		if col<0 or col>=COLUMNS or row<0: return -1
		var i:=row*COLUMNS+col
		return i if i<kinds.size() else -1

	func _gui_input(event:InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			var cell:=cell_at(event.position)
			if cell<0: return
			grab_focus()
			choose(cell)
			accept_event()
		elif event is InputEventKey and event.pressed and not kinds.is_empty():
			var index:=selected
			match event.keycode:
				KEY_LEFT: index-=1
				KEY_RIGHT: index+=1
				KEY_UP: index-=COLUMNS
				KEY_DOWN: index+=COLUMNS
				KEY_HOME: index=0
				KEY_END: index=kinds.size()-1
				KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
					if not event.echo: read_plate.emit(selected)
				_: return
			choose(clampi(index,0,kinds.size()-1))
			accept_event()

	func _draw() -> void:
		for i in kinds.size():
			var kind:=kinds[i]
			var pos:=Vector2((i%COLUMNS)*WIDTH,floori(float(i)/COLUMNS)*HEIGHT)
			var color:Color=Foes.COLORS[kind]
			if i<deployed: color=color.lerp(Color("#e0d2b2"),.56)
			if i==deployed: draw_rect(Rect2(pos+Vector2(0,1),Vector2(77,26)),Color("#dbc8a2"))
			if i==selected:
				draw_rect(Rect2(pos+Vector2(0,1),Vector2(77,26)),Color("#e3d2ac"))
				draw_rect(Rect2(pos+Vector2(0,1),Vector2(77,26)),Color("#8b5038"),false,2 if has_focus() else 1)
				color=Color("#392c32")
			draw_string(font,pos+Vector2(4,20),"%02d"%[i+1],HORIZONTAL_ALIGNMENT_LEFT,-1,13,color)
			draw_string(font,pos+Vector2(24,20),NAMES[kind],HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)
			draw_line(pos+Vector2(5,25),pos+Vector2(72,25),Roads.PIGMENTS[lanes[i]],1.7)
	
	func _get_tooltip(at:Vector2) -> String:
		var index:=cell_at(at)
		if index<0 or index>=kinds.size(): return ""
		var state:="已入图" if index<deployed else ("下一道" if index==deployed else "尚在后面")
		return "第 %d 道 · %s · %s · %s"%[index+1,NAMES[kinds[index]],road_names[lanes[index]],state]
