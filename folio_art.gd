extends Control
## Mounts, stitched bindings and printed action slips used throughout the ledger.

const TYPE := preload("res://fonts/LXGWWenKai-Regular.ttf")
const BRUSH := preload("res://fonts/folio_heading.tres")
const PAPER := Color("#f1e6cb")
const INK := Color("#293c3b")
const CLOTH := Color("#253d3c")
const VERMILION := Color("#963e30")
const BRASS := Color("#cab080")
const RULE := Color("#b39a74")
var kind: String
var opening:=0.0
const PAPER_ART:=preload("res://art/ledger_leaf.png")
const CLOTH_ART:=preload("res://art/dialogue_leaf.png")

class Action extends Button:
	var trace:=1.0

	func add_boat_print(max_width:int) -> void:
		# A miniature of the waiting ferry is mounted on the action that takes
		# the player onwards. It is cropped from the same hand-painted register.
		var print_crop:=AtlasTexture.new()
		print_crop.atlas=PAPER_ART
		var dims:=PAPER_ART.get_size()
		print_crop.region=Rect2(dims.x*.18,dims.y*.82,dims.x*.49,dims.y*.152)
		print_crop.filter_clip=true
		icon=print_crop
		expand_icon=true
		add_theme_constant_override("icon_max_width",max_width)
		add_theme_constant_override("h_separation",9)

	func _ready() -> void:
		mouse_entered.connect(_wet_ink)
		focus_entered.connect(_wet_ink)
		button_down.connect(_wet_ink)
		set_process(false)

	func _wet_ink() -> void:
		if disabled: return
		trace=0.0
		set_process(true)
		queue_redraw()

	func _process(delta:float) -> void:
		trace=minf(1,trace+delta*2.5)
		queue_redraw()
		if trace>=1: set_process(false)

	func _draw() -> void:
		if trace>=1 or disabled: return
		# A fresh brush stroke travels along the lower margin and dries to paper.
		var end:=9.0+(size.x-20)*ease(trace,.55)
		var start:=lerpf(7.0,end,trace*.55)
		var y:=size.y-5.0
		var warm:=Color("#efbb7b") if theme_type_variation==&"SealAction" or button_pressed else Color("#aa4d36")
		var wet:=Color(warm,(1.0-trace)*.88)
		draw_colored_polygon(PackedVector2Array([Vector2(start,y+.4),Vector2((start+end)*.5,y-1.2),
			Vector2(end,y-1.8),Vector2(end-1,y+.6),Vector2(start+1,y+1.1)]),wet)
		draw_line(Vector2(end-1,y),Vector2(end+3,y-2),wet,.85,true)

class Slip extends StyleBox:
	var ground: Color
	var edge: Color
	var incised: Color
	var marked := false
	var focus_only := false
	var stock:Texture2D

	func _draw(item: RID, rect: Rect2) -> void:
		var p:=rect.position
		var w:=rect.size.x
		var h:=rect.size.y
		var clip:=minf(7.0, h*.14)
		# The shear leaves a shallow nick in the top and bottom of the paper.
		var cut:=PackedVector2Array([p+Vector2(clip,0),p+Vector2(w*.34,.55),p+Vector2(w*.57,.15),
			p+Vector2(w-1,.35),p+Vector2(w,h-clip),p+Vector2(w-clip,h),p+Vector2(w*.28,h-.55),p+Vector2(0,h),p+Vector2(.5,clip)])
		if not focus_only:
			RenderingServer.canvas_item_add_polygon(item,cut,PackedColorArray([ground]))
			if stock!=null:
				# Print both uninked and vermilion labels onto the very same stock.
				# UVs follow the full, cut silhouette so the fibres reach its edges.
				var uvs:=PackedVector2Array()
				for point in cut:
					uvs.append(Vector2(.15,.28)+(point-p)/stock.get_size()*.80)
				var vermilion:=ground.r>ground.g*1.55
				var wash:=Color(ground.lightened(.09),.61) if vermilion else Color(1,1,1,.50)
				RenderingServer.canvas_item_add_polygon(item,cut,PackedColorArray([wash]),uvs,stock.get_rid())
		cut.append(cut[0])
		RenderingServer.canvas_item_add_polyline(item,cut,PackedColorArray([edge]),1.2,true)
		if focus_only:
			# Pale thread over the ink registration marks reads on either colour of slip.
			for corner in [PackedVector2Array([p+Vector2(3,15),p+Vector2(3,7),p+Vector2(8,3),p+Vector2(24,3)]),
				PackedVector2Array([p+Vector2(w-3,h-15),p+Vector2(w-3,h-7),p+Vector2(w-8,h-3),p+Vector2(w-24,h-3)])]:
				RenderingServer.canvas_item_add_polyline(item,corner,PackedColorArray([Color("#4b342d")]),4.0,true)
				RenderingServer.canvas_item_add_polyline(item,corner,PackedColorArray([Color("#ffdf97")]),1.9,true)
			return
		RenderingServer.canvas_item_add_line(item,p+Vector2(5,h-2),p+Vector2(w-clip-1,h-2),incised,1.0)
		if marked:
			var center:=p+Vector2(6,h*.49)
			var dash:=PackedVector2Array([center+Vector2(-1,-4.5),center+Vector2(1,-3.5),center+Vector2(1.6,1.2),
				center+Vector2(.2,4.3),center+Vector2(-.8,3.5)])
			RenderingServer.canvas_item_add_polygon(item,dash,PackedColorArray([incised]))

