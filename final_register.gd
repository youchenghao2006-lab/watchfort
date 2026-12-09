extends RefCounted

# Spoken at the recording desk, between Wenxi dating her tape and the last
# trip down the stairs. A voice in the studio is the one recalling the gate.
const VOICES := {
	"homes_question": ["乔宁", "你刚才敲桌子，头两下挨得近，过了好一会儿才敲第三下。谁教你的？"],
	"homes_full": ["闻溪", "冬生。他娘一路数着孩子，进门把自己漏了。他攥着她的手往纸上按，娘笑他，你倒给我留个地方伸拇指呀。"],
	"homes_arrived": ["闻溪", "是冬生。他娘的手刚伸进来，他就两只手一起握住了。旁边还有人没到，他把簿子往娘手边挪了挪，只给她按。"],
	"homes_missing": ["闻溪", "我记的是冬生等人的手势。门里已经有人应声了，他还朝外举着灯。那盏灯，是专给他娘留着的。"],
	"homes_empty": ["闻溪", "冬生敲给我听过。那晚我守到收更，没听见一户报到。他把灯又往门外移了一点，我在旁边替他挡着风。"],
	"books_question": ["乔宁", "你比划慢一点。那个孩子藏在衣襟里的，是纸上的哪半个印？"],
	"books_full": ["闻溪", "是靠拇指尖的那半边。三只箱子都开了，冬生贴着簿页把红印合圆，又轻轻揭开。他说，得留着给娘看。"],
	"books_arrived": ["闻溪", "印尖在他手里。装簿子的那箱到了，冬生把半张油纸贴上去，指纹正好接得上。他只顾低头看，旁边还空着箱位。"],
	"books_missing": ["闻溪", "印尖在冬生怀里。送到的箱子都解了绳，没见他要的那本簿。他把半张纸沿旧折叠好，又贴身放了回去。"],
	"books_empty": ["闻溪", "油纸上是印尖。那晚草席上一只箱子都没等到，冬生把它托给阿砚。递过去的时候，他只敢拿一个干净的角。"],
}

static func all_lines() -> Array:
	return VOICES.values().duplicate(true)

const REPORT := {
	"homes_full": "冬生攥着娘的手来到檐下。六户都点过了，她还漏数了自己。孩子把她的拇指放到末行，紧挨着自己的那一枚。",
	"homes_arrived": "断后的娘跨过堡门。冬生握住她的手，在自己的指印边给她按了一枚。两人把簿子递还给阿砚，等还没到的人自己来按。",
	"homes_missing": "檐下有人脱了湿鞋，有人替孩子擦头。冬生挨个看过，又把灯移到门外。阿砚把留给他娘的那一行空着。",
	"homes_empty": "第一盏灯点到了天亮，末更还没有一户应名。冬生踮起脚，把灯挂到再高一格的钉子上，好叫桥上的娘看得见。",
	"homes_unknown": "冬生把铜灯耳搁到桌边。这页写了入堡的户数，没逐个留下姓名。阿砚把簿子放平，等后来的人自己来添。",
	"books_full": "三箱都在檐下解了绳。冬生从衣襟里取出油纸，将那半枚印贴回归人簿。他揭开再合一回，说，等娘来，还给她合一遍。",
	"books_arrived": "第三只箱子进了门。冬生扶着箱盖，把怀里的半张油纸贴回簿上。两半红印正好接合。旁边还空着箱位，他替人收好那截箱绳。",
	"books_missing": "抬箱的人散开了。冬生松开箱绳，护着衣襟自己折回去找阿砚。进门的箱子都已揭盖，装簿的那只还没到。他摸摸半张油纸，还是干的。",
	"books_empty": "人散开时，冬生松了箱绳，自己循着灯影折回阿砚身边。檐下的草席还空着。他捏住油纸干净的一角递过去，请阿砚先替他收好。",
	"books_unknown": "檐下晾着送到的纸。冬生怀里那片油纸折了几回，旧账只记着箱数，哪一箱到，哪一箱未到，还得等抬箱人来认。",
}

const KEEPSAKES := {
	"homes_full": "冬生的指印小一圈，娘的指印靠在边上。两个人松开手时，纸让他俩一起带起来了。",
	"homes_arrived": "两个红印挨得近。阿砚扶住纸角，让旁边空着的那几行也平平展展。",
	"homes_missing": "冬生给娘留的纸还干着，桌沿倒叫握灯的那只手蹭出了一点红。",
	"homes_empty": "铜灯耳上露水未干。冬生把灯挪到门口，归人簿这一更的末页还敞着。",
	"homes_unknown": "这页的户数还能辨清，冬生娘的名字要等能认得她的人来添。",
	"books_full": "揭开油纸，簿页上那截指纹细细的。冬生合过两遍，两回都正好。",
	"books_arrived": "末箱盖上还垫着那根细木条。两半指纹合过了，冬生仍把自己的那半贴身收好。",
	"books_missing": "晒簿的席位空着。油纸的折痕已经软了，冬生只让我捏干的那一角。",
	"books_empty": "油纸还带着衣襟里的热气。冬生托我收好，我用手心托着，没去碰那半枚印。",
	"books_unknown": "冬生给娘留的那半枚印，我还认得。旧账未写清装簿的是哪一只箱。",
}

