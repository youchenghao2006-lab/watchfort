extends RefCounted

const Foes = preload("res://foes.gd")
const Orders = preload("res://target_orders.gd")
const WorkshopArt = preload("res://workshop_art.gd")
const BattleFX = preload("res://battle_fx.gd")
const NAMES := ["照灯","鸣钟","书楼","潮鼓台","飞梭坊","引雷桅","风扇楼","守望兵营"]
const COSTS := [3,3,4,4,4,5,3,4]
const BUILD_LABELS := ["照灯　驱墨","鸣钟　缓行","书楼　添油","潮鼓台　群震","飞梭坊　远击","引雷桅　跳雷","风扇楼　推退","守望兵营　拦截"]
const ROLES := ["点射","缓行","产油","群攻","远射","连锁","推退","拦截"]
const TARGETS := ["地面和空中","地面墨影","灯油和护送队","地面墨影","地面和空中","地面和空中","地面墨影","地面墨影"]
const HELP := [
	"一束灯光追照一个目标，纸鸢飞过也照得到。","钟声让圈内地面墨影缓行，遇到墨壳还能震开。","一级每八秒添一油。二级可换作接应途经的队伍。",
	"鼓圈齐震地面敌人。二级震心可从步卒拦住的敌阵中再震一圈。","远梭瞄准逼近城门的一影，梭尖能穿到它正后方另一影，可对空。","一道雷沿相近目标传递，地面墨影和纸鸢都能接雷。",
	"迎风的地面墨影会倒退。重墨身沉，退得短些。",
	"两名守卒各拦一只地面墨影，力竭回营六秒再出阵。",
]
const SITING := [
	"选弯道的内侧，让同一束灯照到进弯和出弯的墨影；队伍卡在途中时，可把择影改为护送。",
	"放在来墨方向的前一处弯口，让疾墨先踏进钟圈，再慢慢走过照灯的射程。",
	"优先用照灯旁的空台赚油，留出前排台址打墨。升二级想接应队伍，楼就要靠近护送路线。",
	"把兵营的拦口纳入鼓圈。切到震心，响过头一拍，堵在步卒面前的敌群还要再吃一拍。",
	"从桥头顺着桥面望去，前后两影容易排成一线。把梭坊放在这里，一梭能串起两影。",
	"挑两路靠近或会合的地方。两影相邻时雷才传得过去；单独落在队尾的影子只能挨第一击。",
	"守在鼓圈的下游。墨影将要迈出前排火力范围时，风扇能把它顺着来路送回去。",
	"空台试营可看两卒站在哪条路。点「换哨位」沿路调营，点「守卒点名」可借邻灯的下一束主芯照盾前那道墨。",
]
const FORM_NAMES := [
	["单芯聚照","双芯分照"],["长鸣","短叩"],["添油","护送"],["环鼓","震心"],
	["远梭","连梭"],["跳雷","蓄雷"],["推风","逆风"],["并盾","分哨"],
]
const FORM_HELP := [
	["集中一束照向领头、重墨或拦住队伍的敌人。","同时照两道相近墨影，每束为聚照的72%。"],
	["每3.1秒一响，较远处也能缓行3秒。","缩短25射程，每1.7秒一响，缓行1.5秒。"],
	["每5秒添一份灯油。","每5秒助附近一队穿过墨影2.5秒，附近无人便添油。"],
	["大范围齐震，适合同时覆盖交汇处的两路地面墨影。","缩圈重震。圈内有步卒拦敌时，以最靠近堡门的被拦者为心再震周围地面墨影。"],
	["远梭穿过头一影，还能击中射线后方最近的一影，后击六成力。","缩短射程，改用快速单梭，适合从两侧清理疏散的轻影。"],
	["从主目标跳往附近墨影，二级至多命中三道。","把电光集中在一道墨影上，能穿过墨壳伤到本体。"],
	["将圈内地面墨影沿各自来路推回，重墨受推较少。","持续以逆风缓行并削伤群影，覆盖范围更远。"],
	["两名守卒各持厚盾，每人拦一只，能坚持更久，近击更有力。","派三名轻装守卒，每人拦一只，适合拦成群赶来的轻影。"],
]
const LINK_DEFS := [
	[0,1,"听钟照影"],[0,2,"借墨延灯"],[1,2,"余韵回廊"],
	[0,4,"灯引穿梭"],[3,6,"借风传鼓"],[1,5,"鸣钟引雷"],
	[1,7,"鸣金换班"],
]

