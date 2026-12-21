extends RefCounted

const FLOW = preload("res://core/quest_flow.gd")
const RAIN = preload("res://core/rain_bell.gd")
const GROUND = preload("res://core/marsh_ground.gd")
const CONTENT = preload("res://content/moonbridge.json")
const NAMES = {"bell":"Bell","drum":"Drum","shell":"Shell"}
const STAGES = ["score","build","island","celebrate"]
const MEMENTO = "moonbridge_memento"

static func fresh() -> Dictionary:
	return {"quest":"moonbridge","version":1,"round":{},"practice":{},"rotation":[[0,0,0],[0,0,0]],
		"anchor":"ferry","concert":"","awards":[]}

static func examples(group: String, band: int) -> Array:
	return CONTENT.data[group].filter(func(row): return row.band == band)

static func recipe(group: String, id: String) -> Dictionary:
	return FLOW.rows(CONTENT.data[group]).get(id,{})

static func stage(m: Dictionary) -> String:
	return m.round.get("step","arrival")

static func repaired(m: Dictionary) -> bool:
	return stage(m) in ["island","celebrate"]

static func active_round(m: Dictionary) -> Dictionary:
	return m.round if m.practice.is_empty() else m.practice

static func destination(m: Dictionary) -> String:
	if repaired(m) and m.practice.get("step","island") == "island":
		return "concert"
	return "workshop"

static func start(m: Dictionary, profile: Dictionary, practice := false) -> bool:
	if practice:
		if not repaired(m) or m.practice.get("step","island") != "island":
			return false
	elif not m.round.is_empty():
		return false
	var read := RAIN.reading_setting(profile)
	var math := RAIN.math_setting(profile)
	var round_data := {"step":CONTENT.data.start,"visited":[],"notes":[],"pieces":[],"hinted":false}
	for i in 2:
		var group := "scores" if i == 0 else "layouts"
		var setting := read if i == 0 else math
		var band: int = setting.band
		var rows := examples(group,band)
		var index: int = m.rotation[i][band]
		round_data["score" if i == 0 else "layout"] = {"v":1,"id":rows[index].id,"band":band,"aid":setting.aid}
		m.rotation[i][band] = (index+1)%rows.size()
	m["practice" if practice else "round"] = round_data
	m.anchor = "workshop"
	return true

static func expected(r: Dictionary) -> Array:
	return recipe("scores",r.score.id).notes

static func hint(r: Dictionary) -> String:
	return recipe("scores",r.score.id).hints[r.notes.size()]

static func play(m: Dictionary, instrument: String) -> bool:
	var r := active_round(m)
	if r.get("step") != "score" or instrument != expected(r)[r.notes.size()]:
		return false
	m.anchor = instrument
	r.notes.append(instrument)
	if r.notes.size() == expected(r).size():
		return FLOW.advance(CONTENT.data,r,[],"finish_score")
	return true

static func layout(r: Dictionary) -> Dictionary:
	return recipe("layouts",r.layout.id)

static func lengths(r: Dictionary) -> Array:
	var stock: Array = layout(r).stock
	return r.pieces.map(func(piece): return int(stock[piece]))

static func remaining(r: Dictionary) -> int:
	var spec := layout(r)
	var free := int(spec.total-spec.fixed)
	for length in lengths(r):
		free -= length
	return free

static func place(r: Dictionary, piece: int) -> bool:
	if r.get("step") != "build":
		return false
	var stock: Array = layout(r).stock
	if piece < 0 or piece >= stock.size() or piece in r.pieces or stock[piece] > remaining(r):
		return false
	r.pieces.append(piece)
	return true

static func repair(m: Dictionary) -> bool:
	var r := active_round(m)
	if r.get("step") != "build" or remaining(r) != 0:
		return false
	m.anchor = "workshop"
	return FLOW.advance(CONTENT.data,r,[],"repair_span")

