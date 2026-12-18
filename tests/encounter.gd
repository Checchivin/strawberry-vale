extends SceneTree

const Adventure = preload("res://core/adventure.gd")
const Rain = preload("res://core/rain_bell.gd")
const Store = preload("res://core/save_store.gd")
const Village = preload("res://core/village.gd")
const Catalogue = preload("res://core/catalogue.gd")
const Learning = preload("res://core/learning.gd")

var checks := 0
var failures := 0
var store := Store.new()

func _initialize():
	call_deferred("run")

func check(result: bool, description: String):
	checks += 1
	if not result:
		failures += 1
		printerr("FAIL: ",description)

func restart(m: Adventure, description: String):
	var old := m.data.duplicate(true)
	check(store.store(m.data),description+" saves")
	var loaded := store.read(store.slot)
	check(loaded == old,description+" exact round trip")
	if not loaded.is_empty():
		m.data = loaded

func others(d: Dictionary) -> Dictionary:
	var old := d.duplicate(true)
	old.erase("rain")
	return old

func solve_helper(e: Dictionary):
	if e.helper in [0,1]:
		while e.stage == "find":
			Rain.find(e,"trail",Rain.next_spot(e))
	else:
		Rain.find(e,"position",Rain.mark(e))
		if e.helper == 4:
			Rain.find(e,"symbol",Rain.mark(e))
		else:
			Rain.find(e,"use",0)

func fill_and_ring(r: Dictionary):
	var e: Dictionary = r.encounter
	while e.drops < e.math.target-e.math.fixed:
		Rain.move_drop(e,1)
	while e.drops > e.math.target-e.math.fixed:
		Rain.move_drop(e,-1)
	Rain.ring(r)

func finish(m: Adventure, helper: int):
	var r: Dictionary = m.data.rain
	check(Rain.new_encounter(r,m.data,helper),"start or replay with helper %d" % helper)
	solve_helper(r.encounter)
	Rain.choose_object(r.encounter,Rain.clue(r.encounter.clue.id).answer)
	fill_and_ring(r)
	check(r.encounter.stage == "calm","finish the spell and ring exactly once")

func puzzles():
	check(Rain.content_valid(),"nine validated authored clues")
	var m := Adventure.new()
	var visited := {}
	for reading in 3:
		for math in 3:
			m.data = m.fresh()
			m.data.reading.mode = reading
			m.data.math.mode = math
			for turn in 24:
				var r: Dictionary = m.data.rain
				Rain.new_encounter(r,m.data,0)
				var e: Dictionary = r.encounter
				var clue := Rain.clue(e.clue.id)
				visited[e.clue.id] = true
				check(e.clue.band == reading and e.math.band == math and e.turn == turn,"independent fixed bands and deterministic sequence")
				check(clue.answer in e.clue.order and e.clue.order.size() == 3 and Catalogue.ArrayTools.unique_count(e.clue.order) == 3,"unique illustrated choice")
				var needed: int = e.math.target-e.math.fixed
				check(needed > 0 and needed <= e.math.cap and e.math.fixed+e.math.cap <= [5,10,20][math],"solvable drop count and bounds")
				if math == 1:
					check(e.math.part > 0 and e.math.part < e.math.target and e.math.fixed == 0,"sum matches all movable drops")
				if math == 2:
					check(e.math.fixed > 0 and e.math.target >= 13,"visible fixed quantities match teen puzzle")
				solve_helper(e)
				Rain.choose_object(e,clue.answer)
				fill_and_ring(r)
				check(e.stage == "calm" and r.grants == mini(2,turn+1),"replay retains the pool and caps materials")
	check(visited.size() == 9,"every clue variant exercised")
	check(Rain.math_task(2,false,0).fixed == 8 and Rain.math_task(2,false,0).target == 13,"8 + ? = 13 accepts five movable drops")
	m.data = m.fresh()
	var s := Learning.state(m.data,"add")
	s.merge({"band":2,"recent":[[2,0,false,0,0]]},true)
	var w := Learning.state(m.data,"missing_word")
	w.merge({"aid":true,"epoch":1,"recent":[[1,2,true,0,0]]},true)
	var learning: Dictionary = m.data.learning.duplicate(true)
	Rain.new_encounter(m.data.rain,m.data,0)
	var e: Dictionary = m.data.rain.encounter
	check(e.math.band == 2 and e.math.skill == "add" and e.clue.band == 1 and e.clue.aid,"Auto reads the chosen skill bands and aid")
	check(m.data.learning == learning,"lookups preserve learning state")

