extends RefCounted

const MARKS := ["青斜带","白双带","朱角结"]
const WINTER_GREETING := ["冬生","娘，"]
const WINTER_NOTE := "先别烧那截垫凳脚的木头。我学会削木楔了，回来正好试手。你坐稳了再拣豆。要是还有豆子滚下来，我替你一颗颗捡。"
const READING := [WINTER_GREETING[0],WINTER_GREETING[1]+WINTER_NOTE]
const BOXES := [
	{"mark":MARKS[0],"cover":"上河灶房，阿嫂收","from":"船娘阿缨","salutation":"嫂，",
	"body":"上回留给我的饭烘了三遭，连筷子都竖得住。这趟别替我热了，把锅巴留一角。我收了缆，自己蹲灶口蘸汤吃。",
	"after":"灶房的人拿锅铲顺着铁锅划了一圈。划到最脆的那一角，手停住了。"},
	{"mark":MARKS[1],"cover":"纸坊巷，给补书的爹","from":"季家女儿","salutation":"爹，",
	"body":"你嫌我画人，总把两只鞋尖画岔。那年你背我走雨路，脚原就是这样搁的，一只让开水洼，一只踩住石头。我又照样画了一双，你翻过来瞧。",
	"after":"季师傅把纸翻过来。两个鞋尖一左一右，他伸出食指和中指，在中间走了一步。"},
	{"mark":MARKS[2],"cover":"里巷拣豆的娘亲收","from":"冬生托阿砚执笔","salutation":WINTER_GREETING[1],
	"body":WINTER_NOTE,
	"after":"冬生娘从灶口那把引火柴里抽回半截木头，搁在窗台上。又有一颗豆子滚到脚边，她笑了一声，弯腰去捡。"},
]
