extends Control

const Roads = preload("res://route_network.gd")
const Field = preload("res://defense.gd")
const Convoy = preload("res://convoy_art.gd")
const Foes = preload("res://foes.gd")

var roads := Roads.new()
var selected_id := ""
var selected_road := ""
var lanes: Array[int] = []
var clock := 0.0
var marks := Node2D.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(marks)
	marks.draw.connect(_draw_travel)
	resized.connect(_fit_map)
	_fit_map()

func show_drill(id: String, wave: int, road: String) -> void:
	if selected_id == id and selected_road == road: return
	selected_id = id
	selected_road = road
	roads.setup(wave, -1, id)
	lanes.clear()
	if id == "siege" or id == "shoe_lane":
		for lane in roads.approach_count: lanes.append(lane)
	else:
		lanes.append(1 if road == "books" else 0)
	clock = 0.0
	queue_redraw()
	marks.queue_redraw()

func _fit_map() -> void:
	var ratio := size / Field.FIELD.size
	marks.position = -Field.FIELD.position * ratio
	marks.scale = ratio
	queue_redraw()

func _draw() -> void:
	if selected_id.is_empty(): return
	draw_set_transform(marks.position, 0.0, marks.scale)
	draw_texture_rect(Field.RIVER_ART, Field.FIELD, false)
	if selected_id == "shoe_lane":
		var house_size := Vector2(104,104.0 * Field.SHOE_WORKSHOP.get_height() / Field.SHOE_WORKSHOP.get_width())
		draw_texture_rect(Field.SHOE_WORKSHOP, Rect2(Vector2(49,402-house_size.y), house_size), false)
	roads.paint(self)
	draw_texture_rect(Field.FORT_ART, Field.FORT_RECT, false)
	for lane in lanes:
		var points: PackedVector2Array = roads.paths[lane]
		draw_polyline(points, Color("#503d35"), 6.5, true)
		draw_polyline(points, Color("#edc67f") if selected_id != "siege" else Color("#c5add4"), 3.0, true)
	if selected_id == "shoe_lane":
		draw_texture_rect(preload("res://art/shoe_lane/shoe_bench.webp"), Rect2(129,405,52,28), false)

func _process(delta: float) -> void:
	if selected_id.is_empty(): return
	clock += delta
	marks.queue_redraw()

func _draw_travel() -> void:
	for lane in lanes:
		var length: float = roads.distances[lane][-1]
		var distance := fposmod(clock * 45.0 + length * (.14 + .18 * lane), length)
		var foot: Vector2 = roads.at(distance, lane)
		if selected_id == "siege":
			Foes.draw_icon(marks, 0, foot, .95)
		else:
			marks.draw_line(foot, foot + Vector2(0,-34), Color("#483c32"), 3.0, true)
			Convoy.pennon(marks, foot + Vector2(0,-34), Vector2(44,39), clock + lane)
