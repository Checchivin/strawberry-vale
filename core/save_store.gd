extends RefCounted

const Moonbridge = preload("res://core/moonbridge.gd")
const Picnic = preload("res://core/picnic.gd")
const Explorer = preload("res://core/explorer.gd")
const Delivery = preload("res://core/delivery.gd")
const RainBell = preload("res://core/rain_bell.gd")
const Village = preload("res://core/village.gd")
const Catalogue = preload("res://core/catalogue.gd")
const Learning = preload("res://core/learning.gd")
const Adventure = preload("res://core/adventure.gd")
var slot := "user://vale-v2.json"
var warning := ""

func _num(x, low := 0, high := 99999999) -> bool:
	return (x is int or x is float) and x >= low and x <= high and x == int(x)

func _list(a, length: int, minimum := 0, maximum := 99999999) -> bool:
	if not a is Array or a.size() != length:
		return false
	for x in a:
		if not _num(x,minimum,maximum):
			return false
	return true

func _unique(a) -> bool:
	return a is Array and a.size() <= 2 and _list(a,a.size(),0,2) and (a.size() < 2 or a[0] != a[1])

func _ints(a: Array) -> Array:
	return a.map(func(x): return int(x))

# Whitelist recognized values. Never interpret user save fields as scripts or resources.
func decode(x) -> Dictionary:
	if not x is Dictionary or not _num(x.get("version"),1,9):
		return {}
	if not _list(x.get("wins"),5) or not _list(x.get("garden"),5,-1,9):
		return {}
	if not _num(x.get("stars")) or not x.get("sound") is bool:
		return {}
	var model := Adventure.new()
	var d := model.data
	d.wins = _ints(x.wins)
	d.garden = _ints(x.garden)
	for i in 5:
		if d.wins[i] > 0 and i > 0 and d.wins[i-1] == 0:
			return {}
		if d.garden[i] != -1 and (d.wins[i] == 0 or not d.garden[i] in [2*i,2*i+1]):
			return {}
	if not _num(x.get("hero"),0,model.rescued()):
		return {}
	d.hero = int(x.hero)
	d.stars = int(x.stars)
	d.sound = x.sound
	if x.version >= 2:
		if not _list(x.get("trails"),2) or not x.get("motion") is bool:
			return {}
		d.trails = _ints(x.trails)
		d.motion = x.motion
	for subject in ["math","reading"]:
		var s = x.get(subject)
		if not s is Dictionary or not _num(s.get("level"),0,2) or not _num(s.get("mode"),-1,2):
			return {}
		if (x.version < 5 and not _num(s.get("streak"),0,4)) or not _num(s.get("solved")) or not _num(s.get("first"),0,int(s.solved)):
			return {}
		if not _list(s.get("deck"),3) or not s.get("skills") is Dictionary:
			return {}
		for k in ["level","mode","solved","first"]:
			d[subject][k] = int(s[k])
		d[subject].deck = _ints(s.deck)
		for skill in s.skills:
			var id = skill if x.version >= 5 else Catalogue.LEGACY.get(skill,"")
			if id not in Catalogue.ids(subject) or not _list(s.skills[skill],2) or s.skills[skill][0] > s.skills[skill][1]:
				return {}
			d[subject].skills[id] = _ints(s.skills[skill])
	if x.version >= 5:
		d.learning = _learning(x.get("learning"),model)
		if d.learning.is_empty():
			return {}
	if x.version >= 3:
		d.village = Village.decode(x.get("village"))
		if d.village.is_empty():
			return {}
	if x.version >= 4:
		if x.get("play_mode") not in Explorer.MODES:
			return {}
		d.play_mode = x.play_mode
		d.appearance = Explorer.decode(x.get("appearance"),d)
		if d.appearance.is_empty():
			return {}
	if x.version >= 6:
		d.rain = RainBell.decode(x.get("rain"),d.wins)
		if d.rain.is_empty():
			return {}
	if x.version >= 7:
		d.post = Delivery.decode(x.get("post"))
		if d.post.is_empty():
			return {}
	if x.version >= 8:
		d.marsh = Moonbridge.decode(x.get("marsh"))
		if d.marsh.is_empty():
			return {}
	if x.version >= 9:
		d.picnic = Picnic.decode(x.get("picnic"))
		if d.picnic.is_empty():
			return {}
	var r = x.get("run")
	if (x.version == 1 and r == null) or (x.version >= 2 and r is Dictionary and r.is_empty()):
		return d
	if not r is Dictionary or not _num(r.get("id"),1,mini(5,model.rescued()+1)) or not _num(r.get("step"),0,4):
		return {}
	if not _unique(r.get("caught")) or (r.step < 4 and not r.caught.is_empty()):
		return {}
	d.run = {"id":int(r.id),"step":int(r.step),"caught":_ints(r.caught)}
	if r.step < 4:
		var subject := "math" if int(r.step)%2 == 0 else "reading"
		if x.version >= 5:
			var task := _recipe(r.get("task"),model,Learning.RESCUE)
			if task.is_empty() or Catalogue.SKILLS[task.skill][1] != subject:
				return {}
			var item := _item(r,model.lessons.from_recipe(task))
			if item.is_empty():
				return {}
			d.run.task = task
			d.run.merge(item)
			if task.v == 0 and task.index != d[subject].deck[task.band]:
				return {}
		else:
			var level: int = d[subject].level if d[subject].mode == -1 else d[subject].mode
			var seed := model.next_seed()
			d.run.merge(Adventure.item_state())
			if x.version != 1:
				if not _num(r.get("level"),0,2) or not _num(r.get("roll"),1,2147483646) or not _unique(r.get("misses")) or not r.get("helped") is bool:
					return {}
				if not r.misses.is_empty() and not r.helped:
					return {}
				level = int(r.level)
				seed = int(r.roll)
				d.run.misses = _ints(r.misses)
				d.run.wrong = not r.misses.is_empty()
				# v2–v4 combined both flags; a miss obscures whether Hint was also used.
				d.run.hinted = r.helped and not d.run.wrong
			var index: int = d[subject].deck[level]
			var q := model.lessons.make(subject,level,index,seed)
			d.run.task = {"v":0,"skill":Catalogue.LEGACY[q.type],"subject":subject,"band":level,
				"index":index,"seed":seed}
			if d.run.misses.has(q.options.find(q.answer)):
				return {}
	elif x.version >= 5 and (r.has("task") or r.has("hinted")):
		return {}
	return d

