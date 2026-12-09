extends RefCounted

const NOTES := [
	{
		"homes": "小杏说孩子举着红结。我当时踮脚往对岸瞧，笔尖在纸上洇了好大一团。",
		"books": "周叔说朝左。我蘸了点清水在桌上写那个春字，水干了，手还记得往哪儿拐。",
	},
	{
		"homes": "阿缨喊，小像上缺的牙都瞧得见。季叔把嘴抿紧了，眼睛却还笑着呢。",
		"books": "听季叔说要留根白线头，我摸了摸自己的袖口。也有一根，扯到一半，舍不得扯了。",
	},
	{
		"homes": "冬生说第三下慢。我在桌沿敲了两声，手指悬着，那一会儿才真长。",
		"books": "冬生说，半枚印给娘留着。我替他支过箱盖，还记得那根细木条硌手的地方。",
	},
]

static func words(wave: int, route: String) -> String:
	if wave < 0 or wave >= NOTES.size(): return ""
	return NOTES[wave].get(route, "")

static func all_lines() -> Array:
	var lines := []
	for note in NOTES:
		for route in ["homes", "books"]:
			lines.append(["阿砚", note[route]])
	return lines
