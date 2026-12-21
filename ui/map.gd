extends "res://ui/page.gd"

const Picnic = preload("res://core/picnic.gd")
const NOTES = preload("res://core/adventure_notes.gd")
const FERRY_ART = preload("res://assets/marsh/ferry.svg")
const BOOKMARK = preload("res://assets/bookmark.svg")

const SPOTS = [Vector2(232,574),Vector2(622,546),Vector2(1056,475),Vector2(680,337),Vector2(328,220),Vector2(1005,155)]
const NEIGHBORS = {
	"PlayEntry":[["GardenEntry"],["MarshEntry"],["TrailsEntry"],[]],
	"GardenEntry":[[],["GardenHome"],["PlayEntry"],[]],
	"GardenHome":[[],["FriendsEntry"],["Site1"],["GardenEntry"]],
	"MarshEntry":[["Site1"],["AdventuresEntry"],["VillageEntry"],["PlayEntry"]],
	"TrailsEntry":[["PlayEntry"],["VillageEntry"],[],[]],
	"VillageEntry":[["MarshEntry"],["ParentsEntry"],[],["TrailsEntry"]],
	"AdventuresEntry":[["FriendsEntry"],[],["ParentsEntry"],["MarshEntry"]],
	"FriendsEntry":[[],[],["AdventuresEntry"],["GardenHome"]],
	"ParentsEntry":[["AdventuresEntry"],[],[],["VillageEntry"]],
	# From Pebble Bridge the painted path reaches Mushroom Hill to the east,
	# then bends northwest to Crystal Gate and Blossom Tree before Star Tower.
	"Site1":[["GardenHome"],["Site3","AdventuresEntry"],["Site2","MarshEntry"],["PlayEntry"]],
	"Site2":[["Site3","Site1"],["Site5","AdventuresEntry"],["VillageEntry"],["MarshEntry"]],
	"Site3":[["Site4","Site1"],["Site4","AdventuresEntry"],["Site2"],["Site1"]],
	"Site4":[["FriendsEntry"],["AdventuresEntry"],["Site5","Site3"],["Site3"]],
	"Site5":[["Site4","AdventuresEntry"],["ParentsEntry"],["ParentsEntry"],["Site2"]]
}
var status: Label
var input_hint: Label

