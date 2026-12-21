extends "res://ui/page.gd"

const Catalogue = preload("res://core/catalogue.gd")
var warning: Label
var start: Button

func build():
	backdrop(false,0.57)
	box(171,198,938,394)
	var paused: String = d.learning.practice.get("skill","")
	var old_name: String = Catalogue.SKILLS[paused][0] if paused != "" else ""
	var new_name: String = Catalogue.SKILLS[app.practice_skill][0] if app.practice_skill != "" else "practice"
	heading_text("Keep your Pip round?" if paused != "" else "Practice with Pip")
	var info := "Starting "+new_name+" replaces your unfinished "+old_name+" round. Finished activities stay in your report."
	if old_name == "":
		info = "Your practice round is ready to save."
	label(info,221,316,838,83,25,INK,true)
	var safe := btn("Keep "+old_name if old_name != "" else "Cancel",224,451,361,58,safe_action,TEAL,23)
	safe.name = "KeepPractice"
	start = btn("Start "+new_name,695,451,361,58,commit,GOLD,23)
	start.name = "ReplacePractice"
	btn("Back",540,526,200,46,dismiss,NAVY,20).name = "CancelPractice"
	warning = label("",225,399,830,43,20,Color("#873645"))
	if not app.practice_draft.is_empty():
		show_retry()
	else:
		safe.grab_focus()

func heading_text(title: String):
	label(title,224,228,832,70,40,PINE)

func safe_action():
	if d.learning.practice.has("task"):
		app.practice_draft = {}
		app.resume_practice()
	else:
		dismiss()

func commit():
	if not app.commit_practice():
		show_retry()

func show_retry():
	start.text = "Retry save"
	warning.text = "Could not save. Your previous round is safe."
	start.grab_focus()

func dismiss() -> bool:
	app.cancel_practice()
	return true
