extends SceneTree

const Adventure = preload("res://core/adventure.gd")
const Catalogue = preload("res://core/catalogue.gd")
const Learning = preload("res://core/learning.gd")
const Store = preload("res://core/save_store.gd")
const Village = preload("res://core/village.gd")
var checks := 0
var failures := 0
var store := Store.new()

func _initialize():
	call_deferred("run")

func check(passed: bool, description: String):
	checks += 1
	if not passed:
		failures += 1
		if failures < 30:
			printerr("FAIL: ",description)

func tune(model: Adventure, id: String, result: int, hinted := false):
	var task := Learning.recipe(model.data,id,Learning.RESCUE,0,10)
	Learning.record(model.data,task,result,hinted,Learning.RESCUE)

func adaptive():
	var m := Adventure.new()
	for i in 5:
		tune(m,"add",Learning.INDEPENDENT)
		tune(m,"subtract",Learning.INDEPENDENT)
		tune(m,"rhyme",Learning.INDEPENDENT)
	check(m.data.learning.skills.add.band == 1 and m.data.learning.skills.subtract.band == 1,"each skill earns its own band")
	check(m.data.learning.skills.rhyme.band == 0 and not m.data.learning.skills.rhyme.aid,"steady mixed reading holds")
	for i in 3:
		tune(m,"add",Learning.INDEPENDENT)
		tune(m,"subtract",Learning.RETRY,i == 0)
		tune(m,"rhyme",Learning.INDEPENDENT)
		if i < 2:
			check(m.data.learning.skills.subtract.band == 1,"support needs a full new window")
	check(m.data.learning.skills.subtract.band == 0 and m.data.learning.skills.add.band == 1,"only subtraction steps down")
	for i in 5:
		tune(m,"add",Learning.INDEPENDENT)
		if i < 3:
			tune(m,"subtract",Learning.RETRY)
	check(m.data.learning.skills.subtract.aid and m.data.learning.skills.add.band == 2,"scaffold the easiest subtraction while challenging addition")
	var subtract := m.lessons.from_recipe(Learning.recipe(m.data,"subtract",Learning.RESCUE,2,12))
	check(subtract.marks > 0 and subtract.marks <= 4 and subtract.cross > 0,"show smaller concrete subtraction")
	m.data.math.mode = 2
	for i in 9:
		tune(m,"subtract",Learning.INDEPENDENT)
	var fixed_task := Learning.recipe(m.data,"subtract",Learning.RESCUE,8,12)
	check(fixed_task.band == 2 and not fixed_task.aid and m.data.learning.skills.subtract.band == 0,"fixed band and preserved Auto state")
	m.data.learning.focus = "subtract"
	var next := Learning.select(m.data,"math")
	m.data.learning.focus = ""
	check(next == Learning.select(m.data,"math") and m.data.reading.mode == -1,"Off uses regular rotation and reading mode holds")
	check(m.data.learning.skills.subtract.recent.size() == 8,"history bounded to eight")

