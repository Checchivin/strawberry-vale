extends "res://ui/page.gd"

var note: Label

func build():
	match app.route:
		"trails": trails()
		"result": result()
		"trail_win": trail_win()
		"switch": switch_quest()

func result():
	backdrop(true,0.45)
	var id: int = app.last_rescue
	box(252,47,776,688)
	label("All friends are home!" if id == 5 else model.FRIENDS[id]+" is free!",279,76,722,77,44)
	pet(id,507,164,266,true)
	label(model.MESSAGES[id],310,428,660,92,27,INK,true)
	label("+7 stars this quest",422,534,436,53,30,TEAL)
	if app.leaf_earned:
		label("Leaf Badge unlocked in My Explorer",280,589,720,33,23,TEAL)
	btn("Map",282,640,175,63,app.go.bind("map"),NAVY,25)
	btn("Field Guide",475,640,248,63,app.open_story.bind(id,"result","RescueStory"),PINE,25).name = "RescueStory"
	btn("Pick a gift",741,640,257,63,app.open_garden_gift.bind(id-1),GOLD,25).name = "PickGardenGift"
	if app.route_from != "story":
		app.chime(3)
		flash(640,260)

func switch_quest():
	backdrop(false,0.54)
	box(235,202,810,399)
	label("Switch quests?",256,231,768,72,42)
	label("You’ll keep your stars and friends. The unfinished rescue will start over.",300,325,680,110,27,INK,true)
	var keep := btn("Keep playing",320,466,306,70,app.resume_rescue,TEAL)
	keep.name = "KeepRescue"
	keep.grab_focus()
	btn("Switch",659,466,280,70,change,GOLD).name = "SwitchRescue"

func change():
	d.run = {}
	model.begin(app.pending_id)
	app.save()
	app.go("quest")

func trails():
	backdrop(true,0.44)
	back()
	heading("Meadow trails")
	box(173,126,934,565)
	label("Walk through the signs in order.",190,164,900,61,36)
	for i in 2:
		var x := 237+i*424
		var trail := btn("",x,240,382,253,practice.bind(i),TEAL if i == 0 else NAVY)
		trail.name = ["NumberTrail","WordTrail"][i]
		trail.tooltip_text = ["Number trail","Word trail"][i]
		trail.accessibility_name = trail.tooltip_text
		icon("math" if i == 0 else "book",x+139,254,104)
		label("Number trail" if i == 0 else "Word trail",x,361,382,62,34,CREAM)
		label("%d trails finished" % d.trails[i],x,423,382,43,23,PALE)
	btn("Practice with Pip",237,526,382,62,pip_practice,GOLD,25).name = "PipPractice"
	if d.learning.practice.has("task"):
		btn("Resume "+model.Catalogue.SKILLS[d.learning.practice.skill][0],661,526,382,62,app.resume_practice,TEAL,25).name = "ResumePractice"
	note = label("Three activities. Your rescue will wait for you.",205,602,870,65,24,INK,true)

func pip_practice():
	if not app.request_practice("PipPractice"):
		note.text = "The current focus needs a different level. Choose an available skill in Parent settings."
		return

func practice(mode: int):
	app.trail_mode = mode
	app.go("practice")

func trail_win():
	backdrop(true,0.51)
	box(282,99,716,590)
	label("Trail complete!",310,133,660,73,44)
	if d.play_mode == Explorer.EXPLORER:
		explorer_visual(Vector2(574,469),1.51)
		pet(d.hero,638,303,161,true)
	else:
		pet(d.hero,510,222,260,true)
	label("%d trails finished" % d.trails[app.trail_mode],332,489,616,54,28,TEAL)
	btn("Map",361,568,230,70,app.go.bind("map"),NAVY)
	btn("Next trail",620,568,295,70,app.go.bind("practice"),GOLD)
	app.chime(3)
