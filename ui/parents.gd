extends "res://ui/page.gd"

var status: Label
var file_picker: FileDialog
var candidate := {}

func build():
	backdrop(false,0.47)
	back()
	heading("Parent settings")
	btn("Sound on" if d.sound else "Sound off",1061,23,194,59,toggle_sound,NAVY,23)
	box(63,107,1154,654)
	for i in 2:
		var who: String = ["math","reading"][i]
		var s: Dictionary = d[who]
		var x := 98+i*564
		label(who.capitalize(),x,117,501,50,32)
		var mode: String = model.lessons.LEVELS[s.mode if s.mode != -1 else s.level]
		btn(("Auto  •  " if s.mode == -1 else "Fixed  •  ")+mode+"   ›",x,167,519,55,cycle.bind(who),Color("#255b57"),22)
		label("%d of %d without hints or retries" % [s.first,s.solved],x,228,519,40,22)
		var row := 0
		for skill in s.skills:
			var scores: Array = s.skills[skill]
			label(skill,x+9,270+28*row,332,28,19,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
			label("%d / %d" % scores,x+335,270+28*row,165,28,19,TEAL,false,HORIZONTAL_ALIGNMENT_RIGHT)
			row += 1
		if row == 0:
			label("Play a quest to see skill results.",x,342,519,49,21,TEAL)
	box(91,470,1098,112,Color("#e7f3df"),TEAL,16)
	var village: Dictionary = d.village
	var progress: String = {
		"sign":"Read the sign", "basket":"Find the basket", "seeds":"Fill the jar",
		"hang":"Choose a lamp site", "lit":"Lantern hung"
	}[village.stage] if village.clue != "" else "Ready to visit"
	if village.lamp != "":
		progress = "Lantern at the "+village.lamp if village.stage == "lit" else progress+"  ·  Light at the "+village.lamp
	label("Pebblebrook  •  "+progress,104,477,1072,34,23,TEAL)
	for i in 2:
		var subject: String = ["Math","Reading"][i]
		var totals: Array = village[subject.to_lower()+"_totals"]
		label("%s  •  %d independent  ·  %d assisted" % [subject,totals[0],totals[1]],106+i*560,511,507,30,20)
	label("Hints and incorrect checks or basket choices count as assisted.",104,544,1072,26,19)
	label("Auto rises after five unaided rescue answers and drops after two misses on one question.",106,586,1068,27,18,INK)
	status = label("Progress saves on this device. Import accepts Starberry browser saves.",92,613,1096,31,20,TEAL,true)
	if not app.notice.is_empty():
		status.text = app.notice
		app.notice = ""
	btn("Import save",104,654,245,63,pick.bind(false),NAVY,23)
	btn("Export save",374,654,245,63,pick.bind(true),NAVY,23)
	btn("Motion on" if d.motion else "Motion off",644,654,245,63,toggle_motion,NAVY,23)
	btn("Start over",914,654,245,63,confirm.bind(true),Color("#f6dcad"),23)

func cycle(who: String):
	var s: Dictionary = d[who]
	s.mode = -1 if s.mode == 2 else s.mode+1
	s.streak = 0
	app.notice = "The new level takes effect on the next question."
	refresh()

func toggle_sound():
	d.sound = not d.sound
	app.chime(0)
	refresh()

func toggle_motion():
	d.motion = not d.motion
	refresh()

func refresh():
	app.save()
	app.go("parents")

func pick(exporting: bool):
	file_picker = FileDialog.new()
	add_child(file_picker)
	file_picker.title = "Export progress" if exporting else "Choose a Starberry save"
	file_picker.access = FileDialog.ACCESS_FILESYSTEM
	file_picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
	file_picker.filters = PackedStringArray(["*.json ; Starberry save"])
	file_picker.use_native_dialog = true
	if exporting:
		file_picker.current_file = "Starberry-Godot.json"
	file_picker.file_selected.connect(selected.bind(exporting))
	file_picker.popup_centered_ratio(0.72)

func selected(path: String, exporting: bool):
	if exporting:
		if not path.to_lower().ends_with(".json"):
			path += ".json"
		var ok: bool = app.store.store(d,path)
		status.text = "Copy saved." if ok else "Could not save there. Try another folder."
	else:
		candidate = app.store.read(path)
		if candidate.is_empty():
			status.text = "That file could not be read. Current progress is unchanged."
		else:
			confirm(false)

func confirm(reset: bool):
	var text := "Start over with no stars or friends?" if reset else "Load this save with %d stars?" % candidate.stars
	var popup := ConfirmationDialog.new()
	add_child(popup)
	popup.title = "Replace progress?"
	popup.dialog_text = text+"\nThis will replace your current progress."
	popup.ok_button_text = "Start over" if reset else "Load save"
	popup.confirmed.connect(replace.bind(reset))
	popup.popup_centered(Vector2i(480,190))

func replace(reset: bool):
	if app.current != self:
		return
	var incoming: Dictionary = model.fresh() if reset else candidate
	if not incoming.is_empty() and app.store.store(incoming):
		candidate = {}
		app.save_pending = false
		app.notice = ""
		model.data = incoming
		app.go("map")
	else:
		status.text = "Could not save the change. Your current game is still open."
