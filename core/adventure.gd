extends RefCounted

const Moonbridge = preload("res://core/moonbridge.gd")
const Picnic = preload("res://core/picnic.gd")
const Explorer = preload("res://core/explorer.gd")
const Delivery = preload("res://core/delivery.gd")
const RainBell = preload("res://core/rain_bell.gd")
const Village = preload("res://core/village.gd")
const Learning = preload("res://core/learning.gd")
const Catalogue = preload("res://core/catalogue.gd")
const Lessons = preload("res://core/lessons.gd")
const FRIENDS = ["Pip","Clover","Ripple","Button","Luna","Sunny"]
const PLACES = ["My garden","Pebble Bridge","Mushroom Hill","Crystal Gate","Blossom Tree","Star Tower"]
const GIFTS = ["Daisies","Toadstools","Pond","Crystals","Lantern","Birdhouse","Apple tree","Blossoms","Star flag","Star statue"]
const MESSAGES = [
	"Let’s bring our friends home!",
	"You found me under the bridge! Can we grow flowers together?",
	"I can hear the brook again. Come splash with me!",
	"That mist was so thick I lost my mushroom hat!",
	"I can see the stars again. Let’s light the tower!",
	"Our light reached every corner of the vale. All five friends are home!"
]
const WORDS = ["sun","cat","log","hat","fox","bee","run","map","dog","pig","fin","red"]
var lessons := Lessons.new()
var data := fresh()
var rng := RandomNumberGenerator.new()

func _subject() -> Dictionary:
	return {"mode":-1, "level":0, "solved":0, "first":0, "deck":[0,0,0], "skills":{}}

func fresh() -> Dictionary:
	return {"version":9, "hero":0, "stars":0, "wins":[0,0,0,0,0], "garden":[-1,-1,-1,-1,-1],
		"math":_subject(), "reading":_subject(), "sound":true, "run":{}, "trails":[0,0], "motion":true,
		"picnic":Picnic.fresh(), "marsh":Moonbridge.fresh(), "post":Delivery.fresh(), "rain":RainBell.fresh(), "learning":Learning.fresh(), "village":Village.fresh(), "play_mode":Explorer.ANIMAL, "appearance":Explorer.defaults()}

func rescued() -> int:
	return 5-data.wins.count(0)

func next_id() -> int:
	return data.run.get("id", mini(rescued()+1,5))

func friend_available(id: int) -> bool:
	return RainBell.available(data.wins,id)

func leader() -> int:
	return 0 if data.hero == data.run.get("id",-1) else data.hero

func begin(id: int) -> bool:
	if id < 1 or id > mini(5,rescued()+1):
		return false
	if data.run.is_empty():
		data.run = {"id":id, "step":0, "caught":[]}
		prepare()
	return id == data.run.id

func prepare():
	var r: Dictionary = data.run
	if r.is_empty() or r.step == 4:
		return
	var subject := "math" if r.step % 2 == 0 else "reading"
	var subject_index: int = r.step % 2
	var id := Learning.select(data,subject)
	var s := Learning.state(data,id)
	data.learning.cursor[subject_index] += 1
	s.last = data.learning.cursor[subject_index]
	r.task = Learning.recipe(data,id,Learning.RESCUE,s.items,next_seed())
	s.items += 1
	r.merge(item_state(),true)

func next_seed() -> int:
	return rng.randi_range(1,2147483646)

static func item_state() -> Dictionary:
	return {"hinted":false,"misses":[],"wrong":false,"moved":0,"bundle":false,"tiles":[],"evidence":-1,"marked":[]}

func active(practicing := false) -> Dictionary:
	return data.learning.practice if practicing else data.run

func question(practicing := false) -> Dictionary:
	var r := active(practicing)
	if not r.has("task"):
		return {}
	return lessons.from_recipe(r.task)

func practice_entry(id: String) -> String:
	var r: Dictionary = data.learning.practice
	var eligible := id.is_empty() or Learning.eligible(data,id)
	if r.has("task"):
		return "replace" if eligible and id != "" and r.skill != id else "resume"
	return "start" if eligible else "unavailable"

