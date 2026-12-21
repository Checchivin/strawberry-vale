extends "res://ui/page.gd"

const POST = preload("res://core/delivery.gd")
const FLICK = preload("res://assets/post/flick.svg")
const ENVELOPE = preload("res://assets/post/envelope.svg")
const LEAF = preload("res://assets/post/leaf.svg")
const LIGHT = preload("res://assets/post/light.svg")
const BLOOM = preload("res://assets/post/flower.svg")
const FLAG = preload("res://assets/post/flag.svg")

var village
var screen := ""
var spot := ""
var serial := 0
var note := ""
var album_back := ""
var pending := {}
var after := ""
var after_focus := ""
var letter: Dictionary

func open(host, view: String, id := ""):
	setup(host.app)
	mouse_filter = Control.MOUSE_FILTER_STOP
	village = host
	screen = view
	spot = id
	draw_sheet()

func draw_sheet(focus := ""):
	serial += 1
	for child in get_children():
		remove_child(child)
		child.queue_free()
	letter = d.post.letter
	var dim := ColorRect.new()
	dim.color = Color("#10273155")
	rect(dim,0,0,1280,800)
	box(29,455,1222,322,CREAM,EDGE,23)
	box(30,456,1220,57,NAVY,PALE,19)
	var titles := {"offer":"Village Post","read":"Read the address","route":"Choose a route","wake":"Resting Bloom",
		"lights":"Light the path","wrong":"Try another mailbox","deliver":"Post the letter","reply":"A reply has arrived","archive":"A saved reply",
		"stamps":"Your stamp book","walking":"Follow the route"}
	label(titles[screen],180,461,659,47,30,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT)
	control("Village",941,464,136,39,village.close_weather,NAVY,19,"PostClose")
	control("Map",1088,464,139,39,app.go.bind("map"),NAVY,19,"PostMap")
	pic(FLICK,49,540,119,111)
	label("Flick",45,648,128,40,21,PINE)
	match screen:
		"offer": offer()
		"read": reading()
		"route": routes()
		"wake": wake()
		"lights": lights()
		"wrong": wrong()
		"deliver": deliver()
		"reply","archive": reply()
		"stamps": stamps()
		"walking": label(POST.guide(d.post),203,529,990,117,29,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	if not pending.is_empty():
		for child in get_children():
			if child is Button and child.name not in ["PostClose","PostMap"]:
				child.disabled = true
		box(192,703,1026,61,Color("#f0dbb0"),EDGE,14)
		label("The last action could not be saved.",208,711,752,45,21,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
		control("Retry save",1010,712,193,45,retry,GOLD,20,"RetryPost")
		focus = "RetryPost"
	if focus.is_empty():
		focus = {"offer":"TakeLetter","read":"ListenPost","route":"Route_spark","wake":"WakeFireflies",
			"lights":"AddLight","deliver":"PostLetter","reply":"ReturnToPost","stamps":"StampBack"}.get(screen,"PostClose")
	var button: Button = get_node_or_null(focus)
	if button == null or button.disabled:
		button = get_node("PostClose")
	button.grab_focus()

func control(text: String,x,y,w,h,callback: Callable,tint: Color,px: int,id: String) -> Button:
	var stamp := serial
	var b := btn(text,x,y,w,h,func():
		if stamp == serial and is_inside_tree():
			callback.call()
	,tint,px)
	b.name = id
	return b

func offer():
	pic(ENVELOPE,1036,524,143,117)
	label("A letter for a sleepy mailbox",201,523,772,52,33,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label("Help me read the address, light a path and carry the night mail home.",203,574,777,73,25,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var accept := control("Take the letter",203,666,269,60,action.bind(POST.accept.bind(d),"read","ListenPost"),GOLD,25,"TakeLetter")
	accept.disabled = letter.get("turn",-1) >= POST.MAX_TURN
	control("Stamp book",492,666,238,60,switch_to.bind("stamps"),NAVY,24,"StampBook")
	if letter.get("receipt","") != "":
		control("Last reply",750,666,226,60,switch_to.bind("reply"),TEAL,23,"LastReply")

func reading():
	var task := POST.clue(letter.reading.id)
	label(task.text,201,517,1007,68,25,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var id: String = letter.reading.order[i]
		var h := POST.home(id)
		var excluded: bool = id in letter.misses
		var x := 202+i*333
		var choice := control("",x,589,316,108,choose_home.bind(id),TEAL,24,"Address_"+id)
		choice.disabled = excluded
		choice.accessibility_name = h.label
		picture(h.location,x+16,604,86,77).modulate.a = 0.53 if excluded else 1.0
		var text: String = h.label
		if letter.reading.aid or letter.read_hint:
			text = text[0]+"  ·  "+text
		label(text,x+104,604,201,77,24,INK if excluded else CREAM,false,HORIZONTAL_ALIGNMENT_LEFT)
	footer(task.text,task.hint if letter.read_hint or not letter.misses.is_empty() else "Match the address with a picture and its name.")

func choose_home(id: String):
	var desired := "route" if id == letter.destination else "read"
	action(POST.choose_home.bind(id),desired,"Route_spark" if desired == "route" else "HintPost")

func routes():
	label("Both routes can reach the address on your letter.",199,518,1000,62,25,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 2:
		var r: Dictionary = POST.CONTENT.data.routes[i]
		var x := 201+i*505
		control("",x,587,478,144,action.bind(POST.choose_route.bind(r.id),"close",""),TEAL,24,"Route_"+r.id).accessibility_name = r.label
		pic(LIGHT if r.arrival == "walk" else BLOOM,x+15,618,90,83)
		label(r.label,x+112,597,347,48,27,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT)
		label(r.description,x+112,646,347,73,21,CREAM,true,HORIZONTAL_ALIGNMENT_LEFT)

func wake():
	pic(BLOOM,1006,532,169,151)
	label("Fireflies are resting in the flower.",203,530,775,58,29,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label("%s can wake them when you’re ready." % model.FRIENDS[d.hero],203,592,775,54,25,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	control("Wake fireflies",203,658,290,61,action.bind(POST.reach.bind(spot,"wake"),"lights","AddLight"),GOLD,24,"WakeFireflies")

func lights():
	var t: Dictionary = letter.math
	var quantity: int = t.target-t.fixed
	var words := POST.math_line(t)
	label(words,200,519,1005,52,27,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	box(202,578,533,122,Color("#e2eedf"),PINE,14)
	for i in t.fixed+t.cap:
		var fixed: bool = i < t.fixed
		var filled: bool = i < t.fixed+letter.moved
		var x: int = 215+(i%10)*50
		var y := 584+floori(i/10.0)*52
		box(x,y,40,39,Color("#b8dce9") if fixed else (GOLD if filled else Color("#f5f7ea")),PINE,6 if fixed else 19)
		if filled:
			label("✦",x,y,40,39,23,PINE)
	pic(LEAF,749,580,97,65)
	for i in t.cap-letter.moved:
		icon("star",764+(i%7)*9,603+floori(i/7.0)*10,9)
	label("%d resting" % (t.cap-letter.moved),744,645,108,36,19,PINE)
	control("Add 1",863,581,163,51,action.bind(POST.move_light.bind(1),"lights","AddLight" if letter.moved+1 < t.cap else "CheckLights"),TEAL,22,"AddLight").disabled = letter.moved == t.cap
	control("Return 1",1039,581,163,51,action.bind(POST.move_light.bind(-1),"lights","ReturnLight" if letter.moved > 1 else "AddLight"),NAVY,22,"ReturnLight").disabled = letter.moved == 0
	control("Check lights",863,641,339,51,check_lights,GOLD,23,"CheckLights")
	var guidance := "%d fixed · %d added. %s" % [t.fixed,letter.moved,POST.route(letter.route).reaction]
	if letter.math_hint:
		guidance = "Start at %d fixed and count on to %d." % [t.fixed,t.target] if t.fixed else "Move one at a time and count to %d." % t.target
	if letter.moved == letter.checked:
		guidance = "Return %d, then check again." % (letter.moved-quantity) if letter.moved > quantity else "Add %d more, then check again." % (quantity-letter.moved)
	footer(words, guidance)

func check_lights():
	if letter.moved+letter.math.fixed == letter.math.target:
		action(POST.check_lights,"close","")
	else:
		action(POST.check_lights,"lights","CheckLights")

func wrong():
	var right := POST.home(letter.destination)
	var missed := POST.home(spot)
	picture(right.location,1001,523,159,129)
	label("This is the %s mailbox." % missed.label,201,528,751,54,29,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(POST.clue(letter.reading.id).hint+" Your lights are ready for the right box.",202,585,777,86,24,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	control("Keep carrying",203,680,276,56,village.close_weather,GOLD,23,"KeepCarrying")

func deliver():
	var h := POST.home(letter.destination)
	picture(h.location,1004,522,167,142)
	label("The %s mailbox is ready." % h.label,201,529,785,61,32,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label("Your fireflies lit the path. You can put the letter in now.",203,592,778,54,24,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	control("Post the letter",203,665,316,60,action.bind(POST.deliver.bind(spot),"reply","ReturnToPost"),GOLD,26,"PostLetter")

func reply():
	var h := POST.home(spot if screen == "archive" else letter.destination)
	picture(h.location,990,520,174,119)
	pic(FLAG,1085,521,60,70)
	label(h.label+" stamp",983,636,187,36,20,PINE)
	label("From "+h.recipient,200,520,773,54,32,PINE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(h.reply,203,576,761,72,27,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	if screen == "archive":
		control("Back to village",203,672,258,55,village.close_weather,NAVY,23,"ArchiveBack")
	else:
		control("Return to post",203,672,258,55,go_home,GOLD,23,"ReturnToPost")
	control("Stamp book",480,672,223,55,switch_to.bind("stamps"),TEAL,22,"StampBook")
	control("Listen",724,672,142,55,listen.bind(h.reply),NAVY,22,"ListenPost")
	if not note.is_empty():
		label(note,873,678,321,64,18,PINE,true)

func go_home():
	if letter.step == "home":
		switch_to("offer")
	else:
		action(POST.return_home,"home","")

func stamps():
	for i in POST.CONTENT.data.destinations.size():
		var h: Dictionary = POST.CONTENT.data.destinations[i]
		var x := 201+i*331
		var earned: bool = h.stamp in d.post.stamps
		box(x,530,310,147,Color("#e1eddb") if earned else Color("#ece8d8"),PINE,16)
		picture(h.location,x+103,532,105,100).modulate.a = 1 if earned else 0.34
		label(h.label+" stamp" if earned else h.label+" · still waiting",x+8,633,294,33,20,PINE)
	var back_action: Callable = village.close_weather if album_back.is_empty() else switch_to.bind(album_back)
	control("Back",203,696,192,50,back_action,NAVY,21,"StampBack")
	label("%d of 3 stamps collected" % d.post.stamps.size(),425,693,733,54,22,PINE)

func picture(id: String,x,y,w,h) -> TextureRect:
	return pic(load(POST.location(id).art),x,y,w,h)

func footer(words: String, guidance: String):
	control("Listen",202,715,132,42,listen.bind(words),NAVY,20,"ListenPost")
	control("Hint",345,715,123,42,action.bind(POST.hint,screen,"HintPost"),GOLD,20,"HintPost")
	label(guidance if note.is_empty() else note,490,705,716,58,19,PINE,true,HORIZONTAL_ALIGNMENT_LEFT)

func listen(words: String):
	if not app.speak(words.replace("+"," plus ").replace("?"," blank ").replace("="," equals ")):
		note = "No English voice is available. The clue is shown here."
		draw_sheet("ListenPost")

func action(change: Callable, destination: String, focus: String):
	var candidate: Dictionary = d.post.duplicate(true)
	if change.call(candidate):
		write(candidate,destination,focus)

func write(candidate: Dictionary, destination: String, focus: String):
	pending = candidate
	after = destination
	after_focus = focus
	retry()

func retry():
	if not app.save_fields({"post":pending}):
		draw_sheet()
		return
	var previous: String = letter.get("step","")
	pending = {}
	village.refresh_mail()
	if previous != "reply" and d.post.letter.step == "reply":
		app.chime(3)
	if after == "close":
		village.close_weather()
		village.get_node("MailGo").grab_focus()
	elif after == "home":
		village.close_weather()
		village.position_mail_party("post")
		village.open_post("offer","post")
	else:
		switch_to(after,after_focus)

func switch_to(view: String, focus := ""):
	app.stop_speech()
	if view == "stamps":
		album_back = screen
	screen = view
	note = ""
	draw_sheet(focus)