func build():
	backdrop()
	var next: int = model.next_id()
	var count: int = model.rescued()
	var title := label("Starberry Vale",274,14,451,70,47,CREAM)
	title.add_theme_constant_override("outline_size",12)
	title.add_theme_color_override("font_outline_color",Color("#513020"))
	btn("        Friends   %d/5" % count,28,25,234,60,enter.bind("friends","FriendsEntry"),NAVY,23).name = "FriendsEntry"
	if d.play_mode == Explorer.EXPLORER:
		explorer_visual(Vector2(51,78),0.36)
		pet(d.hero,59,32,44)
	else:
		pet(d.hero,17,12,78)
	wallet()
	var parent := btn("",1012,24,65,58,enter.bind("parents","ParentsEntry"),NAVY)
	parent.tooltip_text = "Parent settings"
	parent.accessibility_name = parent.tooltip_text
	parent.name = "ParentsEntry"
	icon("gear",1025,34,38)
	var paused := NOTES.paused(d).size()
	var journal_title := "     My Adventures" if paused == 0 else "     My Adventures   %d" % paused
	btn(journal_title,737,24,259,59,enter.bind("adventures","AdventuresEntry"),NAVY,21).name = "AdventuresEntry"
	pic(BOOKMARK,751,36,24,29)

	for v in [Vector2(345,643),Vector2(390,649),Vector2(433,641),Vector2(477,626),Vector2(513,608)]:
		float_item(icon("star",v.x-10,v.y-10,21),2)
	for i in 6:
		draw_site(i,next,count)
	tile("Glowreed Marsh",NOTES.marsh_cue(d),752,563,303,83,"MarshEntry","marsh",FERRY_ART,TEAL)
	tile("Pebblebrook",NOTES.map_cue(d),1077,582,177,82,"VillageEntry","village",preload("res://assets/home.svg"),NAVY,19)
	tile("Trails","",1077,693,177,70,"TrailsEntry","trails",preload("res://assets/paw.svg"),NAVY)
	var garden_cue := Picnic.cue(d.picnic)
	tile("Garden","Finish picnic" if garden_cue != "" else "",26,693,178,70,"GardenEntry","garden",preload("res://assets/berry.svg"),NAVY,22)

	box(225,674,830,106)
	var complete: bool = count == 5 and d.run.is_empty()
	var rescue_title: String = "All friends are home!" if complete else "Rescue "+model.FRIENDS[next]
	pet(next,236,673,103)
	label(rescue_title,348,680,454,45,32,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	var msg: String = model.PLACES[next]+" · Clear the mist"
	if complete:
		msg = "Visit a friend for another rescue."
	elif not d.run.is_empty():
		if d.run.step == 4:
			var left: int = 3-d.run.caught.size()
			msg = "%s · %d %s left" % [model.PLACES[next],left,"star" if left == 1 else "stars"]
		else:
			msg = "%s · %d of 4 lights" % [model.PLACES[next],d.run.step]
	status = label(msg,349,726,465,39,22,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	var verb := ("Replay" if complete else "Play") if d.run.is_empty() else "Resume"
	btn(verb,829,691,202,70,site.bind(next,"PlayEntry"),GOLD,32).name = "PlayEntry"
	input_hint = label("",748,88,504,36,17,CREAM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	input_hint.add_theme_constant_override("outline_size",8)
	input_hint.add_theme_color_override("font_outline_color",NAVY)
	wire_neighbors()
	get_node("PlayEntry").grab_focus()

func draw_site(i: int,next: int,count: int):
	var p: Vector2 = SPOTS[i]
	var locked := i > count+1
	var active := i == next
	var tint := NAVY if locked else (GOLD if active else TEAL)
	var tag: String = model.PLACES[i]
	var width := 214 if i == 2 else 194
	var id := "GardenHome" if i == 0 else "Site%d" % i
	var b := btn(tag,p.x-width/2,p.y+32,width,50,site.bind(i,id),tint,22)
	b.name = id
	b.tooltip_text = "Visit "+tag
	if locked:
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("pointer_only",true)
	var hit := btn("",p.x-44,p.y-46,88,80,site.bind(i,id),tint)
	hit.name = "GardenPortrait" if i == 0 else "SitePortrait%d" % i
	hit.focus_mode = Control.FOCUS_NONE
	hit.set_meta("pointer_only",true)
	hit.tooltip_text = tag
	hit.accessibility_name = tag
	if i == 0:
		icon("home",p.x-28,p.y-33,57)
	elif locked:
		icon("lock",p.x-22,p.y-26,44)
	else:
		pet(i,p.x-46,p.y-60,92,active)
		if not active:
			icon("star",p.x+17,p.y-56,38)

func tile(text: String,subtitle: String,x,y,w,h,id: String,destination: String,art: Texture2D,tint: Color,px := 24):
	var b := btn("",x,y,w,h,enter.bind(destination,id),tint)
	b.name = id
	b.accessibility_name = text if subtitle == "" else text+". "+subtitle
	b.tooltip_text = b.accessibility_name
	var image_size := 37 if w < 200 else 55
	pic(art,x+11,y+(h-image_size)/2,image_size,image_size)
	var left: int = x+image_size+15
	var width: int = x+w-left-7
	label(text,left,y+5,width,h-10 if subtitle == "" else 40,px,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT)
	if subtitle != "":
		var font_size := 16 if w < 200 else 20
		while FONT.get_string_size(subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > width:
			font_size -= 1
		label(subtitle,left,y+37,width,h-37,font_size,PALE,false,HORIZONTAL_ALIGNMENT_LEFT)

func wire_neighbors():
	for id in NEIGHBORS:
		var origin: Button = get_node_or_null(id)
		if origin != null and origin.focus_mode != Control.FOCUS_NONE:
			link_focus(origin,NEIGHBORS[id])

func tick(_delta: float):
	if input_hint != null:
		input_hint.text = app.input_prompt("D-pad to choose · A to open","Arrows or Tab · Enter to open","")

func enter(destination: String,id: String):
	app.map_opener = id
	match destination:
		"garden": app.open_garden(id)
		"marsh": app.open_marsh()
		"adventures": app.open_journal()
		_: app.go(destination)

func site(id: int, opener := ""):
	if id == 0:
		enter("garden","GardenHome")
		return
	if id > model.rescued()+1:
		status.text = "First find "+model.FRIENDS[model.rescued()+1]+"."
		return
	app.map_opener = opener if opener != "" else "PlayEntry"
	if not model.begin(id):
		app.pending_id = id
		app.go("switch")
		return
	app.save()
	app.chime(0)
	app.resume_rescue()
