extends RefCounted
## Pebblebrook owns its tasks and reports. It only reads the family's subject settings.

const STAGES = ["sign", "basket", "seeds", "hang", "lit"]
const SITES = ["cottage", "bridge"]
const BASKETS = ["moon", "sun"]
const CAPACITY = 15
const MAX_TURNS = 99999998
const CLUES = {
	"initial-moon": ["Find the basket whose name starts with M.", "Moon starts with M. Sun starts with S.", "moon"],
	"initial-sun": ["Find the basket whose name starts with S.", "Sun starts with S. Moon starts with M.", "sun"],
	"day-night-moon": ["Find the light we see at night.", "Look for the crescent in the night sky.", "moon"],
	"day-night-sun": ["Find the light that warms the day.", "Look for a bright circle with rays.", "sun"],
	"sky-details-moon": ["I can look like a crescent. I shine after dusk. Which am I?", "Dusk means night is coming. Look for the crescent.", "moon"],
	"sky-details-sun": ["I rise in the morning and make shadows on the lawn. Which am I?", "What comes up at sunrise and lights the lawn?", "sun"]
}
const CLUE_DECK = [
	["initial-moon", "initial-sun"],
	["day-night-moon", "day-night-sun"],
	["sky-details-moon", "sky-details-sun"]
]

static func fresh() -> Dictionary:
	return {"stage":"sign", "turn":0, "lamp":"", "clue":"", "math":{},
		"seeds":0, "read_help":"", "math_hint":false, "checked":-1,
		"reading_totals":[0,0], "math_totals":[0,0]}

static func level(settings: Dictionary) -> int:
	return settings.level if settings.mode == -1 else settings.mode

static func problem(band: int, turn: int) -> Dictionary:
	match band:
		0: return {"level":band, "fixed":0, "target":[3,4,5,2,1][turn % 5]}
		1: return {"level":band, "fixed":0, "target":4 + turn % 7, "part":1 + turn % 3}
		_: return {"level":band, "fixed":7 + turn % 4, "target":12 + turn % 9}

static func start(v: Dictionary, reading: Dictionary, math: Dictionary) -> bool:
	if not v.clue.is_empty():
		return false
	var deck: Array = CLUE_DECK[level(reading)]
	v.clue = deck[v.turn % deck.size()]
	v.math = problem(level(math), v.turn)
	return true

static func read_sign(v: Dictionary) -> bool:
	if v.stage != "sign" or v.clue.is_empty():
		return false
	v.stage = "basket"
	return true

static func choose_basket(v: Dictionary, id: String) -> bool:
	if v.stage != "basket" or id not in BASKETS:
		return false
	if CLUES[v.clue][2] != id:
		if v.read_help == "wrong":
			return false
		v.read_help = "wrong"
		return true
	v.reading_totals[int(not v.read_help.is_empty())] += 1
	v.stage = "seeds"
	return true

static func adjust(v: Dictionary, amount: int) -> bool:
	if v.stage != "seeds" or amount not in [-1,1] or v.seeds + amount not in range(CAPACITY + 1):
		return false
	v.seeds += amount
	return true

static func check_jar(v: Dictionary) -> bool:
	if v.stage != "seeds":
		return false
	if v.seeds + v.math.fixed != v.math.target:
		if v.checked == v.seeds:
			return false
		v.checked = v.seeds
		return true
	v.math_totals[int(v.math_hint or v.checked != -1)] += 1
	v.stage = "hang"
	return true

static func hint(v: Dictionary) -> bool:
	match v.stage:
		"basket":
			if v.read_help.is_empty():
				v.read_help = "hint"
				return true
		"seeds":
			if not v.math_hint:
				v.math_hint = true
				return true
	return false

static func hang(v: Dictionary, site: String) -> bool:
	if v.stage != "hang" or site not in SITES:
		return false
	v.lamp = site
	v.stage = "lit"
	return true

static func relocate(v: Dictionary, site: String) -> bool:
	if v.lamp.is_empty() or v.lamp == site or site not in SITES:
		return false
	v.lamp = site
	return true

static func replay(v: Dictionary, reading: Dictionary, math: Dictionary) -> bool:
	if v.stage != "lit" or v.turn >= MAX_TURNS:
		return false
	v.merge({"stage":"sign", "turn":v.turn+1, "clue":"", "seeds":0,
		"read_help":"", "math_hint":false, "checked":-1}, true)
	return start(v, reading, math)

static func count_valid(value, low: int, high: int) -> bool:
	return (value is int or value is float) and value >= low and value <= high and value == int(value)

static func totals_valid(values, expected: int) -> bool:
	return (values is Array and values.size() == 2
		and count_valid(values[0], 0, expected) and count_valid(values[1], 0, expected)
		and values[0] + values[1] == expected)

static func decode(raw) -> Dictionary:
	var v := fresh()
	if not raw is Dictionary:
		return {}
	for key in v:
		if not raw.has(key):
			return {}
		v[key] = raw[key]
	var step := STAGES.find(v.stage)
	if step == -1 or not count_valid(v.turn, 0, MAX_TURNS):
		return {}
	if v.lamp not in ["", "cottage", "bridge"] or (v.lamp != "") != (v.turn > 0 or step == 4):
		return {}
	if not count_valid(v.seeds, 0, CAPACITY) or not count_valid(v.checked, -1, CAPACITY):
		return {}
	if v.read_help not in ["", "hint", "wrong"] or not v.math_hint is bool:
		return {}
	if step == 0 and v.read_help != "":
		return {}
	if step < 2 and (v.seeds != 0 or v.checked != -1 or v.math_hint):
		return {}
	if not totals_valid(v.reading_totals, v.turn + int(step >= 2)):
		return {}
	if not totals_valid(v.math_totals, v.turn + int(step >= 3)):
		return {}
	if step >= 2 and v.reading_totals[int(v.read_help != "")] < 1:
		return {}
	if step >= 3 and v.math_totals[int(v.math_hint or v.checked != -1)] < 1:
		return {}
	v.turn = int(v.turn)
	v.seeds = int(v.seeds)
	v.checked = int(v.checked)
	v.reading_totals = [int(v.reading_totals[0]), int(v.reading_totals[1])]
	v.math_totals = [int(v.math_totals[0]), int(v.math_totals[1])]
	if v.clue == "":
		return v if v == fresh() else {}
	if not CLUES.has(v.clue) or not v.math is Dictionary or not count_valid(v.math.get("level"), 0, 2):
		return {}
	var uses_clue := false
	for deck in CLUE_DECK:
		uses_clue = uses_clue or deck[v.turn % deck.size()] == v.clue
	var expected := problem(int(v.math.level), v.turn)
	if not uses_clue or v.math.size() != expected.size():
		return {}
	for key in expected:
		if not count_valid(v.math.get(key), expected[key], expected[key]):
			return {}
	var answer: int = expected.target - expected.fixed
	if v.checked == answer or (step >= 3 and v.seeds != answer):
		return {}
	v.math = expected
	return v
