extends SceneTree

const POST = preload("res://core/delivery.gd")
const Store = preload("res://core/save_store.gd")
const Adventure = preload("res://core/adventure.gd")
const Catalogue = preload("res://core/catalogue.gd")
const Learning = preload("res://core/learning.gd")
const NOTES = preload("res://core/adventure_notes.gd")

var checks := 0
var failures := 0
var store := Store.new()

func _initialize():
	call_deferred("run")

func check(passed: bool, reason: String):
	checks += 1
	if not passed:
		failures += 1
		if failures < 28:
			printerr("FAIL: ",reason)

func save_reload(m: Adventure, reason: String):
	var original := m.data.duplicate(true)
	check(store.store(m.data),reason+" saves")
	var from_disk := store.read(store.slot)
	check(from_disk == original,reason+" round-trips exactly")
	if not from_disk.is_empty():
		m.data = from_disk

func other_sessions(profile: Dictionary) -> Dictionary:
	var copy := profile.duplicate(true)
	copy.erase("post")
	return copy

func walk(post: Dictionary, route_id: String):
	var r := POST.route(route_id)
	for marker in r.markers:
		POST.reach(post,marker,r.arrival)

func light(post: Dictionary):
	var l: Dictionary = post.letter
	while l.moved < l.math.target-l.math.fixed:
		POST.move_light(post,1)
	while l.moved > l.math.target-l.math.fixed:
		POST.move_light(post,-1)
	POST.check_lights(post)

func finish(m: Adventure, route_id: String):
	var post: Dictionary = m.data.post
	POST.accept(post,m.data)
	POST.choose_home(post,post.letter.destination)
	POST.choose_route(post,route_id)
	walk(post,route_id)
	light(post)
	POST.deliver(post,post.letter.destination)
	POST.return_home(post)

func all_variants():
	var covered := {}
	var routes := {}
	for reading in 3:
		for math in 3:
			var m := Adventure.new()
			m.data.reading.mode = reading
			m.data.math.mode = math
			for i in 12:
				var post: Dictionary = m.data.post
				var route_id := "spark" if i%2 == 0 else "bloom"
				check(POST.accept(post,m.data),"new letter starts on fixed settings")
				var l: Dictionary = post.letter
				covered[l.reading.id] = true
				routes[l.destination+route_id] = true
				var task := POST.clue(l.reading.id)
				check(l.reading.band == reading and l.math.band == math and task.answer == l.destination,"band and exact answer key")
				check(l.reading.order.size() == 3 and l.reading.order.count(l.destination) == 1,"unique destination in choices")
				var needed: int = l.math.target-l.math.fixed
				check(needed > 0 and l.math.cap > needed and l.math.target <= [5,10,20][math],"target is bounded and has a spare")
				if math == 1:
					check(l.math.part > 0 and l.math.part < l.math.target,"sum composes the displayed total")
				check(POST.choose_home(post,l.destination) and POST.choose_route(post,route_id),"solvable address and route")
				check(not POST.choose_route(post,"bloom" if route_id == "spark" else "spark"),"committed route cannot be replaced")
				walk(post,route_id)
				light(post)
				check(POST.deliver(post,l.destination) and not POST.deliver(post,l.destination),"one post per letter")
				check(post.stamps.size() == mini(3,i+1),"rotating destinations issue only three stamps")
				check(POST.return_home(post) and not POST.return_home(post),"return is a single transition")
	check(covered.size() == 18 and routes.size() == 6,"all original clues and both routes to every home")
	var upper := POST.math_task(2,false,0)
	check(upper.fixed == 8 and upper.target == 13 and upper.cap > 5,"eight fixed plus five movable with extras")

func continuity():
	var m := Adventure.new()
	var previous := other_sessions(m.data)
	check(POST.accept(m.data.post,m.data),"fresh profile can accept with Pip")
	save_reload(m,"accepted letter")
	var l: Dictionary = m.data.post.letter
	var wrong := "feather"
	check(l.destination == "acorn" and POST.choose_home(m.data.post,wrong) and POST.hint(m.data.post),"miss and reading hint")
	var frozen: Array = [l.reading.duplicate(true),l.math.duplicate(true)]
	m.data.reading.mode = 2
	m.data.math.mode = 2
	save_reload(m,"hinted incorrect address and new settings")
	l = m.data.post.letter
	check([l.reading,l.math] == frozen and l.misses == [wrong] and l.read_hint,"setting changes preserve exact letter")
	check(not POST.choose_home(m.data.post,wrong) and POST.choose_home(m.data.post,"acorn"),"retry the original clue")
	save_reload(m,"route choice pending")
	check(POST.choose_route(m.data.post,"spark"),"choose stepping lights")
	save_reload(m,"committed route")
	check(not POST.reach(m.data.post,"spark_two","walk") and POST.reach(m.data.post,"spark_one","walk"),"cannot skip first light")
	save_reload(m,"partial stepping route and safe anchor")
	check(m.data.post.letter.anchor == "spark_one" and POST.reach(m.data.post,"spark_two","walk"),"continue from first light")
	save_reload(m,"lights reachable")
	check(POST.hint(m.data.post) and POST.move_light(m.data.post,1),"help is available before any failed count")
	save_reload(m,"partial light array and math hint")
	l = m.data.post.letter
	while l.moved <= l.math.target:
		POST.move_light(m.data.post,1)
	check(POST.check_lights(m.data.post) and l.step == "lights","overfill retains the light array")
	save_reload(m,"overfilled lights")
	l = m.data.post.letter
	check(l.checked == l.math.target+1 and l.math_hint and POST.move_light(m.data.post,-1)
		and POST.check_lights(m.data.post),"return one and light the path")
	check(POST.wrong_mailbox(m.data.post,"moon") and not POST.deliver(m.data.post,"moon"),"wrong mailbox holds the letter")
	save_reload(m,"wrong mailbox and correct array")
	check(m.data.post.letter.wrong_box == "moon" and m.data.post.letter.anchor == "moon","safe wrong-box return")
	var candidate := m.data.duplicate(true)
	check(POST.deliver(candidate.post,"acorn"),"stage a complete receipt and stamp")
	check(not store.store(candidate,store.slot+"/missing/post.json") and store.read(store.slot) == m.data,"failed delivery keeps the last committed state")
	check(store.store(candidate) and store.read(store.slot) == candidate,"retry commits the original staged delivery once")
	m.data = store.restore()
	check(m.data.post.letter.receipt == "acorn_stamp" and m.data.post.stamps == ["acorn_stamp"],"pending reward and collection restored")
	save_reload(m,"delivered, before returning")
	check(POST.return_home(m.data.post),"direct trip home")
	save_reload(m,"returned to post")
	for i in 3:
		finish(m,"bloom" if i%2 == 0 else "spark")
		save_reload(m,"stamp sequence replay %d" % i)
	check(m.data.post.stamps == ["acorn_stamp","feather_stamp","moon_stamp"],"four deliveries hold three unique durable stamps")
	previous.reading.mode = 2
	previous.math.mode = 2
	check(other_sessions(m.data) == previous,"delivery keeps all other profile fields")