func _learning(x, model: Adventure) -> Dictionary:
	if not x is Dictionary or (x.get("focus") != "" and not Catalogue.SKILLS.has(x.get("focus"))):
		return {}
	if not _list(x.get("cursor"),2) or not _num(x.get("practice_cursor"),0,MAX_PRACTICE) or not x.get("skills") is Dictionary:
		return {}
	var result := Learning.fresh()
	result.focus = x.focus
	result.cursor = _ints(x.cursor)
	result.practice_cursor = int(x.practice_cursor)
	for id in x.skills:
		if not Catalogue.SKILLS.has(id):
			return {}
		var s = x.skills[id]
		var spec: Array = Catalogue.SKILLS[id]
		if not s is Dictionary or not _num(s.get("band"),0,2) or int(s.band) not in spec[2] or not _num(s.get("epoch")) or not s.get("aid") is bool:
			return {}
		if s.aid and (s.band != spec[2][0] or s.epoch == 0):
			return {}
		var subject_index := 0 if spec[1] == "math" else 1
		if not _num(s.get("last"),0,result.cursor[subject_index]) or not _num(s.get("items"),0,s.last):
			return {}
		if not s.get("recent") is Array or s.recent.size() > Learning.HISTORY:
			return {}
		var recent := []
		var highest_epoch := -1
		for row in s.recent:
			if not row is Array or row.size() != 5 or not _num(row[0],0,2) or int(row[0]) not in spec[2] or not _num(row[1],0,2) or not row[2] is bool or not _num(row[3],0,1) or not _num(row[4],-1,s.epoch):
				return {}
			if (row[1] == Learning.INDEPENDENT and row[2]) or (row[1] == Learning.PROMPTED and not row[2]):
				return {}
			if row[4] >= 0 and (row[4] < highest_epoch or (row[4] == s.epoch and row[0] != s.band)):
				return {}
			if row[4] >= 0:
				highest_epoch = int(row[4])
			recent.append([int(row[0]),int(row[1]),row[2],int(row[3]),int(row[4])])
		result.skills[id] = {"band":int(s.band),"epoch":int(s.epoch),"aid":s.aid,
			"last":int(s.last),"items":int(s.items),"recent":recent}
	if not x.get("practice") is Dictionary:
		return {}
	# Task epochs are checked against the decoded skill states.
	model.data.learning = result
	if not x.practice.is_empty():
		result.practice = _practice(x.practice,model)
		if result.practice.is_empty():
			return {}
	return result

