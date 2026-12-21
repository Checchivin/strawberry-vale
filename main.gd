extends Control

const Adventure = preload("res://core/adventure.gd")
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
const FocusedPractice = preload("res://ui/focused_practice.gd")
const ParentsPage = preload("res://ui/parents.gd")
var model := Adventure.new()
var store := Store.new()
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
var journal_region := "pebblebrook"
var notice := ""
var save_pending := false
var player := AudioStreamPlayer.new()
var melodies := []
@onready var speech_available := DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)

func _ready():
	model.data = store.restore()
	add_child(player)
	for notes in [[523,659],[659,784,988],[392,330],[523,659,784,1046,1318],[392,587,784,698],[880,1175,988,1319]]:
		melodies.append(make_bell(notes))
	go("map")
	if store.warning != "":
		notice = store.warning
		go("parents")

func go(dest: String, focus_name := ""):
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
		"meadow","practice":
			if dest == "meadow":
				last_rescue = model.data.run.id
				leaf_earned = false
			current = MeadowPage.new()
		_: current = HomePage.new()
	current.setup(self)
	add_child(current)
	current.build()
	if save_pending and route != "village":
		show_save_error()
	if not focus_name.is_empty():
		var control: Control = current.get_node_or_null(focus_name)
		if control != null:
			control.grab_focus()

func _unhandled_key_input(event):
	if event.is_action_pressed("ui_cancel") and route != "map":
		if not current.dismiss():
			go("map", "FriendsEntry" if route == "friends" else "")
		get_viewport().set_input_as_handled()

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

func open_adventures(region: String, focus_name := ""):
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
