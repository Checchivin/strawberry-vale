extends RefCounted

const Flow = preload("res://core/quest_flow.gd")
const Catalogue = preload("res://core/catalogue.gd")
const Lessons = preload("res://core/lessons.gd")
const CONTENT = preload("res://content/rain_bell.json")
const OBJECTS = ["bell","leaf","star"]
const STAGES = ["find","spell","drops","calm"]
const RECIPES = {"chime":"Rain Chime","raft":"Lily Raft"}
const MARKS = ["Circle","Diamond","Triangle"]
const MAX_TURN = 99999998

static func fresh() -> Dictionary:
	return {"grants":0,"built":[],"raft_friend":-1,"encounter":{}}

static func pairs(r: Dictionary) -> int:
	return r.grants-r.built.size()

static func restored(r: Dictionary) -> bool:
	return r.grants > 0

static func available(wins: Array, id: int) -> bool:
	return id == 0 or (id > 0 and id <= wins.size() and wins[id-1] > 0)

static func new_encounter(r: Dictionary, profile: Dictionary, helper: int) -> bool:
	var old: Dictionary = r.encounter
	if (not old.is_empty() and (old.stage != "calm" or old.turn >= MAX_TURN)) or not available(profile.wins,helper):
		return false
	var turn: int = old.get("turn",-1)+1
	var reading := reading_setting(profile)
	var math := math_setting(profile)
	r.encounter = {"version":1,"turn":turn,"stage":"find","helper":helper,"action":fresh_action(),
		"clue":reading_task(reading.band,reading.aid,turn),"math":math_task(math.band,math.aid,turn,math.skill),
		"read_hint":false,"misses":[],"math_hint":false,"checked":-1,"drops":0}
	return true

static func reading_setting(p: Dictionary) -> Dictionary:
	var fixed: int = p.reading.mode
	if fixed >= 0:
		return {"band":fixed,"aid":false}
	for id in ["story","missing_word","initial"]:
		var s: Dictionary = p.learning.skills.get(id,{})
		if not s.get("recent",[]).is_empty() and (id != "story" or s.band == 2):
			return {"band":s.band,"aid":s.aid}
	return {"band":0,"aid":false}

static func math_setting(p: Dictionary) -> Dictionary:
	var fixed: int = p.math.mode
	if fixed >= 0:
		return {"band":fixed,"aid":false,"skill":["count","add","missing_addend"][fixed]}
	for id in ["missing_addend","add","count"]:
		var s: Dictionary = p.learning.skills.get(id,{})
		if not s.get("recent",[]).is_empty() and s.band in Catalogue.SKILLS[id][2]:
			return {"band":s.band,"aid":s.aid,"skill":id}
	return {"band":0,"aid":false,"skill":"count"}

static func reading_task(band: int, aid: bool, turn: int) -> Dictionary:
	# Stable IDs survive content reordering; the v1 puzzle sequence stays fixed.
	var ids := [["letter_b","letter_l","letter_s"],["word_ring","word_veins","word_points"],["story_post","story_twig","story_sky"]]
	var shift := floori(turn/3.0)%3
	return {"id":ids[band][turn%3],"band":band,"aid":aid,"order":OBJECTS.slice(shift)+OBJECTS.slice(0,shift)}

static func clue(id: String) -> Dictionary:
	for row in CONTENT.data.clues:
		if row.id == id:
			return row
	return {}

# These lesson recipes use the same counting, addition and missing-addend arithmetic
# as 0.5. Only the numeric structure is reused. Bell wording and display are local.
static func math_task(band: int, aid: bool, turn: int, skill := "") -> Dictionary:
	if skill.is_empty():
		skill = ["count","add","missing_addend"][band]
	var generator := "missing_addend" if band == 2 else skill
	var index := turn
	if band == 2:
		var total := (12 if aid else 13)+turn%(4 if aid else 7)
		var fixed := (9 if aid else 8)+turn%3
		index = total-2+(fixed-1)*19
	var q := Lessons.new().from_recipe({"v":1,"skill":generator,"band":band,"style":"counter","aid":aid,
		"index":index,"seed":1})
	var fixed: int = q.counter.fixed if band == 2 else 0
	var target := int(q.answer)+fixed
	if skill == "count" and aid:
		target = 2+turn%3
	var a: int = q.counter.fixed if skill == "add" and band < 2 else 0
	var cap: int = mini([5,10,20][band]-fixed,target-fixed+2)
	return {"band":band,"skill":skill,"aid":aid,"fixed":fixed,"target":target,"part":a,"cap":cap}

