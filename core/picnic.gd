extends RefCounted

const FLOW = preload("res://core/quest_flow.gd")
const RAIN = preload("res://core/rain_bell.gd")
const CONTENT = preload("res://content/starlight_picnic.json")
const FABRICS = ["leaf","moon","sun"]
const SCENES = ["sunshine","starlight"]
const STEPS = ["cloth","share","scene"]
const REACTIONS = [
	"Pip says, “Save a spot for another picnic!”",
	"Clover stops to smell the flowers.",
	"Ripple plays a tiny drumroll on the tray.",
	"Button snuggles into the soft cloth.",
	"Luna traces a little crescent in the air.",
	"Sunny waves hello to the lights."
]

static func fresh() -> Dictionary:
	return {"version":1,"active":{},"done":{},"next":[[0,0,0],[0,0,0]]}

static func row(group: String, id: String) -> Dictionary:
	return FLOW.rows(CONTENT.data[group]).get(id,{})

static func examples(group: String, band: int) -> Array:
	return CONTENT.data[group].filter(func(item): return item.band == band)

static func start(p: Dictionary, profile: Dictionary) -> bool:
	if not p.active.is_empty():
		return false
	var settings := [RAIN.reading_setting(profile),RAIN.math_setting(profile)]
	var a := {"step":"cloth","cloth":"","moved":[0,0],"undo":[],"read_hint":false,"wrong_cloth":false,"math_hint":false}
	for i in 2:
		var key: String = ["clue","layout"][i]
		var group: String = key+"s"
		var band: int = settings[i].band
		var rows := examples(group,band)
		var index: int = p.next[i][band]
		a[key] = {"v":1,"id":rows[index].id,"band":band,"aid":settings[i].aid}
		if i == 0:
			a.clue.options = options(index,band)
		p.next[i][band] = (index+1)%rows.size()
	p.active = a
	return true

static func options(index: int, band: int) -> Array:
	var shift := (index+band)%3
	# The alternate set reverses the order so a fabric does not always occupy one position.
	var order := FABRICS.duplicate()
	if index%2 == 1:
		order.reverse()
	return order.slice(shift)+order.slice(0,shift)

static func choose(a: Dictionary, id: String) -> bool:
	if a.get("step") != "cloth" or id not in a.clue.options:
		return false
	if id != row("clues",a.clue.id).answer:
		a.wrong_cloth = true
	else:
		a.cloth = id
		a.step = "share"
	return true

static func spec(a: Dictionary) -> Dictionary:
	return row("layouts",a.layout.id)

static func plates(a: Dictionary) -> Array:
	var fixed: Array = spec(a).fixed
	return [int(fixed[0])+int(a.moved[0]),int(fixed[1])+int(a.moved[1])]

static func tray_count(a: Dictionary) -> int:
	var counts := plates(a)
	return int(spec(a).total)-counts[0]-counts[1]

# 0 and 1 are plates. The tray is -1. Only movable berries enter this operation.
static func move(a: Dictionary, from: int, to: int) -> bool:
	if a.get("step") != "share" or from == to or from not in [-1,0,1] or to not in [-1,0,1]:
		return false
	if (from == -1 and tray_count(a) == 0) or (from >= 0 and a.moved[from] == 0):
		return false
	a.undo = a.moved.duplicate()
	if from >= 0:
		a.moved[from] -= 1
	if to >= 0:
		a.moved[to] += 1
	return true

static func undo(a: Dictionary) -> bool:
	if a.get("step") != "share" or a.undo.is_empty():
		return false
	a.moved = a.undo
	a.undo = []
	return true

static func check(a: Dictionary) -> bool:
	if a.get("step") != "share" or plates(a) != normalized(spec(a).target):
		return false
	a.step = "scene"
	a.undo.clear()
	return true

static func finish(p: Dictionary, scene: String) -> bool:
	var a: Dictionary = p.active
	if a.get("step") != "scene" or scene not in SCENES:
		return false
	p.done = {"cloth":a.cloth,"layout":{"v":1,"id":a.layout.id},"plates":plates(a),"scene":scene}
	p.active = {}
	return true

static func feedback(a: Dictionary) -> String:
	var task := spec(a)
	var current := plates(a)
	var total: int = current[0]+current[1]
	var target: int = int(task.target[0]+task.target[1])
	if total == target:
		return "The plates are uneven. Move a berry from the fuller plate." if task.band == 1 else "The total fits. Check how many belong on each plate."
	if total < target:
		return "Add %d more from the tray. Check each plate as you go." % (target-total)
	return "Return %d to the tray. Check what each plate needs." % (total-target)