func variety():
	var m := Adventure.new()
	check(m.lessons.content_valid(),"catalogue and authored content")
	var rows := []
	var sources := ["math"]+m.lessons.READING.data.keys()+m.lessons.PRACTICE_READING.data.keys()
	for id in Catalogue.SKILLS:
		rows.append([id,Catalogue.SKILLS[id].duplicate(true)])
	check(Catalogue.validate(rows,sources),"valid catalogue")
	check(not Catalogue.validate(rows+[rows[0]],sources),"duplicate ID rejected")
	var bad: Array = rows.duplicate(true)
	bad[0][1][3] = ["absent"]
	check(not Catalogue.validate(bad,sources),"missing prerequisite rejected")
	bad[0][1][3] = ["add"]
	check(not Catalogue.validate(bad,sources),"cycle rejected")
	bad[0][1][3] = ["teens"]
	check(not Catalogue.validate(bad,sources),"impossible band rejected")
	for id in Catalogue.SKILLS:
		var spec: Array = Catalogue.SKILLS[id]
		for band in spec[2]:
			m.data[spec[1]].mode = band
			for source in [Learning.RESCUE,Learning.PRACTICE]:
				var round_items := []
				for i in 36:
					var recipe := Learning.recipe(m.data,id,source,i,3271+i)
					var q := m.lessons.from_recipe(recipe)
					check(q == m.lessons.from_recipe(recipe),"recipe reproducible "+id)
					check(q.options.size() == 3 and Catalogue.ArrayTools.unique_count(q.options) == 3 and q.answer in q.options,"three unique choices "+id)
					if spec[1] == "math":
						check(int(q.answer) in range(1,[5,10,20][band]+1) and q.options.all(func(s): return int(s) in range([5,10,20][band]+1)), "math bounds "+id)
					if q.has("counter"):
						check(q.counter.goal > 0 and q.counter.goal <= q.counter.max,"counter bounds "+id)
					if q.has("tiles"):
						check(Catalogue.ArrayTools.unique_count(q.tiles) == q.tiles.size() and q.solution.all(func(s): return s in q.tiles),"one sequence of distinct tiles "+id)
					if q.has("evidence"):
						check(q.evidence.size() == 2 and q.detail in q.evidence[q.evidence_answer],"one evidenced sentence "+id)
					if source == Learning.PRACTICE:
						var signature: Array = [q.line,q.get("counter",{}),q.get("solution",[])]
						if id == "count":
							signature.append(q.marks)
						check(signature not in round_items,"no repeat in a three-item round "+id)
						round_items.append(signature)
						if round_items.size() == 3:
							round_items.clear()
			check(m.start_practice(id),"play concrete response "+id)
			for activity in 3:
				complete_practice(m,Learning.INDEPENDENT)
			check(m.active(true).step == 3 and m.active(true).results == [[0,false],[0,false],[0,false]],"completed concrete round "+id)
	var first := Adventure.new()
	var second := Adventure.new()
	first.rng.seed = 718
	second.rng.seed = 718
	var visited := {}
	var last := ["",""]
	for i in 90:
		for m2 in [first,second]:
			if m2.data.run.is_empty():
				m2.begin(1)
		var t: Dictionary = first.data.run.task
		var subject: int = first.data.run.step%2
		check(t == second.data.run.task,"seeded rotation")
		check(last[subject] != t.skill,"avoid adjacent repeats per subject")
		last[subject] = t.skill
		visited[t.skill] = true
		for m2 in [first,second]:
			var q: Dictionary = m2.question()
			m2.submit(false,m2.data.run.task,q.options.find(q.answer))
			if m2.data.run.step == 4:
				m2.data.run = {}
	check(visited.size() == Catalogue.SKILLS.size(),"every Auto skill enters rotation without an accuracy gate")

func complete_practice(m: Adventure, outcome: int):
	var r: Dictionary = m.active(true)
	var q := m.question(true)
	var token: Dictionary = r.task
	var choice: int = q.options.find(q.answer)
	if q.has("tiles") or q.get("counter",{}).get("direct",false):
		choice = -1
	if outcome != Learning.INDEPENDENT:
		m.hint(true,token)
	if outcome == Learning.RETRY:
		check(m.submit(true,token,choice) == 0 and r.hinted and r.wrong,"checked too early with Hint records a retry")
	if q.has("counter"):
		while r.moved != q.counter.goal:
			m.adjust(true,token,"berry",1 if r.moved < q.counter.goal else -1)
		if q.counter.bundle:
			m.adjust(true,token,"bundle")
	elif q.has("tiles"):
		for part in q.solution:
			m.adjust(true,token,"tile",q.tiles.find(part))
	elif q.has("evidence"):
		m.adjust(true,token,"evidence",q.evidence_answer)
	check(m.submit(true,token,choice) == 1 and m.submit(true,token,choice) == -1,"one completion per token")

