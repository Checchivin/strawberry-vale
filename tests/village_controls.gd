extends SceneTree
## Run with a window and pass -- /absolute/output/folder to capture the rendered layouts.

const Main = preload("res://main.tscn")
const Village = preload("res://core/village.gd")
const SLOT_PREFIX = "user://village-controls-"
var app
var slot := SLOT_PREFIX + str(OS.get_process_id()) + ".json"
var failures := 0
var checks := 0
var captures := ""

func _initialize():
	call_deferred("run")

func check(condition: bool, description: String):
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func finish():
	if is_instance_valid(app):
		app.player.stop()
		app.player.stream = null
		app.queue_free()
	for suffix in ["", ".tmp", ".bak"]:
		var file: String = slot + suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	await create_timer(0.3).timeout
	print("Village real input: ", checks, " checks, ", failures, " failures.")
	quit(1 if failures else 0)

func new_game():
	app = Main.instantiate()
	app.store.slot = slot
	root.add_child(app)
	await process_frame

func click(p: Vector2):
	var motion := InputEventMouseMotion.new()
	motion.position = p
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = p
		event.global_position = p
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await process_frame

func press(keycode: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = down
	root.push_input(event,true)

func tap_key(keycode: Key):
	press(keycode,true)
	press(keycode,false)
	await process_frame

func wait_walk():
	var stayed_on_ground := true
	for i in 4500:
		if app.route != "village" or app.current.path.is_empty():
			check(stayed_on_ground, "pointer path stays on walkable ground")
			return
		stayed_on_ground = stayed_on_ground and app.current.walkable(app.current.leader.position)
		await process_frame
	check(false,"pointer arrived before the test timeout")

func target(id: String):
	await click(app.current.points[id].position)
	await wait_walk()

func capture(name: String):
	if captures.is_empty():
		return
	await create_timer(0.16).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(captures.path_join(name + ".png")) == OK,"capture " + name)

func inspect_hud():
	var view := Rect2(0,0,1280,800)
	var page: Control = app.current
	var visible_buttons: Array[Button] = []
	for child in page.get_children():
		if not child is Control or not child.visible or not child.has_meta("planned"):
			continue
		check(view.encloses(child.get_rect()),"inside canvas: " + child.name)
		var needed: Vector2 = child.get_combined_minimum_size()
		check(needed.x <= child.size.x+1 and needed.y <= child.size.y+1,"minimum size: " + child.name + " " + child.text)
		if child is Button:
			visible_buttons.append(child)
	for i in visible_buttons.size():
		for j in i:
			check(not visible_buttons[i].get_rect().intersects(visible_buttons[j].get_rect()),
				"distinct hit targets: " + visible_buttons[i].name + " and " + visible_buttons[j].name)

