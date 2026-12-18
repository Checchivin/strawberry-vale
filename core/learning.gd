extends RefCounted

const Catalogue = preload("res://core/catalogue.gd")
const HISTORY = 8
const MAX_NUMBER = 99999999
const INDEPENDENT = 0
const PROMPTED = 1
const RETRY = 2
const RESCUE = 0
const PRACTICE = 1

static func fresh() -> Dictionary:
	return {"focus":"","skills":{},"cursor":[0,0],"practice_cursor":0,"practice":{}}

static func skill_state(id: String) -> Dictionary:
	return {"band":Catalogue.SKILLS[id][2][0],"aid":false,"epoch":0,"recent":[],"last":0,"items":0}

static func settings(data: Dictionary, id: String) -> Dictionary:
	return data[Catalogue.SKILLS[id][1]]

static func eligible(data: Dictionary, id: String) -> bool:
	if not Catalogue.SKILLS.has(id):
		return false
	var mode: int = settings(data,id).mode
	return mode == -1 or mode in Catalogue.SKILLS[id][2]

static func state(data: Dictionary, id: String) -> Dictionary:
	if not data.learning.skills.has(id):
		data.learning.skills[id] = skill_state(id)
	return data.learning.skills[id]

static func select(data: Dictionary, subject: String) -> String:
	var pool := Catalogue.ids(subject,data[subject].mode)
	var subject_index := 0 if subject == "math" else 1
	var turn: int = data.learning.cursor[subject_index]
	var oldest := ""
	var priority := ""
	var oldest_time := MAX_NUMBER+1
	var priority_time := MAX_NUMBER+1
	for id in pool:
		var s: Dictionary = data.learning.skills.get(id,skill_state(id))
		if s.last == turn and turn > 0 and pool.size() > 1:
			continue
		var waiting := false
		for pre in Catalogue.SKILLS[id][3]:
			if pre in pool and data.learning.skills.get(pre,{}).get("last",0) == 0 and data.learning.skills.get(pre,{}).get("recent",[]).is_empty():
				waiting = true
		if waiting:
			continue
		if s.last < oldest_time:
			oldest = id
			oldest_time = s.last
		if s.recent.is_empty():
			continue
		var last: Array = s.recent.back()
		var wants_practice: bool = last[1] != INDEPENDENT
		if turn % 6 in [2,5] and wants_practice == (turn%6 == 2) and s.last < priority_time:
			priority = id
			priority_time = s.last
	return priority if not priority.is_empty() else (oldest if not oldest.is_empty() else pool[0])

static func recipe(data: Dictionary, id: String, source: int, index: int, seed: int) -> Dictionary:
	var spec: Array = Catalogue.SKILLS[id]
	var s := state(data,id)
	var mode: int = data[spec[1]].mode
	var style: String = spec[5][1] if source == PRACTICE else spec[5][0]
	return {"v":1,"skill":id,"band":s.band if mode == -1 else mode,
		"style":style,"index":index,"seed":seed,"epoch":s.epoch if mode == -1 else -1,
		"aid":mode == -1 and s.aid}

static func sample(s: Dictionary) -> Array:
	var result := [0,0,0,0,0]
	for row in s.get("recent",[]):
		result[row[1]] += 1
		result[3+row[3]] += 1
	return result

static func record(data: Dictionary, task: Dictionary, outcome: int, hinted: bool, source: int):
	var id: String = task.skill
	var s := state(data,id)
	var epoch: int = task.get("epoch",-1)
	if epoch != s.epoch or task.band != s.band:
		epoch = -1
	s.recent.append([task.band,outcome,hinted,source,epoch])
	if s.recent.size() > HISTORY:
		s.recent.pop_front()
	if epoch < 0:
		return
	var evidence := []
	for row in s.recent:
		if row[4] == s.epoch and row[0] == s.band:
			evidence.append(row[1])
	var bands: Array = Catalogue.SKILLS[id][2]
	var band_index := bands.find(s.band)
	if evidence.size() >= 3 and evidence.slice(-3).count(INDEPENDENT) <= 1:
		if band_index > 0:
			s.band = bands[band_index-1]
		elif not s.aid:
			s.aid = true
		else:
			return
		s.epoch += 1
	elif evidence.size() >= 5 and evidence.slice(-5).count(INDEPENDENT) >= 4:
		if s.aid:
			s.aid = false
		elif band_index+1 < bands.size():
			s.band = bands[band_index+1]
		else:
			return
		s.epoch += 1
	else:
		return
	_reconcile_village(data,Catalogue.SKILLS[id][1])

# Pebblebrook needs a single Auto band. Keep its carried-forward band until
# three skills have Auto evidence, then use their median on a tuning change.
static func _reconcile_village(data: Dictionary, subject: String):
	var observed := []
	for id in Catalogue.ids(subject):
		var s: Dictionary = data.learning.skills.get(id,{})
		if s.get("recent",[]).any(func(row): return row[4] >= 0):
			observed.append(s.band)
	if observed.size() >= 3:
		observed.sort()
		data[subject].level = observed[(observed.size()-1)/2]
