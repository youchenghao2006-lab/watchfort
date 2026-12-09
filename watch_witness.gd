extends RefCounted

# Each short scene opens on one question. The last two lines depend on what
# actually made it through the previous gate.
const VOICES := {
	"water": ["闻溪", "借我一角凳面。你瞧，图上这两个渡头，连石阶缺的那一角都一样。今晚水涨到哪儿了？"],
	"water_full_reply": ["小杏", "东边那级才露头，船就靠了。看我裤脚，这粒苍耳就是在那儿蹭上的。你摸摸，还扎手呢。"],
	"water_full_close": ["闻溪", "我刚在东阶上画了道水线，小杏就捻起苍耳，替我别在袖口。她说，下回认错了，叫它扎你一下。"],
	"water_part_reply": ["船娘阿缨", "进门的人说，他踩过最低那一级，水才漫到鞋边。我问他后头的船，他摇摇头，那儿隔着一道弯。"],
	"water_part_close": ["闻溪", "我把他踩过的那级描深了一点。那道弯后头，笔尖悬了好一会儿，我把笔收回袖口。"],
	"water_empty_reply": ["阿砚", "凳子还空着。我倒是能跑去摸一摸青苔。可你问的是，下船的人踩到哪儿了。"],
	"water_empty_close": ["闻溪", "那先给凳面留块干地方。我把图往自己这边叠了一折。小杏要是来了，好坐着慢慢讲。"],

	"rubbing": ["闻溪", "我趁着手还记得，在掌上描了一遍那个春字。糟糕，再看一眼图，我又想把那一笔描直了。"],
	"rubbing_full_reply": ["阿砚", "三箱都开了。你拿住拓纸的角，往左一点儿。对，我的影子也跟过去了，那天小杏就坐在这一边。"],
	"rubbing_full_close": ["闻溪", "我站到她看字的位置。拓片上那一刀斜着，能认出朝河开的是哪扇门。我在图上把那扇门转了过来。"],
	"rubbing_part_reply": ["阿砚", "到的箱子我都开了，你摸摸，这张纸边还卷着。旁边那张是我在船头描的，墨都透到背面啦。"],
	"rubbing_part_close": ["闻溪", "我把描样搁在拓纸旁边，请阿砚给描样署个名。末笔这一歪，是他蹲在船边亲眼看见的。"],
	"rubbing_empty_reply": ["阿砚", "晾纸的竹夹子还是空的。你把手摊开，我照陶婆婆在桌上写的样子，再给你画一遍。"],
	"rubbing_empty_close": ["闻溪", "他的指头在我掌心轻轻顿了一下。纸上那扇门，我先拿拇指盖着。等拓箱到了，再来认它。"],

	"portrait": ["阿砚", "天快亮了，我挪了挪记名桌。季师傅看见画上那张缺牙的嘴，自己先伸舌头舔了舔牙床。"],
	"portrait_full_reply": ["季师傅", "我闺女当真给我重画了。少一颗牙，就点一团墨。点到第三下，她说，爹，你倒是再咧开点儿呀！"],
	"portrait_full_close": ["闻溪", "他学得真像。我举着录音机笑出了声，赶紧把话筒往他那边偏了偏，让他把闺女的话说完。"],
	"portrait_part_reply": ["季师傅", "进门的我都让他们先坐了。你替我听着点儿，要是听见有人喊爹，可得瞧清楚，是哪一个在喊。"],
	"portrait_part_close": ["闻溪", "我把话筒朝门外转了半圈。屋里有人咳嗽，有人拧湿衣裳。季师傅拽着我袖子，听我把这几声放还给他。"],
	"portrait_empty_reply": ["季师傅", "巷口的人还没进来。我对着自己画的这张脸练了半天，她要是一声爹喊过来，我头一句该说什么呢？"],
	"portrait_empty_close": ["闻溪", "他张了嘴，我已经摸到了录音键。他想了想，又把嘴闭上了。我也松开手，陪他在门边坐了一会儿。"],

	"pages": ["闻溪", "记名桌上露水还没干。季师傅朝我借块布，让我把巴掌大的一块地方捂热，好搁纸。"],
	"pages_full_reply": ["季师傅", "摸到铜扣边这截白线了么？打这儿翻，纸背朝上。瞧，我闺女走在前头，这只脚尖还掉过来等我呢。"],
	"pages_full_close": ["闻溪", "我顺着纸上的脚尖回过头，才瞧见季师傅走得有多慢。我把桌旁的矮凳推到他膝弯底下。"],
	"pages_part_reply": ["季师傅", "送到的纸搁这儿就好。我手背上还有箱号，别替我擦。等那箱也进了门，我自己洗。"],
	"pages_part_close": ["闻溪", "我把干布叠小一折，只沿着纸角吸水。他伸手扶住桌沿，我把簿子挪开，给那几个墨字让了个地方。"],
	"pages_empty_reply": ["阿砚", "案上没等来箱子。季叔找了张草纸，凭记性画那两只小脚。画到脸上，他倒给自己添回了两颗牙。"],
	"pages_empty_close": ["闻溪", "我托着纸，请季师傅在旁边写个今夜。他写完搁下笔，又朝着那两颗新牙，轻轻吹了一口气。"],
}

const SUBJECTS := [
	{"homes": "water", "books": "rubbing"},
	{"homes": "portrait", "books": "pages"},
]

static func all_lines() -> Array:
	return VOICES.values().duplicate(true)

static func passage(next_watch:int,progress:Dictionary,include_escort:bool=true) -> Array:
	if next_watch not in [1,2] or progress.get("contract_edition",0)!=1: return []
	var index:=next_watch-1
	var plans=progress.get("plans",[])
	if not plans is Array or index>=plans.size(): return []
	var route=plans[index]
	if route not in ["homes","books"]: return []
	var base=progress.get("base",{})
	var counts=progress.get("watch_counts",{})
	if not base is Dictionary or not counts is Dictionary: return []
	var record=counts.get(str(index),{})
	if not record is Dictionary: return []
	var total:=6 if route=="homes" else 3
	var seen:=-1
	for receipt:Dictionary in [base,record]:
		if receipt.is_empty(): continue
		if is_same(receipt,base) and (receipt.get("wave")!=index or receipt.get("phase")!="won"): return []
		if receipt.get("route")!=route or receipt.get("route_total",total)!=total: return []
		var saved=receipt.get("saved")
		var missed=receipt.get("missed")
		if not _count_valid(saved,total) or not _count_valid(missed,total): return []
		if saved+missed!=total or (seen>=0 and seen!=saved): return []
		seen=int(saved)
	if seen<0: return []
	var subject:String=SUBJECTS[index][route]
	var outcome:="empty" if seen==0 else ("full" if seen==total else "part")
	var key:=subject+"_"+outcome
	var scene:=[VOICES[subject],VOICES[key+"_reply"],VOICES[key+"_close"]]
	if next_watch==1 and include_escort:
		var memory:=preload("res://first_escort_words.gd").memory(progress,route)
		if not memory.is_empty(): scene.append(memory)
	return scene

static func _count_valid(value:Variant,total:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value>=0 and value<=total and value==int(value)
