extends RefCounted

const INK := Color("#231e32")
const PAPER := Color("#f3e8e1")
const RED := Color("#794657")
const GOLD := Color("#8e7991")
const JADE := Color("#48505f")
const MINT := Color("#b9c3c6")
const DEEP_GREEN := Color("#302c40")
const OXBLOOD := Color("#603344")
const EMBER := Color("#df837c")


static func draw_figure(canvas: CanvasItem, kind: int, phase: float, armored: bool, enraged: bool, mending: float) -> void:
	match kind:
		3: _kite(canvas, phase)
		5: _mender(canvas, phase, clampf(mending, 0.0, 1.0))
		6: _guardian(canvas, phase, armored, enraged)


static func _paper_cut(canvas: CanvasItem, origin: Vector2, vertices: PackedVector2Array, color: Color, edge: float = 0.0) -> void:
	var points := Transform2D(0.0, origin) * vertices
	canvas.draw_colored_polygon(points, color)
	if edge > 0.0:
		points.append(points[0])
		canvas.draw_polyline(points, INK, edge*.85, true)


static func _stroke(canvas: CanvasItem, origin: Vector2, vertices: PackedVector2Array, color: Color, width: float) -> void:
	canvas.draw_polyline(Transform2D(0.0, origin) * vertices, color, width, true)


static func _kite(canvas: CanvasItem, phase: float) -> void:
	var flap := sin(phase)
	var origin := Vector2(0, -20 + 1.4 * sin(phase + 0.7))
	var tail := 1.6 * sin(phase - 0.6)
	# The two free silk tails hang below the articulated bamboo frame.
	_stroke(canvas, origin, [Vector2(-4, 0), Vector2(-9, 4), Vector2(-9 + tail, 7), Vector2(-15 + tail, 9)], INK, 1.5)
	_paper_cut(canvas, origin, [Vector2(-14 + tail, 8), Vector2(-16 + tail, 7), Vector2(-16 + tail, 12), Vector2(-12 + tail, 10)], RED)
	_stroke(canvas, origin, [Vector2(-4, 0), Vector2(-5, 4), Vector2(-4 - tail, 7), Vector2(-7 - tail, 10)], GOLD, 1.6)
	_paper_cut(canvas, origin, [Vector2(-7 - tail, 9), Vector2(-9 - tail, 10), Vector2(-8 - tail, 14), Vector2(-5 - tail, 11)], PAPER, 0.7)
	var near_tip := Vector2(-9, -12 + flap * 2.8)
	var far_tip := Vector2(10, -10 - flap * 1.8)
	# Two swept wings with separate folds and a black-capped swallow head.
	_paper_cut(canvas, origin, [Vector2(-7, 1), far_tip, Vector2(14, -11 - flap), Vector2(11, -3), Vector2(5, 2)], GOLD, 1.1)
	_paper_cut(canvas, origin, [Vector2(0, -1), far_tip, Vector2(8, -3)], PAPER)
	_paper_cut(canvas, origin, [near_tip, Vector2(-3, -9 + flap), Vector2(4, -3), Vector2(7, 0), Vector2(1, 2), Vector2(-8, 0), Vector2(-14, 2), Vector2(-11, -5)], RED, 1.3)
	_paper_cut(canvas, origin, [near_tip + Vector2(1, 2), Vector2(-3, -7 + flap), Vector2(2, -2), Vector2(-6, -3)], PAPER)
	_paper_cut(canvas, origin, [Vector2(-11, -3), Vector2(-7, -1), Vector2(-12, 0)], GOLD)
	_stroke(canvas, origin, [near_tip + Vector2(1, 1), Vector2(-5, -3), Vector2(3, 0)], INK, 0.85)
	_stroke(canvas, origin, [Vector2(-6.2, -7 + flap), Vector2(-5.3, -5.2), Vector2(-3.4, -4.2)], RED, 0.7)
	_stroke(canvas, origin, [Vector2(10.9, -8.6 - flap), Vector2(9.3, -5.4)], RED, 0.9)
	_paper_cut(canvas, origin, [Vector2(-7, 1), Vector2(2, -3), Vector2(6, -6), Vector2(9, -6), Vector2(11, -4), Vector2(15, -4), Vector2(10, -1), Vector2(6, 2), Vector2(1, 3)], INK, 0.7)
	_paper_cut(canvas, origin, [Vector2(-3, 1), Vector2(5, -1), Vector2(8, -2), Vector2(6, 1), Vector2(1, 2)], PAPER)
	_paper_cut(canvas, origin, [Vector2(7.2, -4.2), Vector2(8.4, -5.1), Vector2(10, -4.25), Vector2(8.75, -3.1)], PAPER)
	canvas.draw_circle(origin + Vector2(8.8, -4.2), 0.5, INK)