const ENDINGS := {
	"homes_full": "冬生跟娘的指印挨在同一行。娘刚数过身边的孩子，他又攥起她的手，轻轻替她点了一下。",
	"homes_arrived": "冬生娘进了门。她替儿子擦去指尖的朱砂，阿砚替还没报到的人把簿子留在桌上。",
	"homes_missing": "末更已有街坊进门。冬生把灯举高一格，留给娘的那行要等她亲口报到才写。",
	"homes_empty": "末更的灯还挂在桥头。冬生让阿砚先歇一歇，自己听着门外的脚步。",
	"homes_unknown": "末更的户数尚在，哪一户领头、哪一户断后，这页还等当事人来认。",
	"books_full": "冬生把归人簿上的指纹对过两遍。三只书箱都晾在檐下，他还留着油纸，等娘来亲眼看。",
	"books_arrived": "归人簿到了，冬生贴身的半枚红印也有了另一半。还没到的箱号，阿砚抄在旁页。",
	"books_missing": "进门的纸已经摊开，装归人簿的第三箱仍未送达。冬生怀里有一角油纸，要留着往后认。",
	"books_empty": "冬生请阿砚收好那半张油纸。装簿的箱子这一更还没进门，檐下的草席便也不收。",
	"books_unknown": "末更的箱数写得分明，箱号却没有记全。冬生还留着油纸，半个红印认得出。",
}

static func record(progress:Dictionary) -> Dictionary:
	if progress.get("wave")!=2 or progress.get("stage") not in ["report","coda","end"]: return {}
	var route=progress.get("route","")
	var plans=progress.get("plans",[])
	if not plans is Array or plans.size()>3: return {}
	if plans.size()==3:
		if plans[2] not in ["homes","books"] or (route!="" and route!=plans[2]): return {}
		route=plans[2]
	if route not in ["homes","books"]: return {}
	var total:=6 if route=="homes" else 3
	var counts=progress.get("watch_counts",{})
	var result=progress.get("result",{})
	if not counts is Dictionary or not result is Dictionary: return {}
	var chapter=counts.get("2",{})
	if not chapter is Dictionary: return {}
	var arrivals:=-1
	var identity:="unknown"
	for receipt:Dictionary in [result,chapter]:
		if receipt.is_empty(): continue
		if is_same(receipt,result):
			if receipt.get("wave")!=2 or receipt.get("phase","won")!="won": return {}
		if receipt.get("route")!=route or receipt.get("route_total",total)!=total: return {}
		var saved=receipt.get("saved")
		var missed=receipt.get("missed")
		if not _count(saved,total) or not _count(missed,total) or saved+missed!=total: return {}
		if arrivals>=0 and arrivals!=saved: return {}
		arrivals=int(saved)
		if not receipt.has("final_party"): continue
		var party=receipt.final_party
		if not party is Dictionary or not _count(party.get("id"),total-1) or party.id!=total-1: return {}
		var status=party.get("status")
		if status not in ["arrived","scattered"]: return {}
		if (status=="arrived" and saved==0) or (status=="scattered" and missed==0): return {}
		var fact:="arrived" if status=="arrived" else "missing"
		if identity!="unknown" and identity!=fact: return {}
		identity=fact
	if arrivals<0: return {}
	if arrivals==total: identity="arrived"
	elif arrivals==0: identity="missing"
	return {"route":route,"saved":arrivals,"missed":total-arrivals,"identity":identity}

static func _count(value:Variant,upper:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value>=0 and value<=upper and value==int(value)

static func _key(entry:Dictionary) -> String:
	if entry.is_empty(): return ""
	var suffix:String=entry.identity
	if entry.missed==0: suffix="full"
	elif entry.saved==0: suffix="empty"
	return entry.route+"_"+suffix

static func coda_lines(entry:Dictionary) -> Array:
	if entry.is_empty() or entry.identity=="unknown": return []
	return [VOICES[entry.route+"_question"],VOICES[_key(entry)]]

static func report_words(entry:Dictionary,route:String) -> String:
	if entry.is_empty() or entry.route!=route:
		return "冬生把铜灯耳擦干了。阿砚给后来的人留了一张窄凳，门口尚有些记号，得等当事人来认。"
	return REPORT[_key(entry)]

static func keepsake_words(entry:Dictionary,route:String) -> String:
	if entry.is_empty() or entry.route!=route:
		return "阿砚在页边夹了条窄纸。有些记号还待当事人亲口认一认。"
	return KEEPSAKES[_key(entry)]

static func ending_words(entry:Dictionary,route:String) -> String:
	if entry.is_empty() or entry.route!=route:
		return "阿砚把门边的矮凳扶正了。天亮了，有人来时，还能坐下来，亲口说说自己打哪条路走过。"
	return ENDINGS[_key(entry)]
