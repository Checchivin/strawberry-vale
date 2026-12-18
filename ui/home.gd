extends "res://ui/page.gd"

const SLOTS = [Vector2(387,335),Vector2(649,305),Vector2(933,345),Vector2(504,515),Vector2(818,544)]
const FRIEND_SPOTS = [Vector2(166,448),Vector2(294,549),Vector2(560,376),Vector2(768,392),Vector2(1058,555),Vector2(691,589)]
var note: Label
var picked: TextureRect

func build():
	match app.route:
		"garden": garden()
		"gift": gift()
		"trails": trails()
		"result": result()
		"trail_win": trail_win()
		"switch": switch_quest()

func garden():
	backdrop(true)
	back()
	heading("My garden")
	wallet()
	if d.stars >= 35:
		for i in 9:
			float_item(icon("star",328+72*i,132+sin(PI*i/8.0)*45,48),6)
	for i in 5:
		var p: Vector2 = SLOTS[i]
		var item: int = d.garden[i]
		var b := btn("",p.x-63,p.y-60,126,120,choose.bind(i),Color("#183b47ae") if item < 0 else Color("#fff0c470"))
		if item >= 0:
			icon("gifts/gift"+str(item),p.x-59,p.y-58,118)
			b.tooltip_text = model.GIFTS[item]
		elif d.wins[i] > 0:
			b.text = "+"
			b.add_theme_font_size_override("font_size",54)
		else:
			icon("lock",p.x-23,p.y-24,46)
	for i in model.rescued()+1:
		var p: Vector2 = FRIEND_SPOTS[i]
		var b := btn("",p.x-48,p.y-44,96,90,lead.bind(i),Color("#fff0c460"))
		b.tooltip_text = model.FRIENDS[i]
		pet(i,p.x-60,p.y-70,120,true)
	picked = icon("tick",0,0,33)
	show_garden_choice()
	box(149,684,982,88,NAVY,PALE)
	var prompt := "Pick a gift spot or a friend to follow you." if d.play_mode == Explorer.EXPLORER else "Pick a gift spot or a friend to play as."
	note = label(prompt,175,690,701,72,25,CREAM)
	btn("Friends",898,699,214,57,app.go.bind("friends"),GOLD)

func choose(i: int):
	if d.wins[i] == 0:
		note.text = "Find "+model.FRIENDS[i+1]+" to build here."
		return
	app.gift_id = i
	app.go("gift")

func gift():
	backdrop(true,0.49)
	var i: int = app.gift_id
	box(220,92,840,620)
	label(model.FRIENDS[i+1]+"’s garden gift",260,126,760,72,42)
	label("Pick one. You can change it any time.",260,205,760,56,26)
	for j in 2:
		var x := 289+j*365
		var id := i*2+j
		btn("",x,286,335,281,place.bind(id),Color("#fee2a4"))
		icon("gifts/gift"+str(id),x+65,301,205)
		label(model.GIFTS[id],x+5,505,325,49,28)
	btn("Garden",518,610,244,64,app.go.bind("garden"),NAVY)

func place(id: int):
	d.garden[app.gift_id] = id
	app.save()
	app.chime(1)
	app.go("garden")
	var p: Vector2 = SLOTS[app.gift_id]
	app.current.flash(p.x,p.y)

func show_garden_choice():
	picked.position = FRIEND_SPOTS[d.hero]+Vector2(31,-46)

func lead(i: int):
	if not model.friend_available(i):
		return
	if not app.choose_friend(i):
		note.text = "Could not save your friend choice. Try again."
		return
	app.chime(0)
	show_garden_choice()
	note.text = model.FRIENDS[i]+" will follow your explorer!" if d.play_mode == Explorer.EXPLORER else "You’ll play as "+model.FRIENDS[i]+"!"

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
	btn("Pick a gift",741,640,257,63,choose.bind(id-1),GOLD,25)
	if app.route_from != "story":
		app.chime(3)
		flash(640,260)

func switch_quest():
	backdrop(false,0.54)
	box(235,202,810,399)
	label("Switch quests?",256,231,768,72,42)
	label("You’ll keep your stars and friends. The unfinished rescue will start over.",300,325,680,110,27,INK,true)
	btn("Keep playing",320,466,306,70,app.go.bind("meadow" if d.run.step == 4 else "quest"),TEAL)
	btn("Switch",659,466,280,70,change,GOLD)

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
		btn("",x,240,382,253,practice.bind(i),TEAL if i == 0 else NAVY)
		icon("math" if i == 0 else "book",x+139,254,104)
		label("Number trail" if i == 0 else "Word trail",x,361,382,62,34,CREAM)
		label("%d trails finished" % d.trails[i],x,423,382,43,23,PALE)
	btn("Practice with Pip",237,526,382,62,pip_practice,GOLD,25).name = "PipPractice"
	if d.learning.practice.has("task"):
		btn("Resume practice",661,526,382,62,app.go.bind("focused_practice"),TEAL,25).name = "ResumePractice"
	note = label("Three activities. Your rescue will wait for you.",205,602,870,65,24,INK,true)

func pip_practice():
	if not model.start_practice():
		note.text = "The current focus needs a different level. Choose an available skill in Parent settings."
		return
	app.go("focused_practice")
	app.save()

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