static func form_index(tower:Dictionary) -> int:
	return 1 if tower.get("split" if tower.get("kind",-1)==0 else "alternate",false) else 0

static func link_name(kind:int,other:int) -> String:
	for link in LINK_DEFS:
		if (kind==link[0] and other==link[1]) or (other==link[0] and kind==link[1]):
			return link[2]
	return ""

static func reach(kind:int,tier:int,alternate:bool) -> float:
	match kind:
		3: return 78.0 if alternate else (122.0 if tier==2 else 109.0)
		4: return 155.0 if alternate else (244.0 if tier==2 else 216.0)
		5: return 164.0 if alternate else (142.0 if tier==2 else 130.0)
		6: return 125.0 if alternate else (111.0 if tier==2 else 98.0)
		7: return 62.0
	return 0.0

static func bonus_reach(kind:int,neighbors:int) -> float:
	if kind==4 and neighbors&(1<<0): return 24.0
	if kind==3 and neighbors&(1<<6): return 20.0
	return 0.0

static func cast(board,index:int) -> void:
	var tower:Dictionary=board.towers[index]
	var kind:int=tower.kind
	if kind==7: return # The guards strike from their own positions on the road.
	var tier:int=tower.level
	var alt:=form_index(tower)==1
	var stand:Vector2=board.slots[index]
	var reach_radius:float=board.reach_at(index)
	var reach_squared:=reach_radius*reach_radius
	var targets:Array[Dictionary]=[]
	var lead:Dictionary={}
	var style:String=["drum","shuttle","chain","wind"][kind-3]
	for ink:Dictionary in board.shadows:
		if stand.distance_squared_to(ink.p)>reach_squared or not Foes.can_hit(ink,style): continue
		targets.append(ink)
		if Orders.prefer(ink,lead,0,[]): lead=ink
	if targets.is_empty(): return
	board.mark_tower_work(index)
	match kind:
		3:
			var power:=4.95 if alt else (2.4 if tier==2 else 1.72)
			board.tower_timers[index]=2.35 if alt else 1.46
			board._effect("drumwave",stand,Vector2(reach_radius,0),.62).alternate=alt
			if board.has_link(index,6): board._link_pulse(index,6)
			var held:Dictionary={}
			for ink in targets:
				if alt and ink.get("guard_held",false) and Orders.prefer(ink,held,0,[]): held=ink
			# Capture the enemies present on the second beat before the first
			# strike can split a clump into new drops.
			var echo_targets:Array[Dictionary]=[]
			if not held.is_empty():
				for nearby:Dictionary in board.shadows:
					if Foes.can_hit(nearby,"drum") and Vector2(held.p).distance_squared_to(nearby.p)<=42.0*42.0:
						echo_targets.append(nearby)
			for ink in targets:
				var delay:=BattleFX.wave_delay(stand.distance_to(ink.p),reach_radius,.62)
				Foes.hurt(board,ink,power,"drum",stand,delay,index)
			if not held.is_empty():
				var center:Vector2=held.p
				var echo_at:=BattleFX.wave_delay(stand.distance_to(center),reach_radius,.62)+.10
				board._effect("drumwave",center,Vector2(42,0),.39,echo_at).rebound=true
				for nearby in echo_targets:
					var contact:=echo_at+BattleFX.wave_delay(center.distance_to(nearby.p),42,.39)
					Foes.hurt(board,nearby,1.65,"drum",center,contact,index)
		4:
			var power:=1.62 if alt else (5.9 if tier==2 else 4.0)
			board.tower_timers[index]=.68 if alt else 2.75
			var aim:=Foes.aim_point(lead)
			var axis:=WorkshopArt.shuttle_axis(stand,aim,tier)
			board.shuttle_axes[index]=axis
			var muzzle:=WorkshopArt.shuttle_tip(stand,axis,tier)
			var first:Dictionary=board._aimed_effect("shuttle",muzzle,lead,.26 if alt else .30,.13 if alt else .15)
			var second:Dictionary={} if alt else _behind_shuttle(muzzle,lead,targets,tier)
			if board.has_link(index,0) and stand.distance_to(lead.p)>reach(4,tier,alt):
				board._link_pulse(index,0)
			Foes.hurt(board,lead,power,"shuttle",muzzle,.13 if alt else .15,index)
			if not second.is_empty():
				first.through=true
				var next:Dictionary=board._aimed_effect("shuttle",aim,second,.22,.11,.15)
				next.from_hop=first
				next.follow_through=true
				Foes.hurt(board,second,power*.60,"shuttle",aim,.26,index)
		5:
			board.tower_timers[index]=2.17 if alt else 1.77
			if alt:
				var bonus:bool=board.has_link(index,1) and lead.slow>0
				if bonus: board._link_pulse(index,1)
				var crown:=WorkshopArt.mast_tip(stand,tier)
				board._aimed_effect("surge",crown,lead,.35,.075)
				Foes.hurt(board,lead,5.0 if bonus else 4.0,"pierce",crown,.075,index)
			else:
				_chain(board,index,lead)
		6:
			board.tower_timers[index]=1.22 if alt else 2.7
			board._effect("windring",stand,Vector2(reach_radius,0),.63).alternate=alt
			for ink in targets:
				var delay:=BattleFX.wave_delay(stand.distance_to(ink.p),reach_radius,.63)
				if alt: ink.slow=maxf(ink.slow,1.55)
				elif board.tide_time>=float(ink.get("next_push",0.0)):
					var push:=27.0 if tier==2 else 18.0
					ink.s=maxf(0.0,ink.s-push*(.45 if ink.heavy else 1.0))
					ink.next_push=board.tide_time+.85
					board.place_on_lane(ink)
				Foes.hurt(board,ink,1.05 if alt else .62,"wind",stand,delay,index)

