extends "res://tests/pickup_ui.gd"

const Playtest = preload("res://core/playtest.gd")

class ScopedStore extends "res://core/save_store.gd":
	var prefix: String

	func profile_root() -> String:
		return prefix

var prefix := ""
var normal_slot := ""
var normal_bytes := {}
var sample_slot := ""

func make_store() -> ScopedStore:
	var result := ScopedStore.new()
	result.prefix = prefix
	result.slot = normal_slot
	return result

func start_mode(mode: String):
	if is_instance_valid(app):
		app.player.stop()
		root.remove_child(app)
		app.queue_free()
		await process_frame
	app = MAIN.instantiate()
	app.store = make_store()
	app.playtest_mode = mode
	root.add_child(app)
	app.speech_available = false
	await process_frame

func verify_normal():
	for name in normal_bytes:
		check(FileAccess.get_file_as_bytes(name) == normal_bytes[name],"normal file unchanged: "+name.get_file())

func modal_button(index: JoyButton):
	var popup: ConfirmationDialog = app.current.dialog
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = 0
		event.button_index = index
		event.pressed = down
		if is_instance_valid(popup) and popup.is_inside_tree() and popup.visible:
			popup.push_input(event,true)
		else:
			root.push_input(event,true)
	await process_frame

func confirm_backup(path: String):
	app.current.selected(path,false)
	await process_frame
	var popup: ConfirmationDialog = app.current.dialog
	var text: String = popup.dialog_text
	check("Current · Sample adventure" in text and "Incoming backup" in text
		and "friends home" in text and "paused" in text and "Picnic table" in text,
		"preview compares validated fields and names the active sample")
	check(popup.gui_get_focus_owner() == popup.get_cancel_button(),"Cancel is the initial backup focus")

