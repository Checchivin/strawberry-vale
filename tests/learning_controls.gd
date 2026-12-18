extends SceneTree
## Pass an existing output directory after -- to capture both size runs.

const Main = preload("res://main.tscn")
const Learning = preload("res://core/learning.gd")
var app
var slot := "user://learning-input-%d.json" % OS.get_process_id()
var failures := 0
var checks := 0
var directory := ""

func _initialize():
	call_deferred("run")

func check(condition: bool, description: String):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ",description)

func play():
	app = Main.instantiate()
	app.store.slot = slot
	app.model.rng.seed = 2026
	root.add_child(app)
	app.speech_available = false
	await process_frame

func key(code: Key):
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)
	await process_frame

func click(at: Vector2):
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await process_frame

func act(path: String, keyboard: bool):
	var control: Button = app.current.find_child(path,true,false)
	if control == null or not control.is_visible_in_tree() or control.disabled:
		check(false,"available "+path+" on "+app.route)
		return
	if not keyboard:
		await click(control.get_global_rect().get_center())
		return
	for i in 40:
		if root.gui_get_focus_owner() == control:
			await key(KEY_ENTER)
			return
		await key(KEY_TAB)
	check(false,"Tab reaches "+path)

func inspect(node: Node):
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree() and child.has_meta("planned"):
			var measured: Vector2 = child.get_combined_minimum_size()
			var intended: Vector2 = child.get_meta("planned")+Vector2.ONE
			check(measured.x <= intended.x and measured.y <= intended.y,"fits "+str(child.get("text")))
		inspect(child)

func capture(name: String):
	inspect(app.current)
	if directory.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var size := root.size
	check(image.get_size() == size and image.save_png(directory.path_join("%d-%s.png" % [size.x,name])) == OK,"captured "+name)

func route(expected: String) -> bool:
	var ok: bool = app.route == expected
	check(ok,"route "+expected+" received "+app.route)
	return ok