static func perform(m: Dictionary, instrument: String) -> bool:
	if not repaired(m) or not NAMES.has(instrument):
		return false
	if stage(m) == "island" and not FLOW.advance(CONTENT.data,m.round,m.awards,"perform"):
		return false
	m.anchor = "concert"
	m.concert = instrument
	return true

static func decode(raw) -> Dictionary:
	if not raw is Dictionary or raw.get("quest") != CONTENT.data.id or not FLOW.number(raw.get("version"),1,1):
		return {}
	for key in ["round","practice"]:
		if not raw.get(key) is Dictionary:
			return {}
	if not raw.get("awards") is Array or raw.get("concert") not in ["","bell","drum","shell"]:
		return {}
	var result := fresh()
	if not raw.round.is_empty():
		result.round = decode_round(raw.round,false)
		if result.round.is_empty():
			return {}
	if not raw.practice.is_empty():
		if not repaired(result):
			return {}
		result.practice = decode_round(raw.practice,true)
		if result.practice.is_empty():
			return {}
	var performed := stage(result) == "celebrate"
	if performed != (raw.concert != "") or raw.awards != ([MEMENTO] if performed else []):
		return {}
	if raw.get("anchor") not in GROUND.NEAR and (not repaired(result) or raw.get("anchor") not in GROUND.ISLAND):
		return {}
	if result.round.is_empty() and raw.anchor != "ferry":
		return {}
	if not raw.get("rotation") is Array or raw.rotation.size() != 2:
		return {}
	for i in 2:
		var group := "scores" if i == 0 else "layouts"
		var key := "score" if i == 0 else "layout"
		var cursors = raw.rotation[i]
		if not cursors is Array or cursors.size() != 3:
			return {}
		for band in 3:
			var rows := examples(group,band)
			var cursor = cursors[band]
			if not FLOW.number(cursor,0,rows.size()-1):
				return {}
			var latest: Dictionary = result.practice.get(key,{})
			# The snapshot retains only the most recent miniature. Earlier practice
			# may have advanced any other cursor since the real bridge was built.
			if result.practice.is_empty():
				latest = result.round.get(key,{})
			if latest.get("band") == band:
				if rows[posmod(int(cursor)-1,rows.size())].id != latest.id:
					return {}
			elif result.practice.is_empty() and cursor != 0:
				return {}
			result.rotation[i][band] = int(cursor)
	result.anchor = raw.anchor
	result.concert = raw.concert
	result.awards.assign(raw.awards)
	return result

static func decode_round(raw: Dictionary, practice: bool) -> Dictionary:
	var at := STAGES.find(raw.get("step"))
	if at < 0 or (practice and at == 3) or raw.get("visited") != STAGES.slice(0,at) or not raw.get("hinted") is bool:
		return {}
	var r := {"step":raw.step,"visited":STAGES.slice(0,at),"hinted":raw.hinted}
	for pair in [["score","scores"],["layout","layouts"]]:
		var task = raw.get(pair[0])
		if not task is Dictionary or not FLOW.number(task.get("v"),1,1) or not task.get("id") is String or not task.get("aid") is bool:
			return {}
		var row := recipe(pair[1],task.id)
		if row.is_empty() or task.get("band") != row.band:
			return {}
		r[pair[0]] = {"v":1,"id":task.id,"band":int(row.band),"aid":task.aid}
	var score := expected(r)
	var notes = raw.get("notes")
	if not notes is Array or notes.size() > score.size() or notes != score.slice(0,notes.size()) or (at == 0) == (notes.size() == score.size()):
		return {}
	var pieces = raw.get("pieces")
	var stock: Array = layout(r).stock
	if not pieces is Array or pieces.size() > stock.size() or not pieces.all(func(i): return FLOW.number(i,0,stock.size()-1)) or (at == 0 and not pieces.is_empty()):
		return {}
	r.notes = notes.duplicate()
	r.pieces = pieces.map(func(i): return int(i))
	if not FLOW.unique(r.pieces) or remaining(r) < 0 or (at >= 2 and remaining(r) != 0):
		return {}
	return r
