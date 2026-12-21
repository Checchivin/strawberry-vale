extends "res://tests/pickup_ui.gd"

const FIXTURE = preload("res://tests/fixtures/godot-v9-pickup.json")

func from_profile():
	var original := STORE.new().decode(FIXTURE.data)
	await launch(original)
	await point("Site1")
	check(app.route == "switch" and root.gui_get_focus_owner() == named("KeepRescue"),"rescue switch defaults to keeping the paused question")
	await key(KEY_ESCAPE)
	check(root.gui_get_focus_owner() == named("Site1") and app.model.data == original,"switch Escape returns to the painted site without changes")
	await launch(original)
	await capture("busy-map")
	for i in 7:
		if i > 0:
			await launch()
		var rows := NOTES.paused(app.model.data)
		await point("AdventuresEntry")
		check(app.journal_region == "continue","cold start defaults to Continue for paused work")
		for twice in i/3:
			await point("JournalNext")
		await point("JournalListen")
		if i in [0,3,6]:
			await capture("continue-%d" % (i/3+1))
		await point("Guide_"+rows[i].id)
		match rows[i].id:
			"rescue":
				check(app.route == "quest" and app.current.q == app.model.question() and app.current.choices[2].disabled,
					"Continue restores the exact rescue and disabled choice")
			"practice":
				check(app.route == "focused_practice" and app.current.r == original.learning.practice,"Continue restores exact Pip task")
			"lantern","rain","mail":
				check(app.route == "village" and app.current.guide_marker == rows[i].target and app.current.path.is_empty(),
					"Continue guides without auto-approaching "+rows[i].id)
			"marsh":
				check(app.route == "marsh" and app.current.guide == "workshop" and app.current.path.is_empty(),"Continue guides to the paused miniature")
			"picnic":
				check(app.route == "garden" and root.gui_get_focus_owner() == named("Target_blanket")
					and app.current.arrival == "blanket","picnic cue and first focus both show the blanket")
		check(app.store.writes == 0 and app.model.data == original and app.store.restore() == original,
			"restart, page, Listen and open "+rows[i].id+" write zero fields")
	var model := A.new()
	model.data = original.duplicate(true)
	while model.data.run.step < 4:
		var q := model.question()
		model.submit(false,model.data.run.task,q.options.find(q.answer))
	model.collect(1)
	await launch(model.data)
	await keyboard("AdventuresEntry")
	await keyboard("Guide_rescue")
	check(app.route == "meadow" and not app.current.marks.has(1) and app.store.writes == 0,"Continue restores a partial meadow without recollecting")

func practice_replacement():
	var profile := A.new()
	profile.begin(1)
	profile.hint(false,profile.data.run.task)
	profile.data.learning.focus = "count"
	profile.start_practice()
	var first := profile.question(true)
	for i in int(first.counter.goal):
		profile.adjust(true,profile.data.learning.practice.task,"berry",1)
	profile.submit(true,profile.data.learning.practice.task,-1 if first.counter.direct else first.options.find(first.answer))
	var frozen: Dictionary = profile.data.learning.practice
	profile.adjust(true,frozen.task,"berry",1)
	profile.hint(true,frozen.task)
	await launch(profile.data)
	await keyboard("ParentsEntry")
	await keyboard("SkillDetails")
	await keyboard("Focus_add")
	await key(KEY_ESCAPE)
	var before: Dictionary = app.model.data.duplicate(true)
	var writes: int = app.store.writes
	await keyboard("StartPractice")
	check(app.route == "practice_offer" and root.gui_get_focus_owner() == named("KeepPractice")
		and "Counting" in named("KeepPractice").text and "Addition" in named("ReplacePractice").text,
		"Parent replacement defaults to keeping Counting and names Addition")
	await capture("replace-practice")
	await key(KEY_ESCAPE)
	check(app.route == "parents" and app.model.data == before and app.store.writes == writes,"Escape keeps all frozen work and outcomes")
	await key(KEY_ESCAPE)
	await keyboard("TrailsEntry")
	await keyboard("PipPractice")
	check(app.route == "practice_offer" and root.gui_get_focus_owner() == named("KeepPractice"),"Trails uses the same replacement decision")
	if app.route != "practice_offer":
		return
	app.store.slot = slot+"/missing/choice.json"
	await point("ReplacePractice")
	check(app.model.data == before and app.current.warning.text != "" and not app.practice_draft.is_empty(),"practice I/O failure preserves the exact old round")
	await capture("replace-retry")
	await point("CancelPractice")
	check(app.route == "trails" and app.model.data == before and app.practice_draft.is_empty(),"cancel discards the proposed replacement")
	app.store.slot = slot
	await point("PipPractice")
	await point("ReplacePractice")
	check(app.route == "focused_practice" and app.model.data.learning.practice.skill == "add"
		and app.model.data.learning.practice_cursor == before.learning.practice_cursor+1
		and app.model.data.learning.skills.count == before.learning.skills.count and app.model.data.run == before.run,
		"replacement writes exactly one round and retains results and the hinted rescue")
	check(app.store.restore() == app.model.data,"replacement is durable")
	var ineligible: Dictionary = before.duplicate(true)
	ineligible.learning.focus = "missing_addend"
	ineligible.math.mode = 0
	await launch(ineligible)
	await point("ParentsEntry")
	await point("StartPractice")
	check(app.route == "focused_practice" and app.model.data.learning.practice == ineligible.learning.practice,
		"new fixed level cannot block a frozen round")

