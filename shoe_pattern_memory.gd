extends RefCounted
## One completed exercise is kept with the profile's extras, outside its campaign.

const SECTION := "drills"
const KEY := "last_shoe_fitting"

static func checked(raw: Variant) -> Dictionary:
	if not raw is Dictionary or raw.get("v") != 1: return {}
	var count: Variant = raw.get("steps")
	if not count is int or count < 0 or count > 3: return {}
	if not raw.get("interrupted") is bool: return {}
	var kind: Variant = raw.get("ending")
	if kind not in ["fit","held","lost"]: return {}
	if (kind == "fit" and count != 3) or (kind == "held" and count == 3): return {}
	return {"v":1,"ending":kind,"steps":count,"interrupted":raw.interrupted}

static func read(path: String) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path) != OK: return {}
	return checked(file.get_value(SECTION, KEY, {}))

static func keep(path: String, ending: String, record: Dictionary) -> bool:
	var item := checked({"v":1,"ending":ending,"steps":record.get("steps"),"interrupted":record.get("interrupted")})
	if item.is_empty(): return false
	var file := ConfigFile.new()
	var err := file.load(path)
	if err != OK and err != ERR_FILE_NOT_FOUND: return false
	if file.get_value(SECTION, KEY, {}) == item: return true
	file.set_value(SECTION, KEY, item)
	var scratch := "%s.shoe-%d-%d.tmp" % [path,OS.get_process_id(),Time.get_ticks_usec()]
	var written := file.save(scratch)
	if written == OK: written = DirAccess.rename_absolute(scratch,path)
	if written != OK and FileAccess.file_exists(scratch): DirAccess.remove_absolute(scratch)
	return written == OK