static func _mender(canvas: CanvasItem, phase: float, mending: float) -> void:
	var step := sin(phase)
	var body := Vector2(0, -1.2 * absf(step))
	_stroke(canvas, Vector2.ZERO, [Vector2(-3, -6), Vector2(-4 - step * 2, -2), Vector2(-2 - step * 2, -1)], INK, 2.8)
	_stroke(canvas, Vector2.ZERO, [Vector2(2, -7), Vector2(3 + step * 2, -1.5), Vector2(6 + step * 2, -1.5)], INK, 2.8)
	# A bolt of wound paper sits across the satchel; the ribs stay visible behind the cape.
	_paper_cut(canvas, body, [Vector2(-12, -19), Vector2(-8, -21), Vector2(-3, -16), Vector2(-6, -11), Vector2(-10, -13)], GOLD, 1.25)
	_stroke(canvas, body, [Vector2(-11, -17), Vector2(-7, -13)], PAPER, 1.1)
	_stroke(canvas, body, [Vector2(-9, -19), Vector2(-5, -15)], PAPER, 1.1)
	_paper_cut(canvas, body, [Vector2(-3, -17), Vector2(2, -18), Vector2(7, -14), Vector2(4, -9), Vector2(6, -4), Vector2(2, -3), Vector2(-2, -4), Vector2(-9, -3 + step * 0.8), Vector2(-7, -8), Vector2(-6, -13)], JADE, 1.35)
	_paper_cut(canvas, body, [Vector2(-4, -14), Vector2(-2, -13), Vector2(-2, -6), Vector2(-7, -4)], DEEP_GREEN)
	_stroke(canvas, body, [Vector2(0, -15), Vector2(-1, -11), Vector2(2, -6)], MINT, 1.25)
	_paper_cut(canvas, body, [Vector2(-4, -21), Vector2(4, -22), Vector2(5.2, -20), Vector2(6.5, -18.5), Vector2(5.5, -18), Vector2(5.4, -16.5), Vector2(3, -14.8), Vector2(0, -15), Vector2(-3, -18)], PAPER, 0.85)
	_stroke(canvas, body, [Vector2(1.6, -19.5), Vector2(4.2, -19.9)], INK, 0.95)
	_stroke(canvas, body, [Vector2(0.7, -18), Vector2(2, -17.5)], RED, 0.75)
	_paper_cut(canvas, body, [Vector2(0.5, -16.4), Vector2(2.7, -15.8), Vector2(4.9, -16.7), Vector2(3.3, -13.9), Vector2(1.2, -13.3)], Color("#cfbd91"))
	_paper_cut(canvas, body, [Vector2(-9, -20), Vector2(-5, -23), Vector2(-1, -27), Vector2(2, -27), Vector2(4, -24), Vector2(8, -22), Vector2(7, -21), Vector2(0, -21), Vector2(-7, -19)], DEEP_GREEN, 1.2)
	_stroke(canvas, body, [Vector2(-6, -21), Vector2(0, -23), Vector2(6, -22)], MINT, 1.15)
	_paper_cut(canvas, body, [Vector2(-3, -17), Vector2(0, -16), Vector2(3, -16), Vector2(1, -13), Vector2(-2, -14), Vector2(-5, -10), Vector2(-5, -13)], RED)
	# The writing hand lifts the brush during the healing pulse.
	var lift := mending * 4.0
	var hand := Vector2(7.2, -12 - lift + 0.5 * step)
	var tip := hand + Vector2(3 + lift * 0.65, -10)
	_paper_cut(canvas, body, [Vector2(2, -16), Vector2(5, -15), hand + Vector2(0.5, -1), hand + Vector2(-1, 2.5), Vector2(3, -10), Vector2(0, -13)], DEEP_GREEN, 1.0)
	_stroke(canvas, body, [hand + Vector2(-2, 7), tip], INK, 2.1)
	_stroke(canvas, body, [hand, tip], GOLD, 1.0)
	_paper_cut(canvas, body, [tip + Vector2(-1.6, 0), tip + Vector2(-1.4, -2.1), tip + Vector2(0.6, -4), tip + Vector2(3.5, -5.9), tip + Vector2(2.1, -1.3), tip + Vector2(0.7, 0.8)], MINT if mending > 0.15 else PAPER, 0.75)
	_paper_cut(canvas, body, [tip + Vector2(0.2, -3.7), tip + Vector2(1.6, -4.5), tip + Vector2(3.5, -5.9), tip + Vector2(2.6, -3), tip + Vector2(1.0, -2.3)], DEEP_GREEN)
	_stroke(canvas, body, [tip + Vector2(-1.3, 0.7), tip + Vector2(0.8, 1.3)], RED, 0.95)
	_paper_cut(canvas, body, [hand + Vector2(-1.6, -0.3), hand + Vector2(0.2, -1.3), hand + Vector2(1.7, -0.5), hand + Vector2(1, 1.2), hand + Vector2(-1.0, 1.5)], PAPER, 0.6)
	if mending > 0.05:
		var glint := body + tip + Vector2(2.7, -5.8)
		var shine := Color(MINT, mending)
		canvas.draw_line(glint - Vector2(2.8, 0), glint + Vector2(2.8, 0), shine, 1.0, true)
		canvas.draw_line(glint - Vector2(0, 2.8), glint + Vector2(0, 2.8), shine, 1.0, true)


