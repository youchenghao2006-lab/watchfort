extends Control

signal open_plate(kind:int)

const Foes=preload("res://foes.gd")
const Arsenal=preload("res://arsenal.gd")
const ATTACKS:=["light","bell","","drum","shuttle","chain","wind","guard"]
const TACTICS:=[
	["守卒能拦住地面常墨，鸣钟能让它慢下来。","队伍受阻时，把照灯拨到「护送优先」。"],
	["疾墨脚快，鸣钟降速，守卒也能在路上拦住它。","照灯和飞梭可趁它在射程里时接手。"],
	["照灯拨到「重墨优先」，可先照这只厚重的墨影。","风扇能推退重墨，退距只有普通地面墨的四成半。"],
	["照灯、飞梭坊、引雷桅能打到纸鸢。","鸣钟、潮鼓、风扇和营兵都够不到空中。"],
	["聚墨团散开后会落下两滴，继续走原来的路。","潮鼓可同时震到近邻，引雷也能跳向相挨的小滴。"],
	["它能替附近受伤的同伴补墨，最多三回。","飞梭、照灯能直接伤它。它不能替自己补墨。"],
	["鸣钟先震壳，再让照灯和飞梭接手。","蓄雷能穿壳伤到本体。墨魁半血后会提速。"],
	["小滴由聚墨团分出，紧跟同一路段往门口走。","潮鼓的鼓波、引雷的跳雷都能照应成群的小滴。"],
	["营兵拦住或鸣钟缓行时甲缝打开，灯、鼓、梭可打实。","合甲时灯、鼓、梭、跳雷只打六成，蓄雷可穿甲。"],
	["守卒拦住或鸣钟缓行，都能打断长脚墨的跨步。","它收腿后还能再跨，后段仍需有人照应。"],
]

var board
var serial:Label
var name_line:Label
var lane_line:Label
var approach:Label
var limit:Label
var sites:Label
var turn:Button
var split_link:Button
var selected_serial:=-1
var figure:Drawing
var kind:=-1
var lane:=-1

class Drawing extends Control:
	var ink:Dictionary={}
	var clock:=0.0
	var next:=0.0
	var shell_visible:=false
	var angry_visible:=false
	var mending:=0.0

	func _process(dt:float) -> void:
		if not is_visible_in_tree(): return
		clock+=dt
		if clock>=next:
			next=clock+1.0/24.0
			queue_redraw()

	func _draw() -> void:
		if ink.is_empty(): return
		var center:=Vector2(41,33)
		var k:=minf(2.05,62.0/Foes.TOP_HEIGHT[ink.kind])
		draw_ellipse(center+Vector2(0,Foes.CENTER_HEIGHT[ink.kind]*k),20,3,Color("#8e806952"),true,-1,true)
		Foes.draw_icon(self,ink.kind,center,k,0.0,clock*(7.4 if ink.kind==1 else 3.8),1.0,shell_visible,angry_visible,mending,Vector2.ZERO,0.0,float(ink.get("fold_open",-1.0)))

func setup(host,field) -> void:
	board=field
	position=Vector2(229,365)
	size=Vector2(817,81)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	figure=Drawing.new()
	figure.size=Vector2(82,65)
	figure.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figure.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(figure)
	turn=host.button(self,"墨谱 ›",2,55,78,24,func(): open_plate.emit(kind),false,15)
	turn.tooltip_text="翻到所选墨影的图谱，查看大幅形貌"
	serial=host.label(self,"",100,0,176,24,15,host.MUTED)
	name_line=host.label(self,"",98,20,174,37,30,host.INK,true)
	lane_line=host.label(self,"",100,55,176,24,17,host.RED)
	approach=host.label(self,"",277,1,538,25,19,host.INK)
	limit=host.label(self,"",277,27,538,25,18,host.INK)
	sites=host.label(self,"",277,55,538,24,16,host.MUTED)
	sites.mouse_filter=Control.MOUSE_FILTER_PASS
	split_link=host.button(self,"看两滴去向",678,53,137,28,func(): host.inspect_split(selected_serial),false,16)
	split_link.name="InspectSplit"
	split_link.hide()

func show_entry(index:int,foe:int,road:int,deployed:int) -> void:
	selected_serial=index
	kind=foe
	lane=road
	var state:="下一道" if index==deployed else ("已入图" if index<deployed else "尚未入图")
	var ink:=Foes.make(board.wave,kind,index)
	for live:Dictionary in board.shadows:
		if live.id==index and live.kind==kind:
			ink=live.duplicate()
			state="正在路上"
			break
	figure.ink=ink
	figure.shell_visible=Foes.fold_closed(ink) or ink.get("shell",false) or float(ink.get("shell_until",-1.0))>board.elapsed
	figure.angry_visible=ink.get("striding",false) or (ink.get("raging",false) and board.elapsed>=float(ink.get("rage_at",-1.0)))
	figure.mending=clampf((float(ink.get("mend_until",-1.0))-board.elapsed)/.62,0,1)
	figure.queue_redraw()
	serial.text="第 %02d 道 · %s"%[index+1,state]
	name_line.text=Foes.NAMES[kind]
	lane_line.text=board.lane_name(road)
	var notes:Array=TACTICS[kind]
	if kind==2 and ink.shell:
		notes=["这道重墨披壳。鸣钟先震开外壳，后续照击才伤本体。","二级引雷桅换成蓄雷，可穿壳打到里面。"]
	approach.text=notes[0]
	limit.text=notes[1]
	var positions:=reachable_posts(ink,road)
	var phrase:="本路尚无落成的对空塔。" if ink.flying else "本路尚无落成的攻击台或守卒。"
	if not positions.is_empty():
		phrase="本路已有　"+"、".join(positions.slice(0,3))
		if positions.size()>3: phrase+=" 等 %d 台"%positions.size()
	sites.text=phrase
	sites.tooltip_text="本路能出手的已落成台位　"+"、".join(positions) if not positions.is_empty() else phrase
	split_link.visible=kind==4 and not board.split_report(index).is_empty()
	sites.autowrap_mode=TextServer.AUTOWRAP_OFF
	sites.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	sites.size.x=390 if split_link.visible else 538

func reachable_posts(ink:Dictionary,road:int) -> Array[String]:
	var result:Array[String]=[]
	var path:PackedVector2Array=board.roadnet.paths[road]
	for site in board.towers.size():
		var tower:Dictionary=board.towers[site]
		if tower.is_empty() or board.construction_progress(site)<1.0: continue
		var tower_kind:int=tower.kind
		if tower_kind==2 or not Foes.can_hit(ink,ATTACKS[tower_kind]): continue
		var covers:=false
		if tower_kind==7: covers=board.garrison.patrol_lanes(board,site).has(road)
		else:
			var radius:float=board.reach_at(site)
			var stand:Vector2=board.slots[site]
			for i in range(1,path.size()):
				if stand.distance_squared_to(Geometry2D.get_closest_point_to_segment(stand,path[i-1],path[i]))<=radius*radius:
					covers=true
					break
		if covers: result.append("%d号%s"%[site+1,Arsenal.NAMES[tower_kind]])
	return result
