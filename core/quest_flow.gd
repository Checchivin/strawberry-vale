extends RefCounted

const MARSH_GROUND = preload("res://core/marsh_ground.gd")
const DELIVERY_ACTIONS = ["choose_home","choose_route","travel","check_lights","post_letter","return","inspect","touch"]
const MARSH_ACTIONS = ["finish_score","repair_span","perform"]
const FIXTURE_ACTIONS = ["inspect","touch"]
const REVIEW = ["pending adult review","reviewed"]

static func rows(items: Array) -> Dictionary:
	var index := {}
	for item in items:
		index[item.id] = item
	return index

static func number(value, low: int, high: int) -> bool:
	return (value is int or value is float) and value >= low and value <= high and value == int(value)

static func unique(items: Array) -> bool:
	var seen := {}
	for item in items:
		if item in seen:
			return false
		seen[item] = true
	return true

static func advance(definition: Dictionary, progress: Dictionary, awards: Array, action: String) -> bool:
	if action not in actions(definition):
		return false
	var step: Dictionary = rows(definition.steps).get(progress.step,{})
	for link in step.get("links",[]):
		if link.action != action or not link.requires.all(func(id): return id in progress.visited):
			continue
		var reward: String = link.get("grant",{}).get("reward","")
		if reward == "destination":
			reward = rows(definition.destinations).get(progress.get("destination"),{}).get("stamp","")
			if reward.is_empty():
				return false
		if reward != "" and reward not in awards:
			awards.append(reward)
		progress.visited.append(progress.step)
		progress.step = link.to
		return true
	return false

static func validate(q, file: String, reachable: Dictionary, allow_fixture := false) -> Array[String]:
	var errors: Array[String] = []
	if not q is Dictionary or not q.get("id") is String or not q.id.is_valid_identifier() or not number(q.get("version"),1,1):
		return ["%s [quest] invalid ID or definition version" % file]
	var report := func(id, message): errors.append("%s [%s] %s" % [file,str(id),message])
	var kind = q.get("kind","delivery" if q.id == "firefly_post" else "")
	if (q.id == "firefly_post" and kind != "delivery") or (q.id == "moonbridge" and kind != "marsh"):
		report.call(q.id,"wrong kind for production quest")
		return errors
	var fixture: bool = kind == "fixture" and q.id == "bench_note" and allow_fixture
	if kind not in ["delivery","marsh"] and not fixture:
		report.call(q.id,"unknown kind or unapproved fixture")
		return errors
	var keys := ["locations","rewards","steps"]
	keys += ["scores","layouts"] if kind == "marsh" else ["routes","destinations","counts","clues"]
	var groups := index_groups(q,keys,report)
	if not errors.is_empty():
		return errors
	for id in groups.locations:
		var place: Dictionary = groups.locations[id]
		if not asset(place.get("art")):
			report.call(id,"unknown illustrated location asset")
	for id in groups.rewards:
		var reward: Dictionary = groups.rewards[id]
		if not text(reward.get("label")) or not asset(reward.get("art")):
			report.call(id,"unknown illustrated reward asset or label")
	if kind == "marsh":
		validate_marsh(q,groups,MARSH_GROUND.access(),report)
	else:
		for id in groups.locations:
			var place: Dictionary = groups.locations[id]
			if not text(place.get("label")) or not reachable.get(place.get("marker"),false):
				report.call(id,"location has no reachable scene marker")
		validate_delivery(q,groups,fixture,report)
	validate_graph(q,groups,kind,report)
	return errors

static func actions(q: Dictionary) -> Array:
	match q.get("kind","delivery" if q.id == "firefly_post" else ""):
		"delivery": return DELIVERY_ACTIONS
		"marsh": return MARSH_ACTIONS
		"fixture": return FIXTURE_ACTIONS
	return []

static func index_groups(q: Dictionary, keys: Array, report: Callable) -> Dictionary:
	var groups := {}
	for key in keys:
		var entries = q.get(key)
		if not entries is Array:
			report.call(q.id,"missing "+key)
			return {}
		var ids := {}
		for item in entries:
			if not item is Dictionary or not item.get("id") is String or not item.id.is_valid_identifier():
				report.call(q.id,"invalid ID in "+key)
			elif ids.has(item.id):
				report.call(item.id,"duplicate ID in "+key)
			else:
				ids[item.id] = item
		groups[key] = ids
	return groups