const MAX_PRACTICE = 33333333

func _recipe(t, model: Adventure, source: int) -> Dictionary:
	if not t is Dictionary or not _num(t.get("v"),0,1) or not Catalogue.SKILLS.has(t.get("skill")):
		return {}
	if not _num(t.get("seed"),1,2147483646) or not _num(t.get("index")):
		return {}
	var spec: Array = Catalogue.SKILLS[t.skill]
	if not _num(t.get("band"),0,2) or int(t.band) not in spec[2]:
		return {}
	var normalized := {"v":int(t.v),"skill":t.skill,"band":int(t.band),"seed":int(t.seed),"index":int(t.index)}
	if t.v == 0:
		if source != Learning.RESCUE or t.get("subject") != spec[1]:
			return {}
		normalized.subject = spec[1]
		var q := model.lessons.from_recipe(normalized)
		return normalized if Catalogue.LEGACY.get(q.type) == t.skill else {}
	var s: Dictionary = model.data.learning.skills.get(t.skill,{})
	if s.is_empty() or t.get("style") != spec[5][source] or not _num(t.get("epoch"),-1,s.epoch) or not t.get("aid") is bool:
		return {}
	if t.aid and (t.epoch < 1 or t.band != spec[2][0]):
		return {}
	if t.epoch >= 0 and t.epoch == s.epoch and (t.band != s.band or t.aid != s.aid):
		return {}
	if source == Learning.RESCUE and (s.last <= 0 or t.index != s.items-1):
		return {}
	normalized.merge({"epoch":int(t.epoch),"aid":t.aid,"style":t.style})
	return normalized

func _item(r: Dictionary, q: Dictionary) -> Dictionary:
	for key in ["hinted","wrong","bundle"]:
		if not r.get(key) is bool:
			return {}
	if not _unique(r.get("misses")) or not r.get("tiles") is Array or not r.get("marked") is Array:
		return {}
	if (not r.misses.is_empty() and (not r.wrong or r.misses.has(q.options.find(q.answer)))):
		return {}
	if r.wrong and r.misses.is_empty() and not (q.has("counter") or q.has("tiles") or q.has("evidence")):
		return {}
	if (q.has("tiles") or (q.has("counter") and q.counter.direct)) and not r.misses.is_empty():
		return {}
	if not _num(r.get("moved"),0,q.get("counter",{}).get("max",0)) or (r.bundle and not q.get("counter",{}).get("bundle",false)):
		return {}
	if not _num(r.get("evidence"),-1,1 if q.has("evidence") else -1):
		return {}
	if r.tiles.size() > q.get("solution",[]).size():
		return {}
	if not r.tiles.is_empty() and (not _list(r.tiles,r.tiles.size(),0,q.tiles.size()-1) or Catalogue.ArrayTools.unique_count(r.tiles) != r.tiles.size()):
		return {}
	if not r.marked.is_empty():
		if q.type != "Counting" or q.has("counter") or r.marked.size() > q.marks or not _list(r.marked,r.marked.size(),0,q.marks-1):
			return {}
		if Catalogue.ArrayTools.unique_count(r.marked) != r.marked.size():
			return {}
	return {"marked":_ints(r.marked),"hinted":r.hinted,"wrong":r.wrong,"misses":_ints(r.misses),"bundle":r.bundle,
		"moved":int(r.moved),"tiles":_ints(r.tiles),"evidence":int(r.evidence)}