static func _slip(fill:Color, rim:Color, lower:Color, marked:bool=false) -> Slip:
	var sheet:=Slip.new()
	sheet.ground=fill
	sheet.edge=rim
	sheet.incised=lower
	sheet.marked=marked
	sheet.stock=PAPER_ART
	sheet.content_margin_left=8
	sheet.content_margin_right=8
	sheet.content_margin_top=2
	sheet.content_margin_bottom=2
	return sheet

static func make_theme() -> Theme:
	var theme_sheet:=Theme.new()
	theme_sheet.default_font=TYPE
	theme_sheet.default_font_size=20
	var outside:=_slip(Color.TRANSPARENT, Color("#e2ae5d"), Color.TRANSPARENT)
	outside.focus_only=true
	var selected:=_slip(Color("#74372d"),Color("#d4a16e"),Color("#f0c88d"),true)
	var faded:=_slip(Color("#cec4ab"),Color("#b2a890"),Color("#afa38a"))
	for variation:StringName in [&"FolioAction",&"SealAction"]:
		var seal:=variation==&"SealAction"
		theme_sheet.set_type_variation(variation,&"Button")
		theme_sheet.set_stylebox("normal",variation,_slip(VERMILION,Color("#bd7455"),Color("#df9f76"),true)
			if seal else _slip(Color("#efe5cc"),RULE,Color("#d6c5a4")))
		theme_sheet.set_stylebox("hover",variation,_slip(Color("#aa4e36"),Color("#d5a16b"),Color("#f0c88d"),true)
			if seal else _slip(Color("#fff0cf"),Color("#a2754f"),Color("#b9855c"),true))
		theme_sheet.set_stylebox("pressed",variation,selected)
		theme_sheet.set_stylebox("hover_pressed",variation,selected)
		theme_sheet.set_stylebox("disabled",variation,faded)
		theme_sheet.set_stylebox("focus",variation,outside)
		theme_sheet.set_color("font_color",variation,PAPER if seal else INK)
		theme_sheet.set_color("font_hover_color",variation,Color("#fff4d9") if seal else VERMILION)
		theme_sheet.set_color("font_focus_color",variation,PAPER if seal else INK)
		theme_sheet.set_color("font_pressed_color",variation,Color("#fff0d1"))
		theme_sheet.set_color("font_hover_pressed_color",variation,Color("#fff0d1"))
		theme_sheet.set_color("font_disabled_color",variation,Color("#5f645a"))
	var tooltip:=StyleBoxFlat.new()
	tooltip.bg_color=INK
	tooltip.border_color=BRASS
	tooltip.set_border_width_all(1)
	tooltip.content_margin_left=10
	tooltip.content_margin_right=10
	tooltip.content_margin_top=6
	tooltip.content_margin_bottom=6
	theme_sheet.set_stylebox("panel","TooltipPanel",tooltip)
	theme_sheet.set_font("font","TooltipLabel",TYPE)
	theme_sheet.set_color("font_color","TooltipLabel",PAPER)
	theme_sheet.set_font_size("font_size","TooltipLabel",17)
	return theme_sheet

func _process(delta:float) -> void:
	if not is_visible_in_tree(): return
	opening=minf(1.0,opening+delta*1.75)
	queue_redraw()
	if opening>=1: set_process(false)

func _illustration(texture:Texture2D, margins:Vector2) -> void:
	# Preserve the hand-painted border at its normal proportions. Only the
	# quiet middle stretches to fit a narrow caption or a tall register.
	var tex_size:=texture.get_size()
	var scale_factor:=minf(size.x/tex_size.x,size.y/tex_size.y)
	var sx:=[0.0,tex_size.x*margins.x,tex_size.x*(1-margins.x),tex_size.x]
	var sy:=[0.0,tex_size.y*margins.y,tex_size.y*(1-margins.y),tex_size.y]
	var dx:=[0.0,sx[1]*scale_factor,size.x-sx[1]*scale_factor,size.x]
	var dy:=[0.0,sy[1]*scale_factor,size.y-sy[1]*scale_factor,size.y]
	var landscape:=kind=="paper" and size.aspect()>1.25
	for row in 3:
		for col in 3:
			var target:=Rect2(dx[col],dy[row],dx[col+1]-dx[col],dy[row+1]-dy[row])
			var source:=Rect2(sx[col],sy[row],sx[col+1]-sx[col],sy[row+1]-sy[row])
			if landscape and row==2:
				source.position.y=tex_size.y*.57
				source.size.y=tex_size.y*.10
			draw_texture_rect_region(texture,target,source)
	if landscape:
		# The complete tailpiece has its own small reserve between the foot of
		# a landscape leaf and its contents. Preserve the boat's painted aspect.
		var h:=minf(51.0,size.y*.105)
		var w:=h*tex_size.x/(tex_size.y*.24)
		var left:float=(size.x-w)*.53
		var top:=size.y-h-4
		var across:=[0.0,.14,.88,1.0]
		var down:=[0.0,.20,1.0]
		for col in 3:
			for row in 2:
				var points:=PackedVector2Array()
				var uvs:=PackedVector2Array()
				var colors:=PackedColorArray()
				for corner:Vector2i in [Vector2i(col,row),Vector2i(col+1,row),Vector2i(col+1,row+1),Vector2i(col,row+1)]:
					var uv:=Vector2(across[corner.x],down[corner.y])
					points.append(Vector2(left,top)+uv*Vector2(w,h))
					uvs.append(Vector2(.03,.76)+uv*Vector2(.95,.235))
					colors.append(Color(1,1,1,0) if corner.y==0 or corner.x in [0,3] else Color.WHITE)
				draw_polygon(points,colors,uvs,texture)

