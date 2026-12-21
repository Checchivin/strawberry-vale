extends "res://ui/page.gd"

const Picnic = preload("res://core/picnic.gd")
const NOTES = preload("res://core/adventure_notes.gd")
const Catalogue = preload("res://core/catalogue.gd")
const Learning = preload("res://core/learning.gd")
const PAGE_SIZE = 4

class DialogInput extends Node:
	var receive: Callable

	func _input(event):
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()
			receive.call(event)

var status: Label
var file_picker: FileDialog
var dialog: ConfirmationDialog
var confirmation_serial := 0
var backdrop_dim: ColorRect
var candidate := {}

func build():
	if app.route == "skills":
		build_skills()
		return
	backdrop(false,0.47)
	back()
	heading("Parent settings")
	btn("Sound on" if d.sound else "Sound off",1061,23,194,59,toggle_sound,NAVY,23).name = "SoundToggle"
	box(63,107,1154,654)
	for i in 2:
		var who: String = ["math","reading"][i]
		var s: Dictionary = d[who]
		var x := 98+i*564
		label(who.capitalize(),x,117,501,50,32)
		var mode: String = model.lessons.LEVELS[s.mode] if s.mode != -1 else "Per-skill levels"
		btn(("Auto  •  " if s.mode == -1 else "Fixed  •  ")+mode+"   ›",x,167,519,55,cycle.bind(who),PINE,22).name = who.capitalize()+"Level"
		label("Rescues, all time  ·  %d independent of %d" % [s.first,s.solved],x,228,519,42,21)
	box(91,294,1098,160,Color("#e7f3df"),TEAL,16)
	label(focus_label(),116,305,1046,40,24,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(focus_note(),116,347,1046,40,20,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	btn("Skill details",116,394,250,48,app.go.bind("skills","FocusOff"),NAVY,22).name = "SkillDetails"
	var start := btn("Start 3 activities",380,394,278,48,start_round,GOLD,22)
	start.name = "StartPractice"
	start.disabled = model.practice_entry(d.learning.focus) == "unavailable"
	if round_paused():
		btn("Resume "+Catalogue.SKILLS[d.learning.practice.skill][0],672,394,395,48,app.resume_practice,TEAL,20).name = "ResumePractice"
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
	if app.store.warning.is_empty():
		label("Pebblebrook uses the fixed band or its own summary of Auto bands.",106,586,1068,27,19,INK)
		status = label("Progress saves on this device. Import accepts Starberry browser saves.",92,613,1096,31,20,TEAL,true)
	else:
		label(app.store.warning,102,583,1076,31,18,PINE,true).name = "RecoveryNotice"
		status = label("Use a separate copy to check your backup.",92,614,1096,31,19,TEAL,true)
	if not app.notice.is_empty():
		status.text = app.notice
		app.notice = ""
	btn("Import save",104,654,245,63,pick.bind(false),NAVY,23).name = "ImportProfile"
	var save_text := "Export save" if app.store.warning.is_empty() else "Save a separate copy"
	btn(save_text,374,654,245,63,pick.bind(true),NAVY,20).name = "ExportProfile"
	btn("Motion on" if d.motion else "Motion off",644,654,245,63,toggle_motion,NAVY,23).name = "MotionToggle"
	btn("Reset sample" if app.playtest_mode != "" else "Start over",914,654,245,63,confirm.bind(true),Color("#f6dcad"),23).name = "ResetProfile"

func cycle(who: String):
	var s: Dictionary = d[who]
	s.mode = -1 if s.mode == 2 else s.mode+1
	app.notice = "The new level takes effect on the next question."
	refresh(who.capitalize()+"Level")

func toggle_sound():
	d.sound = not d.sound
	app.chime(0)
	refresh()

func toggle_motion():
	d.motion = not d.motion
	refresh()

func refresh(focus := ""):
	app.save()
	app.go("parents",focus)

func round_paused() -> bool:
	return d.learning.practice.has("task")

func focus_label() -> String:
	var selected: String = d.learning.focus
	return "Practice focus  ·  Off" if selected.is_empty() else "Practice focus  ·  "+Catalogue.SKILLS[selected][0]

func focus_note() -> String:
	var selected: String = d.learning.focus
	if selected.is_empty():
		return "Choose one skill in Skill details, or try a rotating skill from Trails."
	if not Learning.eligible(d,selected):
		var subject: String = Catalogue.SKILLS[selected][1]
		return "The fixed %s level excludes this skill. Choose an available skill in Skill details." % subject
	return "Three activities with your companion. Play and Resume stay available on the map."

func build_skills():
	backdrop(false,0.53)
	btn("Back",25,24,166,58,app.go.bind("parents","SkillDetails"),NAVY).name = "SettingsBack"
	heading("Skill details")
	box(65,107,1150,656)
	label("Independent means first try without Hint   ·   With a hint means Hint before a correct first try",96,117,1088,33,21,PINE)
	label("After a retry means any wrong submission, even with Hint. Recent results include rescue and Pip practice.",96,149,1088,40,20,INK,true)
	label(focus_label(),100,194,730,38,25,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	btn("Focus off",928,193,253,43,set_focus.bind(""),NAVY,21).name = "FocusOff"
	var ids := Catalogue.SKILLS.keys()
	var pages := ceili(float(ids.size())/PAGE_SIZE)
	for i in PAGE_SIZE:
		var index: int = app.skill_page*PAGE_SIZE+i
		if index < ids.size():
			skill_row(ids[index],249+i*96)
	var start := btn("Start 3 activities",428,650,300,54,start_round,GOLD,23)
	start.name = "StartPractice"
	start.disabled = model.practice_entry(d.learning.focus) == "unavailable"
	var previous := btn("Previous",104,650,182,54,change_page.bind(-1),NAVY,21)
	previous.name = "PreviousSkills"
	previous.disabled = app.skill_page == 0
	var next := btn("Next page",1003,650,179,54,change_page.bind(1),NAVY,21)
	next.name = "NextSkills"
	next.disabled = app.skill_page+1 == pages
	label("Page %d of %d" % [app.skill_page+1,pages],754,650,224,54,21,PINE)
	label(focus_note(),105,711,1070,35,19,INK,true)

func skill_row(id: String, y: int):
	var spec: Array = Catalogue.SKILLS[id]
	var stats: Dictionary = d.learning.skills.get(id,Learning.skill_state(id))
	var results := Learning.sample(stats)
	var recent: Array = stats.recent
	var total: Array = d[spec[1]].skills.get(id,[0,0])
	var counts := "No recent activities yet." if recent.is_empty() else "Last %d  ·  %d independent, %d with a hint, %d after a retry" % [recent.size(),results[0],results[1],results[2]]
	var sources := "All-time rescues  ·  %d independent of %d" % total
	if not recent.is_empty():
		sources += "   ·   Recent sources  ·  %d rescue, %d Pip practice" % [results[3],results[4]]
	box(96,y,1088,89,Color("#edf3de"),Color("#b5c998"),13)
	label(spec[0],112,y+1,375,32,23,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	var mode: int = d[spec[1]].mode
	var detail := "%s  ·  %s" % [spec[1].capitalize(),model.lessons.LEVELS[stats.band if mode == -1 else mode]]
	if not Learning.eligible(d,id):
		detail = "Unavailable at fixed "+model.lessons.LEVELS[mode]
	elif mode == -1 and stats.aid:
		detail += " with extra guidance"
	label(detail,480,y+4,493,25,18,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(counts,112,y+31,855,28,19,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(sources,112,y+57,855,27,18,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	var selected: bool = d.learning.focus == id
	var focus := btn("Selected" if selected else "Focus",989,y+19,175,51,set_focus.bind(id),GOLD if selected else TEAL,21)
	focus.name = "Focus_"+id
	focus.disabled = not Learning.eligible(d,id)

func set_focus(id: String):
	if id.is_empty() or Learning.eligible(d,id):
		d.learning.focus = id
		app.save()
		app.go("skills","FocusOff" if id.is_empty() else "Focus_"+id)

func change_page(delta: int):
	app.skill_page += delta
	var pages := ceili(float(Catalogue.SKILLS.size())/PAGE_SIZE)
	var target := "NextSkills" if app.skill_page+1 < pages else "PreviousSkills"
	app.go("skills",target)

func start_round():
	app.request_practice("StartPractice")

func controller_scope() -> Node:
	return dialog if is_instance_valid(dialog) and dialog.visible else self

func dismiss() -> bool:
	if is_instance_valid(dialog) and dialog.visible:
		dismiss_confirmation()
		return true
	if app.route == "skills":
		app.go("parents","SkillDetails")
		return true
	return false

func pick(exporting: bool):
	file_picker = FileDialog.new()
	add_child(file_picker)
	file_picker.title = "Export progress" if exporting else "Choose a Starberry save"
	file_picker.access = FileDialog.ACCESS_FILESYSTEM
	file_picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
	file_picker.filters = PackedStringArray(["*.json ; Starberry save"])
	file_picker.use_native_dialog = true
	if app.playtest_mode != "" or app.store.warning != "":
		var folder: String = app.store.backup_folder()
		if DirAccess.make_dir_recursive_absolute(folder) == OK:
			file_picker.current_dir = ProjectSettings.globalize_path(folder)
	if exporting:
		file_picker.current_file = "Starberry-Godot.json"
	file_picker.file_selected.connect(selected.bind(exporting))
	file_picker.popup_centered_ratio(0.72)

func selected(path: String, exporting: bool):
	if exporting:
		if not path.to_lower().ends_with(".json"):
			path += ".json"
		if app.store.managed_path(path):
			status.text = "Choose a separate filename for your backup."
			return
		var output: String = app.store.canonical_path(path)
		var ok: bool = not output.is_empty() and app.store.store(d,output)
		status.text = "Copy saved. You can preview it using Import save." if ok else "Could not save there. Try another folder."
	else:
		var incoming: Dictionary = app.store.read(path)
		if incoming.is_empty():
			dismiss_confirmation()
			status.text = "That file could not be read. Current progress is unchanged."
		else:
			candidate = incoming
			confirm(false)

func profile_summary(profile: Dictionary) -> String:
	var rescued: int = 5-profile.wins.count(0)
	var paused := NOTES.paused(profile).size()
	var detail := "Ready to explore."
	if not profile.picnic.done.is_empty():
		detail = profile.picnic.done.scene.capitalize()+" picnic."
	elif profile.marsh.concert != "":
		detail = profile.marsh.concert.capitalize()+" leads the Moonbridge concert."
	elif not profile.picnic.active.is_empty():
		var round_data: Dictionary = profile.picnic.active
		if round_data.step in ["share","scene"]:
			var plates := Picnic.plates(round_data)
			detail = "Picnic table: %d for Pip and %d on the leaf plate." % plates
		else:
			detail = "Picnic table: Place card waiting."
	elif not profile.run.is_empty():
		detail = "Rescue "+model.FRIENDS[profile.run.id]+" is waiting."
	return "%d %s  ·  %d friends home  ·  %d paused
%s" % [
		profile.stars,"star" if profile.stars == 1 else "stars",rescued,paused,detail]

func confirm(reset: bool):
	var incoming: Dictionary = app.reset_profile() if reset else candidate
	if incoming.is_empty():
		status.text = "The sample could not be loaded. Your current progress is unchanged."
		return
	if is_instance_valid(dialog):
		dialog.hide()
		dialog.queue_free()
	candidate = incoming
	confirmation_serial += 1
	var serial := confirmation_serial
	var popup := ConfirmationDialog.new()
	dialog = popup
	if not is_instance_valid(backdrop_dim):
		backdrop_dim = ColorRect.new()
		backdrop_dim.color = Color(0.04,0.1,0.16,0.43)
		rect(backdrop_dim,0,0,1280,800)
		backdrop_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(popup)
	app.navigation.reset_context()
	var relay := DialogInput.new()
	relay.receive = app.navigation.event
	popup.add_child(relay)
	popup.title = ("Reset " if reset else "Preview backup · ")+app.profile_label()
	popup.dialog_text = "Current · %s
%s

%s
%s" % [
		app.profile_label(),profile_summary(d),"After reset" if reset else "Incoming backup",profile_summary(incoming)]
	popup.ok_button_text = ("Reset sample" if app.playtest_mode != "" else "Start over") if reset else "Import backup"
	popup.dialog_hide_on_ok = false
	popup.get_label().add_theme_font_override("font",FONT)
	popup.get_label().add_theme_font_size_override("font_size",20)
	style_confirmation_button(popup.get_cancel_button(),TEAL)
	style_confirmation_button(popup.get_ok_button(),NAVY)
	popup.confirmed.connect(finish_confirmation.bind(incoming,popup,serial),CONNECT_DEFERRED)
	popup.canceled.connect(dismiss_confirmation)
	popup.close_requested.connect(dismiss_confirmation)
	popup.popup_centered(Vector2i(680,302))
	focus_confirmation.call_deferred(popup)

func finish_confirmation(incoming: Dictionary, popup: ConfirmationDialog, serial: int):
	if app.current == self and dialog == popup and popup.visible and serial == confirmation_serial:
		commit_profile(incoming,popup)

func style_confirmation_button(button: Button, fill: Color):
	button.custom_minimum_size = Vector2(152,42)
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",19)
	button.add_theme_stylebox_override("normal",skin(fill,PALE,9,0))
	button.add_theme_stylebox_override("hover",skin(fill.lightened(0.12),PALE,9,0))
	button.add_theme_stylebox_override("pressed",skin(fill.darkened(0.1),PALE,9,0))
	var focus := skin(Color.TRANSPARENT,Color("#37dfff"),9,0)
	focus.set_border_width_all(5)
	button.add_theme_stylebox_override("focus",focus)

func focus_confirmation(popup: ConfirmationDialog):
	if is_inside_tree() and is_instance_valid(popup) and popup.is_inside_tree() and popup.visible:
		popup.get_cancel_button().grab_focus()

func dismiss_confirmation():
	confirmation_serial += 1
	candidate = {}
	if is_instance_valid(dialog) and dialog.visible:
		dialog.hide()
	if is_instance_valid(backdrop_dim):
		remove_child(backdrop_dim)
		backdrop_dim.queue_free()
		backdrop_dim = null

func replace(reset: bool):
	if app.current == self:
		commit_profile(app.reset_profile() if reset else candidate,dialog)

func commit_profile(incoming: Dictionary, popup: ConfirmationDialog):
	if not incoming.is_empty() and app.store.store(incoming):
		dismiss_confirmation()
		app.save_pending = false
		app.notice = ""
		app.store.warning = ""
		model.data = incoming
		app.go("map")
	else:
		status.text = "Could not save the change. Your current game is still open."
		if is_instance_valid(popup):
			popup.title = "Could not save · "+app.profile_label()
			popup.ok_button_text = "Retry save"
			focus_confirmation.call_deferred(popup)