static func validate_delivery(q: Dictionary, groups: Dictionary, fixture: bool, report: Callable):
	var stamps := []
	for id in groups.destinations:
		var home: Dictionary = groups.destinations[id]
		if not groups.locations.has(home.get("location")) or not groups.rewards.has(home.get("stamp")):
			report.call(id,"unknown destination location or reward")
		if not text(home.get("label")) or not text(home.get("recipient")) or not text(home.get("reply")):
			report.call(id,"destination needs a label, recipient and reply")
		stamps.append(home.get("stamp"))
	if not unique(stamps):
		report.call(q.id,"destinations share a reward")
	for id in groups.routes:
		var route: Dictionary = groups.routes[id]
		if not text(route.get("label")) or not text(route.get("description")) or not text(route.get("reaction")):
			report.call(id,"route needs a label, description and reaction")
		if route.get("arrival") not in ["walk","wake"] or not route.get("markers") is Array or route.markers.is_empty():
			report.call(id,"unknown route interaction or no route markers")
		elif not unique(route.markers) or not route.markers.all(func(marker): return groups.locations.has(marker)):
			report.call(id,"route links to duplicate or unknown locations")
	var clue_counts := {}
	for id in groups.clues:
		var clue: Dictionary = groups.clues[id]
		if not number(clue.get("band"),0,2) or not text(clue.get("text")) or not text(clue.get("hint")):
			report.call(id,"invalid clue band or text")
			continue
		if clue.get("review") not in REVIEW:
			report.call(id,"unknown editorial status")
		if not clue.get("options") is Array or clue.options.size() != 3 or not unique(clue.options):
			report.call(id,"duplicate or missing options")
			continue
		if clue.get("answer") not in clue.options or not clue.options.all(func(option): return groups.destinations.has(option)):
			report.call(id,"invalid answer key or unknown option")
			continue
		var band := int(clue.band)
		if clue.get("skill") != ["initial","sentence","story"][band]:
			report.call(id,"invalid clue skill")
		if band == 0:
			var initial: String = groups.destinations[clue.answer].get("label","")[0].to_upper() if text(groups.destinations[clue.answer].get("label")) else ""
			var matching: Array = clue.options.filter(func(option):
				var label = groups.destinations[option].get("label")
				return text(label) and label[0].to_upper() == initial)
			if clue.get("initial") != initial or initial not in clue.text.split(" ") and initial+"." not in clue.text.split(" ") or matching.size() != 1:
				report.call(id,"printed initial has no unique answer")
		var key := "%s:%d" % [clue.answer,band]
		clue_counts[key] = clue_counts.get(key,0)+1
	var bands := []
	for id in groups.counts:
		var count: Dictionary = groups.counts[id]
		if not number(count.get("band"),0,2):
			report.call(id,"invalid numeric band")
			continue
		var band := int(count.band)
		var limit: int = [5,10,20][band]
		if not number(count.get("min"),[1,3,11][band],limit) or not number(count.get("max"),int(count.min),limit) or not number(count.get("capacity"),int(count.max)+1,limit+int(band < 2)):
			report.call(id,"impossible counts or no spare firefly")
		elif count.get("skill") != ["count","add","missing_addend"][band]:
			report.call(id,"unknown numeric skill")
		bands.append(band)
	if not fixture:
		if groups.destinations.size() != 3 or groups.routes.size() != 2 or bands.size() != 3 or not unique(bands):
			report.call(q.id,"delivery needs three destinations and bands, and two routes")
		for id in groups.destinations:
			for band in 3:
				if clue_counts.get("%s:%d" % [id,band],0) < 2:
					report.call(id,"needs two clues in band %d" % band)

static func validate_graph(q: Dictionary, groups: Dictionary, kind: String, report: Callable):
	var places: Array = groups.locations.keys()
	if kind in ["delivery","fixture"]:
		places.append_array(["route","destination"])
	var valid_actions := actions(q)
	var invalid := false
	var steps: Dictionary = groups.steps
	if q.get("start") not in steps or q.get("exit") not in steps:
		report.call(q.id,"dangling start or exit")
		return
	for id in steps:
		var step: Dictionary = steps[id]
		if not text(step.get("goal")) or step.get("place") not in places:
			report.call(id,"unknown step location or empty goal")
		if not step.get("links") is Array:
			invalid = true
			report.call(id,"missing links")
			continue
		if (id == q.exit) != step.links.is_empty():
			report.call(id,"path has no exit or leaves its terminal step")
		var actions := []
		for link in step.links:
			if not link is Dictionary or link.get("action") not in valid_actions or link.get("action") in actions:
				invalid = true
				report.call(id,"unknown or duplicate interaction")
				continue
			actions.append(link.action)
			if link.get("to") not in steps or not link.get("requires") is Array or not link.requires.all(func(pre): return steps.has(pre)):
				invalid = true
				report.call(id,"dangling step link or prerequisite")
			if link.has("grant"):
				var grant = link.grant
				if not grant is Dictionary or grant.get("once") != true or (grant.get("reward") not in groups.rewards and (grant.get("reward") != "destination" or link.action != "post_letter")):
					invalid = true
					report.call(id,"repeatable one-time grant or unknown reward")
	if invalid:
		return
	var seen := {}
	trace(q.start,q.exit,steps,[],[],seen,report)
	for id in steps:
		if not seen.has(id):
			report.call(id,"unreachable step")

static func trace(id: String, exit_id: String, steps: Dictionary, path: Array, grants: Array, seen: Dictionary, report: Callable):
	if id in path:
		report.call(id,"cycle has no guaranteed exit")
		return
	seen[id] = true
	if id == exit_id:
		return
	for link in steps[id].links:
		if not link.requires.all(func(pre): return pre in path):
			report.call(id,"path cannot satisfy prerequisites")
			continue
		var reward: String = link.get("grant",{}).get("reward","")
		if reward != "" and reward in grants:
			report.call(id,"one-time grant repeated on this path")
		else:
			trace(link.to,exit_id,steps,path+[id],grants+[reward],seen,report)