static func math_line(task: Dictionary) -> String:
	if task.fixed > 0:
		return "%d + ? = %d. How many drops will you add?" % [task.fixed,task.target]
	if task.part > 0:
		return "Put %d + %d drops in the bell." % [task.part,task.target-task.part]
	return "Put %d drops in the bell." % task.target

static func fresh_action() -> Dictionary:
	return {"step":0,"pos":-1,"wrong":false}

static func change_helper(e: Dictionary, wins: Array, helper: int) -> bool:
	if e.stage != "find" or helper == e.helper or not available(wins,helper):
		return false
	e.helper = helper
	e.action = fresh_action()
	return true

static func mark(e: Dictionary) -> int:
	return e.turn%3

static func next_spot(e: Dictionary) -> int:
	return (mark(e)+e.action.step)%3

static func find(e: Dictionary, verb: String, value: int) -> bool:
	if e.stage != "find":
		return false
	var a: Dictionary = e.action
	match verb:
		"trail":
			if e.helper not in [0,1] or value not in [0,1,2]:
				return false
			a.wrong = value != next_spot(e)
			if not a.wrong:
				a.step += 1
		"position":
			if e.helper in [0,1] or value not in [0,1,2] or a.pos == value:
				return false
			a.pos = value
			a.wrong = false
			return true
		"use":
			if e.helper in [0,1,4] or a.pos < 0:
				return false
			a.wrong = a.pos != mark(e)
			if not a.wrong:
				a.step = 1
		"symbol":
			if e.helper != 4 or a.pos < 0 or value not in [0,1,2]:
				return false
			a.wrong = a.pos != mark(e) or value != mark(e)
			if not a.wrong:
				a.step = 1
		_:
			return false
	if a.step == (2 if e.helper in [0,1] else 1):
		e.stage = "spell"
	return true

static func choose_object(e: Dictionary, id: String) -> bool:
	if e.stage != "spell" or id not in OBJECTS or id in e.misses:
		return false
	if id == clue(e.clue.id).answer:
		e.stage = "drops"
	else:
		e.misses.append(id)
	return true

static func hint(e: Dictionary) -> bool:
	if e.stage == "spell" and not e.read_hint:
		e.read_hint = true
	elif e.stage == "drops" and not e.math_hint:
		e.math_hint = true
	else:
		return false
	return true

static func move_drop(e: Dictionary, by: int) -> bool:
	if e.stage != "drops" or by not in [-1,1] or e.drops+by not in range(e.math.cap+1):
		return false
	e.drops += by
	return true

static func ring(r: Dictionary) -> bool:
	var e: Dictionary = r.encounter
	if e.is_empty() or e.stage != "drops":
		return false
	if e.math.fixed+e.drops != e.math.target:
		if e.checked == e.drops:
			return false
		e.checked = e.drops
	else:
		e.stage = "calm"
		r.grants = mini(2,r.grants+1)
	return true

static func craft(r: Dictionary, id: String, helper: int) -> bool:
	if id not in RECIPES or id in r.built or pairs(r) <= 0:
		return false
	r.built.append(id)
	if id == "raft":
		r.raft_friend = helper
	return true

static func number(x, low: int, high: int) -> bool:
	return (x is int or x is float) and x >= low and x <= high and x == int(x)

static func decode(raw, wins: Array) -> Dictionary:
	if not raw is Dictionary or not number(raw.get("grants"),0,2) or not raw.get("built") is Array or not raw.get("encounter") is Dictionary:
		return {}
	var r := fresh()
	r.grants = int(raw.grants)
	for id in raw.built:
		if id not in RECIPES or id in r.built:
			return {}
		r.built.append(id)
	if pairs(r) < 0 or not number(raw.get("raft_friend"),-1,5):
		return {}
	r.raft_friend = int(raw.raft_friend)
	if ("raft" in r.built and not available(wins,r.raft_friend)) or ("raft" not in r.built and r.raft_friend != -1):
		return {}
	if raw.encounter.is_empty():
		return r if r.grants == 0 else {}
	r.encounter = decode_encounter(raw.encounter,wins)
	if r.encounter.is_empty():
		return {}
	var e: Dictionary = r.encounter
	return r if r.grants == mini(2,e.turn+int(e.stage == "calm")) else {}

