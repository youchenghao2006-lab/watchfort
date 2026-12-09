extends Control
## Small objects on the field ledger. Quantities and resource rules belong to the field.
const DURATION:=.56
const OIL=preload("res://art/ui/watch_oil_dish.webp")
const GATE=preload("res://art/ui/watch_gate.webp")
const FLAME=preload("res://art/towers/lamp_flame.png")
const FRAME:=Vector2(44,35)
const DISH:=Rect2(1.2,11.8,40.5,21.2)
const DOOR:=Rect2(1.0,5.6,42.0,26.0)
var resource_kind:=""
var amount:=0
var capacity:=0
var direction:=0
var elapsed:=DURATION
var starting_amount:=0.0

func _init() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)

func _ready() -> void:
	set_process(direction!=0)

func present(kind:String,value:int,maximum:int,change:int,animate:bool) -> void:
	value=maxi(0,value)
	maximum=maxi(0,maximum)
	var same:=resource_kind==kind
	if same and value==amount and maximum==capacity: return
	var previous:=visible_amount()
	var old_amount:=amount
	amount=value
	capacity=maximum
	resource_kind=kind
	direction=signi(amount-old_amount) if same and animate and change!=0 else 0
	starting_amount=previous if direction!=0 else float(amount)
	elapsed=0.0 if direction!=0 else DURATION
	set_process(direction!=0)
	queue_redraw()

func visible_amount() -> float:
	return lerpf(starting_amount,float(amount),smoothstep(0.0,DURATION,elapsed))

func _process(delta:float) -> void:
	elapsed=minf(DURATION,elapsed+delta)
	if elapsed>=DURATION:
		direction=0
		set_process(false)
	queue_redraw()

func _draw() -> void:
	var scale_factor:=minf(size.x/FRAME.x,size.y/FRAME.y)
	if scale_factor<=0: return
	draw_set_transform((size-FRAME*scale_factor)*.5,0,Vector2.ONE*scale_factor)
	var fraction:=elapsed/DURATION
	if resource_kind=="oil": _draw_lamp(fraction)
	elif resource_kind=="wall": _draw_gate(fraction)

func _draw_lamp(t:float) -> void:
	draw_texture_rect(OIL,DISH,false)
	var oil:=visible_amount()
	var fill:=clampf(oil/float(capacity if capacity>0 else 10),0.0,1.0)
	var sway:=sin(PI*t) if direction!=0 else 0.0
	if oil>.015:
		var pool:=Vector2(18.5,21.4-1.7*fill)
		var width:=6.0+9.5*fill
		var depth:=.8+1.7*fill
		var rim:=PackedVector2Array()
		var pigment:=PackedColorArray()
		for i in 28:
			var angle:=TAU*i/28.0
			var p:=Vector2(cos(angle)*width,sin(angle)*depth)
			p.y+=p.x*sway*direction*.055
			rim.append(pool+p)
			pigment.append(Color("#73502d").lerp(Color("#b48742"),.5+.5*sin(angle)))
		draw_polygon(rim,pigment)
		var glint:=PackedVector2Array([
			pool+Vector2(-width*.69,-depth*.02),pool+Vector2(-width*.50,depth*.22),
			pool+Vector2(-width*.25,depth*.30+sway*.28),pool+Vector2(-width*.42,depth*.48+sway*.18),
			pool+Vector2(-width*.59,depth*.34)])
		draw_colored_polygon(glint,Color("#ebcf91"))
		var wick:=DISH.position+DISH.size*Vector2(.955,.247)
		var flame_height:=4.0+7.7*fill
		flame_height*=minf(1.0,oil)*(1.0+sway*(.22 if direction>0 else -.30))
		var flame_size:=Vector2(flame_height*.63,flame_height)
		draw_texture_rect(FLAME,Rect2(wick-flame_size*Vector2(.24,1.0)+Vector2(sway*direction*.55,0),flame_size),false)
	if direction>0 and t<.46:
		var fall:=t/.46
		var drop:=Vector2(16.4,7.6+fall*fall*11.2)
		draw_line(drop-Vector2(.35,1.4),drop,Color("#a26d2c",1.0-fall*.35),1.35,true)
		draw_circle(drop,.72,Color("#dfb971"),true,-1,true)

func _draw_gate(t:float) -> void:
	var ratio:=clampf(visible_amount()/maxf(1.0,capacity),0.0,1.0)
	var loss:=1.0-smoothstep(.04,.60,ratio)
	var at:=DOOR.position
	if direction<0:
		at+=Vector2(sin(t*TAU*2.0)*1.55*(1.0-t)*(1.0-t),sin(t*PI)*.65)
	draw_texture_rect(GATE,Rect2(at,DOOR.size),false)
	if loss>.005:
		# The leaves part at the painted vertical join. Their cut timber catches the light.
		var head:=at+DOOR.size*Vector2(.500,.357)
		var sill:=at+DOOR.size*Vector2(.500,.985)
		var opening:=loss*2.5+3.5*(1.0-smoothstep(0.0,1.0,visible_amount()))
		var corner:=sill+Vector2(opening*.78,0)
		var right_stile:=head+Vector2(opening*.78,opening*.07)
		var gap:=PackedVector2Array([head-Vector2(opening*.77,-opening*.065),head,right_stile,corner,sill-Vector2(opening*.77,0)])
		draw_polygon(gap,PackedColorArray([Color("#332e29"),Color("#292724"),Color("#302b27"),Color("#413b31"),Color("#39342e")]))
		draw_line(right_stile+Vector2(0,.45),corner-Vector2(0,.4),Color("#bc9575",loss*.83),.70,true)
		# A single broken mortar seam crosses the right-hand spring of the arch.
		var seam:=at+Vector2(29.9,10.7)
		var split:=PackedVector2Array([seam,seam+Vector2(-1.8,2.3),seam+Vector2(-.15,2.8),seam+Vector2(-2.3,5.8)])
		draw_polyline(split,Color("#44352c",loss),1.05,true)
	if direction<0 and t>.13:
		var fall:=(t-.13)/.87
		for i in 2:
			var chip:=at+Vector2(29.1+i*2.5+fall*(1.5+i),13.1+fall*fall*(7.5+i*2.3))
			draw_texture_rect_region(GATE,Rect2(chip,Vector2(2.2-i*.5,1.2)),Rect2(315,143,26,10),Color(1,1,1,1.0-fall))
	elif direction>0:
		var set_in:=smoothstep(.02,.78,t)
		var stone:=at+Vector2(28.5,12.5)+Vector2(3.2,5.1)*(1.0-set_in)
		draw_texture_rect_region(GATE,Rect2(stone,Vector2(4.2,2.3)),Rect2(313,144,38,17),Color(1,1,1,1.0-smoothstep(.72,1,t)))
