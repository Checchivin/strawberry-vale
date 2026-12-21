extends SceneTree
## Optional screenshot directory after --, as in delivery_controls.gd.

const Main = preload("res://main.tscn")
const Adventure = preload("res://core/adventure.gd")
const Store = preload("res://core/save_store.gd")
const Marsh = preload("res://core/moonbridge.gd")
const Ground = preload("res://core/walk_ground.gd")
const Post = preload("res://core/delivery.gd")

var app
var slot := ""
var output := ""
var failures := 0
const Setup = preload("res://tests/marsh_setup.gd")

var checks := 0
var keyboard := true

func _initialize():
	call_deferred("run")

func check(ok: bool, description: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",description)

func launch():
	app = Main.instantiate()
	app.store.slot = slot
	root.add_child(app)
	app.speech_available = false
	await process_frame

func unload():
	app.player.stop()
	app.player.stream = null
	root.remove_child(app)
	app.queue_free()
	await process_frame

func press(code: Key, down: bool, echo := false):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	event.echo = echo
	root.push_input(event,true)

func key(code: Key):
	press(code,true)
	press(code,false)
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

func act(name: String) -> bool:
	var button: Button = app.current.find_child(name,true,false)
	if button == null or not button.is_visible_in_tree() or button.disabled:
		check(false,"available "+name+" on "+app.route)
		return false
	if not keyboard:
		await click(button.get_global_rect().get_center())
		return true
	for i in 38:
		if root.gui_get_focus_owner() == button:
			await key(KEY_ENTER)
			return true
		await key(KEY_TAB)
	check(false,"Tab reaches "+name)
	return false

func inspect(node: Node):
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree() and child.has_meta("planned"):
			var need: Vector2 = child.get_combined_minimum_size()
			var planned: Vector2 = child.get_meta("planned")+Vector2.ONE
			check(need.x <= planned.x and need.y <= planned.y,"fits %s %s in %s" % [child.get("text"),need,planned])
		inspect(child)

func capture(name: String):
	inspect(app.current)
	if output.is_empty():
		return
	var before := root.size
	for size in [Vector2i(1280,800),Vector2i(960,600)]:
		root.size = size
		await create_timer(0.16,true,false,true).timeout
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		check(frame.get_size() == size and frame.save_png(output.path_join("%d-%s.png" % [size.x,name])) == OK,
			"captured "+name+" at "+str(size))
	root.size = before
	await create_timer(0.16,true,false,true).timeout

func wait_walk():
	var page = app.current
	var follower: Marker2D = page.follower
	var previous: Vector2 = page.leader.position
	var follow_previous: Vector2 = follower.position if follower != null else Vector2.ZERO
	var safe := true
	var limit := Time.get_ticks_msec()+5500
	while is_instance_valid(page) and page.is_inside_tree() and not page.path.is_empty() and Time.get_ticks_msec() < limit:
		await process_frame
		if not is_instance_valid(page) or not page.is_inside_tree():
			break
		safe = safe and Ground.segment(page.ground,previous,page.leader.position)
		previous = page.leader.position
		if follower != null:
			safe = safe and Ground.segment(page.ground,follow_previous,follower.position)
			follow_previous = follower.position
	check(safe and (not is_instance_valid(page) or not page.is_inside_tree() or page.path.is_empty()),"walk and follower stay on legal segments")

func visit(id: String):
	if await act("Target_"+id):
		await wait_walk()

func data() -> Dictionary:
	return app.model.data.marsh

func map_targets():
	var buttons: Array[Button] = []
	for node in app.current.get_children():
		if node is Button:
			buttons.append(node)
	# Each painted rescue has a sign and portrait for the same site. Check the new
	# destination against every existing target, including both parts of each site.
	var marsh: Button = app.current.get_node("MarshEntry")
	for other in buttons:
		if other != marsh:
			check(not marsh.get_rect().intersects(other.get_rect()),"map marsh separates from "+other.tooltip_text+" "+other.text)

func restart_from_journal(capture_tabs := false):
	await unload()
	await launch()
	check(app.route == "map","cold start opens the map")
	await act("AdventuresEntry")
	if app.journal_region != "pebblebrook":
		await act("VillageTab")
	if capture_tabs:
		await capture("journal-pebblebrook")
	await act("MarshTab")
	if capture_tabs:
		await capture("journal-marsh-paused")
	await act("Guide_marsh")
	check(app.route == "marsh" and app.current.path.is_empty()
		and app.current.leader.position == app.current.approaches[data().anchor],"journal highlights a destination and restores the saved approach")

func keyboard_journey():
	keyboard = true
	var p := Adventure.new().data
	p.play_mode = "explorer"
	p.reading.mode = 1
	p.math.mode = 1
	p.motion = false
	p.sound = false
	check(Post.accept(p.post,p) and Post.choose_home(p.post,"acorn") and Post.choose_route(p.post,"spark")
		and Post.reach(p.post,"spark_one","walk"),"seed an interrupted letter for the travel test")
	var letter: Dictionary = p.post.duplicate(true)
	var store := Store.new()
	store.slot = slot
	check(store.store(p),"store isolated explorer profile")
	await launch()
	map_targets()
	await capture("map")
	await act("MarshEntry")
	var page = app.current
	check(page.guide == "workshop" and data() == Marsh.fresh() and page.follower != null,"map entry with Pip points to the workshop without starting")
	await capture("arrival")
	await visit("workshop")
	check(Marsh.stage(data()) == "score" and Marsh.expected(data().round) == ["drum","drum","bell"],"Growing score starts at its sign")
	page = app.current
	press(KEY_D,true)
	for i in 16:
		await physics_frame
	press(KEY_D,false)
	check(page.leader.position.x < 616.0,"keyboard cannot leave the broken edge")
	check(not page.targets.concert[0].visible,"concert target is gated during the score")
	await act("ScoreListen")
	check("No English voice" in page.message,"Listen fallback keeps the printed score")
	await act("ScoreHint")
	check(data().round.hinted,"Hint is available before playing")
	await visit("drum")
	check(data().round.notes == ["drum"],"walking to Drum plays a single note")
	await visit("shell")
	check(data().round.notes == ["drum"] and "Keep the notes" in page.message,"wrong note keeps the prefix")
	await capture("score")
	await restart_from_journal(true)
	await act("ClearScore")
	check(data().round.notes.is_empty(),"voluntary clear removes the prefix")
	await visit("drum")
	press(KEY_E,true)
	press(KEY_E,true)
	press(KEY_E,true,true)
	press(KEY_E,false)
	await process_frame
	check(data().round.notes == ["drum","drum"],"two deliberate notes accepted while extra down and echo are ignored")
	await visit("bell")
	check(Marsh.stage(data()) == "build","last note unlocks the workshop")
	await visit("workshop")
	await act("CheckBridge")
	check("7 open" in app.current.message,"shortfall names all open spaces")
	await act("Plank2")
	await act("Plank4")
	check(data().round.pieces == [2] and "sticks out by 1" in app.current.message,"overrun is pictured without losing the three-space piece")
	await capture("bridge-overhang")
	await act("UndoPlank")
	check(data().round.pieces == [2] and app.current.overlong == -1,"Undo clears the overhang first")
	await act("UndoPlank")
	check(data().round.pieces.is_empty(),"Undo removes a loose piece")
	await act("Plank0")
	var before: Vector2 = app.current.leader.position
	press(KEY_E,true)
	await key(KEY_ESCAPE)
	press(KEY_E,true,true)
	press(KEY_E,false)
	check(app.current.view == "" and app.current.leader.position == before and data().round.pieces == [0]
		and root.gui_get_focus_owner() == app.current.targets.workshop[0],"Escape restores focus and held E cannot leak through the panel")
	await restart_from_journal()
	await visit("workshop")
	check(data().round.pieces == [0],"paused plank restored")
	await capture("bridge-partial")
	await act("Plank4")
	app.store.slot = slot+"/unwritable/save.json"
	await act("CheckBridge")
	check(not Marsh.repaired(data()) and app.current.pending.data.round.pieces == [0,4]
		and not app.current.targets.concert[0].visible,"failed repair preserves the draft and keeps the bridge closed")
	app.store.slot = slot
	await act("MarshMap")
	await act("MarshEntry")
	check(app.current.view == "build" and not app.current.pending.is_empty(),"Map and re-entry retain the attempted solution in this session")
	await act("RetryMarsh")
	check(Marsh.stage(data()) == "island" and data().round.pieces == [0,4]
		and app.current.leader.position.x < 615,"retry opens the actual bridge without teleporting")
	await capture("bridge-open")
	await restart_from_journal()
	await visit("concert")
	page = app.current
	check(page.view == "concert" and page.leader.position.x > 884 and page.follower.position.x > 884,"party crosses to the frogs")
	await restart_from_journal()
	check(app.current.leader.position.x > 884 and app.current.follower.position.x > 884 and data().awards.is_empty(),"restart on island before first performance")
	await visit("lily")
	check(app.current.opened_lily,"moon lily opens")
	await visit("concert")
	app.store.slot = slot+"/unwritable/save.json"
	await act("Lead_shell")
	check(data().awards.is_empty() and data().concert == "" and not app.current.world.has_node("Stage/Lanterns"),"failed performance leaves canopy dark and grants nothing")
	app.store.slot = slot
	await act("RetryMarsh")
	check(data().concert == "shell" and data().awards == [Marsh.MEMENTO] and app.current.world.has_node("Stage/Lanterns")
		and not app.player.playing,"retry lights the canopy with muted, Motion-off performance")
	await capture("concert-shell")
	await act("Lead_drum")
	check(data().concert == "drum" and data().awards == [Marsh.MEMENTO],"change the visible pose without another grant")
	await capture("concert-drum")
	await act("CloseMarsh")
	await visit("ferry")
	check(app.route == "village" and app.current.leader.position == app.current.approaches.marsh_ferry
		and root.gui_get_focus_owner() == app.current.targets.marsh_ferry[0],"cross back by keyboard and restore ferry focus in Pebblebrook")
	check(app.model.data.post == letter,"travel and marsh puzzles preserve the entire carried letter")
	var ferry: Rect2 = app.current.targets.marsh_ferry[0].get_rect()
	for id in app.current.targets:
		if id != "marsh_ferry":
			check(not ferry.intersects(app.current.targets[id][0].get_rect()),"ferry is clear of "+id)
	await capture("pebblebrook-return")
	await visit("marsh_ferry")
	check(app.route == "marsh","return via the Pebblebrook sign")
	await visit("workshop")
	await act("StartPractice")
	var design: Array = data().round.pieces.duplicate()
	var first: String = Marsh.expected(data().practice)[0]
	await visit(first)
	await restart_from_journal()
	check(data().practice.notes == [first] and data().round.pieces == design,"replay prefix resumes with permanent bridge design")
	for note in Marsh.expected(data().practice).slice(1):
		await visit(note)
	await visit("workshop")
	await act("Plank1")
	await act("ClearPlanks")
	check(data().practice.pieces.is_empty(),"clear removes loose practice pieces")
	await act("Plank1")
	await act("Plank4")
	await act("CheckBridge")
	check(data().practice.step == "island" and data().round.pieces == design and data().concert == "drum","miniature completion leaves crossing and concert intact")
	await act("CloseMarsh")
	await act("MarshMap")
	check(root.gui_get_focus_owner() == app.current.get_node("MarshEntry"),"Map restores marsh entry focus")
	await act("AdventuresEntry")
	await act("MarshTab")
	await capture("journal-memento")
	await unload()

func pointer_journey():
	keyboard = false
	await launch()
	await act("MarshEntry")
	var page = app.current
	check(page.follower == null and app.model.data.hero == 0,"fresh animal-mode Pip can travel")
	await click(Vector2(1050,420))
	check(page.path.is_empty() and page.leader.position.x < 615,"tap cannot path across early")
	await visit("workshop")
	await click(Vector2(227,343))
	await wait_walk()
	check(data().round.notes.is_empty(),"walking through the Bell approach alone plays no note")
	await visit("workshop")
	await act("Target_bell")
	if not page.path.is_empty():
		await click(page.leader.position)
	check(data().round.notes.is_empty() and page.queued != "bell","pointer interruption cancels scheduled note")
	await visit("bell")
	await visit("shell")
	await visit("workshop")
	for i in 4:
		await act("Plank%d" % i)
	await act("CheckBridge")
	check(Marsh.repaired(data()),"pointer places the four singles and repairs")
	await visit("concert")
	await act("Lead_bell")
	check(data().concert == "bell" and data().awards == [Marsh.MEMENTO],"pointer concert and first memento")
	await capture("concert-bell")
	await act("CloseMarsh")
	await visit("ferry")
	check(app.route == "village","pointer returns to village")
	await visit("marsh_ferry")
	await act("MarshMap")
	check(app.route == "map","pointer returns to map")
	await unload()

func parent_rotation():
	keyboard = true
	var p := Setup.Adventure.new().data
	Setup.prepare(p,0,0)
	var save := Store.new()
	save.slot = slot
	check(save.store(p),"save one completed practice before the Parent settings journey")
	await launch()
	await act("ParentsEntry")
	await act("ReadingLevel")
	await key(KEY_ESCAPE)
	check(app.route == "map" and app.model.data.reading.mode == 1,"change only reading from Parent settings")
	await act("MarshEntry")
	await visit("workshop")
	await act("StartPractice")
	var saved: bool = app.current.pending.is_empty() and data().practice.score.band == 1
	if not saved and not app.current.pending.is_empty():
		await act("RetryMarsh")
	check(saved,"Parent settings → workshop writes a Growing score after an earlier Getting started practice")
	check(data().round == p.marsh.round and data().concert == "shell","parent change preserves the original bridge and concert")
	if saved:
		var completed: Dictionary = data().duplicate(true)
		Setup.finish(completed)
		check(app.save_fields({"marsh":completed}),"finish the new practice to arrange an I/O failure")
		await act("MarshMap")
		await act("MarshEntry")
		await visit("workshop")
		app.store.slot = slot+"/missing/workshop.json"
		await act("StartPractice")
		var attempted: Dictionary = app.current.pending.get("data",{})
		check(not attempted.is_empty() and data() == completed,"an inaccessible path preserves the completed miniature")
		await act("RetryMarsh")
		check(data() == completed,"Retry stays pending while the path is inaccessible")
		app.store.slot = slot
		await act("RetryMarsh")
		check(not attempted.is_empty() and data() == attempted and app.store.restore().marsh == attempted,
			"Retry writes the same new score and stock once the slot is available")

	await unload()

func run():
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output = args[0]
	Engine.time_scale = 2.25
	Engine.max_fps = 90
	create_timer(100,true,false,true).timeout.connect(func(): printerr("Marsh controls timed out"); quit(1))
	var base := "user://marsh-controls-%d" % OS.get_process_id()
	slot = base+"-parent.json"
	await parent_rotation()
	slot = base+"-keys.json"
	await keyboard_journey()
	slot = base+"-pointer.json"
	await pointer_journey()
	for profile in [base+"-keys.json",base+"-pointer.json",base+"-parent.json"]:
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(profile+suffix):
				DirAccess.remove_absolute(profile+suffix)
	print("Marsh real input: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
