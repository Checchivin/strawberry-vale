extends RefCounted

const MARSH = preload("res://core/moonbridge.gd")
const POST = preload("res://core/delivery.gd")
const RAIN = preload("res://core/rain_bell.gd")

static func entries(d: Dictionary) -> Array:
	var v: Dictionary = d.village
	var lamp := "Light at the %s. " % v.lamp.capitalize() if v.lamp != "" else ""
	var lantern: Array = {
		"sign":["Clover has a lantern clue.","Read the sign","sign"],
		"basket":["The lantern jar is hidden.","Read the clue","sign"],
		"seeds":["%d %s added to the jar." % [v.seeds,"seed" if v.seeds == 1 else "seeds"],"Finish filling the jar","near_seeds"],
		"hang":["The jar is ready to shine.","Choose a lamp post","cottage"],
		"lit":["Your lantern is shining.","Visit the lantern",v.lamp]
	}[v.stage]
	if v.stage == "seeds" and v.seeds+v.math.fixed == v.math.target:
		lantern = ["The jar has enough seeds.","Check the jar","jar"]
	var r: Dictionary = d.rain
	var weather: Array = {
		"new":["Rumblebud needs help.","Visit the Rain Bell"],
		"find":["A helper is looking for the clapper.","Find the clapper"],
		"spell":["The clapper is back.","Read the spell"],
		"drops":["The bell needs drops.","Ring the bell"],
		"calm":["The little pool is full.","Visit the Rain Bell"]
	}[r.encounter.get("stage","new")]
	if RAIN.restored(r) and r.encounter.get("stage") != "calm":
		weather[0] = "The pool stays full during this replay. "+weather[0]
	var pairs := RAIN.pairs(r)
	var bench := "A reed and a bead make one keepsake."
	var bench_action := ""
	if r.built.size() == 2:
		bench = "The Rain Chime and Lily Raft are built."
	elif pairs > 0:
		bench = "%d material %s ready." % [pairs,"pair is" if pairs == 1 else "pairs are"]
		bench_action = "Build a keepsake"
	elif r.built.size() == 1:
		bench = "%s is built. The bell can earn another pair." % RAIN.RECIPES[r.built[0]]
	var post: Dictionary = d.post
	var mail: Array = {
		"offer":["Flick has a letter waiting.","Take the letter"],
		"read":["A letter is waiting for its address.","Read the delivery clue"],
		"route":["The address is ready.","Choose a route"],
		"travel":["The letter is on its way.","Follow the route"],
		"lights":["The path needs fireflies.","Light the path"],
		"deliver":["The path is lit.","Find the mailbox"],
		"reply":["%s sent a reply." % POST.home(post.letter.get("destination","")).get("recipient","A neighbor"),"See the reply"],
		"home":["The post has another letter.","Visit the post"]
	}[post.letter.get("step","offer")]
	return [
		["Lantern",lamp+lantern[0],lantern[1],lantern[2],"lantern"],
		["Rain Bell",weather[0],weather[1],"rain_bell","rain"],
		["Workbench",bench,bench_action,"bench","bench"],
		["Firefly Post",mail[0],mail[1],POST.location(POST.next_place(post)).marker,"mail"]
	]

static func map_cue(d: Dictionary) -> String:
	match d.post.letter.get("step","offer"):
		"read","route","travel","lights","deliver": return "Letter in hand"
		"reply": return "Reply waiting"
	if RAIN.pairs(d.rain) > 0:
		return "Keepsake ready"
	if d.rain.encounter.get("stage","calm") != "calm":
		return "Rain Bell paused"
	return "Post is open"


static func marsh_entry(d: Dictionary) -> Array:
	var m: Dictionary = d.marsh
	var status := ""
	var action := ""
	var target := MARSH.destination(m)
	match MARSH.stage(m):
		"arrival":
			status = "Nori and three sleepy frogs are waiting across the water."
			action = "Visit the marsh"
		"score":
			status = "Your reed score is ready to play."
			action = "Finish the score"
		"build":
			status = "The reeds lifted the planks. Your pieces are saved."
			action = "Finish the bridge"
		"island","celebrate":
			if m.practice.get("step","island") != "island":
				status = "Your miniature bridge is paused. The Moonbridge is open."
				action = "Resume practice"
			elif m.concert == "":
				status = "The Moonbridge is open. Choose a leader for the frogs."
				action = "Meet the frogs"
			else:
				status = MARSH.NAMES[m.concert]+" leads the frogs by the moonlit water."
				action = "Hear the frogs"
	return ["Moonbridge",status,action,target,"marsh"]

static func marsh_cue(d: Dictionary) -> String:
	var m: Dictionary = d.marsh
	if m.practice.get("step","island") != "island":
		return "Resume practice"
	match MARSH.stage(m):
		"arrival": return "Visit"
		"score": return "Play the reeds"
		"build": return "Finish bridge"
		"island": return "Meet the frogs"
	return "Hear the frogs"
