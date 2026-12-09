extends RefCounted

const Road:=preload("res://route_network.gd")

# Details known at departure. A basket or a shoe pattern identifies its
# party even when the watch never witnessed it leave.
const SIGNS := {
	"homes":[
		"桂嫂把耳朵偏向饭篮。她说，听听，两只碗又碰头啦。",
		"阿满背着妹妹。她从哥哥肩头伸出小手，替他拨开遮眼的头发。",
		"陈伯把伞拢起来，拣那瓣有蓝补丁的朝外，好叫小孙女认。",
		"阿禾衣襟里露着两只纸鞋尖，一只朝左，一只朝右。",
		"方婶扶着担上的白纱布。「我得走慢些，这担豆腐比我还怕颠呢。」",
		"冬生敲了两下铜灯耳，手指还悬着。娘听得出那第三下要等多久。",
	],
	"books":[
		"裹习字纸的旧布上透出个墨点。孩子说，那是我滴的，一路透到了外头。",
		"水痕册里夹着一根干草。老船工说，翻到这儿，就是我家门前那几级。",
		"归人簿的箱盖底下支着一根细木条。阿砚留着那道缝，好让半枚红印晾干。",
	],
}

static func mark(route:String,id:int) -> String:
	if not SIGNS.has(route) or id<0 or id>=SIGNS[route].size(): return ""
	return SIGNS[route][id]

# The unit's itinerary decides the bank and bridge. A point on another
# road can be physically closer across the water and is never a witness.
static func place(net:Road,lane:int,stamp:int,route:String) -> String:
	if net==null or net.watch!=2 or not SIGNS.has(route) or stamp< -1 or stamp>10000: return ""
	if lane<0 or lane>=net.paths.size(): return ""
	var entrance:=0 if route=="homes" else 1
	if lane!=entrance and lane!=net.approach_count: return ""
	if net.paths[lane][0]!=net.paths[entrance][0]: return ""
	if stamp<=0: return "上河西埠" if route=="homes" else "纸坊巷口"
	if stamp==10000: return "堡门"
	var stations:=net.edge_ends[lane]
	var s:=float(net.distances[lane][-1])*stamp/10000.0
	var i:=mini(stations.bsearch(s,false),stations.size()-1)
	var inside:=s-(stations[i-1] if i>0 else 0.0)
	var left:=float(stations[i])-s
	match net.edges[lane][i]:
		Road.Reach.QUAYSIDE: return "西埠岸边"
		Road.Reach.STONE_BANK: return "渡桥西头" if left<22.0 else "渡桥道"
		Road.Reach.FERRY_DECK: return "渡桥"
		Road.Reach.EAST_LANDING: return "渡桥东头"
		Road.Reach.MILL_LANE: return "纸坊巷口" if inside<24.0 else "纸坊巷"
		Road.Reach.MULBERRY_BANK: return "纸坊桥西头" if left<22.0 else "桑陌弯"
		Road.Reach.MILL_DECK: return "纸坊桥"
		Road.Reach.MILL_ORCHARD: return "纸坊桥东头" if inside<24.0 else "纸坊东岸"
		Road.Reach.NORTH_BANK:
			if inside<18.0: return "两路岔口"
			return "两路合口" if left<15.0 else "北岸近道"
		Road.Reach.OUTER_BANK:
			if inside<18.0: return "两路岔口"
			if left<15.0: return "两路合口"
			var bend:=net.paths[lane].find(Road.OUTER_BEND)
			if bend>=0 and absf(s-net.distances[lane][bend])<62.0: return "十一号台外弯"
			return "纸坊外湾"
		Road.Reach.GATE_ORCHARD: return "两路合口" if inside<15.0 else "堡前小径"
		Road.Reach.SILL: return "堡门槛外" if left<10.0 else "堡门前"
	return ""

static func caption(route:String,id:int,location:String,state:String) -> String:
	if location.is_empty() or mark(route,id).is_empty(): return ""
	var household:=route=="homes"
	match state:
		"quay":
			return "到收更，%s的簿上只有他们一家候着的记号。"%location if household else "箱号已排好。到收更，%s还没有这只箱启程的记号。"%location
		"scattered":
			return "图上最后一笔落在%s。这户人后来往哪边走，门边没人能说准。"%location if household else "这只箱在%s留下最后一笔。收更还没到门，后面的路只好空着。"%location
		"arrived":
			return "这户人在堡门应过名，这一程的墨线就收到门里。" if household else "这只箱已经抬进堡门。门边点过箱号，这一笔也就记全了。"
	return ""
