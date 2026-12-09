extends RefCounted
## Three cutouts from one painted plate. The road position is always the foot anchor.
const BOUND=preload("res://art/field/bound_ink.webp")
const LEAD=preload("res://art/field/ink_drop_lead.webp")
const REAR=preload("res://art/field/ink_drop_rear.webp")
const SIZES:=[Vector2(35.0,28.0),Vector2(21.8,10.6),Vector2(17.7,14.0)]
const PAINT:=[BOUND,LEAD,REAR]
# The joined shoulders meet along this fold, which runs diagonally through the knot.
const FOLD:=[.38,.47,.58,.64]
const ROWS:=4
const COLS:=5
static var triangles:=PackedInt32Array()
static var uv_sets:Array[PackedVector2Array]=[]

static func _grids() -> void:
	if not uv_sets.is_empty(): return
	for row in ROWS-1:
		for column in COLS-1:
			var a:=row*COLS+column
			triangles.append_array(PackedInt32Array([a,a+1,a+COLS+1,a,a+COLS+1,a+COLS]))
	for section in 3:
		var coordinates:=PackedVector2Array()
		for row in ROWS:
			for col in COLS:
				var u:=float(col)/(COLS-1)
				if section==1: u*=float(FOLD[row])
				elif section==2: u=lerpf(float(FOLD[row]),1.0,u)
				coordinates.append(Vector2(u,float(row)/(ROWS-1)))
		uv_sets.append(coordinates)

static func _pose(part:int,uv:Vector2,phase:float) -> Vector2:
	var p:Vector2=(uv-Vector2(.50,1.0))*SIZES[part]
	var foot:=smoothstep(.61,1.0,uv.y)
	var top:=1.0-uv.y
	var swing:=sin(phase)
	if part==0:
		# The heavy knot lags its two shoulders. The feet never hover as a block.
		var shoulder:=sin(phase+uv.x*3.2)
		p+=Vector2(top*(swing*.48+shoulder*.43),top*shoulder*1.18)
		p.x+=foot*sin(phase+uv.x*4.1)*1.15
	elif part==1:
		# Long low nib: the foot skates forward while the wet tail whips behind.
		var tail:=1.0-smoothstep(.05,.61,uv.x)
		p.x+=1.5+(uv.x-.50)*swing*1.2+.55*swing
		p.y-=.85+maxf(0.0,swing)*1.8
		p.y+=tail*sin(phase-.90+uv.x)*2.1+foot*.55*swing
	else:
		# Upright nib: one planted toe straightens while its curled tail springs up.
		var spring:=maxf(0.0,sin(phase-.95))
		p.x+=-1.1+(uv.x-.45)*spring*.92+top*swing*.63
		p.y-=spring*(1.45+top*.8)+(1.0-uv.x)*top*sin(phase-.40)*1.3
	return p

static func _paint(pen:CanvasItem,part:int,phase:float,section:int=0,t:float=0.0) -> void:
	_grids()
	var uv:=uv_sets[section]
	var points:=PackedVector2Array()
	points.resize(uv.size())
	var opacity:=1.0
	var shift:=0.0
	var turn:=0.0
	if section!=0:
		var side:=-1.0 if section==1 else 1.0
		shift=side*smoothstep(0.0,.70,t)
		turn=shift*(.55 if section==1 else .35)
		opacity=1.0-smoothstep(.05,.70,t)
		if opacity<=0: return
	for i in uv.size():
		var p:=_pose(part,uv[i],phase)
		if section!=0:
			var pivot:=Vector2(0,-12)
			p=pivot+(p-pivot).rotated(turn)*Vector2(1.0-absf(shift)*.38,1.0-absf(shift)*.54)
			p+=Vector2(shift*7.6,t*t*9.2-sin(PI*t)*3.7)
		points[i]=p
	var tint:=Color(1.16,1.10,1.13,opacity) if part==1 else Color(1,1,1,opacity)
	RenderingServer.canvas_item_add_triangle_array(pen.get_canvas_item(),triangles,points,
		PackedColorArray([tint]),uv,PackedInt32Array(),PackedFloat32Array(),PAINT[part].get_rid())

static func body(pen:CanvasItem,cluster:bool,branch:int,phase:float) -> void:
	_paint(pen,0 if cluster else (2 if branch==1 else 1),phase)

static func release(pen:CanvasItem,foot:Vector2,facing:float,scale_factor:float,phase:float,t:float) -> void:
	if t>=.70: return
	pen.draw_set_transform(foot,0,Vector2(scale_factor*facing,scale_factor))
	_paint(pen,0,phase,1,t)
	_paint(pen,0,phase,2,t)
	pen.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
