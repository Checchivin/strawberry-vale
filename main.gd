extends Control

const Navigation = preload("res://ui/navigation.gd")
const NOTES = preload("res://core/adventure_notes.gd")
const Adventure = preload("res://core/adventure.gd")
const Playtest = preload("res://core/playtest.gd")
const Store = preload("res://core/save_store.gd")
const Explorer = preload("res://core/explorer.gd")
const PartyPage = preload("res://ui/party.gd")
const AdventuresPage = preload("res://ui/adventures.gd")
const MapPage = preload("res://ui/map.gd")
const GardenPage = preload("res://ui/garden.gd")
const HomePage = preload("res://ui/home.gd")
const QuestPage = preload("res://ui/quest.gd")
const MeadowPage = preload("res://ui/meadow.gd")
const MarshPage = preload("res://ui/glowreed_marsh.gd")
const VillagePage = preload("res://ui/village.gd")
const SAVE_ERROR = "Saving failed. Try again or export a copy from Parent settings."
const PracticeOffer = preload("res://ui/practice_offer.gd")
const FocusedPractice = preload("res://ui/focused_practice.gd")
const ParentsPage = preload("res://ui/parents.gd")
var model := Adventure.new()
var store := Store.new()
var playtest_mode := ""
var current
var route := ""
var route_from := ""
var last_rescue := 1
var gift_id := 0
var garden_gift := false
var garden_return := "GardenEntry"
var friends_garden := false
var pending_id := 1
var story_id := 0
var story_from := "guide"
var story_opener := ""
var leaf_earned := false
var trail_mode := 0
var skill_page := 0
var village_highlight := ""
var marsh_highlight := ""
var marsh_retry := {}
var journal_region := ""
var journal_page := 0
var navigation := Navigation.new()
var map_opener := "PlayEntry"
var practice_source := "trails"
var practice_opener := "PipPractice"
var practice_skill := ""
var practice_draft := {}
var notice := ""
var save_pending := false
var player := AudioStreamPlayer.new()
var melodies := []
@onready var speech_available := DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)

func _ready():
	navigation.attach(self)
	get_window().focus_exited.connect(release_controls)
	Input.joy_connection_changed.connect(joy_connection)
	if playtest_mode == "":
		playtest_mode = Playtest.mode_from(OS.get_cmdline_user_args())
	if playtest_mode != "" and not Playtest.LABELS.has(playtest_mode):
		printerr("Choose either Sample adventure or Controller check.")
		get_tree().quit(2)
		return
	var ready := true
	if playtest_mode != "":
		ready = store.select_playtest(playtest_mode)
		print(profile_label()+": "+ProjectSettings.globalize_path(store.slot))
	model.data = store.restore()
	if playtest_mode != "" and not store.has_profile():
		var seed := Playtest.seed(store,playtest_mode)
		if ready and not seed.is_empty() and store.store(seed):
			model.data = store.read(store.slot)
		else:
			store.warning = "Could not start this sample. Check the playtest folder or import a backup."
	add_child(player)
	for notes in [[523,659],[659,784,988],[392,330],[523,659,784,1046,1318],[392,587,784,698],[880,1175,988,1319]]:
		melodies.append(make_bell(notes))
	go("map")
	if store.warning != "":
		go("parents")

func profile_label() -> String:
	return Playtest.LABELS.get(playtest_mode,"Family adventure")

func reset_profile() -> Dictionary:
	return model.fresh() if playtest_mode == "" else Playtest.seed(store,playtest_mode)

func release_controls():
	navigation.held.clear()
	navigation.reset_context()
	if is_instance_valid(current):
		current.cancel_input()

func joy_connection(device: int, connected: bool):
	navigation.disconnected(device,connected)

func go(dest: String, focus_name := ""):
	navigation.reset_context()
	stop_speech()
	if is_instance_valid(current):
		if current.has_method("cancel_input"):
			current.cancel_input()
		if route == "garden" or route == "gift":
			player.stop()
		if route == "marsh":
			marsh_retry = current.suspend_retry()
			player.stop()
		remove_child(current)
		current.queue_free()
	route_from = route
	route = dest
	match dest:
		"map": current = MapPage.new()
		"garden","gift": current = GardenPage.new()
		"adventures": current = AdventuresPage.new()
		"quest": current = QuestPage.new()
		"village": current = VillagePage.new()
		"marsh": current = MarshPage.new()
		"friends","wardrobe","guide","story": current = PartyPage.new()
		"parents","skills": current = ParentsPage.new()
		"focused_practice": current = FocusedPractice.new()
		"practice_offer": current = PracticeOffer.new()
		"meadow","practice":
			if dest == "meadow":
				last_rescue = model.data.run.id
				leaf_earned = false
			current = MeadowPage.new()
		_: current = HomePage.new()
	current.setup(self)
	add_child(current)
	current.build()
	if playtest_mode != "":
		current.box(538,2,204,24,Color("#19374b"),Color("#ffdf8a"),8)
		current.label(profile_label(),538,1,204,24,15,Color("#fff8dd")).name = "PlaytestBadge"
	if save_pending and route != "village":
		show_save_error()
	if dest == "map" and focus_name == "":
		focus_name = map_opener
	if not focus_name.is_empty():
		var control: Control = current.get_node_or_null(focus_name)
		if navigation.usable(control,current):
			control.grab_focus()
	navigation.ensure_focus()

func _input(event):
	if not is_instance_valid(current):
		return
	if event is InputEventKey and event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		return
	navigation.event(event)

