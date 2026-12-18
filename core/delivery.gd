extends RefCounted

const FLOW = preload("res://core/quest_flow.gd")
const RAIN = preload("res://core/rain_bell.gd")
const CONTENT = preload("res://content/firefly_post.json")
const MAX_TURN = 999999

static func fresh() -> Dictionary:
	return {"quest":CONTENT.data.id,"version":1,"stamps":[],"letter":{}}

static func location(id: String) -> Dictionary:
	return FLOW.rows(CONTENT.data.locations).get(id,{})

static func home(id: String) -> Dictionary:
	return FLOW.rows(CONTENT.data.destinations).get(id,{})

static func route(id: String) -> Dictionary:
	return FLOW.rows(CONTENT.data.routes).get(id,{})

static func clue(id: String) -> Dictionary:
	return FLOW.rows(CONTENT.data.clues).get(id,{})

static func active(post: Dictionary) -> bool:
	return not post.letter.is_empty() and post.letter.step not in ["reply","home"]

static func accept(post: Dictionary, profile: Dictionary) -> bool:
	var previous: Dictionary = post.letter
	if not previous.is_empty() and (previous.step != CONTENT.data.exit or previous.turn >= MAX_TURN):
		return false
	var turn: int = previous.get("turn",-1)+1
	var dest := destination(turn)
	var read := RAIN.reading_setting(profile)
	var math := RAIN.math_setting(profile)
	post.letter = {"turn":turn,"destination":dest,"step":CONTENT.data.start,"visited":[],
		"reading":reading_task(dest,read.band,read.aid,turn),"math":math_task(math.band,math.aid,turn),
		"route":"","route_progress":0,"anchor":"post","moved":0,"checked":-1,"read_hint":false,
		"math_hint":false,"misses":[],"wrong_box":"","receipt":""}
	return true

static func destination(turn: int) -> String:
	return CONTENT.data.destinations[turn%CONTENT.data.destinations.size()].id

static func reading_task(dest: String, band: int, aid: bool, turn: int) -> Dictionary:
	var ids := CONTENT.data.clues.filter(func(row): return row.answer == dest and int(row.band) == band)
	ids.sort_custom(func(a,b): return a.id < b.id)
	var row: Dictionary = ids[floori(turn/3.0)%ids.size()]
	var shift: int = (turn+band)%row.options.size()
	return {"id":row.id,"band":band,"aid":aid,"order":row.options.slice(shift)+row.options.slice(0,shift)}

static func math_task(band: int, aid: bool, turn: int) -> Dictionary:
	var rule: Dictionary = CONTENT.data.counts[band]
	var fixed := 8+turn%3 if band == 2 else 0
	var span := int(rule.max)-int(rule.min)+1
	var total := int(rule.min)+turn%mini(span,3 if aid else span)
	var part := 2+turn%(total-2) if band == 1 else 0
	return {"id":rule.id,"band":band,"aid":aid,"fixed":fixed,"target":total,"part":part,
		"cap":mini(int(rule.capacity)-fixed,total-fixed+2)}

static func math_line(task: Dictionary) -> String:
	if task.fixed > 0:
		return "%d + ? = %d. How many lights will you add?" % [task.fixed,task.target]
	if task.part > 0:
		return "Make %d + %d lights." % [task.part,task.target-task.part]
	return "Light %d spots for the letter." % task.target

static func next_place(post: Dictionary) -> String:
	var l: Dictionary = post.letter
	if l.is_empty():
		return "post"
	var step: Dictionary = FLOW.rows(CONTENT.data.steps)[l.step]
	match step.place:
		"route":
			var markers: Array = route(l.route).markers
			return markers[mini(l.route_progress,markers.size()-1)]
		"destination": return home(l.destination).location
		_: return step.place

static func guide(post: Dictionary) -> String:
	var l: Dictionary = post.letter
	if l.is_empty():
		return "Take the letter at the Village Post."
	var step: Dictionary = FLOW.rows(CONTENT.data.steps)[l.step]
	if l.step == "travel":
		var r := route(l.route)
		if r.arrival == "walk":
			return "Walk to %s on the brook path." % location(next_place(post)).label
		return "Visit Resting Bloom to wake the fireflies."
	if l.step == "deliver":
		return "Post the letter at the %s mailbox." % home(l.destination).label
	return step.goal

static func choose_home(post: Dictionary, id: String) -> bool:
	var l: Dictionary = post.letter
	if l.is_empty() or l.step != "read" or id not in l.reading.order or id in l.misses:
		return false
	if id != l.destination:
		l.misses.append(id)
		return true
	return FLOW.advance(CONTENT.data,l,post.stamps,"choose_home")

static func choose_route(post: Dictionary, id: String) -> bool:
	var l: Dictionary = post.letter
	if route(id).is_empty() or l.is_empty() or l.step != "route":
		return false
	if not FLOW.advance(CONTENT.data,l,post.stamps,"choose_route"):
		return false
	l.route = id
	return true

static func reach(post: Dictionary, id: String, action: String) -> bool:
	var l: Dictionary = post.letter
	if l.is_empty() or l.step != "travel" or id != next_place(post):
		return false
	var r := route(l.route)
	if action != r.arrival:
		return false
	l.route_progress += 1
	l.anchor = id
	return true if l.route_progress < r.markers.size() else FLOW.advance(CONTENT.data,l,post.stamps,"travel")