func migrations_and_validation():
	var v4 = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v4-questions.json"))
	var v3: Dictionary = v4[0].profile.duplicate(true)
	v3.version = 3
	var v5 = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v5-rain.json"))
	var v6 = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v6-post.json"))
	for d in [store.read("res://tests/fixtures/browser.json"),store.read("res://tests/fixtures/godot-v2.json"),store.decode(v3),
		store.decode(v4[0].profile),store.decode(v5.profile),store.decode(v6.profile)]:
		check(d.get("version") == 7 and d.post == POST.fresh(),"old profile gains an untouched post")
	var m := Adventure.new()
	m.data = store.decode(v6.profile)
	check(m.data.rain.grants == 2 and m.data.rain.built == ["raft"] and m.data.rain.raft_friend == 2
		and m.data.rain.encounter.stage == "drops" and m.data.rain.encounter.drops == 1,"v6 fixture has a rain replay, keepsake and banked pair")
	check(m.data.village.seeds == 1 and m.data.run.hinted and m.data.learning.practice.moved == 1,"three earlier paused sessions")
	var q := m.question()
	var p := m.question(true)
	var prior := other_sessions(m.data)
	var journal := NOTES.entries(m.data)
	check(journal[2][2] == "Build a keepsake" and journal[1][2] == "Ring the bell" and "Bridge" in journal[0][1],"banked keepsake, active storm and retained lamp coexist in journal")
	finish(m,"bloom")
	save_reload(m,"v6 fixture after delivery")
	check(other_sessions(m.data) == prior and m.question() == q and m.question(true) == p,"earlier sessions and option order are unchanged")
	check(store.store(m.data,store.slot+"-export.json") and store.read(store.slot+"-export.json") == m.data,"export/import includes untouched sessions and receipt")
	while m.data.run.step < 4:
		q = m.question()
		m.submit(false,m.data.run.task,q.options.find(q.answer))
	m.collect(1)
	var meadow := other_sessions(m.data)
	finish(m,"spark")
	save_reload(m,"partial meadow plus a delivery")
	check(other_sessions(m.data) == meadow,"meadow pickups and all earlier fields persist")
	m.data.run = {}
	for id in Catalogue.SKILLS:
		var skill := Learning.state(m.data,id)
		skill.recent.clear()
		for i in 8:
			skill.recent.append([skill.band,0,false,i%2,0])
	finish(m,"bloom")
	save_reload(m,"populated v7 profile without a rescue")
	var f := FileAccess.open(store.slot,FileAccess.READ)
	check(f != null and f.get_length() < 150000,"populated v7 under the read limit")
	if f != null:
		print("Populated v7 profile: %d / 150000 bytes." % f.get_length())
		f.close()
	for invalid in ["version","reward","duplicate","route","clue","math","anchor","receipt","step","visited","numeric"]:
		var bad: Dictionary = m.data.duplicate(true)
		match invalid:
			"version": bad.post.version = 2
			"reward": bad.post.stamps[0] = "gold"
			"duplicate": bad.post.stamps[1] = bad.post.stamps[0]
			"route": bad.post.letter.route = "under_brook"
			"clue": bad.post.letter.reading.id = "unknown"
			"math": bad.post.letter.math.target += 1
			"anchor": bad.post.letter.anchor = "water"
			"receipt": bad.post.letter.receipt = "feather_stamp"
			"step": bad.post.letter.step = "unknown"
			"visited": bad.post.letter.visited.pop_back()
			"numeric": bad.post.letter.route_progress = 1.5
		check(store.decode(bad).is_empty() and not store.store(bad) and store.read(store.slot) == m.data,
			"reject "+invalid+" before the empty rescue return, preserving the valid slot")
	var previous := other_sessions(m.data)
	POST.accept(m.data.post,m.data)
	check(m.data.post.letter.reading.band == 2 and m.data.post.letter.math.band == 2 and other_sessions(m.data) == previous,
		"Auto reads the prior ability bands without editing learning data")

func run():
	create_timer(25).timeout.connect(func(): quit(1))
	store.slot = "user://delivery-%d.json" % OS.get_process_id()
	all_variants()
	continuity()
	migrations_and_validation()
	for suffix in ["",".bak",".tmp","-export.json","-export.json.bak"]:
		if FileAccess.file_exists(store.slot+suffix):
			DirAccess.remove_absolute(store.slot+suffix)
	print("Firefly Post model and saves: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