func _process(delta: float):
	if is_instance_valid(current):
		navigation.tick(delta)

func _unhandled_key_input(event):
	if event.is_action_pressed("ui_cancel") and route != "map":
		get_viewport().set_input_as_handled()
		back_action()

func back_action():
	if route != "map" and not current.dismiss():
		go("map")

func input_prompt(controller: String, keyboard: String, pointer: String) -> String:
	match navigation.method:
		"controller": return controller
		"pointer": return pointer
	return keyboard

func walking_prompt() -> String:
	return input_prompt("Stick to walk · D-pad for signs","Arrows / WASD to walk · E to use","Tap a path or a sign")

func landmark_prompt(name: String) -> String:
	var joy := "Confirm to approach · Back to leave" if navigation.selecting else "Confirm nearby · "+name
	return input_prompt(joy,"E · "+name,"Tap "+name)

func request_practice(opener: String) -> bool:
	practice_source = route
	practice_opener = opener
	practice_skill = model.data.learning.focus
	practice_draft = {}
	match model.practice_entry(practice_skill):
		"unavailable": return false
		"resume": resume_practice()
		"replace": go("practice_offer")
		"start":
			if not commit_practice():
				go("practice_offer")
	return true

func resume_practice():
	if model.data.learning.practice.has("task"):
		go("focused_practice")

func commit_practice() -> bool:
	if practice_draft.is_empty():
		var draft := Adventure.new()
		draft.data = model.data.duplicate(true)
		draft.rng.state = model.rng.state
		if not draft.start_practice(practice_skill,true):
			return false
		practice_draft = {"learning":draft.data.learning,"rng":draft.rng.state}
	if not save_fields({"learning":practice_draft.learning}):
		return false
	model.rng.state = practice_draft.rng
	practice_draft = {}
	go("focused_practice")
	return true

func cancel_practice():
	practice_draft = {}
	go(practice_source,practice_opener)

func resume_rescue():
	var r: Dictionary = model.data.run
	if not r.is_empty():
		go("meadow" if r.step == 4 else "quest")

func open_garden(from := "GardenEntry"):
	garden_return = from
	go("garden")

func open_garden_gift(index: int):
	gift_id = index
	garden_gift = true
	go("gift")

func open_friends_from_garden():
	friends_garden = true
	go("friends")

func leave_friends():
	if friends_garden:
		friends_garden = false
		go("garden","GardenFriends")
	else:
		go("map","FriendsEntry")

func open_village(marker: String):
	village_highlight = marker
	go("village")

func open_marsh(marker := ""):
	marsh_highlight = marker
	go("marsh")

func open_journal():
	open_adventures("continue" if journal_region == "" and not NOTES.paused(model.data).is_empty()
		else ("pebblebrook" if journal_region == "" else journal_region))

func open_adventures(region: String, focus_name := ""):
	if journal_region != region:
		journal_page = 0
	journal_region = region
	go("adventures",focus_name)

func open_story(id: int, from: String, opener: String):
	story_id = id
	story_from = from
	story_opener = opener
	go("story")

func choose_friend(id: int) -> bool:
	return model.friend_available(id) and save_fields({"hero":id})

func choose_mode(mode: String) -> bool:
	return mode in Explorer.MODES and save_fields({"play_mode":mode})

func apply_outfit(draft: Dictionary) -> bool:
	var outfit := Explorer.decode(draft, model.data)
	return not outfit.is_empty() and save_fields({"appearance":outfit})

func save_fields(fields: Dictionary) -> bool:
	var candidate := model.data.duplicate()
	candidate.merge(fields,true)
	if candidate == model.data and not save_pending:
		return true
	if not store.store(candidate):
		return false
	model.data.merge(fields,true)
	save_pending = false
	if notice == SAVE_ERROR:
		notice = ""
	return true

func stop_speech():
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()

func show_save_error():
	if current.has_node("SaveError"):
		return
	var error: Label = current.label("Saving failed. Your progress is still open.",235,78,810,33,21,Color.WHITE)
	error.name = "SaveError"
	error.add_theme_constant_override("outline_size",9)
	error.add_theme_color_override("font_outline_color",Color.DARK_RED)
	current.btn("Retry save",1068,85,183,44,save,Color("#19374b"),20).name = "RetryProgressSave"

func save(show_error := true) -> bool:
	save_pending = not store.store(model.data)
	if save_pending:
		notice = SAVE_ERROR
		if show_error:
			show_save_error()
	elif notice == SAVE_ERROR:
		notice = ""
	if not save_pending:
		for name in ["SaveError","RetryProgressSave"]:
			var control: Control = current.get_node_or_null(name)
			if control != null:
				current.remove_child(control)
				control.queue_free()
	return not save_pending

func speak(words: String) -> bool:
	if not speech_available:
		return false
	var voices := DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		return false
	DisplayServer.tts_speak(words,voices[0],65,1.0,0.82,0,true)
	return true

func chime(which: int):
	if model.data.sound:
		player.stream = melodies[which]
		player.play()

func make_bell(notes: Array) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize((notes.size()*2300+7300)*2)
	for i in notes.size():
		for frame in 7300:
			var t := frame/22050.0
			var y := sin(TAU*notes[i]*t)*exp(-13*t)*minf(1,t*155)
			var j := (i*2300+frame)*2
			samples.encode_s16(j,samples.decode_s16(j)+int(3800*y))
	wave.data = samples
	return wave
