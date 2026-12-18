extends Control

const Adventure = preload("res://core/adventure.gd")
const Store = preload("res://core/save_store.gd")
const MapPage = preload("res://ui/map.gd")
const HomePage = preload("res://ui/home.gd")
const QuestPage = preload("res://ui/quest.gd")
const MeadowPage = preload("res://ui/meadow.gd")
const VillagePage = preload("res://ui/village.gd")
const SAVE_ERROR = "Saving failed. Try again or export a copy from Parent settings."
const ParentsPage = preload("res://ui/parents.gd")
var model := Adventure.new()
var store := Store.new()
var current
var route := ""
var last_rescue := 1
var gift_id := 0
var pending_id := 1
var trail_mode := 0
var notice := ""
var save_pending := false
var player := AudioStreamPlayer.new()
var melodies := []

func _ready():
	model.data = store.restore()
	add_child(player)
	for notes in [[523,659],[659,784,988],[392,330],[523,659,784,1046,1318]]:
		melodies.append(make_bell(notes))
	go("map")
	if store.warning != "":
		notice = store.warning
		go("parents")

func go(dest: String):
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()
	if is_instance_valid(current):
		remove_child(current)
		current.queue_free()
	route = dest
	match dest:
		"map": current = MapPage.new()
		"quest": current = QuestPage.new()
		"village": current = VillagePage.new()
		"parents": current = ParentsPage.new()
		"meadow","practice":
			if dest == "meadow":
				last_rescue = model.data.run.id
			current = MeadowPage.new()
		_: current = HomePage.new()
	current.setup(self)
	add_child(current)
	current.build()

func _unhandled_key_input(event):
	if event.is_action_pressed("ui_cancel") and route != "map":
		go("map")
		get_viewport().set_input_as_handled()

func save(show_error := true) -> bool:
	save_pending = not store.store(model.data)
	if save_pending:
		notice = SAVE_ERROR
		if show_error:
			var error: Label = current.get_node_or_null("SaveError")
			if error == null:
				error = current.label(notice,160,78,960,36,21,Color.WHITE)
				error.name = "SaveError"
				error.add_theme_constant_override("outline_size",9)
				error.add_theme_color_override("font_outline_color",Color.DARK_RED)
	elif notice == SAVE_ERROR:
		notice = ""
	if not save_pending and current.has_node("SaveError"):
		current.get_node("SaveError").queue_free()
	return not save_pending

func speak(words: String) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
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