static func hint(post: Dictionary) -> bool:
	var l: Dictionary = post.letter
	if l.get("step") == "read" and not l.read_hint:
		l.read_hint = true
	elif l.get("step") == "lights" and not l.math_hint:
		l.math_hint = true
	else:
		return false
	return true

static func move_light(post: Dictionary, by: int) -> bool:
	var l: Dictionary = post.letter
	if l.get("step") != "lights" or by not in [-1,1] or l.moved+by not in range(l.math.cap+1):
		return false
	l.moved += by
	return true

static func check_lights(post: Dictionary) -> bool:
	var l: Dictionary = post.letter
	if l.get("step") != "lights":
		return false
	if l.moved+l.math.fixed == l.math.target:
		return FLOW.advance(CONTENT.data,l,post.stamps,"check_lights")
	if l.checked == l.moved:
		return false
	l.checked = l.moved
	return true

static func wrong_mailbox(post: Dictionary, id: String) -> bool:
	var l: Dictionary = post.letter
	if l.get("step") != "deliver" or id == l.destination or id == l.wrong_box or home(id).is_empty():
		return false
	l.wrong_box = id
	l.anchor = home(id).location
	return true

static func deliver(post: Dictionary, id: String) -> bool:
	var l: Dictionary = post.letter
	if l.get("step") != "deliver" or id != l.destination:
		return false
	if not FLOW.advance(CONTENT.data,l,post.stamps,"post_letter"):
		return false
	l.receipt = home(id).stamp
	l.anchor = home(id).location
	return true

static func return_home(post: Dictionary) -> bool:
	var l: Dictionary = post.letter
	if l.get("step") != "reply" or not FLOW.advance(CONTENT.data,l,post.stamps,"return"):
		return false
	l.anchor = "post"
	return true

static func decode(raw) -> Dictionary:
	if not raw is Dictionary or raw.get("quest") != CONTENT.data.id or not FLOW.number(raw.get("version"),1,1):
		return {}
	if not raw.get("stamps") is Array or not raw.get("letter") is Dictionary:
		return {}
	var post := fresh()
	if raw.letter.is_empty():
		return post if raw.stamps.is_empty() else {}
	var l := decode_letter(raw.letter)
	if l.is_empty():
		return {}
	var earned: int = mini(3,l.turn+int(l.step in ["reply","home"]))
	for i in earned:
		post.stamps.append(home(destination(i)).stamp)
	if post.stamps != raw.stamps:
		return {}
	post.letter = l
	return post

static func decode_letter(x: Dictionary) -> Dictionary:
	if not FLOW.number(x.get("turn"),0,MAX_TURN):
		return {}
	var turn := int(x.turn)
	var dest := destination(turn)
	var chain: Array = CONTENT.data.steps.map(func(s): return s.id)
	var index := chain.find(x.get("step"))
	if index < 0 or x.get("destination") != dest or x.get("visited") != chain.slice(0,index):
		return {}
	var read := recipe(x.get("reading"),turn,dest,true)
	var math := recipe(x.get("math"),turn,dest,false)
	if read.is_empty() or math.is_empty() or not x.get("read_hint") is bool or not x.get("math_hint") is bool:
		return {}
	if not x.get("misses") is Array or not FLOW.unique(x.misses) or not x.misses.all(func(id): return id in read.order and id != dest):
		return {}
	var markers := []
	if index >= 2:
		var chosen := route(x.get("route",""))
		if chosen.is_empty():
			return {}
		markers = chosen.markers
	elif x.get("route") != "":
		return {}
	if not FLOW.number(x.get("route_progress"),0,markers.size()):
		return {}
	var progress := int(x.route_progress)
	if (index >= 3 and progress != markers.size()) or (index == 2 and progress == markers.size()):
		return {}
	var needed: int = math.target-math.fixed
	if not FLOW.number(x.get("moved"),0,math.cap) or not FLOW.number(x.get("checked"),-1,math.cap) or int(x.checked) == needed:
		return {}
	if index < 3 and (x.math_hint or x.checked != -1 or x.moved != 0) or (index >= 4 and x.moved != needed):
		return {}
	var wrong: String = x.get("wrong_box") if x.get("wrong_box") is String else dest
	if wrong != "" and (index < 4 or wrong == dest or home(wrong).is_empty()):
		return {}
	var anchor: String = markers[progress-1] if progress else "post"
	if index == 4 and wrong != "":
		anchor = home(wrong).location
	if index >= 5:
		anchor = home(dest).location if index == 5 else "post"
	if x.get("anchor") != anchor or x.get("receipt") != (home(dest).stamp if index >= 5 else ""):
		return {}
	return {"turn":turn,"destination":dest,"step":x.step,"visited":chain.slice(0,index),"reading":read,"math":math,
		"route":x.route,"route_progress":progress,"anchor":anchor,"moved":int(x.moved),"checked":int(x.checked),
		"read_hint":x.read_hint,"math_hint":x.math_hint,"misses":x.misses.duplicate(),"wrong_box":wrong,"receipt":x.receipt}

static func recipe(raw, turn: int, dest: String, reading: bool) -> Dictionary:
	if not raw is Dictionary or not FLOW.number(raw.get("band"),0,2) or not raw.get("aid") is bool:
		return {}
	var band := int(raw.band)
	var expected := reading_task(dest,band,raw.aid,turn) if reading else math_task(band,raw.aid,turn)
	if raw.size() != expected.size():
		return {}
	for key in expected:
		var v = expected[key]
		if v is int:
			if not FLOW.number(raw.get(key),v,v):
				return {}
		elif raw.get(key) != v:
			return {}
	return expected