func scenario(keyboard: bool):
	await play()
	if keyboard:
		await act("PlayEntry",true)
	else:
		await act("PlayEntry",false)
	if not route("quest"):
		return
	var q: Dictionary = app.model.question()
	var wrong: int = (q.options.find(q.answer)+1)%3
	await key(KEY_1+wrong)
	if keyboard:
		await act("QuestHint",true)
	else:
		await act("QuestHint",false)
	var paused: Dictionary = app.model.data.run.duplicate(true)
	check(paused.hinted and paused.wrong and paused.misses == [wrong],"real miss and hint")
	await key(KEY_ESCAPE)
	await act("ParentsEntry",keyboard)
	if not route("parents"):
		return
	if keyboard:
		await act("MotionToggle",true)
		check(not app.model.data.motion,"reduced motion via keyboard")
	await act("SkillDetails",keyboard)
	if not route("skills"):
		return
	await act("Focus_subtract",keyboard)
	await capture("skill-report")
	await act("StartPractice",keyboard)
	if not route("focused_practice"):
		return
	for i in 3:
		var practice: Dictionary = app.model.active(true)
		var task: Dictionary = app.model.question(true)
		check(practice.step == i,"visible three-item progression")
		var choice: int = task.options.find(task.answer)
		if i == 0:
			await act("Listen",keyboard)
			check(not practice.hinted and not practice.wrong and "No English voice" in app.current.feedback.text,"missing speech fallback needs no assistance")
			await act("MoveOne",keyboard)
			await act("MapExit",keyboard)
			await act("ParentsEntry",keyboard)
			await act("ResumePractice",keyboard)
			check(app.model.active(true).moved == 1,"resume partial practice from parents")
		if i == 2:
			await act("Choice%d" % ((choice+1)%3),keyboard)
		if i > 0:
			await act("Hint",keyboard)
		for j in range(practice.moved,task.counter.goal):
			await act("MoveOne",keyboard)
		if i == 1:
			await capture("berry-activity")
		if i == 2:
			app.store.slot = slot+"/missing/save.json"
		await act("Choice%d" % choice,keyboard)
		if i == 2:
			check(app.save_pending and practice.step == 3,"failed final save leaves one completion in memory")
			app.store.slot = slot
			await act("RetryProgressSave",keyboard)
			check(not app.save_pending and app.store.read(slot).learning.practice.results.size() == 3,"retry writes the same three outcomes")
		await act("NextItem",keyboard)
	check(app.model.active(true).results == [[0,false],[1,true],[2,true]],"Listen, Hint and retry recorded exactly once")
	await capture("practice-summary")
	await act("MapExit",keyboard)
	await act("ParentsEntry",keyboard)
	await act("SkillDetails",keyboard)
	await capture("skill-after-practice")
	await act("NextSkills",keyboard)
	await act("NextSkills",keyboard)
	await capture("long-skill-labels")
	await act("FocusOff",keyboard)
	await key(KEY_ESCAPE)
	await act("MathLevel",keyboard)
	check(app.model.data.math.mode == 0 and app.model.data.learning.focus == "","manual level and focus Off")
	app.player.stop()
	app.player.stream = null
	root.remove_child(app)
	app.queue_free()
	await play()
	await act("PlayEntry",keyboard)
	check(app.route == "quest" and app.model.question() == q and app.model.data.run == paused and app.model.data.stars == 0,"restart and Resume exact rescue")
	check(Learning.sample(app.model.data.learning.skills.subtract) == [1,1,1,0,3] and app.model.data.math.solved == 0,"report sources and rescue totals")
	await capture("exact-resume")

	# Check the concrete reading interaction through the same public routes.
	await key(KEY_ESCAPE)
	await act("ParentsEntry",keyboard)
	await act("SkillDetails",keyboard)
	for page in 3:
		await act("NextSkills",keyboard)
	var skill := "blend" if keyboard else "story"
	await act("Focus_"+skill,keyboard)
	await act("StartPractice",keyboard)
	if not route("focused_practice"):
		return
	var reading: Dictionary = app.model.question(true)
	await act("Hint",keyboard)
	if keyboard:
		for tile in reading.solution:
			await act("Tile%d" % reading.tiles.find(tile),true)
		await capture("word-tiles")
		await act("Check",true)
	else:
		await act("Evidence%d" % reading.evidence_answer,false)
		await capture("story-evidence")
		await act("Choice%d" % reading.options.find(reading.answer),false)
	check(app.model.active(true).results == [[1,true]] and app.model.question() == q,"concrete reading feedback leaves rescue pending")
	await act("NextItem",keyboard)
	await act("MapExit",keyboard)
	await act("TrailsEntry",keyboard)
	check(app.route == "trails","Trails route available from map")
	await act("PipPractice",keyboard)
	check(app.route == "focused_practice" and app.model.active(true).step == 1,"Trails resumes the matching Pip practice round")

func run():
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		directory = args[0]
	for keyboard in [true,false]:
		root.size = Vector2i(1280,800) if keyboard else Vector2i(960,600)
		slot = "user://learning-input-%d-%s.json" % [OS.get_process_id(),str(keyboard)]
		await scenario(keyboard)
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(slot+suffix):
				DirAccess.remove_absolute(slot+suffix)
		app.player.stop()
		app.player.stream = null
		app.queue_free()
		await process_frame
	if not directory.is_empty():
		await play()
		app.speech_available = DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
		if app.speak("Pip and Clover found three berries by the bridge. Then they carried the basket home together."):
			await create_timer(0.4).timeout
			var speaking := DisplayServer.tts_is_speaking()
			check(speaking,"native English narration starts")
			print("Native English narration started: ",speaking)
			app.stop_speech()
		else:
			print("Native English narration unavailable.")
		app.queue_free()
	await create_timer(0.25).timeout
	print("Learning real input: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