func run():
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		captures = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280,800)
	await new_game()
	await click(Vector2(1165,632))
	check(app.route == "village","Village opens from a fresh map")
	if app.route != "village":
		await finish()
		return
	var page = app.current
	check(page.speaker == "Pip" and not page.world.get_node("Actors/Guide").visible, "Pip speaks without a duplicate")
	check(page.leader.position.distance_to(Vector2(117,550)) < 1, "spawn beside the cottage")
	inspect_hud()
	await capture("1280-entry")
	press(KEY_W,true)
	await create_timer(0.75).timeout
	press(KEY_W,false)
	check(page.leader.position.y >= 382 and page.leader.position.y < 399,"cottage blocks WASD")
	await click(page.points.sign.position)
	check(page.queued == "sign","pointer queues a sign approach")
	press(KEY_D,true)
	await create_timer(0.12).timeout
	press(KEY_D,false)
	check(page.queued.is_empty() and page.path.is_empty() and page.v.stage == "sign","manual input cancels the queued action")
	await click(page.points.sign.position)
	await click(Vector2(295,551))
	await wait_walk()
	check(page.v.stage == "sign" and page.nearby() == "sign",
		"new ground destination cancels approach but leaves keyboard interaction available (%s, %s, %s)" % [
			page.v.stage,page.nearby(),page.leader.position])
	check(not FileAccess.file_exists(slot+".bak"),"movement and cancelled actions do not write saves")
	await tap_key(KEY_E)
	check(page.v.stage == "basket","E reads the sign")
	await tap_key(KEY_ESCAPE)
	check(app.route == "map","Escape returns to the map")
	await click(Vector2(942,728))
	check(app.route == "quest","Play still opens a rescue")
	if app.route != "quest":
		await finish()
		return
	var q: Dictionary = app.current.q
	var wrong: int = (q.options.find(q.answer)+1) % 3
	await click(Vector2(320+312*wrong,605))
	await click(Vector2(1012,708))
	var rescue: Dictionary = app.model.data.duplicate(true)
	rescue.erase("village")
	check(rescue.run.helped and rescue.run.misses == [wrong],"real miss and Hint pause the rescue")
	await click(Vector2(104,51))
	app.model.data.math.mode = 2
	app.model.data.reading.mode = 2
	# Enter with the originally frozen tasks, then test a replay with the new bands.
	await click(Vector2(1165,632))
	page = app.current
	var clue: Array = Village.CLUES[page.v.clue]
	var wrong_basket := "sun" if clue[2] == "moon" else "moon"
	await target(wrong_basket)
	check(page.v.stage == "basket" and page.v.read_help == "wrong" and page.detail.text == clue[0],
		"wrong basket keeps the clue and explains the retry")
	await capture("1280-basket")
	await target(clue[2])
	check(page.v.stage == "seeds" and page.points.jar.visible,"correct basket reveals the jar")
	await target("far_seeds")
	check(page.leader.position.x > 1000 and page.v.seeds == 1,"walk over bridge and gather once on arrival")
	press(KEY_LEFT,true)
	await create_timer(0.6).timeout
	press(KEY_LEFT,false)
	check(page.leader.position.x >= 972 and page.leader.position.x < 985,"brook blocks arrows off the bridge")
	await click(page.points.jar.position)
	root.focus_exited.emit()
	check(page.path.is_empty() and page.queued.is_empty() and page.keys.is_empty(),"focus loss clears held input and queued action")
	var needed: int = page.v.math.target - page.v.math.fixed
	for i in maxi(0,needed+1-page.v.seeds):
		await target("near_seeds")
	await target("jar")
	check(page.v.stage == "seeds" and page.v.checked == needed+1 and "Return 1" in page.feedback.text,"overfill is checked with corrective feedback")
	var before: Vector2 = page.leader.position
	await click(Vector2(1140,683))
	check(page.v.seeds == needed and page.leader.position == before and page.path.is_empty(),"HUD returns a seed without walking")
	await tap_key(KEY_E)
	check(page.v.stage == "hang","keyboard checks the corrected jar")
	await target("bridge")
	check(page.v.stage == "lit" and page.v.lamp == "bridge","bridge placement")
	await capture("1280-bridge")
	await click(Vector2(895,745))
	await target("cottage")
	check(page.v.lamp == "cottage" and page.v.turn == 0,"move lantern without starting replay")
	await click(Vector2(1060,745))
	check(page.v.stage == "sign" and page.v.lamp == "cottage" and page.v.math.level == 2,"replay starts with new difficulty and keeps the lamp")
	await click(Vector2(104,51))
	check(app.route == "map", "Map button returns from village")
	app.player.stop()
	app.player.stream = null
	root.remove_child(app)
	app.queue_free()
	await new_game()
	await click(Vector2(942,728))
	check(app.route == "quest" and app.model.question() == q and app.model.data.run == rescue.run,"Resume after restart restores the exact question")
	check(app.model.data.math.deck == rescue.math.deck and app.model.data.reading.deck == rescue.reading.deck,
		"village leaves rescue curriculum cursors alone")
	await tap_key(KEY_ESCAPE)
	root.size = Vector2i(960,600)
	await process_frame
	await click(Vector2(1165,632))
	check(app.route == "village","reenter after live resize")
	if app.route != "village":
		await finish()
		return
	page = app.current
	check(page.world.get_node("InteractionPoints/cottage/Light").visible and page.v.stage == "sign","cottage glow and replay persist")
	await target("sign")
	check(page.v.stage == "basket","pointer sign interaction at smaller size")
	await target(Village.CLUES[page.v.clue][2])
	await target("near_seeds")
	await click(Vector2(994,683))
	check(page.v.math_hint and page.v.seeds == 1,"smaller layout supports hint with a partially filled jar")
	await tap_key(KEY_TAB)
	var focus := root.gui_get_focus_owner()
	check(focus is Button and focus != page.hint_button and focus.is_visible_in_tree(),"Tab advances focus to a visible control")
	inspect_hud()
	await capture("960-jar")
	await click(Vector2(104,51))
	for subject in ["math","reading"]:
		var sets: Array = app.model.lessons.MATH_TYPES if subject == "math" else app.model.lessons.READ_TYPES
		for row in sets:
			for skill in row:
				app.model.data[subject].skills[skill] = [1,2]
	await click(Vector2(1042,52))
	check(app.route == "parents","parent report reachable after resize")
	if app.route == "parents":
		inspect_hud()
		await capture("960-report")
	# The available rescue leader can give the request without spawning a second Clover.
	app.model.data.wins[0] = 1
	await tap_key(KEY_ESCAPE)
	await click(Vector2(1165,632))
	check(app.current.speaker == "Clover" and app.current.world.get_node("Actors/Guide").visible,
		"rescued Clover gives the request while Pip leads")
	app.model.data.hero = 1
	await tap_key(KEY_ESCAPE)
	await click(Vector2(1165,632))
	check(app.current.speaker == "Clover" and not app.current.world.get_node("Actors/Guide").visible,
		"selected Clover gives the request as the leader")
	await finish()
