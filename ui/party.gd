extends "res://ui/page.gd"

const Guide = preload("res://core/field_guide.gd")
const Actor = preload("res://ui/explorer_actor.gd")
const WARDROBE_ROWS = {
	"skin":"Skin tone", "hair":"Hair", "coat":"Coat", "scarf":"Scarf", "accessory":"Accessory"
}

var draft := {}
var preview: Node2D
var walk_preview := false
var status: Label
var done_button: Button
var choices := {}
var select_button: Button
var story: Dictionary

func build():
	backdrop(true,0.54)
	match app.route:
		"friends": friends()
		"wardrobe": wardrobe()
		"guide": guide_index()
		"story": guide_story()

func dismiss() -> bool:
	match app.route:
		"wardrobe": app.go("friends","MyExplorer")
		"guide": app.go("friends","FieldGuide")
		"story": app.go(app.story_from,app.story_opener)
		"friends": app.leave_friends()
		_: return false
	return true

func detail_back(text: String):
	btn(text,25,24,166,58,dismiss,NAVY,22).name = "DetailBack"

func preview_panel(x: int, y: int, w: int, h: int):
	box(x,y,w,h,Color("#e6efcc"),Color("#7d946c"),26)
	var grass := box(x+24,y+h-70,w-48,44)
	grass.add_theme_stylebox_override("panel",skin(Color("#c8dda4"),Color.TRANSPARENT,22,0))
	var sun := box(x+82,y+29,62,62)
	sun.add_theme_stylebox_override("panel",skin(Color("#fff7cc"),Color.TRANSPARENT,32,0))

func friends():
	btn("Garden" if app.friends_garden else "Map",25,24,166,58,app.leave_friends,NAVY)
	heading("Friends")
	wallet()
	box(27,109,455,658)
	box(497,109,757,658)
	label("Your party",45,122,418,49,32)
	preview_panel(51,181,407,298)
	if d.play_mode == Explorer.EXPLORER:
		preview = explorer_visual(Vector2(218,428),1.36)
		pet(d.hero,263,287,153)
	else:
		pet(d.hero,135,203,239)
	label("Explorer with " + model.FRIENDS[d.hero] if d.play_mode == Explorer.EXPLORER else
		"Playing as " + model.FRIENDS[d.hero],51,487,407,42,25)
	mode_button(Explorer.ANIMAL,"Play as my friend",545)
	mode_button(Explorer.EXPLORER,"Play as my explorer",610)
	btn("My Explorer",51,684,193,61,app.go.bind("wardrobe"),GOLD,24).name = "MyExplorer"
	btn("Field Guide",258,684,200,61,app.go.bind("guide"),PINE,24).name = "FieldGuide"
	label("Rescued friends   %d / 5" % model.rescued(),515,123,721,46,28,TEAL)
	for i in 6:
		friend_card(i,522+(i%3)*239,182+floori(i/3.0)*258,true)
	status = label("",520,698,711,48,20,INK,true)
	get_node("Mode_" + d.play_mode).grab_focus()

func mode_button(mode: String, words: String, y: int):
	var chosen: bool = d.play_mode == mode
	var b := btn(("✓  " if chosen else "")+words,51,y,407,54,set_mode.bind(mode),GOLD if chosen else NAVY,25)
	b.name = "Mode_" + mode

func set_mode(mode: String):
	if app.choose_mode(mode):
		app.go("friends","Mode_" + mode)
	else:
		status.text = "Could not save the mode. Try that choice again."

func action_text(id: int) -> String:
	if id == d.hero:
		return "✓  " + model.FRIENDS[id] + " chosen"
	return ("Take " if d.play_mode == Explorer.EXPLORER else "Play as ")+model.FRIENDS[id]

func lead(id: int):
	if not model.friend_available(id):
		return
	if not app.choose_friend(id):
		status.text = "Could not save your friend choice. Try again."
		return
	app.chime(0)
	if app.route == "story":
		select_button.text = action_text(id)
		status.text = model.FRIENDS[id] + " will follow you." if d.play_mode == Explorer.EXPLORER else "You’ll play as " + model.FRIENDS[id] + "."
	else:
		app.go("friends","Take_" + str(id))