func _practice(r: Dictionary, model: Adventure) -> Dictionary:
	if not Catalogue.SKILLS.has(r.get("skill")) or not _num(r.get("step"),0,3) or not _num(r.get("companion"),0,model.rescued()):
		return {}
	if not r.get("tasks") is Array or r.tasks.size() != 3 or not r.get("results") is Array or r.results.size() != int(r.step):
		return {}
	var round_data := {"skill":r.skill,"companion":int(r.companion),"step":int(r.step),"tasks":[],"results":[]}
	var first: int = (model.data.learning.practice_cursor-1)*3
	for i in 3:
		var t := _recipe(r.tasks[i],model,Learning.PRACTICE)
		if t.is_empty() or t.skill != r.skill or t.index != first+i:
			return {}
		if i > 0 and (t.band != round_data.tasks[0].band or t.epoch != round_data.tasks[0].epoch or t.aid != round_data.tasks[0].aid):
			return {}
		round_data.tasks.append(t)
	for result in r.results:
		if not result is Array or result.size() != 2 or not _num(result[0],0,2) or not result[1] is bool:
			return {}
		if (result[0] == Learning.INDEPENDENT and result[1]) or (result[0] == Learning.PROMPTED and not result[1]):
			return {}
		round_data.results.append([int(result[0]),result[1]])
	if r.step < 3:
		var expected: Dictionary = round_data.tasks[round_data.step]
		if _recipe(r.get("task"),model,Learning.PRACTICE) != expected:
			return {}
		var item := _item(r,model.lessons.from_recipe(expected))
		if item.is_empty():
			return {}
		round_data.task = expected
		round_data.merge(item)
	elif r.has("task") or r.has("hinted"):
		return {}
	return round_data

const MAX_BYTES = 150000
const LIVE_FILE = "vale-v2.json"
const PLAYTEST_FOLDERS = {"sample":"Playtest/Sample adventure","controller":"Playtest/Controller check"}

func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() > MAX_BYTES:
		return {}
	return decode(JSON.parse_string(f.get_as_text()))

func profile_root() -> String:
	return "user://"

func select_playtest(mode: String) -> bool:
	if not PLAYTEST_FOLDERS.has(mode):
		return false
	slot = profile_root().path_join(PLAYTEST_FOLDERS[mode]).path_join(LIVE_FILE)
	return DirAccess.make_dir_recursive_absolute(slot.get_base_dir()) == OK

func backup_folder() -> String:
	return profile_root().path_join("Playtest/Backups")

func managed_path(path: String) -> bool:
	var roots := [slot,profile_root().path_join(LIVE_FILE)]
	for folder in PLAYTEST_FOLDERS.values():
		roots.append(profile_root().path_join(folder).path_join(LIVE_FILE))
	var target := canonical_path(path).to_lower()
	if target.is_empty():
		return true
	for root in roots:
		var primary := canonical_path(root).to_lower()
		var sibling := canonical_path(root.get_base_dir()).path_join(root.get_file()).to_lower()
		for base in [primary,sibling]:
			if target == base or target.begins_with(base+"."):
				return true
		for suffix in [".tmp",".bak"]:
			if target == canonical_path(root+suffix).to_lower():
				return true
	return false

