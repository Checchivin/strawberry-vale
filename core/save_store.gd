extends RefCounted

const Explorer = preload("res://core/explorer.gd")
const Village = preload("res://core/village.gd")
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
	if not x is Dictionary or not _num(x.get("version"),1,4):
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
		if not _num(s.get("streak"),0,4) or not _num(s.get("solved")) or not _num(s.get("first"),0,int(s.solved)):
			return {}
		if not _list(s.get("deck"),3) or not s.get("skills") is Dictionary:
			return {}
		for k in ["level","mode","streak","solved","first"]:
			d[subject][k] = int(s[k])
		d[subject].deck = _ints(s.deck)
		for skill in s.skills:
			var allowed := false
			var sets: Array = model.lessons.MATH_TYPES if subject == "math" else model.lessons.READ_TYPES
			for row in sets:
				if skill in row:
					allowed = true
			if not allowed or not _list(s.skills[skill],2) or s.skills[skill][0] > s.skills[skill][1]:
				return {}
			d[subject].skills[skill] = _ints(s.skills[skill])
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
	var r = x.get("run")
	if (x.version == 1 and r == null) or (x.version >= 2 and r is Dictionary and r.is_empty()):
		return d
	if not r is Dictionary or not _num(r.get("id"),1,mini(5,model.rescued()+1)) or not _num(r.get("step"),0,4):
		return {}
	if not _unique(r.get("caught")) or (r.step < 4 and not r.caught.is_empty()):
		return {}
	d.run = {"id":int(r.id),"step":int(r.step),"caught":_ints(r.caught)}
	if r.step < 4:
		if x.version == 1:
			model.prepare()
		else:
			if not _num(r.get("level"),0,2) or not _num(r.get("roll"),1,2147483646) or not _unique(r.get("misses")) or not r.get("helped") is bool:
				return {}
			d.run.merge({"level":int(r.level),"roll":int(r.roll),"misses":_ints(r.misses),"helped":r.helped})
			var q := model.question()
			if d.run.misses.has(q.options.find(q.answer)):
				return {}
	return d

func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() > 150000:
		return {}
	return decode(JSON.parse_string(f.get_as_text()))

func restore() -> Dictionary:
	for path in [slot,slot+".tmp",slot+".bak"]:
		var d := read(path)
		if not d.is_empty():
			if path != slot:
				warning = "Recovered your last working save."
			return d
	if FileAccess.file_exists(slot):
		warning = "Could not read this save. The original will be kept for recovery."
	return Adventure.new().fresh()

func store(d: Dictionary, target := "") -> bool:
	var path := slot if target.is_empty() else target
	var tmp := path+".tmp"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d,"  "))
	f.close()
	if read(tmp).is_empty():
		return false
	var previous := ""
	if FileAccess.file_exists(path):
		previous = path+".bak" if not read(path).is_empty() else path+".unreadable-"+str(Time.get_ticks_usec())
		if DirAccess.rename_absolute(path,previous) != OK:
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp,path) == OK:
		return true
	# A returned failure must not leave a rejected outfit staged for future recovery.
	DirAccess.remove_absolute(tmp)
	if not previous.is_empty():
		DirAccess.rename_absolute(previous,path)
	return false
