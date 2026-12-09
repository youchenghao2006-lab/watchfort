extends RefCounted

const Chronicle = preload("res://chronicle.gd")
const Factions = preload("res://factions.gd")
const Prologue = preload("res://contract_prologue.gd")
const WATCHES := ["第一更", "第二更", "第三更"]
const ROUTES := {"homes": "迎人", "books": "护书"}

static func describe(progress: Dictionary) -> Dictionary:
	if progress.is_empty():
		return note("尚未开卷", "上河采录间", "雨夜，乔宁去桥头取话筒，请闻溪找出外婆的磁带。")

	var wave := clampi(int(progress.get("wave", 0)), 0, WATCHES.size() - 1)
	var stage := str(progress.get("stage", ""))
	var route := str(progress.get("route", ""))
	var chapter: Dictionary = Chronicle.CHAPTERS[wave]
	var watch: String = WATCHES[wave]
	var at_route := watch + " · " + str(ROUTES[route]) if ROUTES.has(route) else watch
	# Older books can resume at the company roster before their saved chapter.
	var needs_company := not Factions.DATA.has(progress.get("faction", ""))
	if needs_company and not (wave == 0 and stage in ["contract", "story"]):
		if stage != "end" and not (stage == "report" and wave == 2):
			return note(at_route, "守城阵营", "三家把名册摊在案上，等你挑一位往后同更的伙伴。")
	var mark = progress.get("reading", {})
	if not mark is Dictionary: mark = {}
	match stage:
		"contract":
			return prologue(progress.get("contract_page", 0))
		"story":
			if mark.get("part") == "offer":
				return note(watch + " · 择路", chapter.title, "先迎人，还是先护书？这一更的路还留着让你选。")
			if mark.get("part") == "departure" and ROUTES.has(route):
				return note(at_route, chapter[route], "路已经选好，接着听动身前的那段话。")
			return note(watch + " · 幕间", chapter.title, chapter.time + "。书签夹在上回读到的那一句。")
		"gate":
			return note(watch + " · 门边", "门槛前的木牌", "冬生娘摘下木牌，回身把手伸过门槛。")
		"lamp":
			match progress.get("lamp_line", ""):
				"lighting", "lit":
					return note(at_route, "埠头的灯芯", "火折凑在青瓷盏边。回到岸灯旁，看看这点火。")
				"passing":
					return note(at_route, "埠头递灯", "阿砚捧着青瓷盏，等阿缨腾出手来接。")
			if progress.get("lamp_line") == "received_" + route:
				return note(at_route, "跳板旁的灯", "阿缨已接过灯。接着从跳板往桥弯望过去。")
			return note(at_route, "埠头的青瓷盏", "阿砚把青瓷盏搁到火折旁，轮到你点起这盏灯。")
		"prep":
			var turns = progress.get("rewinds", [])
			var count = turns[wave] if turns is Array and wave < turns.size() else 0
			var returned: bool = (count is int or count is float) and count > 0
			var detail := "更印把城图翻回了这一更。沿原来的路重新布防。" if returned else "沿城图看桥弯和台址，布好塔再开更。"
			var prep = progress.get("prep", {})
			if prep is Dictionary and prep.get("phase") == "prep" and prep.get("wave") == wave and prep.get("route") == route:
				var oil = prep.get("oil")
				if (oil is int or oil is float) and oil >= 0 and oil <= 9999:
					detail = "上回布防余下 %d 份灯油，台上的安排也记在这张城图里。" % int(oil)
			return note(at_route, "重返更初" if returned else "城图布防", detail)
		"lost":
			return note(at_route + "／失守", "墨还没有干", "归人簿上的更印还在，按下它便能回到这更开头。")
		"report":
			return note(at_route + "／收更", chapter.title, "城门这一更守住了。翻开簿子核对护送的下落。")
		"coda":
			return note("三更过后 · 尾声", "我在后头", "书签夹在闻溪的最后一段手记，从停笔处往下读。")
		"end":
			return note("三更过后 · 收卷", "天亮，开城", "三更的取舍都已入簿，翻回守望录再看一遍。")
	return note(watch, chapter.title, "书签还夹在这一更。")

static func prologue(saved_page: Variant) -> Dictionary:
	var cursor := int(saved_page) if saved_page is float or saved_page is int else 0
	cursor = clampi(cursor, 0, Prologue.LINES.size() - 1)
	if cursor > Prologue.EVENT_PAGE:
		return note("序章 · 上河旧埠", "门外的孩子" if cursor == Prologue.EVENT_PAGE + 1 else "靠岸的船板", "水声从耳机传到船边。接着读闻溪在旧埠听见的话。")
	if cursor == Prologue.EVENT_PAGE:
		return note("序章 · 采录间", "落在纸上的签名", "书签夹在签字的那幅画上。")
	if cursor >= 5:
		return note("序章 · 采录间", "外婆的磁带", "旧磁带在手边，桥头的话筒还连着闻溪的耳机。")
	return note("序章 · 采录间", "雨夜的桥头", "一扇临河的窗，一只留在桥边的话筒。")

static func note(kicker: String, heading: String, detail: String) -> Dictionary:
	return {"kicker": kicker, "heading": heading, "detail": detail}
