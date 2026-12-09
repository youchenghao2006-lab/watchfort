extends RefCounted
## Animate the painted figure around its feet. Legs stride in opposition while
## the upper body and wicker shield can take the weight of a blow together.
const ART:=preload("res://art/field/ward_guard.png")
enum Pose { WATCH, WALK, BRACE, RELIEVE }
const SAMPLES:=32
const COLUMNS:=6
const ROWS:=8
const HEIGHT:=30.5
const ASPECT:=800.0/819.0
const WICK_RIM := [Vector2(.835,.157),Vector2(.889,.185),Vector2(.936,.244),
	Vector2(.965,.318),Vector2(.987,.414),Vector2(.991,.504),Vector2(.976,.617),
	Vector2(.947,.695),Vector2(.895,.742)]
static var silhouettes:Dictionary={}

static func posture(holding:bool,returning:bool,walking:bool) -> Pose:
	if returning: return Pose.RELIEVE
	if holding: return Pose.BRACE
	return Pose.WALK if walking else Pose.WATCH

static func sample_phase(pose:Pose,steps:float,elapsed:float,contact:float,strike:float) -> float:
	if pose==Pose.BRACE:
		# The first impact sets the shield, the subsequent shorter drives are
		# synchronized with the actual blows rather than an idle loop.
		var brace:=clampf((elapsed-contact)/.38,0.0,1.0)
		var blow:=clampf((elapsed-strike)/.27,0.0,1.0)
		return maxf(sin(brace*PI),sin(blow*PI)*.72)
	if pose==Pose.WATCH: return fposmod(elapsed*.24,1.0)
	return fposmod(steps/20.0,1.0)

static func vertex(uv:Vector2,pose:Pose,phase:float) -> Vector2:
	var foot:=Vector2((uv.x-.50)*ASPECT,uv.y-1.0)
	var upper:=1.0-smoothstep(.46,.94,uv.y)
	var leg:=smoothstep(.56,.95,uv.y)
	var front:=smoothstep(.31,.68,uv.x)
	var shield:=smoothstep(.57,.79,uv.x)*(1.0-smoothstep(.69,.87,uv.y))
	var step:=sin(phase*TAU)
	match pose:
		Pose.WALK:
			foot.x+=step*lerpf(-.095,.095,front)*leg+.037*upper
			foot.y-=maxf(0.0,step*(2.0*front-1.0))*.115*leg
			foot.y-=absf(step)*.055*upper
			foot.x+=step*.023*shield
		Pose.BRACE:
			foot.x+=(.055+phase*.056)*upper+(.032+phase*.033)*shield
			foot.x+=(front-.50)*.048*leg
			foot.y+=(.056+phase*.045)*upper-(.065+phase*.045)*shield
		Pose.RELIEVE:
			foot.x+=step*lerpf(-.07,.07,front)*leg+.083*upper
			foot.y+=(.085-absf(step)*.031)*upper+.105*shield
			foot.y-=maxf(0.0,step*(2.0*front-1.0))*.085*leg
		Pose.WATCH:
			foot.y+=step*.012*upper
	return foot

static func _mesh(pose:Pose,frame:int) -> ArrayMesh:
	var key:=int(pose)*SAMPLES+frame
	if silhouettes.has(key): return silhouettes[key]
	var phase:=frame/float(SAMPLES-1 if pose==Pose.BRACE else SAMPLES)
	var points:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for row in ROWS+1:
		for col in COLUMNS+1:
			var uv:=Vector2(col/float(COLUMNS),row/float(ROWS))
			var p:=vertex(uv,pose,phase)
			points.append(Vector3(p.x,p.y,0))
			tex.append(uv)
			if row<ROWS and col<COLUMNS:
				var i:=row*(COLUMNS+1)+col
				indices.append_array(PackedInt32Array([i,i+1,i+COLUMNS+1,i+1,i+COLUMNS+2,i+COLUMNS+1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=tex
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	silhouettes[key]=mesh
	return mesh

static func draw(pen:CanvasItem,foot:Vector2,facing:float,pose:Pose,phase:float,alpha:float,wick:float=-1.0) -> void:
	if alpha<=0.0: return
	var frame:=clampi(roundi(phase*float(SAMPLES-1)),0,SAMPLES-1)
	var matrix:=Transform2D(Vector2(HEIGHT*facing,0),Vector2(0,HEIGHT),foot)
	pen.draw_ellipse(foot,7.0 if pose==Pose.BRACE else 5.9,2.0,Color("#193732",.49*alpha),true,-1,true)
	var tint:=Color("#e1d8bd") if pose==Pose.RELIEVE else Color.WHITE
	tint.a=alpha
	pen.draw_mesh(_mesh(pose,frame),ART,matrix,tint)
	if pose==Pose.BRACE and phase>.20:
		# The flash runs along the painted outside rim of the shield.
		var rim:=PackedVector2Array()
		for uv:Vector2 in [Vector2(.852,.199),Vector2(.923,.286),Vector2(.964,.398)]:
			rim.append(matrix*vertex(uv,pose,phase))
		pen.draw_polyline(rim,Color("#fff1ce",smoothstep(.20,.86,phase)*alpha),1.25,true)
	if wick>=0.0 and wick<1.0:
		# The visiting wick glances over the wicker binding, following both
		# the planted shield and the walk pose after an opponent disperses.
		var center:=lerpf(.10,.90,wick)
		var light:=sin(wick*PI)*alpha
		var glint:=PackedVector2Array()
		var colors:=PackedColorArray()
		for i in range(-3,4):
			var normalized:=i/3.0
			var at:=clampf(center+normalized*.25,0,1)*(WICK_RIM.size()-1)
			var a:=mini(floori(at),WICK_RIM.size()-2)
			var uv:Vector2=WICK_RIM[a].lerp(WICK_RIM[a+1],at-a)
			glint.append(matrix*vertex(uv,pose,phase))
			colors.append(Color(Color("#fff4b6"),light*(1.0-normalized*normalized)))
		pen.draw_polyline(glint,Color(Color("#e39b3e"),light*.71),2.8,true)
		pen.draw_polyline_colors(glint,colors,1.6,true)
