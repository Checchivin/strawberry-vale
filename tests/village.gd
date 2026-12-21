extends SceneTree

const Main = preload("res://main.tscn")
const Adventure = preload("res://core/adventure.gd")
const Village = preload("res://core/village.gd")
const Store = preload("res://core/save_store.gd")

var checks := 0
var failures := 0
var store := Store.new()

func _initialize():
	call_deferred("run")

func check(condition: bool, description: String):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func clean(path: String):
	for suffix in ["", ".bak", ".tmp"]:
		var file: String = path + suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)

func restart(model: RefCounted, description: String):
	check(store.store(model.data), "write " + description)
	var restored := store.read(store.slot)
	check(restored == model.data, "round-trip " + description)
	if not restored.is_empty():
		model.data = restored

func valid_content():
	var seen := {}
	for deck in Village.CLUE_DECK:
		check(deck.size() >= 2, "two clues in band")
		var solutions := []
		for id in deck:
			check(Village.CLUES.has(id) and not seen.has(id), "unique stable clue ID")
			seen[id] = true
			var row: Array = Village.CLUES[id]
			check(not row[0].is_empty() and not row[1].is_empty(), "clue has text and a concrete hint")
			check(row[2] in Village.BASKETS and id.ends_with("-"+row[2]), "one expected solution per clue")
			solutions.append(row[2])
		check(solutions.has("sun") and solutions.has("moon"), "both designs appear in each band")
	check(seen.size() == Village.CLUES.size(), "every clue is available")
	for band in 3:
		for turn in 500:
			var q := Village.problem(band,turn)
			var answer: int = q.target-q.fixed
			check(answer > 0 and answer < Village.CAPACITY and q.target <= [5,10,20][band],"problem bounds and room to overfill")
			check((q.fixed > 0) == (band == 2), "only missing addends start with fixed lights")
			if band == 1:
				check(q.part > 0 and q.part < q.target, "both addends are positive")
	check(Village.problem(2,0) == {"level":2,"fixed":7,"target":12}, "7 + ? = 12")
	check(Village.decode({"clue":[]}).is_empty(), "malformed village rejected")

func playthroughs():
	var model := Adventure.new()
	model.data.reading.mode = 0
	model.data.reading.level = 2
	model.data.math.level = 2
	var v: Dictionary = model.data.village
	check(not Village.read_sign(v) and not Village.hang(v,"bridge"), "fresh transition guards")
	check(Village.start(v,model.data.reading,model.data.math), "start with mixed manual and Auto")
	restart(model,"before sign, empty rescue")
	v = model.data.village
	check(v.clue == "initial-moon" and v.math.level == 2, "independent level selection")
	model.data.reading.mode = 2
	model.data.math.mode = 0
	check(not Village.start(v,model.data.reading,model.data.math), "active task frozen")
	check(Village.read_sign(v), "read sign")
	restart(model,"open clue")
	v = model.data.village
	check(Village.hint(v) and not Village.hint(v), "hint idempotent")
	restart(model,"reading hint")
	v = model.data.village
	check(v.read_help == "hint", "reading hint persisted")
	check(Village.choose_basket(v,"sun") and v.stage == "basket" and v.clue == "initial-moon", "concrete retry with same clue")
	restart(model,"incorrect basket")
	v = model.data.village
	check(v.read_help == "wrong", "wrong choice assistance persisted")
	check(Village.choose_basket(v,"moon") and not Village.choose_basket(v,"moon"), "open only once")
	check(v.reading_totals == [0,1] and v.math == Village.problem(2,0), "only reading counted and original math frozen")
	restart(model,"jar revealed")
	v = model.data.village
	check(not Village.adjust(v,-1) and not Village.adjust(v,2), "jar stays within bounds")
	for i in 2:
		Village.adjust(v,1)
	restart(model,"partially filled jar")
	v = model.data.village
	check(v.seeds == 2 and v.checked == -1, "partial jar without assistance")
	check(Village.hint(v), "math hint")
	restart(model,"math hint and partial jar")
	v = model.data.village
	check(v.math_hint and v.seeds == 2, "restore math help and seeds")
	while v.seeds < Village.CAPACITY:
		Village.adjust(v,1)
	check(not Village.adjust(v,1) and Village.check_jar(v) and v.checked == Village.CAPACITY, "overfill and submit")
	check(not Village.check_jar(v) and v.stage == "seeds", "repeat incorrect check avoids mutation")
	restart(model,"overfilled checked jar")
	v = model.data.village
	while v.seeds > 5:
		Village.adjust(v,-1)
	check(Village.check_jar(v) and not Village.check_jar(v), "fix and count once")
	check(v.math_totals == [0,1] and v.math.fixed == 7, "math assisted and fixed lights preserved")
	restart(model,"ready to hang")
	v = model.data.village
	check(not Village.hang(v,"tower") and Village.hang(v,"cottage"), "only valid lamp sites")
	check(not Village.hang(v,"bridge"), "duplicate hang ignored")
	restart(model,"cottage lamp")
	v = model.data.village
	check(Village.relocate(v,"bridge") and not Village.relocate(v,"bridge"), "idempotent relocation")
	model.data.reading.mode = -1
	model.data.reading.level = 1
	model.data.math.mode = 1
	check(Village.replay(v,model.data.reading,model.data.math), "replay at the new settings")
	check(v.lamp == "bridge" and v.clue == "day-night-sun" and v.math.level == 1, "old lamp and mixed levels on replay")
	check(Village.relocate(v,"cottage") and v.stage == "sign", "relocate independently during replay")
	finish(v,true)
	check(v.lamp == "bridge" and v.reading_totals == [1,1] and v.math_totals == [1,1], "replay earns objective credit without a second lamp")
	model.data.reading.mode = 2
	model.data.math.mode = 0
	check(Village.replay(v,model.data.reading,model.data.math), "third playthrough")
	check(v.clue == "sky-details-moon" and v.math.level == 0, "third reading and math bands")
	finish(v,false)
	check(v.reading_totals == [2,1] and v.math_totals == [2,1], "all reporting totals")
	restart(model,"replay completed twice")