func helpers():
	var m := Adventure.new()
	check(not Rain.new_encounter(m.data.rain,m.data,2),"locked helpers cannot start")
	for id in 6:
		m.data = m.fresh()
		m.data.wins = [1,1,1,1,1]
		m.data.play_mode = "explorer" if id%2 else "animal"
		Rain.new_encounter(m.data.rain,m.data,0)
		var e: Dictionary = m.data.rain.encounter
		var puzzle := [e.clue.duplicate(true),e.math.duplicate(true)]
		if id > 0:
			check(Rain.change_helper(e,m.data.wins,id),"select available helper %d" % id)
		if id in [0,1]:
			Rain.find(e,"trail",(Rain.next_spot(e)+1)%3)
			check(e.action.wrong and e.stage == "find","wrong print or anchor keeps the turn")
			Rain.find(e,"trail",Rain.next_spot(e))
		else:
			Rain.find(e,"position",(Rain.mark(e)+1)%3)
			Rain.find(e,"symbol" if id == 4 else "use",0)
			check(e.action.wrong and e.stage == "find","wrong position keeps the turn")
		restart(m,"partial helper %d" % id)
		e = m.data.rain.encounter
		solve_helper(e)
		check(e.stage == "spell" and [e.clue,e.math] == puzzle,"helper changes the action and preserves both puzzles")
		check(not Rain.change_helper(e,m.data.wins,(id+1)%6),"helper locks after retrieving clapper")
		restart(m,"spell ready %d" % id)

func progress():
	var m := Adventure.new()
	var snapshot := others(m.data)
	var r: Dictionary = m.data.rain
	Rain.new_encounter(r,m.data,0)
	check(not Rain.change_helper(r.encounter,m.data.wins,1),"Pip can play before rescuing Clover")
	restart(m,"fresh encounter")
	solve_helper(m.data.rain.encounter)
	var e: Dictionary = m.data.rain.encounter
	var right: String = Rain.clue(e.clue.id).answer
	var wrong: String = Rain.OBJECTS[(Rain.OBJECTS.find(right)+1)%3]
	Rain.choose_object(e,wrong)
	Rain.hint(e)
	check(not Rain.choose_object(e,wrong),"duplicate wrong reading choice is ignored")
	restart(m,"missed reading choice and Hint")
	e = m.data.rain.encounter
	check(e.read_hint and e.misses == [wrong],"reading help and disabled choice restore")
	Rain.choose_object(e,right)
	Rain.hint(e)
	while e.drops <= e.math.target-e.math.fixed:
		Rain.move_drop(e,1)
	Rain.ring(m.data.rain)
	check(e.stage == "drops" and e.checked == e.drops,"wrong count keeps the work")
	var task := [e.clue.duplicate(true),e.math.duplicate(true)]
	m.data.math.mode = 2
	m.data.reading.mode = 1
	restart(m,"overfilled bell and changed family settings")
	e = m.data.rain.encounter
	check([e.clue,e.math] == task and e.math_hint,"paused tasks are frozen across settings changes")
	fill_and_ring(m.data.rain)
	check(m.data.rain.grants == 1 and not Rain.ring(m.data.rain),"successful final turn grants one pair")
	restart(m,"earned materials and wet pool")
	snapshot.math.mode = 2
	snapshot.reading.mode = 1
	check(others(m.data) == snapshot,"fresh play leaves all unrelated progress untouched")

func crafting():
	for order in [["chime","raft"],["raft","chime"]]:
		var m := Adventure.new()
		check(not Rain.craft(m.data.rain,order[0],0),"bench rejects insufficient supplies")
		finish(m,0)
		finish(m,0)
		check(Rain.pairs(m.data.rain) == 2,"bank both material pairs")
		for id in order:
			var rest := Rain.pairs(m.data.rain)-1
			check(Rain.craft(m.data.rain,id,0) and Rain.pairs(m.data.rain) == rest,"spending and placement are one transition")
			check(not Rain.craft(m.data.rain,id,0),"duplicate build is ignored")
			restart(m,"built "+id)
		finish(m,0)
		check(Rain.restored(m.data.rain) and Rain.pairs(m.data.rain) == 0 and m.data.rain.built == order,"third storm grants no pair and preserves both keepsakes")
		check(store.store(m.data,store.slot+"-export.json") and store.read(store.slot+"-export.json") == m.data,"export/import preserves both keepsakes")

