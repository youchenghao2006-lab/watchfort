extends RefCounted
## The two sides of a shared tape box. These insertions depend on the bookmark
## the player actually reached. They never alter it.

const STUDIO := "res://art/contract/studio_still.webp"
const DAWN := "res://art/contract/dawn.webp"
const STEPS := "res://art/contract/return_steps.webp"
const QUAY := "res://art/prologue/quay.webp"
const WENXI_WINDOW := Rect2(105, 30, 710, 430)
const QIAO_WINDOW := Rect2(865, 98, 738, 445)
const RECORDER := Rect2(476, 637, 864, 291)
const MORNING_TAPE := Rect2(387, 630, 920, 294)

const NOTES := {
	"first": {
		"闻溪": ["带盒背面　·　闻溪的字", "", STUDIO, WENXI_WINDOW, "监听耳机"],
		"乔宁": ["出工前　·　乔宁捎的话", "", STUDIO, QIAO_WINDOW, "从窗口望桥头"],
	},
	"window": {
		"闻溪": ["雨夜　·　停在半句话上", "听见外婆叫“小溪”，她还知道下一声会响什么。十四岁那天，是她嫌讲得慢，亲手按了停。录音机换了好几台，那声咔嗒一直在。", STUDIO, RECORDER, "手边的旧磁带"],
		"乔宁": ["雨夜　·　窗子两头", "闻溪从窗里看见他在走，他却说自己还站在原处。他把话筒往上举，让她先听他换一只脚，踩稳了再报。", STUDIO, QIAO_WINDOW, "从窗口望桥头"],
	},
	"landing": {
		"闻溪": ["初到旧埠　·　摘下半边耳机", "她对着话筒喊乔宁，听见的却是个叫娘的孩子。摘下一边耳机，她才摸到手底下泡软的船板。", QUAY, Rect2(), "上河的船板"],
		"乔宁": ["初到旧埠　·　没有说完的话", "水声盖过他最后那半句。到了旧埠，闻溪还把一边耳机留在耳朵上，忍不住又朝他喊了一声。", STUDIO, QIAO_WINDOW, "雨里的上河"],
	},
	"homes": {
		"闻溪": ["第一更　·　跳板上的红结", "小杏把湿绳的一头咬在嘴里，才把红结系到板上。孙儿也举起一个。要看见这两个结，得蹲到石阶上，朝孩子看来的方向望。", "res://art/quay_register.webp", Rect2(), "归家船边"],
		"乔宁": ["第一更　·　谁站在哪一头", "乔宁报位置总爱追问，算谁的左边？埠头的两个红结也得换个身量看。闻溪记住了，一个在跳板上，一个让孩子举得老高。", STUDIO, QIAO_WINDOW, "桥头话筒的来处"],
	},
	"books": {
		"闻溪": ["第一更　·　拓箱的绳", "箱角一落，小杏包过东西的布就垫在底下。阿缨叫人把绳挪开一指宽。孩子已经仰了半天脸，这才看见拓纸上歪出去的那一刀。", "res://art/quay_rubbing.webp", Rect2(), "周叔的门额拓纸"],
		"乔宁": ["第一更　·　谁站在哪一头", "乔宁总要问清是谁的左边。到了旧埠，闻溪看见同一张拓纸，大人低头就能瞧，孩子仰着脸，却得等人把箱绳挪开才看得见。", STUDIO, QIAO_WINDOW, "桥头话筒的来处"],
	},
	"homecoming": {
		"闻溪": ["清晨　·　另开了一盘带", "窗户亮了，她问乔宁，要把那段喘气剪掉吗？听他讲完，才把外婆那盘带子收好。新带转起来，她先报了日期和自己的名字。", DAWN, MORNING_TAPE, "采录间的清晨"],
		"乔宁": ["清晨　·　留下那口气", "“留着。”那一级石头晃，他得先喘匀才敢迈脚。窗里的人只听见喘息。如今两双鞋尖碰过了，他总算能把这几秒钟讲给闻溪听。", STEPS, Rect2(153, 95, 1204, 635), "掉了一角的第二级"],
	},
}

static func leaf_key(progress: Dictionary) -> String:
	if progress.get("contract_edition") != 1:
		return "first"
	var stage: Variant = progress.get("stage")
	var raw_wave: Variant = progress.get("wave")
	if typeof(raw_wave) not in [TYPE_INT,TYPE_FLOAT] or raw_wave<0 or raw_wave>2 or raw_wave!=int(raw_wave):
		return "first"
	var wave := int(raw_wave)
	if stage == "contract":
		var page: Variant = progress.get("contract_page", 0)
		return "window" if wave == 0 and typeof(page) in [TYPE_INT,TYPE_FLOAT] and page>=8 and page<14 and page==int(page) else "first"
	if stage not in ["story","lamp","prep","lost","report","gate","coda","end"]:
		return "first"
	if wave == 2 and stage == "end":
		return "homecoming"
	if wave == 2 and stage == "coda":
		var reading: Variant = progress.get("reading")
		if reading is Dictionary and reading.get("part") == "opener":
			var cursor: Variant = reading.get("line")
			if typeof(cursor) in [TYPE_INT,TYPE_FLOAT] and cursor >= 5 and cursor == int(cursor):
				return "homecoming"
	var first_route: Variant
	if wave == 0 and stage in ["lamp","prep","lost","report"]:
		first_route = progress.get("route")
	elif wave > 0:
		var plans: Variant = progress.get("plans")
		if plans is Array and not plans.is_empty(): first_route = plans[0]
	return first_route if first_route in ["homes","books"] else "landing"