func run():
	prepare()
	prefix = "user://sample-isolation-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	normal_slot = prefix.path_join(STORE.LIVE_FILE)
	DirAccess.make_dir_recursive_absolute(prefix)
	slot = prefix.path_join("unused.json")
	var base := make_store()
	var normal := Playtest.seed(base,"sample")
	normal.stars = 14
	normal.wins = [1,1,0,0,0]
	normal.garden = [0,2,-1,-1,-1]
	check(base.store(normal),"seed an isolated normal profile")
	for filename in [normal_slot+".tmp",normal_slot+".bak"]:
		var copy := normal.duplicate(true)
		copy.stars += 1 if filename.ends_with(".tmp") else 2
		check(base.store(copy,filename),"seed existing protected recovery file")
	for filename in [normal_slot,normal_slot+".tmp",normal_slot+".bak"]:
		normal_bytes[filename] = FileAccess.get_file_as_bytes(filename)

	check(Playtest.mode_from(PackedStringArray(["--sample-adventure"])) == "sample" and
		Playtest.mode_from(PackedStringArray(["--controller-check"])) == "controller" and
		Playtest.mode_from(PackedStringArray(["--sample-adventure","--controller-check"])) == "!conflict","fixed sample arguments are allowlisted")

	var seed := Playtest.seed(base,"sample")
	await start_mode("sample")
	sample_slot = app.store.slot
	check(app.model.data == seed and sample_slot == prefix.path_join("Playtest/Sample adventure/vale-v2.json")
		and app.current.has_node("PlaytestBadge") and root.gui_get_focus_owner() == named("PlayEntry"),"sample seeds once in its own slot and focuses Resume")
	await point("ParentsEntry")
	await point("SoundToggle")
	await point("MotionToggle")
	check(not app.model.data.sound and not app.model.data.motion and not app.player.playing,"sample can play muted with Motion off")
	await key(KEY_ESCAPE)
	await point("AdventuresEntry")
	await point("Guide_picnic")
	await point("Target_blanket")
	await wait_walk()
	await point("AddLeaf")
	var changed: Dictionary = app.model.data.duplicate(true)
	check(changed.picnic.active.moved == [1,1] and changed.run == seed.run and app.store.read(sample_slot) == changed,
		"one berry is durable and the hinted rescue stays exactly paused")
	await capture("sample-picnic")
	verify_normal()

	await start_mode("sample")
	check(app.model.data == changed,"relaunch restores edited sample instead of seeding again")
	await point("ParentsEntry")
	var destination: String = app.store.backup_folder()
	DirAccess.make_dir_recursive_absolute(destination)
	var exported := destination.path_join("Berry checkpoint.json")
	app.current.selected(exported,true)
	check(app.store.read(exported) == changed,"sample export reads back as the exact checkpoint")
	app.current.selected(normal_slot,true)
	check("separate filename" in app.current.status.text,"sample cannot export over normal slot")
	for suffix in [".tmp",".bak",".writing-probe",".unreadable-primary-probe"]:
		check(app.store.managed_path(normal_slot+suffix),"recovery class protected "+suffix)
	var dir := DirAccess.open(prefix)
	if dir.create_link(ProjectSettings.globalize_path(normal_slot),"link.json") == OK:
		app.current.selected(prefix.path_join("link.json"),true)
		check("separate filename" in app.current.status.text,"a link to the live slot is protected")
	verify_normal()

	await point("ResetProfile")
	check(app.current.dialog.visible and app.current.dialog.gui_get_focus_owner() == app.current.dialog.get_cancel_button(),
		"reset asks first and selects Cancel")
	await modal_button(JOY_BUTTON_B)
	check(app.model.data == changed and app.store.read(sample_slot) == changed,"cancelling reset leaves the edited sample")
	await point("ResetProfile")
	var ok: Button = app.current.dialog.get_ok_button()
	var cancel: Button = app.current.dialog.get_cancel_button()
	var move := JOY_BUTTON_DPAD_LEFT if ok.position.x < cancel.position.x else JOY_BUTTON_DPAD_RIGHT
	await modal_button(move)
	await modal_button(JOY_BUTTON_A)
	check(app.route == "map" and app.model.data == seed,"explicit confirmation resets only the sample template")
	verify_normal()

	await point("ParentsEntry")
	await confirm_backup(exported)
	await capture("sample-backup-preview")
	await modal_button(JOY_BUTTON_B)
	check(app.route == "parents" and app.model.data == seed and app.current.candidate.is_empty(),"backup cancel clears the candidate without replacing progress")
	await confirm_backup(exported)
	app.store.slot = sample_slot+"/missing/save.json"
	await modal_button(move)
	await modal_button(JOY_BUTTON_A)
	check(app.model.data == seed and app.current.dialog.visible and app.current.dialog.ok_button_text == "Retry save",
		"failed confirmed import keeps the active sample and offers Retry")
	await modal_button(JOY_BUTTON_B)
	app.store.slot = sample_slot
	await confirm_backup(exported)
	await modal_button(move)
	await modal_button(JOY_BUTTON_A)
	check(app.route == "map" and app.model.data == changed and app.store.read(sample_slot) == changed,
		"confirmed import restores exact exported progress")
	verify_normal()

	check(DirAccess.rename_absolute(sample_slot,sample_slot+".tmp") == OK,"simulate interrupted primary with a legacy temporary file")
	await start_mode("sample")
	check(app.route == "parents" and app.model.data == changed and app.current.get_node("RecoveryNotice").visible,
		"sample startup recovers the temporary file and explains backup")
	await capture("sample-recovery")
	await key(KEY_ESCAPE)
	await point("ParentsEntry")
	check(app.current.has_node("RecoveryNotice"),"reopening settings keeps the recovery notice")
	await start_mode("controller")
	check(app.route == "map" and app.model.rescued() == 5 and app.model.data.run.is_empty()
		and app.store.slot != sample_slot and app.model.data.post.stamps.size() == 3,
		"fully rescued controller profile uses an independent synthetic slot")
	await capture("sample-all-friends")
	verify_normal()
	await start_mode("")
	check(app.route == "map" and app.model.data == normal and app.store.slot == normal_slot,"normal startup still reads the untouched primary")
	verify_normal()
	finish("Sample isolation")