func table_counts() -> Array:
	var result := []
	for i in 2:
		var count: Label = app.current.serving.get_node_or_null("PlateCount%d" % i)
		result.append(int(count.text) if count != null else -1)
	return result

func pick(id: String, with_keys: bool):
	if with_keys:
		await keyboard(id)
	else:
		await point(id)

func replay_picnic(with_keys: bool):
	var profile := A.new().data
	profile.sound = false
	profile.motion = false
	PICNIC.start(profile.picnic,profile)
	PICNIC.choose(profile.picnic.active,"leaf")
	for plate in [0,0,1]:
		PICNIC.move(profile.picnic.active,-1,plate)
	PICNIC.check(profile.picnic.active)
	PICNIC.finish(profile.picnic,"starlight")
	var old: Dictionary = profile.picnic.done.duplicate(true)
	await launch(profile)
	await pick("GardenEntry",with_keys)
	check(table_counts() == [2,1] and root.gui_get_focus_owner() == named("Target_blanket"),"durable table and arrival focus before replay")
	await pick("Target_blanket",with_keys)
	await wait_walk()
	if not with_keys:
		await capture("saved-night-table")
	await pick("NewPicnic",with_keys)
	var a: Dictionary = app.model.data.picnic.active
	var answer: String = PICNIC.row("clues",a.clue.id).answer
	await pick("Cloth_"+answer,with_keys)
	check(table_counts() == [0,0] and app.model.data.picnic.done == old,"new cloth editor shows empty active plates without touching the saved table")
	await pick("AddPip" if with_keys else "TapPlate0",with_keys)
	var first: Label = app.current.panel.get_node("ShareCount0")
	var second: Label = app.current.panel.get_node("ShareCount1")
	check(table_counts() == [1,0] and first.text == "Pip · 1" and second.text == "Leaf · 0",
		"tap updates both lawn plates and panel to one and zero")
	if not with_keys:
		await capture("replacement-active-table")
	await pick("GardenClose",with_keys)
	check(table_counts() == [2,1] and app.model.data.picnic.active.moved == [1,0],"leaving editor restores the old display and keeps draft")
	await launch()
	await pick("GardenEntry",with_keys)
	await pick("Target_blanket",with_keys)
	await wait_walk()
	check(table_counts() == [1,0],"restart and reopen restores the active arrangement")
	a = app.model.data.picnic.active
	var target: Array = PICNIC.spec(a).target
	for n in int(target[0])-1:
		await pick("AddPip",with_keys)
	for n in int(target[1]):
		await pick("AddLeaf",with_keys)
	await pick("CheckShare",with_keys)
	check(table_counts() == PICNIC.normalized(target) and app.model.data.picnic.done == old,"scene selection previews the exactly solved new table")
	app.store.slot = slot+"/missing/scene.json"
	await pick("Sunshine",with_keys)
	check(table_counts() == PICNIC.normalized(target) and app.model.data.picnic.done == old,
		"failed write retains the active solved preview and old committed table")
	if not with_keys:
		await capture("picnic-replacement-retry")
	app.store.slot = slot
	await pick("GardenRetry",with_keys)
	check(app.model.data.picnic.active.is_empty() and table_counts() == PICNIC.normalized(target) and app.store.restore() == app.model.data,
		"Retry commits the scene and exact replacement once")

func run():
	prepare()
	slot = "user://pickup-resume-%d.json" % OS.get_process_id()
	await from_profile()
	await practice_replacement()
	await replay_picnic(false)
	await replay_picnic(true)
	finish("Resume input")