func finish(v: Dictionary, relocate_to_bridge: bool):
	Village.read_sign(v)
	Village.choose_basket(v,Village.CLUES[v.clue][2])
	for i in v.math.target-v.math.fixed:
		Village.adjust(v,1)
	Village.adjust(v,1)
	Village.adjust(v,-1)
	Village.check_jar(v)
	Village.hang(v,"bridge" if relocate_to_bridge else "cottage")

func migration_and_validation():
	var data := store.read("res://tests/fixtures/browser.json")
	check(data.version == 9 and data.run.caught == [0] and data.village == Village.fresh(), "synthetic browser v1 migration")
	var model := Adventure.new()
	var v2 = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/godot-v2.json"))
	model.data = store.decode(v2)
	var question := model.question()
	check(model.data.version == 9 and model.data.village == Village.fresh(), "Godot v2 migration")
	check(model.data.run.task == {"v":0,"skill":"story","subject":"reading","band":1,"index":1,"seed":1729}
		and model.data.run.hinted and not model.data.run.wrong and model.data.run.misses.is_empty()
		and model.data.reading.deck == [2,1,0] and question.level == 1, "v2 keeps pending question inputs")
	check(model.data.motion == false and model.data.trails == [3,2], "v2 motion and trails")
	restart(model,"v2 pending after upgrade")
	check(model.question() == question, "v2 question and order after new write")
	var issues := {"stage":"warp","clue":"unknown", "seeds":16, "lamp":"tower",
		"turn":-1, "math":{"level":3,"fixed":3,"target":1}, "checked":3,
		"reading_totals":[2,0], "math_totals":[1,-1], "math_hint":3}
	Village.start(model.data.village,model.data.reading,model.data.math)
	Village.read_sign(model.data.village)
	for key in issues:
		var invalid: Dictionary = model.data.duplicate(true)
		invalid.village[key] = issues[key]
		check(store.decode(invalid).is_empty(), "reject invalid " + key)
	var invalid: Dictionary = model.data.duplicate(true)
	invalid.village.stage = "hang"
	check(store.decode(invalid).is_empty(), "reject stage without completed tasks and correct seed count")
	invalid = model.data.duplicate(true)
	invalid.village.stage = "lit"
	invalid.village.lamp = "bridge"
	check(not store.store(invalid) and store.read(store.slot).version == 9, "temporary validation preserves previous main slot")
	clean(store.slot)

