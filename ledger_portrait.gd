extends Control

const FACES:=preload("res://art/ledger_faces.png")
const GUILDS:=preload("res://art/faction_guilds.png")
const WENXI:=preload("res://art/contract/answer_still.webp")
const PAPER:=preload("res://art/ledger_leaf.png")
const ROLES:={"陶婆婆":0,"小杏":0,"阿砚":1,"冬生":2,"学徒冬生":2,"船娘阿缨":3,"季师傅":4,"补书人季师傅":4,"灯匠阿棠":5,"读卷人":6,"闻溪":7}
# Windows on individual paintings, chosen around the eyes and shoulders.
const CROPS:={0:Rect2(42,68,424,531),1:Rect2(559,22,433,539),2:Rect2(1050,74,431,541),
	3:Rect2(116,47,311,382),4:Rect2(568,75,345,420),5:Rect2(1060,60,355,437),7:Rect2(1060,18,470,548)}
const INK:=Color("#42423c")
const GOLD:=Color("#b28b56")
var identity:=-1
var previous:=-1
var progress:=1.0

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_process(false)

func present(speaker_name:String) -> void:
	var next_id:int=ROLES.get(speaker_name,-1)
	visible=next_id>=0
	if next_id==identity: return
	previous=identity
	identity=next_id
	progress=0.0 if previous>=0 and identity>=0 else 1.0
	set_process(progress<1.0)
	queue_redraw()

func _process(delta:float) -> void:
	progress=minf(progress+delta/.28,1.0)
	if progress>=1.0:
		previous=-1
		set_process(false)
	queue_redraw()

func _draw() -> void:
	if identity<0: return
	var scale_factor:=size/Vector2(60,70)
	draw_set_transform(Vector2.ZERO,0,scale_factor)
	draw_rect(Rect2(1.8,2.2,57,66),Color("#17201b9c"))
	draw_texture_rect_region(PAPER,Rect2(0,0,57,66),Rect2(30,123,295,373))
	var arriving:=smoothstep(0,1,progress)
	if previous>=0: _impression(previous,1.0)
	_impression(identity,arriving)
	draw_line(Vector2(4,1.2),Vector2(17.4,1.2),Color("#945440"),1.1,false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _impression(who:int,opacity:float) -> void:
	if who in CROPS:
		var sheet:Texture2D=FACES if who<3 else GUILDS
		if who==7: sheet=WENXI
		draw_texture_rect_region(sheet,Rect2(2,2,53,62),CROPS[who],Color(1,1,1,opacity))
		return
	# The narrator's mark is printed on a snippet of the same unsized paper.
	draw_texture_rect_region(PAPER,Rect2(2,2,53,62),Rect2(170,385,318,410),Color(1,1,1,opacity))
	var slate:=Color(INK,opacity)
	var rim:=Color("#697064",opacity)
	var oil:=Color("#272f31",opacity)
	var flank:=PackedVector2Array([Vector2(8,43),Vector2(12,38),Vector2(33,34),
		Vector2(42,36),Vector2(44,45),Vector2(41,51),Vector2(21,57),Vector2(12,55)])
	draw_colored_polygon(flank,Color("#6a604c",opacity*.42))
	draw_colored_polygon(Transform2D(0,Vector2(0,-2))*flank,slate)
	draw_ellipse(Vector2(25,42),14.0,6.8,rim,true,-1,false)
	draw_ellipse(Vector2(25,42.5),11,4.9,oil,true,-1,false)
	draw_arc(Vector2(24,41),5.8,.1,1.48,9,Color("#9d9d86",opacity*.6),.85,false)
	# Bamboo handle, binding, dry bristle, and the inked point form one tool.
	var brush:=PackedVector2Array([Vector2(21,38),Vector2(42,10),Vector2(46,7),
		Vector2(47,9),Vector2(46,12),Vector2(24,40)])
	draw_colored_polygon(brush,Color("#9c7547",opacity))
	draw_line(Vector2(26,34),Vector2(43,12),Color("#dec397",opacity),1.1,false)
	draw_line(Vector2(23,32.7),Vector2(27.1,35.6),slate,1.6,false)
	draw_line(Vector2(21.7,34.6),Vector2(25.7,37.4),Color(GOLD,opacity),1.2,false)
	var tuft:=PackedVector2Array([Vector2(21.7,35),Vector2(25.5,38),
		Vector2(23.3,42.0),Vector2(18,46),Vector2(15.8,48.5),Vector2(17.5,41.6)])
	draw_colored_polygon(tuft,Color("#bba685",opacity))
	draw_colored_polygon(PackedVector2Array([Vector2(17.5,41.7),Vector2(21.5,42.4),
		Vector2(19.1,44.7),Vector2(15.5,48.9)]),oil)
	draw_colored_polygon(PackedVector2Array([Vector2(43,51),Vector2(54,50),Vector2(54,61)]),Color("#d5b88b",opacity))
	draw_line(Vector2(43,51),Vector2(54,61),Color(GOLD,opacity),1,false)