func friend_card(id: int, x: int, y: int, quick: bool):
	var unlocked: bool = model.friend_available(id)
	var opener := "Story_" + str(id)
	var w := 217 if quick else 276
	var picture_h := 174 if quick else 227
	var b := btn("",x,y,w,picture_h,app.open_story.bind(id,app.route,opener),Color("#f5e5b9"),21)
	b.name = opener
	b.tooltip_text = ("Read about " if unlocked else "Find ") + model.FRIENDS[id]
	b.accessibility_name = b.tooltip_text
	var size_px := 120 if quick else 157
	var p := pet(id,x+(w-size_px)/2,y+2,size_px)
	if not unlocked:
		p.modulate = Color(0,0,0,0.76)
		box(x+w-49,y+10,36,36,NAVY,NAVY,19)
		icon("lock",x+w-42,y+17,22)
	label(model.FRIENDS[id],x,y+picture_h-65,w,36,26)
	label("Read story" if unlocked else "Where to find",x,y+picture_h-33,w,27,18,TEAL)
	if quick:
		if unlocked:
			var take := btn(action_text(id),x,y+183,w,53,lead.bind(id),GOLD if id == d.hero else PINE,20)
			take.name = "Take_" + str(id)
		else:
			label("Locked",x,y+184,w,50,21,INK)

func guide_index():
	detail_back("Friends")
	heading("Field Guide")
	box(127,111,1026,658)
	label("Choose a friend to read their story.",149,121,982,53,29)
	for i in 6:
		friend_card(i,184+(i%3)*318,185+floori(i/3.0)*260,false)
	get_node("Story_0").grab_focus()

