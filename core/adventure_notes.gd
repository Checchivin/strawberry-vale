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
		return "Storm paused"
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

const Catalogue = preload("res://core/catalogue.gd")
const PICNIC = preload("res://core/picnic.gd")
const FRIENDS = ["Pip","Clover","Ripple","Button","Luna","Sunny"]

static func bookmark(id: String,title: String,detail: String,action: String,destination: String,target := "") -> Dictionary:
	return {"id":id,"title":title,"detail":detail,"action":action,"destination":destination,"target":target}

# Stable order follows the map and journal. This projection never opens or changes a round.
static func paused(d: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var r: Dictionary = d.run
	if not r.is_empty():
		var detail: String = "%d of 4 lights found." % r.step
		if r.step == 4:
			var left: int = 3-r.caught.size()
			detail = "%d %s left in the meadow." % [left,"star" if left == 1 else "stars"]
		list.append(bookmark("rescue","Rescue "+FRIENDS[r.id],detail,"Resume rescue","rescue"))
	var practice: Dictionary = d.learning.practice
	if practice.has("task"):
		var skill: String = Catalogue.SKILLS[practice.skill][0]
		list.append(bookmark("practice","Practice with Pip","%s · Activity %d of 3" % [skill,practice.step+1],"Resume practice","practice"))
	var village := entries(d)
	if d.village.stage not in ["sign","lit"] or (d.village.stage == "sign" and d.village.turn > 0):
		list.append(from_region(village[0],"village"))
	if d.rain.encounter.get("stage","new") in ["find","spell","drops"]:
		list.append(from_region(village[1],"village"))
	if d.post.letter.get("step","offer") not in ["offer","home"]:
		list.append(from_region(village[3],"village"))
	var m: Dictionary = d.marsh
	if MARSH.stage(m) in ["score","build","island"] or m.practice.get("step","island") != "island":
		var entry := from_region(marsh_entry(d),"marsh")
		if m.practice.get("step","island") != "island":
			entry.title = "Miniature Moonbridge"
			entry.detail = "Your reed score is paused." if m.practice.step == "score" else "Your miniature planks are waiting."
		list.append(entry)
	if not d.picnic.active.is_empty():
		var action := {"cloth":"Read place card","share":"Finish the table","scene":"Choose the scene"}
		list.append(bookmark("picnic","Starlight Picnic",action[d.picnic.active.step]+" at the blanket.",
			"Continue picnic","garden",PICNIC.landmark(d.picnic)))
	return list

static func from_region(row: Array, destination: String) -> Dictionary:
	return bookmark(row[4],row[0],row[1],row[2],destination,row[3])

static func suggestions() -> Array[Dictionary]:
	return [
		bookmark("rescue","Rescues","Meet friends along the painted path.","Find a rescue","map","PlayEntry"),
		bookmark("picnic","My garden","Visit the garden and Pip’s blanket.","Visit garden","garden"),
		bookmark("lantern","Pebblebrook","Visit the lantern, workbench and village post.","Visit Pebblebrook","village")
	]
