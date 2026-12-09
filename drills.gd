extends RefCounted

const MARKS := {
	"shoe_lane": preload("res://art/shoe_lane/shoe_bench.webp"),
	"dike_post": preload("res://art/field/ward_guard.png"),
	"reed_mail": preload("res://art/field/escort_pennon.png"),
	"rush": preload("res://art/field/skiff.png"),
	"siege": preload("res://art/field/fort.png"),
}

const DATA := {
	"shoe_lane":{"name":"凳前留一步","wave":1,"oil":16,"faction":"scribes","route":"homes","formation":"同埠双桥 · 六户街坊","goal":"守住堡门，替阿满的妹妹在鞋凳旁留几步平路。","tip":"出埠后两条路各走三户。第二户阿满背着妹妹走北桥，鞋凳就在过桥前。","live":"六户人家走两座桥。北桥口有张小凳，阿禾在等第二面黄幡。"},
	"lesson":{"name":"埠头学布防","wave":0,"oil":9,"faction":"ferry","goal":"按图试摆钟灯阵，守住堡门，把队伍平安送到。","tip":"从一盏照灯开始，随着队伍的路线选址。"},
	"rush":{"name":"双港抢渡","wave":1,"oil":17,"faction":"ferry","formation":"双入口 · 二十四道墨","goal":"守住堡门，并让六户人家中至少四户抵达。","tip":"两港同时来墨。可以分兵照两条路，也可以在两路汇流处设防。"},
	"siege":{"name":"三路围城","wave":2,"oil":23,"faction":"builders","formation":"三路 · 三十道墨","goal":"守过三十道来墨及其分出的墨滴，城防至少留一点。","tip":"今夜没有护送队。留意纸鸢和缮墨客，末尾的墨魁失去半数墨量后会加快脚步。"},
	"dike_post":{"name":"石塘守隘","wave":1,"oil":17,"faction":"builders","formation":"石塘双路 · 兵营初试","goal":"用兵营拦住一次地面墨影，守住堡门并迎回至少四户。","tip":"六号台建兵营，七号台点照灯，八号台架潮鼓。桥弯有营兵贴身，灯能从甲缝里照进去。","live":"石塘守隘　／　先看卫兵迎住哪只折甲墨，再守住过桥后通往堡门的下半段路。"},
	"reed_mail":{"name":"芦汊送函","wave":2,"oil":23,"faction":"scribes","route":"books","formation":"芦汊三路 · 护函混战","goal":"守住堡门，将三箱渡信中的至少两箱送到。","tip":"信箱走第二路过上桥。五号台守芦弯，七号台补飞梭照纸鸢。长脚墨跨步时，拦住或鸣钟都能叫它慢下来。","live":"芦汊送函　／　盯着第二路的信箱。地面列队时用营兵拦住，飞过队头的纸鸢交给灯和飞梭。"},
}

