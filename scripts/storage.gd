extends RefCounted

const PATH := "user://filo_v1.json"
const KEY := "uzay_maden_filosu_v1"

static func read() -> Array:
	var records := []
	if OS.has_feature("web"):
		# Browsers may disallow localStorage in private mode.
		var raw = JavaScriptBridge.eval("try { localStorage.getItem('%s') } catch(e) { null }" % KEY)
		if raw is String:
			records.append(JSON.parse_string(raw))
	var paths := [PATH, PATH + ".bak"]
	if OS.has_feature("linux"):
		var legacy := OS.get_data_dir().path_join("godot/app_userdata/Uzay Maden Filosu/filo_v1.json")
		paths.append_array([legacy, legacy + ".bak"])
	for path in paths:
		if FileAccess.file_exists(path):
			records.append(JSON.parse_string(FileAccess.get_file_as_string(path)))
	var valid := records.filter(func(record): return record is Dictionary and record.get("time") is float)
	valid.sort_custom(func(a, b): return a.time > b.time)
	return valid

static func write(data: Dictionary) -> bool:
	var raw := JSON.stringify(data, "", true, true)
	var browser_ok := false
	if OS.has_feature("web"):
		var script := "try {localStorage.setItem('%s', %s); true} catch(e) {false}" % [KEY, JSON.stringify(raw)]
		browser_ok = bool(JavaScriptBridge.eval(script))
	var temp := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if not temp:
		return browser_ok
	temp.store_string(raw)
	temp.flush()
	var result := temp.get_error()
	temp.close()
	if result != OK:
		return browser_ok
	var dir := DirAccess.open("user://")
	if dir.file_exists(PATH) and dir.rename(PATH, PATH + ".bak") != OK:
		return browser_ok
	return dir.rename(PATH + ".tmp", PATH) == OK or browser_ok