static func landmark(p: Dictionary) -> String:
	return "basket" if p.active.is_empty() and p.done.is_empty() else "blanket"

static func guidance(a: Dictionary) -> String:
	var task := spec(a)
	if a.math_hint:
		return task.hint
	match a.layout.band:
		0:
			if a.layout.aid:
				return "Count %d for Pip and %d for the leaf. Leave %d in the tray." % [
					task.target[0],task.target[1],task.total-task.target[0]-task.target[1]]
			return "Some berries stay in the tray."
		1:
			return "Match one berry on Pip’s plate with one on the leaf plate."
	if a.layout.aid:
		return "Start at Pip’s fixed %d. Count on to %d as you add to the leaf plate." % [task.fixed[0],task.total]
	return "Leave Pip’s marked berries in place. Use every berry in the tray."

static func cue(p: Dictionary) -> String:
	match p.active.get("step",""):
		"cloth": return "Picnic clue"
		"share": return "Finish the table"
		"scene": return "Choose the scene"
	return ""

static func valid_pair(value, low: Array, high: int) -> bool:
	return value is Array and value.size() == 2 and FLOW.number(value[0],int(low[0]),high) and FLOW.number(value[1],int(low[1]),high)

static func decode(raw) -> Dictionary:
	if not raw is Dictionary or not FLOW.number(raw.get("version"),1,1):
		return {}
	if not raw.get("active") is Dictionary or not raw.get("done") is Dictionary or not raw.get("next") is Array or raw.next.size() != 2:
		return {}
	var p := fresh()
	if not raw.active.is_empty():
		p.active = decode_active(raw.active)
		if p.active.is_empty():
			return {}
	if not raw.done.is_empty():
		var done: Dictionary = raw.done
		var task = done.get("layout")
		if not task is Dictionary or not FLOW.number(task.get("v"),1,1) or not task.get("id") is String:
			return {}
		var layout := row("layouts",task.id)
		if layout.is_empty() or done.get("cloth") not in FABRICS or done.get("scene") not in SCENES or not valid_pair(done.get("plates"),[0,0],20) or normalized(done.plates) != normalized(layout.target):
			return {}
		p.done = {"cloth":done.cloth,"layout":{"v":1,"id":task.id},"plates":layout.target.map(func(n): return int(n)),"scene":done.scene}
	for i in 2:
		if not raw.next[i] is Array or raw.next[i].size() != 3:
			return {}
		for band in 3:
			var rows := examples(["clues","layouts"][i],band)
			var index = raw.next[i][band]
			if not FLOW.number(index,0,rows.size()-1):
				return {}
			p.next[i][band] = int(index)
			var latest: Dictionary = p.active.get(["clue","layout"][i],{})
			if latest.get("band") == band:
				var previous := posmod(int(index)-1,rows.size())
				if latest.id != rows[previous].id or (i == 0 and latest.options != options(previous,band)):
					return {}
			elif p.active.is_empty() and p.done.is_empty() and index != 0:
				return {}
	return p

static func decode_active(raw: Dictionary) -> Dictionary:
	if raw.get("step") not in STEPS:
		return {}
	var a := {"step":raw.step}
	for key in ["read_hint","wrong_cloth","math_hint"]:
		if not raw.get(key) is bool:
			return {}
		a[key] = raw[key]
	for key in ["clue","layout"]:
		var task = raw.get(key)
		if not task is Dictionary or not FLOW.number(task.get("v"),1,1) or not task.get("id") is String or not task.get("aid") is bool:
			return {}
		var item := row(key+"s",task.id)
		if item.is_empty() or task.get("band") != item.band:
			return {}
		a[key] = {"v":1,"id":task.id,"band":int(item.band),"aid":task.aid}
	if not raw.clue.get("options") is Array or raw.clue.options.size() != 3 or not FLOW.unique(raw.clue.options) or not raw.clue.options.all(func(x): return x in FABRICS):
		return {}
	a.clue.options = raw.clue.options.duplicate()
	var layout := spec(a)
	var capacity: int = int(layout.total-layout.fixed[0]-layout.fixed[1])
	if not within_stock(raw.get("moved"),capacity) or not raw.get("undo") is Array:
		return {}
	a.moved = normalized(raw.moved)
	a.undo = []
	if not raw.undo.is_empty():
		if a.step != "share" or not within_stock(raw.undo,capacity):
			return {}
		a.undo = normalized(raw.undo)
		var delta := Vector2i(a.moved[0]-a.undo[0],a.moved[1]-a.undo[1])
		if delta not in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(1,-1),Vector2i(-1,1)]:
			return {}
	var cloth: String = "" if a.step == "cloth" else row("clues",a.clue.id).answer
	if raw.get("cloth") != cloth or (a.step == "cloth" and (a.moved != [0,0] or a.math_hint)):
		return {}
	if a.step == "scene" and plates(a) != normalized(layout.target):
		return {}
	a.cloth = cloth
	return a