static func choices(host,return_to:String="") -> void:
	host.open_overlay("城图推演",false)
	var sheet: Control = host.overlay
	host.panel(sheet,0,0,1280,720,Color("#122322c9"))
	var binding := TextureRect.new()
	binding.name = "DrillFolio"
	binding.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	binding.stretch_mode = TextureRect.STRETCH_SCALE
	binding.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	binding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(binding)
	binding.position = Vector2(184,70)
	binding.size = Vector2(911,580)
	binding.texture = preload("res://art/ui/drill_folio.webp")
	host.label(sheet,"城图推演",228,96,337,67,42,host.INK,true)
	host.label(sheet,"移到关名看行路，点选或按回车入关。",592,111,437,42,19,host.MUTED)
	host.panel(sheet,228,183,340,229,host.INK)
	var atlas := preload("res://drill_atlas.gd").new()
	atlas.name = "DrillAtlas"
	atlas.position = Vector2(230,185)
	atlas.size = Vector2(336,225)
	sheet.add_child(atlas)
	var title: Label = host.label(sheet,"",229,421,342,54,33,host.INK,true)
	var legend: Label = host.label(sheet,"",230,473,338,31,18,host.RED)
	var goal: Label = host.label(sheet,"",230,505,338,49,19,host.INK)
	goal.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var entries: Array[Button] = []
	var rule := StyleBoxFlat.new()
	rule.bg_color = Color.TRANSPARENT
	rule.border_width_bottom = 1
	rule.border_color = Color("#997e5659")
	rule.content_margin_left = 9
	rule.content_margin_right = 9
	var cloth := StyleBoxTexture.new()
	var indigo := AtlasTexture.new()
	indigo.atlas = preload("res://art/dialogue_leaf.png")
	var cloth_size := indigo.atlas.get_size()
	indigo.region = Rect2(cloth_size * Vector2(.28,.36),cloth_size * Vector2(.40,.27))
	indigo.filter_clip = true
	cloth.texture = indigo
	cloth.content_margin_left = 9
	cloth.content_margin_right = 9
	var preview := func(id: String, road: String, current: Button) -> void:
		var spec: Dictionary = DATA[id]
		atlas.show_drill(id,spec.wave,road)
		for tab in entries:
			tab.set_pressed_no_signal(tab==current)
			var formation := tab.get_node_or_null("Formation") as Label
			if formation:
				formation.add_theme_color_override("font_color",Color("#ebd5a6") if tab==current else host.MUTED)
		title.text = spec.name
		legend.text = "墨影来路" if id=="siege" else ("黄幡护书" if road=="books" else "黄幡迎人")
		legend.text += "　·　起手 %d 油" % int(spec.oil)
		goal.text = spec.goal if id!="lesson" else ("跟阿缨布防，护送书箱走过北桥。" if road=="books" else "跟阿缨布防，迎街坊走过南桥。")
	var homes: Button = host.button(sheet,"迎人学布防",592,177,215,47,host.start_drill.bind("lesson","homes"),false,21)
	var books: Button = host.button(sheet,"护书学布防",823,177,219,47,host.start_drill.bind("lesson","books"),false,21)
	homes.name="Drill_lesson_homes"
	books.name="Drill_lesson_books"
	for entry in [[homes,"homes"],[books,"books"]]:
		entries.append(entry[0])
		entry[0].focus_entered.connect(preview.bind("lesson",entry[1],entry[0]))
		entry[0].mouse_entered.connect(entry[0].grab_focus)
	var i:=0
	for id:String in ["shoe_lane","dike_post","reed_mail","rush","siege"]:
		var spec:Dictionary=DATA[id]
		var y:=240+i*62
		var go:Callable=host.open_departure.bind(id,false) if id in ["dike_post","reed_mail"] else host.start_drill.bind(id)
		var entry: Button = host.button(sheet,"进入"+spec.name,592,y,450,50,go,false,22)
		entry.name="Drill_"+id
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.icon = MARKS[id]
		entry.expand_icon = true
		entry.add_theme_constant_override("icon_max_width",49)
		entry.add_theme_constant_override("h_separation",11)
		entry.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		entry.add_theme_stylebox_override("normal",rule)
		entry.add_theme_stylebox_override("hover",rule)
		var details: Label = host.label(entry,spec.formation,205,2,232,45,17,host.MUTED)
		details.name = "Formation"
		details.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		entries.append(entry)
		entry.focus_entered.connect(preview.bind(id,spec.get("route","homes"),entry))
		entry.mouse_entered.connect(entry.grab_focus)
		i+=1
	for tab in entries:
		tab.toggle_mode = true
		for state in ["pressed","hover_pressed"]:
			tab.add_theme_stylebox_override(state,cloth)
		tab.add_theme_color_override("font_pressed_color",Color("#ffefce"))
		tab.add_theme_color_override("font_hover_pressed_color",Color("#ffefce"))
	preview.call("lesson","homes",homes)
	homes.grab_focus()
	host.button(host.overlay,"回到书案",230,567,178,51,host.close_overlay)
	host.label(host.overlay,"护书实录 · 含末更下落",592,569,222,44,17,host.MUTED)
	var borrowed:Button=host.button(host.overlay,"借阅末更行路图",815,567,227,51,host.open_gate_roll,false,20)
	borrowed.name="BorrowGateTrail"
	if not return_to.is_empty():
		var tab:=sheet.get_node_or_null("Drill_"+return_to) as Button
		if tab: tab.grab_focus()
