extends RefCounted

# These neighbors and their books belong to the fictional third watch.
const ROLL := {
	"homes": [
		{"number":"第一户","name":"挑饭的桂嫂",
		"departure":"桂嫂拿两根筷子别住篮盖，走了两步又停下，侧耳听碗还磕不磕。",
		"arrived":"桂嫂一进门就拔了筷子，揭盖喊声开饭。大伙儿齐齐抬头，她自己先笑了。",
		"scattered":"我把门边的空碗一只只扣好。等桂嫂来，伸手就能把饭篮搁下。"},
		{"number":"第二户","name":"阿满兄妹",
		"departure":"阿满把妹妹背起来。她抱牢了哥哥的脖子，还腾出一只手替他拨开眼前的头发。",
		"arrived":"阿满在槛内弯了好一会儿腰。妹妹早落了地，他还两只手朝后托着。",
		"scattered":"我想给兄妹俩找处歇脚的地方，才发现门内那条长凳，矮些的孩子够不着地。"},
		{"number":"第三户","name":"修伞的陈伯",
		"departure":"陈伯举起一把收拢的油纸伞，叫小孙女只管认那块蓝补丁，别认错了爷爷。",
		"arrived":"蓝补丁刚进门，陈伯的小孙女就伸手去够。他把伞倒过来，让她攥住了。",
		"scattered":"檐下靠着几把湿伞。我挨把看了一遍，还没瞧见陈伯那块蓝布。"},
		{"number":"第四户","name":"补鞋的阿禾",
		"departure":"阿禾把一双纸鞋样夹进衣襟，一只朝左，一只朝右，两个鞋尖露在外头。",
		"arrived":"阿禾进门就拿鞋样比我的脚。她说，你这双还穿得，先给孩子做。",
		"scattered":"门口那张矮凳还空着。我蹲下去，把给阿禾留的一团鞋线捡回凳上。"},
		{"number":"第五户","name":"卖豆腐的方婶",
		"departure":"方婶把豆腐包在纱布里。她说天地下最不好担的就是这个，催也只能慢慢走。",
		"arrived":"方婶在门里搁下担子。我替她揭开纱布，豆腐角上还留着一个小指头印。",
		"scattered":"门边有块搁担子的平石头。我替方婶拂了拂，手掌上全是凉露水。"},
		{"number":"第六户","name":"冬生娘",
		"departure":"冬生敲完两下铜灯耳，把手悬了一会儿。断后的娘隔着河，也把第三下留了留。",
		"arrived":"冬生娘把拇指按在儿子的小印旁边。她抬手的时候，冬生赶紧扶住被带起来的簿页。",
		"scattered":"冬生又把灯往门外挪了一格。我替他按住簿角，给娘的那一行还敞着。"},
	],
	"books": [
		{"number":"第一箱","name":"孩子们的习字纸",
		"departure":"习字纸拿旧布裹了三层。最外头透着个黑点，写字的孩子说那是他把墨滴穿了。",
		"arrived":"一叠习字纸晾上了檐下的绳。头一张被风翻过去，背面还有个写反了的山字。",
		"scattered":"我把晾习字纸的草绳系紧。檐下风大，空绳打在柱上，轻轻响了一下。"},
		{"number":"第二箱","name":"渡口水痕册",
		"departure":"渡口的水痕册记着水涨到谁家第几级台阶。老船工翻到自家那页，用干草夹住。",
		"arrived":"水痕册摊在我膝头。一个孩子指着纸上的墨线说，这么高，水就进我家灶膛啦。",
		"scattered":"给水痕册留的长凳还是空的。我拧了把抹布，一小汪水慢慢洇进木纹里。"},
		{"number":"第三箱","name":"归人簿",
		"departure":"冬生把半张油纸收进衣襟。我往箱口垫了根木条，免得盖子蹭花簿上的半枚印。",
		"arrived":"归人簿摊开了。冬生把油纸往左挪了一点，两半指纹就接上了。",
		"scattered":"冬生把油纸沿原来的折痕叠好。我替他看着门边那张草席，装簿子的箱还没到。"},
	],
}

const VOICE_IDS := {"homes":[3,5],"books":[1,2]}

static func entry(route:String,id:int) -> Dictionary:
	if not ROLL.has(route) or id<0 or id>=ROLL[route].size(): return {}
	return ROLL[route][id].duplicate()

static func messenger(route:String,id:int) -> String:
	var slip:=entry(route,id)
	if slip.is_empty(): return ""
	if route=="books": return ["写字的孩子","老船工","阿砚"][id]
	return "阿满" if id==1 else slip.name