func continuity():
	var m := Adventure.new()
	m.begin(1)
	var token: Dictionary = m.data.run.task
	var q := m.question()
	m.submit(false,token,(q.options.find(q.answer)+1)%3)
	m.hint(false,token)
	m.adjust(false,token,"mark",0)
	m.data.play_mode = "explorer"
	m.data.appearance.scarf = "sky"
	Village.start(m.data.village,m.data.reading,m.data.math)
	Village.read_sign(m.data.village)
	Village.choose_basket(m.data.village,Village.CLUES[m.data.village.clue][2])
	Village.adjust(m.data.village,1)
	Village.hint(m.data.village)
	var original := m.data.duplicate(true)
	m.data.learning.focus = "subtract"
	check(m.start_practice(),"start chosen round")
	m.adjust(true,m.active(true).task,"berry",1)
	check(store.store(m.data),"save partial practice")
	m.data = store.restore()
	check(m.active(true).moved == 1 and m.question() == q,"resume a partially moved berry and exact rescue")
	for outcome in [Learning.INDEPENDENT,Learning.PROMPTED,Learning.RETRY]:
		complete_practice(m,outcome)
	check(Learning.sample(m.data.learning.skills.subtract) == [1,1,1,0,3],"report totals include only three practice results")
	var finished := m.data.duplicate(true)
	var path := store.slot
	store.slot += "/missing/save.json"
	check(not store.store(m.data),"failed write")
	store.slot = path
	check(store.store(m.data) and store.restore() == finished,"retry writes exactly the same session and history")
	m.data.learning.focus = "blend"
	m.data.math.mode = 2
	check(store.store(m.data),"changed settings save")
	m.data = store.restore()
	check(m.question() == q and m.data.run == original.run and m.data.stars == original.stars
		and m.data.math.deck == original.math.deck and m.data.wins == original.wins,"rescue state preserved")
	check(m.data.village == original.village and m.data.appearance == original.appearance,"jar assistance and dress preserved")
	while m.data.run.step < 4:
		q = m.question()
		m.submit(false,m.data.run.task,q.options.find(q.answer))
	m.collect(0)
	var meadow: Dictionary = m.data.run.duplicate(true)
	check(m.start_practice("blend"),"start a new goal alongside meadow")
	for i in 3:
		complete_practice(m,i)
	check(store.store(m.data) and store.restore().run == meadow,"partial meadow persists through practice")
	check(m.data.stars == 5 and m.data.math.solved == 2 and m.data.reading.solved == 2 and m.data.math.first == 1,"only rescue updates rewards and lifetime totals")

func saves():
	var fixtures = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v4-questions.json"))
	var m := Adventure.new()
	for fixture in fixtures:
		m.data = store.decode(fixture.profile)
		check(m.data.version == 6 and JSON.parse_string(JSON.stringify(m.question())) == fixture.question,"v4 matches captured original question including options")
		check(m.data.run.misses == fixture.disabled.map(func(x): return int(x)) and (m.data.run.hinted or m.data.run.wrong) == fixture.helped,"v4 preserves disabled choices and visible help")
		check(m.data.learning.skills.is_empty(),"legacy stats do not invent a history")
		check(store.store(m.data) and store.restore() == m.data,"migrated question round trips")
	var v3: Dictionary = fixtures[0].profile.duplicate(true)
	v3.version = 3
	check(not store.decode(v3).is_empty(),"v3 migrates")
	check(store.read("res://tests/fixtures/browser.json").learning.focus == "" and store.read("res://tests/fixtures/godot-v2.json").reading.skills.story == [1,1],"v1 and v2 carry totals and default focus Off")
	m.data = m.fresh()
	check(store.decode(m.data) == m.data,"empty rescue initializes full profile")
	for key in Catalogue.SKILLS:
		var state := Learning.state(m.data,key)
		for i in 8:
			state.recent.append([state.band,i%3,i%3 != 0,i%2,0])
		Learning.settings(m.data,key).skills[key] = [99999998,99999999]
		state.epoch = 99999999
		state.last = 99999999
		state.items = 99999999
	m.data.learning.cursor = [99999999,99999999]
	m.data.learning.practice_cursor = Store.MAX_PRACTICE-1
	m.data.learning.focus = "subtract"
	m.start_practice()
	m.adjust(true,m.active(true).task,"berry",1)
	check(store.store(m.data) and store.read(store.slot) == m.data,"populated profile fits read limit")
	var f := FileAccess.open(store.slot,FileAccess.READ)
	print("Populated profile: ",f.get_length()," / 150000 bytes.")
	f.close()
	for issue in ["skill","history","focus","range","hint","session","epoch"]:
		var bad: Dictionary = m.data.duplicate(true)
		match issue:
			"skill": bad.learning.skills["unknown"] = {}
			"history": bad.learning.skills.add.recent.append([0,0,false,0,0])
			"focus": bad.learning.focus = "unknown"
			"range": bad.learning.practice.moved = 25
			"hint": bad.learning.practice.hinted = "true"
			"session": bad.learning.practice.task.seed += 1
			"epoch": bad.learning.skills.add.recent[0][4] = 100000000
		check(store.decode(bad).is_empty() and not store.store(bad) and store.restore() == m.data,"reject invalid "+issue+" without replacing profile")
	check(store.store(m.data,store.slot+"-export.json") and store.read(store.slot+"-export.json") == m.data,"export and import fully populated profile")

func run():
	store.slot = "user://learning-%d.json" % OS.get_process_id()
	adaptive()
	variety()
	continuity()
	saves()
	for suffix in ["",".bak",".tmp","-export.json","-export.json.bak"]:
		if FileAccess.file_exists(store.slot+suffix):
			DirAccess.remove_absolute(store.slot+suffix)
	print("Learning model and saves: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