func _curl() -> void:
	if opening<=.01 or opening>=.995: return
	var lift:=sin(opening*PI)*(1.0-opening)
	var cx:=2+lift*47
	var cy:=2+lift*35
	var corner:=Vector2(size.x-3,3)
	draw_colored_polygon(PackedVector2Array([corner+Vector2(-cx,1),corner+Vector2(0,cy+2),
		corner+Vector2(1,0)]),Color("#29363165"))
	draw_colored_polygon(PackedVector2Array([corner+Vector2(-cx,0),corner+Vector2(-cx*.48,cy*.58),
		corner+Vector2(0,cy),corner+Vector2(0,.5)]),Color("#e8d4af"))
	draw_line(corner+Vector2(-cx,0),corner+Vector2(0,cy),Color("#a08c69"),.85,true)

func _draw() -> void:
	var pale:=kind in ["paper","cover"]
	var cover:=kind=="cover"
	var dialogue:=kind=="dialogue"
	var area:=Rect2(Vector2.ZERO,size)
	draw_rect(Rect2(Vector2(3,4),size),Color("#15252454"))
	draw_rect(area,PAPER if pale else CLOTH)
	if pale:
		_illustration(PAPER_ART,Vector2(.18,.22))
	else:
		_illustration(CLOTH_ART,Vector2(.22,.17))
	var fibre:=Color("#775d3920") if pale else Color("#d9c59815")
	var strands:=PackedVector2Array()
	var n:=int(size.x*size.y/1000)
	for i in n:
		var x:=fposmod(i*168.79+23,size.x-10)+5
		var y:=fposmod(i*107.23+sin(i*19.3)*18,size.y-10)+5
		strands.append(Vector2(x,y))
		strands.append(Vector2(minf(size.x-4,x+2+fmod(i*3.6,8)),y+sin(i*1.91)*.7))
	if not strands.is_empty(): draw_multiline(strands,fibre,.7)
	var rim:=Color("#bb9f74") if pale else Color("#a7926a")
	if cover:
		draw_rect(Rect2(0,0,29,size.y),CLOTH)
		for x in [25,29,34]: draw_line(Vector2(x,0),Vector2(x,size.y),rim,1)
		for y in [74,size.y*.36,size.y*.64,size.y-74]:
			draw_circle(Vector2(19,y),2.3,Color("#141f20"),true,-1,true)
			draw_line(Vector2(0,y-4),Vector2(19,y),BRASS,1.55,true)
			draw_line(Vector2(0,y+2),Vector2(19,y),Color("#967e58"),1.1,true)
		draw_line(Vector2(size.x-6,0),Vector2(size.x-6,size.y),rim)
		draw_line(Vector2(size.x-3,0),Vector2(size.x-3,size.y),Color("#d8c6a3"))
		_curl()
		return
	draw_rect(area.grow(-3),rim,false,.8)
	if dialogue:
		# A transparent ink wash at the edge keeps reed heads and lettering apart.
		draw_polygon(PackedVector2Array([Vector2(23,17),Vector2(171,17),Vector2(171,size.y-14),Vector2(23,size.y-14)]),
			PackedColorArray([Color("#10252645"),Color("#10252600"),Color("#10252600"),Color("#10252660")]))
		draw_line(Vector2(16,17),Vector2(16,size.y-17),Color("#ac5c43"),2.5)
		draw_line(Vector2(20,17),Vector2(20,size.y-17),Color("#be9c70"),.8)
	else:
		draw_rect(area.grow(-7),Color(rim,.63),false,.7)
		if size.x>=700: # Visible pairs of holes at the gutter of the larger leaves.
			for y in [size.y*.27,size.y*.73]:
				draw_circle(Vector2(10,y),1.6,rim)
				draw_line(Vector2(0,y-3),Vector2(10,y),rim,1.2)
	_curl()