func resume_rescue(meadow: bool):
	var model := Adventure.new()
	model.begin(1)
	var q := model.question()
	var answer: int = q.options.find(q.answer)
	model.submit(false,model.data.run.task,(answer+1)%3)
	model.hint(false,model.data.run.task)
	if meadow:
		while model.data.run.step < 4:
			q = model.question()
			model.submit(false,model.data.run.task,q.options.find(q.answer))
		model.collect(1)
	var paused: Dictionary = model.data.duplicate(true)
	paused.erase("village")
	q = model.question()
	Village.start(model.data.village,model.data.reading,model.data.math)
	finish(model.data.village,true)
	restart(model,"village alongside "+("partial meadow" if meadow else "paused rescue question"))
	var after: Dictionary = model.data.duplicate(true)
	after.erase("village")
	check(after == paused and model.question() == q, "question, options, answer, roll, misses, flags, decks and all rescue progress unchanged")
	if not meadow:
		while model.data.run.step < 4:
			q = model.question()
			model.submit(false,model.data.run.task,q.options.find(q.answer))
	for i in 3:
		model.collect(i)
	check(model.data.wins == [1,0,0,0,0] and model.data.stars == 7, "rescue still awards seven stars")

func storage_routes():
	clean(store.slot)
	var app = Main.instantiate()
	app.store = store
	root.add_child(app)
	app.go("village")
	var v: Dictionary = app.model.data.village
	check(app.current.speaker == "Pip", "Pip speaks on a fresh profile")
	Village.read_sign(v)
	Village.choose_basket(v,Village.CLUES[v.clue][2])
	for i in v.math.target:
		Village.adjust(v,1)
	Village.check_jar(v)
	var good_path := store.slot
	store.slot = good_path + "/missing/save.json"
	app.current.interact("bridge")
	app.current.interact("bridge")
	check(app.save_pending and app.current.retry_button.visible and v.stage == "lit" and v.math_totals == [1,0],
		"failed write is visible, retains in-memory lamp and counts once")
	store.slot = good_path
	app.current.retry_save()
	check(not app.save_pending and store.read(store.slot).village == v, "retry saves completed lamp")
	Village.relocate(v,"cottage")
	check(store.store(app.model.data), "write again for backup")
	var corrupt := FileAccess.open(store.slot,FileAccess.WRITE)
	corrupt.store_string("{}")
	corrupt.close()
	check(store.restore().village.lamp == "bridge" and not store.warning.is_empty(), "recover village from backup")
	app.go("parents")
	var exported := good_path + "-export.json"
	app.current.selected(exported,true)
	check(store.read(exported) == app.model.data, "parent export includes the village")
	var page = app.current
	var wrong := FileAccess.open(good_path+"-invalid.json",FileAccess.WRITE)
	wrong.store_string('{"version":3}')
	wrong.close()
	page.selected(good_path+"-invalid.json",false)
	check(page.candidate.is_empty() and app.model.data.village.lamp == "cottage", "invalid import preserves open profile")
	page.selected(exported,false)
	check(not page.candidate.is_empty() and app.route == "parents", "import waits for confirmation")
	var popup: ConfirmationDialog = page.get_child(-1)
	popup.confirmed.emit()
	popup.confirmed.emit()
	await process_frame
	check(app.route == "map" and app.model.data.village == v and store.read(good_path).village == v, "import restores once after repeated confirmation")
	app.go("parents")
	app.current.replace(true)
	check(app.model.data.village == Village.fresh() and store.read(good_path).village == Village.fresh(), "reset clears village")
	# Let AudioServer retire the last real WAV playback before freeing its node.
	check(app.player.stream is AudioStreamWAV, "village interaction exercised an audio cue")
	app.player.stop()
	await create_timer(maxf(0.12,2.0*AudioServer.get_time_to_next_mix())).timeout
	app.player.stream = null
	await process_frame
	root.remove_child(app)
	app.queue_free()
	await process_frame
	clean(exported)
	clean(good_path+"-invalid.json")

func run():
	store.slot = "user://village-model-" + str(OS.get_process_id()) + ".json"
	clean(store.slot)
	valid_content()
	playthroughs()
	migration_and_validation()
	resume_rescue(false)
	resume_rescue(true)
	await storage_routes()
	clean(store.slot)
	await create_timer(0.3).timeout
	print("Village model and saves: ", checks, " checks, ", failures, " failures.")
	quit(1 if failures else 0)