func guide_story():
	detail_back({"friends":"Friends", "guide":"Field Guide", "result":"Back to rescue"}[app.story_from])
	heading("Field Guide")
	var id: int = app.story_id
	story = Guide.entry(id)
	box(49,111,1182,654)
	if story.is_empty():
		label("This page could not be read.",100,161,1080,65,34)
		return
	var unlocked: bool = model.friend_available(id)
	preview_panel(72,173,425,438)
	var portrait := pet(id,110,222,350)
	if not unlocked:
		portrait.modulate = Color(0,0,0,0.76)
		box(391,195,59,59,NAVY,NAVY,30)
		icon("lock",402,206,37)
	label(story.home,80,625,410,55,27)
	label(model.FRIENDS[id],534,152,653,71,51,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	label("My story" if unlocked else "Story locked",537,232,643,47,28,TEAL,false,HORIZONTAL_ALIGNMENT_LEFT)
	var words: String = " ".join(story.story) if unlocked else story.clue
	label(words,537,302,638,160,32,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	if unlocked:
		btn("Listen",536,492,152,60,listen,PINE,24).name = "Listen"
		btn("Stop",704,492,141,60,stop,NAVY,24).name = "Stop"
		select_button = btn(action_text(id),536,580,359,63,lead.bind(id),GOLD,25)
		select_button.name = "SelectFriend"
	status = label("",536,651,650,48,20,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	if app.story_from == "guide":
		var prev := btn("‹   Previous",82,698,174,48,browse.bind(id-1),NAVY,20)
		prev.disabled = id == 0
		var next := btn("Next   ›",314,698,172,48,browse.bind(id+1),NAVY,20)
		next.disabled = id == Guide.IDS.size()-1
	get_node("DetailBack").grab_focus()

func browse(id: int):
	if id >= 0 and id < Guide.IDS.size():
		app.story_id = id
		app.go("story")

func listen():
	if app.speak(" ".join(story.story)):
		status.text = "Reading " + model.FRIENDS[app.story_id] + "’s story."
	else:
		status.text = "No English voice found. Read the story above."

func stop():
	app.stop_speech()
	status.text = "Story stopped."

func wardrobe():
	draft = d.appearance.duplicate()
	heading("My Explorer")
	box(27,110,407,659)
	box(450,110,805,659)
	preview_panel(47,139,367,407)
	preview = explorer_visual(Vector2(230,502),2.08,draft)
	status = label("Choose an outfit for your explorer.",46,552,370,61,21,INK,true)
	btn("Walk preview",63,625,336,52,toggle_walk,PINE,23).name = "WalkPreview"
	btn("Cancel",55,698,158,55,dismiss,NAVY,24).name = "Cancel"
	done_button = btn("Done",245,698,158,55,save_outfit,GOLD,24)
	done_button.name = "Done"
	var y := 121
	for layer in WARDROBE_ROWS:
		label(WARDROBE_ROWS[layer],475,y,727,40,27,TEAL,false,HORIZONTAL_ALIGNMENT_LEFT)
		var x := 474
		choices[layer] = {}
		for id in Explorer.OPTIONS[layer]:
			outfit_choice(layer,id,x,y+43)
			x += 191
		y += 121
	var earn: Array[String] = []
	if not Explorer.unlocked("leaf",d):
		earn.append("Rescue Clover for the Leaf Badge.")
	if not Explorer.unlocked("lantern",d):
		earn.append("Hang a lantern for the Lantern Pin.")
	label("  ".join(earn),472,724,760,35,19,INK,true)
	refresh_outfit()
	choices.skin[draft.skin][0].grab_focus()

func outfit_choice(layer: String, id: String, x: int, y: int):
	var b := btn("",x,y,180,67,pick.bind(layer,id),Color("#f5e5b9"))
	b.name = layer + "_" + id
	b.disabled = layer == "accessory" and not Explorer.unlocked(id,d)
	b.tooltip_text = Explorer.OPTIONS[layer][id]
	b.accessibility_name = b.tooltip_text
	if b.disabled:
		icon("lock",x+10,y+16,34).modulate = Color("#46576a")
	elif layer == "hair":
		pic(Actor.HAIR[id],x+10,y+14,40,40)
	elif layer == "accessory" and id != "none":
		pic(Actor.PINS[id],x+10,y+14,40,40)
	elif layer != "accessory":
		box(x+11,y+17,36,34,Actor.COLORS[id],EDGE,12)
	var name_label := label(Explorer.OPTIONS[layer][id],x+53,y+9,121,47,19,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var tick_mark := label("✓",x+153,y+2,23,25,17)
	choices[layer][id] = [b,name_label,tick_mark]

func pick(layer: String, id: String):
	if layer == "accessory" and not Explorer.unlocked(id,d):
		return
	draft[layer] = id
	refresh_outfit()

func refresh_outfit():
	preview.set_outfit(draft)
	for layer in choices:
		for id in choices[layer]:
			var controls: Array = choices[layer][id]
			var chosen: bool = draft[layer] == id
			var fill := GOLD if chosen else Color("#f5e5b9")
			var b: Button = controls[0]
			b.accessibility_name = controls[1].text + (" selected" if chosen else "")
			b.add_theme_stylebox_override("normal",skin(fill,fill.darkened(0.39),20))
			b.add_theme_stylebox_override("hover",skin(fill.lightened(0.09),fill.darkened(0.39),20))
			b.add_theme_stylebox_override("pressed",skin(fill.darkened(0.06),fill.darkened(0.39),20,1))
			controls[2].visible = chosen

func toggle_walk():
	walk_preview = not walk_preview
	get_node("WalkPreview").text = "Stop preview" if walk_preview else "Walk preview"
	if not d.motion:
		status.text = "Motion is off. Your explorer stays still in the preview."

func save_outfit():
	if app.apply_outfit(draft):
		app.go("friends","MyExplorer")
	else:
		status.text = "Could not save. Retry to keep this outfit, or Cancel to leave it."
		done_button.text = "Retry"

func tick(_delta: float):
	if is_instance_valid(preview):
		preview.animate(clock,walk_preview,1,d.motion)