static func within_stock(value, capacity: int) -> bool:
	return valid_pair(value,[0,0],capacity) and value[0]+value[1] <= capacity

static func normalized(value: Array) -> Array:
	return value.map(func(n): return int(n))

static func validate(data, file: String) -> Array[String]:
	var errors: Array[String] = []
	var report := func(id, msg): errors.append("%s [%s] %s" % [file,id,msg])
	if not data is Dictionary or data.get("id") != "starlight_picnic" or not FLOW.number(data.get("version"),1,1):
		return ["%s [picnic] unknown identity or version" % file]
	var groups := FLOW.index_groups(data,["choices","clues","layouts"],report)
	if not errors.is_empty():
		return errors
	var choices: Dictionary = groups.choices
	if choices.size() != 3 or not FABRICS.all(func(id): return choices.has(id)):
		report.call(data.id,"expected three distinct fabrics")
		return errors
	var art := []
	var labels := []
	for id in choices:
		var choice: Dictionary = choices[id]
		if not FLOW.text(choice.get("label")) or choice.label.to_lower() != id or not FLOW.asset(choice.get("art")):
			report.call(id,"invalid choice label or art")
		art.append(choice.get("art"))
		labels.append(choice.get("label"))
	if not FLOW.unique(art) or not FLOW.unique(labels):
		report.call(data.id,"fabric pictures and labels must be distinct")
	var read_counts := {}
	var printed := {}
	for clue in groups.clues.values():
		if not reviewed_row(clue) or clue.get("answer") not in FABRICS:
			report.call(clue.id,"invalid band, clue, hint, answer or review")
			continue
		var band := int(clue.band)
		var key := "%d_%s" % [band,clue.answer]
		read_counts[key] = read_counts.get(key,0)+1
		if clue.text in printed:
			report.call(clue.id,"duplicate printed clue")
		printed[clue.text] = true
		if band == 0:
			var initial: String = clue.answer[0].to_upper()
			if clue.get("initial") != initial or initial not in clue.text.replace(".","").split(" "):
				report.call(clue.id,"invalid printed initial")
	var layouts := [[],[],[]]
	for layout in groups.layouts.values():
		if not reviewed_row(layout):
			report.call(layout.id,"invalid band, prompt, hint or review")
			continue
		var band := int(layout.band)
		if not FLOW.number(layout.get("total"),[2,4,11][band],[5,10,20][band]):
			report.call(layout.id,"out-of-band berry total")
			continue
		var total := int(layout.total)
		if not valid_pair(layout.get("fixed"),[0,0],total) or not valid_pair(layout.get("target"),layout.fixed,total):
			report.call(layout.id,"invalid fixed or target plates")
			continue
		var target_sum: int = int(layout.target[0]+layout.target[1])
		var fixed_ok: bool = normalized(layout.fixed) == [0,0] if band != 2 else layout.fixed[0] > 0 and layout.fixed[1] == 0 and layout.fixed[0] == layout.target[0]
		if not fixed_ok or layout.target.has(0) or (target_sum >= total if band == 0 else target_sum != total) or (band == 1 and layout.target[0] != layout.target[1]):
			report.call(layout.id,"impossible distribution, fixed pieces or leftovers")
		var signature := [total,layout.fixed,layout.target]
		if signature in layouts[band]:
			report.call(layout.id,"duplicate distribution in band")
		layouts[band].append(signature)
	for band in 3:
		for id in FABRICS:
			if read_counts.get("%d_%s" % [band,id],0) < 2:
				report.call(id,"need two clues in band %d" % band)
		if layouts[band].size() < 3:
			report.call(data.id,"need three layouts in band %d" % band)
	return errors

static func reviewed_row(item: Dictionary) -> bool:
	return FLOW.number(item.get("band"),0,2) and FLOW.text(item.get("text")) and FLOW.text(item.get("hint")) and item.get("review") in FLOW.REVIEW