static func _behind_shuttle(muzzle:Vector2,lead:Dictionary,targets:Array[Dictionary],tier:int) -> Dictionary:
	var entry:=Foes.aim_point(lead)
	var axis:=muzzle.direction_to(entry)
	var nearest:=96.0 if tier==2 else 72.0
	var second:Dictionary={}
	for ink in targets:
		if ink.id==lead.id: continue
		var offset:=Foes.aim_point(ink)-entry
		var along:=offset.dot(axis)
		if along>0.0 and along<=nearest and absf(offset.cross(axis))<=11.0:
			nearest=along
			second=ink
	return second

static func _chain(board,index:int,first:Dictionary) -> void:
	var tier:int=board.towers[index].level
	var count:=3 if tier==2 else 2
	if board.has_link(index,1):
		count+=1
		board._link_pulse(index,1)
	var origin:=WorkshopArt.mast_tip(board.slots[index],tier)
	var power:=2.6 if tier==2 else 1.94
	var struck:Dictionary={}
	var target:=first
	var previous_hop:Dictionary={}
	for jump in count:
		struck[target.id]=true
		var tip:=Foes.aim_point(target)
		var struck_position:=Vector2(target.p)
		var stroke:Dictionary=board._aimed_effect("arcflash",origin,target,.32,.052,jump*.052)
		if jump>0: stroke.from_hop=previous_hop
		previous_hop=stroke
		Foes.hurt(board,target,power,"chain",origin,(jump+1)*.052,index)
		origin=tip
		if jump==count-1: break
		power*=.76
		var nearest:=78.0*78.0
		target={}
		for ink:Dictionary in board.shadows:
			if struck.has(ink.id) or not Foes.can_hit(ink,"chain"): continue
			var delta:float=Vector2(ink.p).distance_squared_to(struck_position)
			if delta<=nearest:
				nearest=delta
				target=ink
		if target.is_empty(): return