func start_practice(id := "", replace := false) -> bool:
	if id.is_empty():
		id = data.learning.focus
	match practice_entry(id):
		"resume": return true
		"unavailable": return false
		"replace":
			if not replace:
				return false
	var cursor: int = data.learning.practice_cursor
	if id.is_empty():
		var pool := Catalogue.ids("math",data.math.mode)+Catalogue.ids("reading",data.reading.mode)
		id = pool[cursor%pool.size()]
	if not Learning.eligible(data,id):
		return false
	var first := cursor*3
	var tasks := []
	for i in 3:
		tasks.append(Learning.recipe(data,id,Learning.PRACTICE,first+i,next_seed()))
	data.learning.practice_cursor += 1
	data.learning.practice = {"skill":id,"companion":data.hero,"tasks":tasks,"step":0,"results":[],"task":tasks[0]}
	data.learning.practice.merge(item_state())
	return true

func hint(practicing: bool, token: Dictionary) -> bool:
	var r := active(practicing)
	if not _current(r,token):
		return false
	r.hinted = true
	return true

func _current(r: Dictionary, token: Dictionary) -> bool:
	return r.has("task") and is_same(r.task,token)

func adjust(practicing: bool, token: Dictionary, action: String, value := 0) -> bool:
	var r := active(practicing)
	if not _current(r,token):
		return false
	var q := question(practicing)
	match action:
		"mark":
			if token.skill != "count" or q.has("counter") or value < 0 or value >= q.marks:
				return false
			if value in r.marked:
				r.marked.erase(value)
			else:
				r.marked.append(value)
		"berry":
			if not q.has("counter") or absi(value) != 1:
				return false
			r.moved = clampi(r.moved+value,0,q.counter.max)
		"bundle":
			if not q.has("counter") or not q.counter.bundle:
				return false
			r.bundle = not r.bundle
		"tile":
			if not q.has("tiles") or value < 0 or value >= q.tiles.size() or value in r.tiles or r.tiles.size() >= q.solution.size():
				return false
			r.tiles.append(value)
		"undo":
			if not q.has("tiles") or r.tiles.is_empty():
				return false
			r.tiles.pop_back()
		"evidence":
			if not q.has("evidence") or value not in [0,1]:
				return false
			r.evidence = value
		_:
			return false
	return true

# -1 ignores stale/repeated/unsupported input, 0 means retry, 1 completion.
func submit(practicing: bool, token: Dictionary, choice := -1) -> int:
	var r := active(practicing)
	if not _current(r,token):
		return -1
	var q := question(practicing)
	var direct: bool = q.has("tiles") or (q.has("counter") and q.counter.direct)
	if (direct and choice != -1) or (not direct and (choice < 0 or choice > 2 or choice in r.misses)):
		return -1
	var ready := true
	if q.has("counter"):
		ready = r.moved == q.counter.goal and r.bundle == q.counter.bundle
	elif q.has("tiles"):
		ready = r.tiles.map(func(i): return q.tiles[i]) == q.solution
	elif q.has("evidence"):
		ready = r.evidence == q.evidence_answer
	if not ready or (not direct and q.options[choice] != q.answer):
		if not direct and q.options[choice] != q.answer:
			r.misses.append(choice)
		r.wrong = true
		return 0
	var outcome := Learning.RETRY if r.wrong else (Learning.PROMPTED if r.hinted else Learning.INDEPENDENT)
	Learning.record(data,token,outcome,r.hinted,Learning.PRACTICE if practicing else Learning.RESCUE)
	r.step += 1
	if practicing:
		r.results.append([outcome,r.hinted])
	else:
		var s: Dictionary = data[q.subject]
		if not s.skills.has(token.skill):
			s.skills[token.skill] = [0,0]
		s.solved += 1
		s.skills[token.skill][1] += 1
		if outcome == Learning.INDEPENDENT:
			s.first += 1
			s.skills[token.skill][0] += 1
		if token.v == 0:
			s.deck[q.level] += 1
		data.stars += 1
	for key in item_state():
		r.erase(key)
	r.erase("task")
	if practicing and r.step < 3:
		r.task = r.tasks[r.step]
		r.merge(item_state())
	elif not practicing and r.step < 4:
		prepare()
	return 1

func collect(which: int) -> bool:
	var r: Dictionary = data.run
	if r.is_empty() or r.step != 4 or which < 0 or which > 2 or r.caught.has(which):
		return false
	r.caught.append(which)
	data.stars += 1
	if r.caught.size() == 3:
		data.wins[r.id-1] += 1
		data.run = {}
	return true

func trail(mode: int) -> Array:
	var turn: int = data.trails[mode]
	if mode == 0:
		var step := 1 if turn % 3 != 2 else 2
		var start := (turn % 5) + 1
		if step == 2:
			start = 2
		return [str(start),str(start+step),str(start+step*2)]
	var word: String = WORDS[turn % WORDS.size()]
	return [word[0],word[1],word[2]]
