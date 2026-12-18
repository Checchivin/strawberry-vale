extends RefCounted

const Explorer = preload("res://core/explorer.gd")
const Village = preload("res://core/village.gd")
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

func _subject() -> Dictionary:
	return {"mode":-1, "level":0, "streak":0, "solved":0, "first":0, "deck":[0,0,0], "skills":{}}

func fresh() -> Dictionary:
	return {"version":4, "hero":0, "stars":0, "wins":[0,0,0,0,0], "garden":[-1,-1,-1,-1,-1],
		"math":_subject(), "reading":_subject(), "sound":true, "run":{}, "trails":[0,0], "motion":true,
		"village":Village.fresh(), "play_mode":Explorer.ANIMAL, "appearance":Explorer.defaults()}

func rescued() -> int:
	return 5-data.wins.count(0)

func next_id() -> int:
	return data.run.get("id", mini(rescued()+1,5))

func friend_available(id: int) -> bool:
	return id == 0 or (id > 0 and id <= data.wins.size() and data.wins[id-1] > 0)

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
	var who := "math" if r.step % 2 == 0 else "reading"
	var stats: Dictionary = data[who]
	r.level = stats.level if stats.mode == -1 else stats.mode
	r.roll = randi_range(1,2147483646)
	r.helped = false
	r.misses = []

func question() -> Dictionary:
	var r: Dictionary = data.run
	if r.is_empty() or r.step >= 4:
		return {}
	var who := "math" if r.step % 2 == 0 else "reading"
	return lessons.make(who,r.level,data[who].deck[r.level],r.roll)

func answer(choice: int) -> bool:
	var r: Dictionary = data.run
	var q := question()
	if q.is_empty() or choice < 0 or choice > 2:
		return false
	if q.options[choice] != q.answer:
		if not r.misses.has(choice):
			r.misses.append(choice)
		r.helped = true
		return false
	var s: Dictionary = data[q.subject]
	if not s.skills.has(q.type):
		s.skills[q.type] = [0,0]
	s.solved += 1
	s.deck[q.level] += 1
	s.skills[q.type][1] += 1
	if not r.helped:
		s.first += 1
		s.skills[q.type][0] += 1
	if s.mode == -1 and s.level == q.level:
		s.streak = 0 if r.helped else s.streak+1
		if s.streak == 5:
			s.level = mini(s.level+1,2)
			s.streak = 0
		if r.misses.size() == 2:
			s.level = maxi(0,s.level-1)
	r.step += 1
	data.stars += 1
	if r.step == 4:
		for key in ["level","roll","misses","helped"]:
			r.erase(key)
	else:
		prepare()
	return true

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