static func text(value) -> bool:
	return value is String and not value.strip_edges().is_empty()

static func asset(path) -> bool:
	return path is String and path.begins_with("res://assets/") and path.ends_with(".svg") and ResourceLoader.exists(path,"Texture2D")

static func validate_marsh(q: Dictionary, groups: Dictionary, access: Dictionary, report: Callable):
	var near: Array = MARSH_GROUND.NEAR
	var island: Array = MARSH_GROUND.ISLAND
	if q.get("region") != "glowreed_marsh":
		report.call(q.id,"unknown marsh region")
	for id in near+island:
		var place: Dictionary = groups.locations.get(id,{})
		var far: bool = id in island
		var reach: Dictionary = access.get(id,{})
		if place.get("bank") != ("island" if far else "near") or place.get("marker") != id or not text(place.get("label")):
			report.call(id,"missing or invalid marsh location")
		if reach.get("broken") != (not far) or reach.get("open") != true or reach.get("return") != true:
			report.call(id,"wrong scene reachability before or after bridge repair")
	if groups.locations.size() != near.size()+island.size():
		report.call(q.id,"unexpected marsh locations")
	if groups.rewards.keys() != ["moonbridge_memento"]:
		report.call(q.id,"expected one Moonbridge memento")
	var stages := ["score","build","island","celebrate"]
	var stages_actions := ["finish_score","repair_span","perform"]
	if groups.steps.size() != stages.size() or q.get("start") != stages[0] or q.get("exit") != stages[-1]:
		report.call(q.id,"wrong marsh start, exit or stage count")
	for i in stages.size():
		var id: String = stages[i]
		var step: Dictionary = groups.steps.get(id,{})
		var expected := []
		if i < stages_actions.size():
			var link := {"action":stages_actions[i],"to":stages[i+1],"requires":stages.slice(0,i)}
			if i == 2:
				link.grant = {"reward":"moonbridge_memento","once":true}
			expected.append(link)
		if step.get("place") != ("workshop" if i < 2 else "concert") or step.get("links") != expected:
			report.call(id,"wrong marsh stage links, prerequisites or grant")
	var instruments := ["bell","drum","shell"]
	for band in 3:
		var scores := []
		var layouts := []
		for row in groups.scores.values():
			var id: String = row.id
			if not number(row.get("band"),0,2):
				if band == 0:
					report.call(id,"invalid reading band")
				continue
			if row.band != band:
				continue
			var notes = row.get("notes")
			var hints = row.get("hints")
			if row.get("review") not in REVIEW or not text(row.get("text")):
				report.call(id,"missing score text or unknown editorial status")
			if not notes is Array or notes.size() != [2,3,3][band] or not notes.all(func(note): return note in instruments) or not hints is Array or hints.size() != notes.size() or not hints.all(func(hint): return text(hint)):
				report.call(id,"invalid score tokens or hints")
			elif notes in scores:
				report.call(id,"duplicate score sequence in band")
			else:
				scores.append(notes)
		for row in groups.layouts.values():
			var id: String = row.id
			if not number(row.get("band"),0,2):
				if band == 0:
					report.call(id,"invalid math band")
				continue
			if row.band != band:
				continue
			if row.get("review") not in REVIEW:
				report.call(id,"unknown editorial status")
			var limit: int = [5,10,20][band]
			var stock = row.get("stock")
			if not number(row.get("total"),[2,4,11][band],limit) or not number(row.get("fixed"),1 if band == 2 else 0,int(row.total)-1 if band == 2 else 0):
				report.call(id,"out-of-band total or invalid fixed span")
				continue
			if not stock is Array or stock.size() < 2 or stock.size() > 8 or not stock.all(func(piece): return number(piece,1,1 if band == 0 else limit)):
				report.call(id,"invalid plank stock")
				continue
			var sorted: Array = stock.duplicate()
			sorted.sort()
			var signature := [row.total,row.fixed,sorted]
			if signature in layouts:
				report.call(id,"duplicate plank layout in band")
			layouts.append(signature)
			var missing: int = int(row.total-row.fixed)
			var fits := combinations(stock,missing)
			if fits.size() < (1 if band == 0 else 2) or (band == 0 and stock.size() <= missing):
				report.call(id,"unsolvable layout or insufficient distinct fits or spares")
		if scores.size() < 3 or layouts.size() < 3:
			report.call(q.id,"band %d needs three distinct scores and layouts" % band)

# Each bit represents a specific plank. Sorting lengths merges equivalent fits.
static func combinations(stock: Array, missing: int) -> Dictionary:
	var fits := {}
	for mask in range(1,1 << stock.size()):
		var sum := 0
		var pieces := []
		for i in stock.size():
			if mask & (1 << i):
				sum += int(stock[i])
				pieces.append(int(stock[i]))
		if sum == missing:
			pieces.sort()
			fits[pieces] = true
	return fits