static func decode_encounter(x: Dictionary, wins: Array) -> Dictionary:
	if not number(x.get("version"),1,1) or not number(x.get("turn"),0,MAX_TURN) or x.get("stage") not in STAGES:
		return {}
	if not number(x.get("helper"),0,5) or not available(wins,int(x.helper)):
		return {}
	var turn := int(x.turn)
	var stage: String = x.stage
	var helper := int(x.helper)
	var a = x.get("action")
	var target := turn%3
	if not a is Dictionary or not number(a.get("step"),0,2) or not number(a.get("pos"),-1,2) or not a.get("wrong") is bool:
		return {}
	var step := int(a.step)
	var pos := int(a.pos)
	var done := stage != "find"
	if helper in [0,1]:
		if pos != -1 or (step == 2) != done:
			return {}
	elif step != int(done) or (done and pos != target) or (a.wrong and pos < 0) or (helper != 4 and a.wrong and pos == target):
		return {}
	if done and a.wrong:
		return {}
	if not valid_recipe(x.get("clue"),turn,true) or not valid_recipe(x.get("math"),turn,false):
		return {}
	var read := reading_task(int(x.clue.band),x.clue.aid,turn)
	var math := math_task(int(x.math.band),x.math.aid,turn,x.math.skill)
	if not x.get("read_hint") is bool or not x.get("math_hint") is bool or not x.get("misses") is Array:
		return {}
	var misses := []
	for id in x.misses:
		if id not in OBJECTS or id in misses or id == clue(read.id).answer:
			return {}
		misses.append(id)
	if stage == "find" and (x.read_hint or not misses.is_empty()):
		return {}
	if not number(x.get("drops"),0,math.cap) or not number(x.get("checked"),-1,math.cap):
		return {}
	var drops := int(x.drops)
	var checked := int(x.checked)
	var needed: int = math.target-math.fixed
	if checked == needed or (stage == "calm" and drops != needed):
		return {}
	if stage in ["find","spell"] and (drops != 0 or checked != -1 or x.math_hint):
		return {}
	return {"version":1,"turn":turn,"stage":stage,"helper":helper,
		"action":{"step":step,"pos":pos,"wrong":a.wrong},"clue":read,"math":math,
		"read_hint":x.read_hint,"misses":misses,"math_hint":x.math_hint,"checked":checked,"drops":drops}

static func valid_recipe(t, turn: int, reading: bool) -> bool:
	if not t is Dictionary or not number(t.get("band"),0,2) or not t.get("aid") is bool:
		return false
	var band := int(t.band)
	if not reading:
		if t.get("skill") not in ["count","add","missing_addend"] or band not in Catalogue.SKILLS[t.skill][2]:
			return false
		if t.aid and band != Catalogue.SKILLS[t.skill][2][0]:
			return false
	if reading and t.aid and band == 2:
		return false
	var expected := reading_task(band,t.aid,turn) if reading else math_task(band,t.aid,turn,t.skill)
	if t.size() != expected.size():
		return false
	for key in expected:
		var value = expected[key]
		if value is int:
			if not number(t.get(key),value,value):
				return false
		elif t.get(key) != value:
			return false
	return true

static func content_valid(content := CONTENT.data) -> bool:
	if not content is Dictionary or content.get("review") not in Flow.REVIEW or not content.get("clues") is Array:
		return false
	var seen := {}
	for row in content.clues:
		if not row is Dictionary or not row.get("id") is String or seen.has(row.id) or row.get("answer") not in OBJECTS:
			return false
		if not number(row.get("band"),0,2) or not row.get("text") is String or not row.get("hint") is String or row.text.is_empty() or row.hint.is_empty():
			return false
		if row.band == 0 and row.answer[0].to_upper() not in row.text:
			return false
		if row.band == 1 and row.text.count("___") != 1:
			return false
		if row.band == 2 and row.text.count(".") != 2:
			return false
		seen[row.id] = row
	for band in 3:
		var answers := []
		for turn in 3:
			var task := reading_task(band,false,turn)
			var row: Dictionary = seen.get(task.id,{})
			if row.is_empty() or int(row.band) != band or row.answer in answers:
				return false
			answers.append(row.answer)
	return seen.size() == 9