static func _guardian(canvas: CanvasItem, phase: float, armored: bool, enraged: bool) -> void:
	var gait := sin(phase)
	var body := Vector2(0, -absf(gait) * 1.1)
	var mask_color := RED if not enraged else Color("#d9553c")
	var cheek := OXBLOOD if not enraged else Color("#913d37")
	_stroke(canvas, Vector2.ZERO, [Vector2(-6, -8), Vector2(-8 - gait * 2, -2), Vector2(-4 - gait * 2, -1.5)], INK, 3.6)
	_stroke(canvas, Vector2.ZERO, [Vector2(4, -7), Vector2(6 + gait * 2, -1.7), Vector2(10 + gait * 2, -1.5)], INK, 3.6)
	_paper_cut(canvas, body, [Vector2(-11, -20), Vector2(7, -20), Vector2(10, -12), Vector2(13, -6), Vector2(6, -5), Vector2(3, -3), Vector2(-1, -5), Vector2(-8, -4), Vector2(-14, -7), Vector2(-12, -12)], cheek, 1.6)
	_paper_cut(canvas, body, [Vector2(-4, -15), Vector2(4, -16), Vector2(6, -8), Vector2(1, -5), Vector2(-4, -8)], INK)
	_stroke(canvas, body, [Vector2(-5, -12), Vector2(0, -10), Vector2(6, -13)], GOLD, 1.35)
	_stroke(canvas, body, [Vector2(-10, -11), Vector2(-11, -8), Vector2(-7.2, -8.7)], RED, 1.05)
	_stroke(canvas, body, [Vector2(8, -11.5), Vector2(9.2, -8.3), Vector2(6.7, -8.7)], RED, 1.05)
	_paper_cut(canvas, body, [Vector2(-1.6, -9.5), Vector2(0.5, -10.5), Vector2(2.2, -9.3), Vector2(0.5, -7.3)], GOLD)
	# Broad stepped shoulder plates disappear when the outer shell is broken.
	if armored:
		for side: int in [-1, 1]:
			_paper_cut(canvas, body, [Vector2(7 * side, -21), Vector2(13 * side, -21), Vector2(16 * side, -17), Vector2(16 * side, -13), Vector2(11 * side, -14), Vector2(8 * side, -17)], GOLD, 1.1)
			_stroke(canvas, body, [Vector2(10 * side, -19), Vector2(13 * side, -18), Vector2(15 * side, -16)], PAPER, 1.0)
	else:
		for side: int in [-1, 1]:
			_paper_cut(canvas, body, [Vector2(7 * side, -20), Vector2(12 * side, -20), Vector2(15 * side, -15), Vector2(12 * side, -16), Vector2(13 * side, -11), Vector2(8 * side, -14)], cheek, 1.0)
	# Swept ox horns and interrupted ink brows make the mask legible at token size.
	for side: int in [-1, 1]:
		var flare := 1.5 if enraged else 0.0
		_paper_cut(canvas, body, [Vector2(7 * side, -25), Vector2(11 * side, -28), Vector2((14 + flare) * side, -33), Vector2((15 + flare) * side, -34), Vector2((15.2 + flare) * side, -29), Vector2((14 + flare) * side, -25), Vector2(10 * side, -21)], GOLD, 1.1)
		_stroke(canvas, body, [Vector2((14.5 + flare) * side, -32), Vector2((13.2 + flare) * side, -28.5)], PAPER, 1.05)
	_paper_cut(canvas, body, [Vector2(-11, -25), Vector2(-7, -29), Vector2(-2, -28), Vector2(1, -30), Vector2(6, -28.5), Vector2(11, -26), Vector2(12, -20), Vector2(9, -16), Vector2(4, -13), Vector2(0, -12), Vector2(-5, -14), Vector2(-10, -17), Vector2(-12, -21)], mask_color, 1.55)
	_paper_cut(canvas, body, [Vector2(-8, -27), Vector2(-3, -26), Vector2(0, -24), Vector2(2, -26), Vector2(8, -27), Vector2(4, -23), Vector2(1, -21), Vector2(-2, -22)], INK)
	_paper_cut(canvas, body, [Vector2(-10, -23), Vector2(-7, -24), Vector2(-2, -21), Vector2(-3, -19), Vector2(-7, -19)], PAPER)
	_paper_cut(canvas, body, [Vector2(2, -21), Vector2(9, -24), Vector2(10, -23), Vector2(7, -20), Vector2(3, -19)], PAPER)
	for eye: Vector2 in [Vector2(-4.6, -20.8), Vector2(6.4, -21.1)]:
		canvas.draw_circle(body + eye, 1.05, INK)
		if enraged: canvas.draw_circle(body + eye, 0.64, EMBER)
	_paper_cut(canvas, body, [Vector2(-1.1, -26.4), Vector2(0.6, -28.5), Vector2(2.3, -27.2), Vector2(0.5, -25.4)], GOLD)
	_stroke(canvas, body, [Vector2(-10, -20.9), Vector2(-9.0, -18.8), Vector2(-7, -18)], EMBER, 0.8)
	_stroke(canvas, body, [Vector2(10.3, -21.1), Vector2(9.4, -19.2), Vector2(8, -18.5)], EMBER, 0.8)
	_paper_cut(canvas, body, [Vector2(-8, -18.5), Vector2(-4, -17), Vector2(0, -18), Vector2(4, -17), Vector2(9, -19), Vector2(6, -15), Vector2(0, -13), Vector2(-5, -15)], INK)
	_paper_cut(canvas, body, [Vector2(-6, -18), Vector2(-3, -17), Vector2(-4, -14.8)], PAPER)
	_paper_cut(canvas, body, [Vector2(4, -17), Vector2(7, -18), Vector2(5.5, -14.7)], PAPER)
	_paper_cut(canvas, body, [Vector2(-1, -20), Vector2(1, -22), Vector2(3, -19), Vector2(1, -18)], GOLD)
	if enraged:
		# A lit fissure runs from brow into cheek and two streamers kick outward.
		_stroke(canvas, body, [Vector2(-2, -28), Vector2(-3, -25), Vector2(-1, -24), Vector2(-2.5, -21), Vector2(-0.5, -19)], EMBER, 1.45)
		for side: int in [-1, 1]:
			_paper_cut(canvas, body, [Vector2(10 * side, -14), Vector2(15 * side, -12), Vector2((17 + gait) * side, -14), Vector2(14 * side, -8), Vector2(11 * side, -10)], RED, 0.7)