func migration():
	var fixtures = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v4-questions.json"))
	var v3: Dictionary = fixtures[0].profile.duplicate(true)
	v3.version = 3
	for profile in [store.read("res://tests/fixtures/browser.json"),store.read("res://tests/fixtures/godot-v2.json"),store.decode(v3),store.decode(fixtures[1].profile)]:
		check(profile.get("version") == 7 and profile.rain == Rain.fresh(),"v1–v4 receive an untouched bell")
	var fixture = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v5-rain.json"))
	var m := Adventure.new()
	m.data = store.decode(fixture.profile)
	check(m.data.version == 7 and m.data.rain == Rain.fresh(),"v5 receives an untouched bell")
	check(JSON.parse_string(JSON.stringify(m.question())) == fixture.question and JSON.parse_string(JSON.stringify(m.question(true))) == fixture.practice,"captured v5 rescue and practice prompts are unchanged")
	check(m.data.run.hinted and m.data.run.wrong and m.data.learning.practice.moved == 1 and m.data.village.math_hint and m.data.village.seeds == 1,"v5 fixture contains all three partial activities")
	check(m.data.learning.skills.add.recent.size() == 5 and m.data.learning.skills.add.epoch == 1,"v5 contains prior evidence and a tuning epoch")
	var before := others(m.data)
	finish(m,2)
	check(Rain.craft(m.data.rain,"raft",2),"build rafting keepsake beside older sessions")
	restart(m,"v6 with simultaneous rescue, practice, jar and raft")
	check(others(m.data) == before,"entire earlier profile resumes unchanged")
	var v: Dictionary = m.data.village
	var preserved: Dictionary = m.data.rain.duplicate(true)
	Village.relocate(v,"cottage")
	for i in v.math.target-v.math.fixed-v.seeds:
		Village.adjust(v,1)
	Village.check_jar(v)
	Village.hang(v,"bridge")
	Village.replay(v,m.data.reading,m.data.math)
	check(m.data.rain == preserved,"moving or replaying the lantern leaves the storm and raft unchanged")
	while m.data.run.step < 4:
		var q := m.question()
		m.submit(false,m.data.run.task,q.options.find(q.answer))
	m.collect(1)
	var meadow: Dictionary = m.data.run.duplicate(true)
	finish(m,4)
	Rain.craft(m.data.rain,"chime",4)
	restart(m,"all grants and buildings beside meadow")
	check(m.data.run == meadow,"partly collected meadow survives")
	m.data.run = {}
	for id in Catalogue.SKILLS:
		var s := Learning.state(m.data,id)
		s.recent.clear()
		for i in 8:
			s.recent.append([s.band,0,false,i%2,0])
	restart(m,"populated v6 and no rescue")
	var handle := FileAccess.open(store.slot,FileAccess.READ)
	check(handle != null and handle.get_length() < 150000,"populated v6 fits save read limit")
	if handle != null:
		print("Populated v6 profile: %d / 150000 bytes" % handle.get_length())
		handle.close()
	for fault in ["duplicate","money","helper","stage","recipe","drops","miss","action","pennant"]:
		var bad := m.data.duplicate(true)
		match fault:
			"duplicate": bad.rain.built = ["chime","chime"]
			"money": bad.rain.grants = 1
			"helper": bad.rain.encounter.helper = 5
			"stage": bad.rain.encounter.stage = "find"
			"recipe": bad.rain.encounter.math.target += 1
			"drops": bad.rain.encounter.drops = 100
			"miss": bad.rain.encounter.misses = [Rain.clue(bad.rain.encounter.clue.id).answer]
			"action": bad.rain.encounter.action.wrong = true
			"pennant": bad.rain.raft_friend = -1
		check(store.decode(bad).is_empty() and not store.store(bad) and store.read(store.slot) == m.data,"invalid "+fault+" preserves the valid profile")

func run():
	create_timer(20).timeout.connect(func(): quit(1))
	store.slot = "user://rain-model-%d.json" % OS.get_process_id()
	puzzles()
	helpers()
	progress()
	crafting()
	migration()
	for suffix in ["",".bak",".tmp","-export.json","-export.json.bak"]:
		if FileAccess.file_exists(store.slot+suffix):
			DirAccess.remove_absolute(store.slot+suffix)
	print("Rain Bell model and saves: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
