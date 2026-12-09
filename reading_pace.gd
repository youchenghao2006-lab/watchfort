extends Node

enum { LEISURELY, NORMAL, QUICK, WHOLE_LINE }
const NAMES:=["舒缓","常速","轻快","整句"]
const SPEEDS:=[.65,1.0,1.85]

var sample:Label
var sample_rate:=NORMAL
var next_glyph:=0.0

# Return the time remaining, measured at the normal reading speed.
static func tick(body:Label,remaining:float,delta:float,rate:int) -> float:
	var count:=body.text.length()
	if rate==WHOLE_LINE:
		body.visible_characters=count
		return 0.0
	remaining-=delta*float(SPEEDS[rate])
	while remaining<=0 and body.visible_characters<count:
		body.visible_characters+=1
		var ch:=body.text.substr(body.visible_characters-1,1)
		var following:=body.text.substr(body.visible_characters,1)
		if ch=="…" and following!="…": remaining+=.23
		elif ch in ["。","？","！"] and following!="”": remaining+=.15
		elif ch in ["，","、","；","：","”"]: remaining+=.095
		else: remaining+=.024
	return remaining

func replay(body:Label,rate:int) -> void:
	sample=body
	sample_rate=rate
	sample.visible_characters=sample.text.length() if rate==WHOLE_LINE else 1
	next_glyph=.13
	set_process(sample.visible_characters<sample.text.length())

func _process(delta:float) -> void:
	next_glyph=tick(sample,next_glyph,delta,sample_rate)
	if sample.visible_characters>=sample.text.length(): set_process(false)