# Follow links in each existing path component. Save dialogs can return aliases
# such as /tmp or a symlink to a managed profile directory.
func canonical_path(path: String) -> String:
	var absolute := ProjectSettings.globalize_path(path).simplify_path()
	if not absolute.is_absolute_path():
		return ""
	for pass_index in 24:
		var parts := absolute.split("/",false)
		var parent := "/" if absolute.begins_with("/") else parts[0]+"/"
		var first := 0 if absolute.begins_with("/") else 1
		var redirected := false
		for i in range(first,parts.size()):
			var dir := DirAccess.open(parent)
			if dir != null and dir.is_link(parts[i]):
				var link := dir.read_link(parts[i])
				var destination := link if link.is_absolute_path() else parent.path_join(link)
				absolute = destination.path_join("/".join(parts.slice(i+1))).simplify_path() if i+1 < parts.size() else destination.simplify_path()
				redirected = true
				break
			parent = parent.path_join(parts[i])
		if not redirected:
			return absolute
	return ""

func has_profile() -> bool:
	var folder := DirAccess.open(slot.get_base_dir())
	var name := slot.get_file()
	if folder == null:
		return false
	for suffix in ["",".tmp",".bak"]:
		if folder.file_exists(name+suffix) or folder.dir_exists(name+suffix):
			return true
	for file in folder.get_files():
		for prefix in [".writing-",".backing-up-",".unreadable-"]:
			if file.begins_with(name+prefix):
				return true
	return false

func restore() -> Dictionary:
	warning = ""
	for path in [slot,slot+".tmp",slot+".bak"]:
		var d := read(path)
		if not d.is_empty():
			if path != slot:
				warning = "Recovered your last working save. Save a separate copy in Parent settings."
			return d
	if has_profile():
		warning = "Save files were found, but none could load. The originals are kept. You can import a backup."
	return Adventure.new().fresh()

func store(d: Dictionary, target := "") -> bool:
	var path := slot if target.is_empty() else target
	var bytes := JSON.stringify(d).to_utf8_buffer()
	if bytes.size() > MAX_BYTES:
		return false
	var stage := transaction_path(path,"writing")
	if not write_bytes(stage,bytes) or read(stage).is_empty():
		DirAccess.remove_absolute(stage)
		return false
	if not prepare_previous(path):
		DirAccess.remove_absolute(stage)
		return false
	# Both paths are siblings on the same filesystem. Recovery never considers
	# uncommitted staging files, including after a failed replacement.
	var committed := rename_file(stage,path) == OK
	if not committed:
		DirAccess.remove_absolute(stage)
		return false
	return true

func prepare_previous(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	var primary := read(path)
	if primary.is_empty():
		return archive_unreadable(path,path,"primary")
	var backup := path+".bak"
	var staged_backup := transaction_path(path,"backing-up")
	var bytes := FileAccess.get_file_as_bytes(path)
	var ready := write_bytes(staged_backup,bytes) and read(staged_backup) == primary
	if ready and FileAccess.file_exists(backup) and read(backup).is_empty():
		ready = archive_unreadable(backup,path,"backup")
	if not ready or rename_file(staged_backup,backup) != OK:
		DirAccess.remove_absolute(staged_backup)
		return false
	# The main file and backup now hold the same validated profile. Retire a
	# legacy temporary file before it could mask that backup after interruption.
	return prune_legacy_tmp(path)

func prune_legacy_tmp(path: String) -> bool:
	var tmp := path+".tmp"
	if not FileAccess.file_exists(tmp):
		return true
	if read(tmp).is_empty():
		return archive_unreadable(tmp,path,"temporary")
	return DirAccess.remove_absolute(tmp) == OK

func archive_unreadable(from: String, path: String, role: String) -> bool:
	return rename_file(from,transaction_path(path,"unreadable-"+role)) == OK

func transaction_path(path: String, kind: String) -> String:
	var candidate := "%s.%s-%d-%d" % [path,kind,OS.get_process_id(),Time.get_ticks_usec()]
	while FileAccess.file_exists(candidate) or DirAccess.dir_exists_absolute(candidate):
		candidate += "-"
	return candidate

func write_bytes(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.flush()
	var good := file.get_error() == OK
	file.close()
	return good and FileAccess.get_file_as_bytes(path) == bytes

func rename_file(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from,to)
