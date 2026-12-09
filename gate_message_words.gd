extends RefCounted

# The first line belongs to the person at the quay. Wenxi speaks both tape
# variants later, using the gate roll for the outcome of that particular party.
const MESSAGES := {
	"homes": [
		{"request":"叫阿砚把碗摆好。筷子在我篮盖上。",
		"arrived":"桂嫂的筷子是拿来别篮盖的。到了门里，她拔筷子喊开饭，等着应名的人全抬了头。阿砚连她那一笑都记下了。",
		"scattered":"桂嫂还没应名。阿砚把碗都扣好了。我把她的原话录在这儿，筷子在我篮盖上。"},
		{"request":"门槛高，劳你叫阿砚先接我妹妹。",
		"arrived":"阿满说，先接我妹妹。阿砚记下来的那一刻，妹妹已经落地了，哥哥还弓着腰，两只手都朝后托着。",
		"scattered":"阿满叫人先接妹妹。门边记的是一条长凳，小孩子坐上去脚够不着地。这一更，兄妹俩还没点到。"},
		{"request":"跟我孙女说，找那瓣蓝布，爷爷举着呢。",
		"arrived":"陈伯怕孙女认错伞。她一伸手，他就把伞头朝下递。她够得着那块蓝布了。陈伯这一声到，我照簿念了。",
		"scattered":"爷爷举着呢。这五个字是陈伯在埠头说的。阿砚后来在檐下挨把找过伞，到收更也没见那块蓝布。"},
		{"request":"替我问问阿砚，哪个孩子等着穿新鞋？",
		"arrived":"阿禾托我问，谁等着穿新鞋。到了门里，她倒先拿阿砚的脚比了比。簿上记着她的话，你这双还穿得。",
		"scattered":"阿禾问起的那双小脚，我没能给她量。收更时阿砚把一团鞋线搁回矮凳上，给她留的位置还在。"},
		{"request":"跟阿砚说，那块平石头给我留着搁担子。",
		"arrived":"方婶一路惦记搁担子的地方。到了门里，阿砚替她揭开纱布，豆腐角上留着个小指头印。我把这句也念进来。",
		"scattered":"方婶要的那块平石头，阿砚替她擦过了，一手的露水。卖豆腐的方婶，这一更，门里还没报到她的名字。"},
		{"request":"替我告诉冬生，头两下娘都听清啦。",
		"arrived":"头两下娘都听清啦。冬生娘让我带的就是这句。末更簿上，娘的指印挨着儿子的，两个人的手把纸都带起来了。",
		"scattered":"冬生，头两下娘都听清啦。这句我替她存着。阿砚收更时，孩子又把灯往门外挪了一格。娘的那行还空着。"},
	],
	"books": [
		{"request":"跟先生说，我那个山写反了，也给我留着。",
		"arrived":"有个孩子舍不得他写反的山。第一箱习字纸进了门，风把头一张翻过去。乔宁，你看，那个山字原来在背面。",
		"scattered":"第一箱是孩子们的字。收更时，檐下只有晾纸的空绳。我能留下那孩子自己说的这句，山写反了，也给我留着。"},
		{"request":"跟阿砚说，干草夹的那页才是我家。",
		"arrived":"老船工拿干草夹了自家那页。册子到了，一个孩子指给阿砚看，水到这儿就进我家灶膛了。这一句我也舍不得剪。",
		"scattered":"老船工叫阿砚认那根干草。这一更水痕册还没到，草夹在哪一级台阶，我没有翻到，带子里也就念不出来。"},
		{"request":"劳你跟抬箱的说，盖下的小木条别抽。",
		"arrived":"阿砚怕蹭花簿上那半枚印，拿木条支住箱盖。末箱送到，冬生把油纸挪过去，两截指纹一条条接上了。",
		"scattered":"阿砚嘱咐，盖下的小木条别抽。到收更，给第三箱留的草席还空着。那半枚印晾干了没有，我也不知道。"},
	],
}

static func line(route:String,id:int) -> String:
	if not MESSAGES.has(route) or id<0 or id>=MESSAGES[route].size(): return ""
	return MESSAGES[route][id].request

static func recording(route:String,id:int,state:String) -> String:
	if state not in ["arrived","scattered"] or line(route,id).is_empty(): return ""
	return MESSAGES[route][id][state]
