extends RefCounted

const ACTIONS = ["choose_home","choose_route","travel","check_lights","post_letter","return","inspect","touch"]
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
	if action not in ACTIONS:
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

static func validate(q, file: String, reachable: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not q is Dictionary or not q.get("id") is String or not q.id.is_valid_identifier() or not number(q.get("version"),1,1):
		return ["%s [quest] invalid ID or definition version" % file]
	var report := func(id, message): errors.append("%s [%s] %s" % [file,str(id),message])
	var groups := {}
	for key in ["locations","routes","destinations","rewards","counts","clues","steps"]:
		var entries = q.get(key)
		if not entries is Array:
			report.call(q.id,"missing "+key)
			return errors
		var ids := {}
		for item in entries:
			if not item is Dictionary or not item.get("id") is String or not item.id.is_valid_identifier():
				report.call(q.id,"invalid ID in "+key)
			elif ids.has(item.id):
				report.call(item.id,"duplicate ID in "+key)
			else:
				ids[item.id] = item
		groups[key] = ids
	if not errors.is_empty():
		return errors
	for id in groups.locations:
		var place: Dictionary = groups.locations[id]
		if not text(place.get("label")) or not reachable.get(place.get("marker"),false):
			report.call(id,"location has no reachable scene marker")
		if not asset(place.get("art")):
			report.call(id,"unknown illustrated location asset")
	for id in groups.rewards:
		var reward: Dictionary = groups.rewards[id]
		if not text(reward.get("label")) or not asset(reward.get("art")):
			report.call(id,"unknown illustrated reward asset or label")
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
	if q.id == "firefly_post" or q.get("kind") != "fixture":
		if groups.destinations.size() != 3 or groups.routes.size() != 2 or bands.size() != 3 or not unique(bands):
			report.call(q.id,"delivery needs three destinations and bands, and two routes")
		for id in groups.destinations:
			for band in 3:
				if clue_counts.get("%s:%d" % [id,band],0) < 2:
					report.call(id,"needs two clues in band %d" % band)
	var steps: Dictionary = groups.steps
	if q.get("start") not in steps or q.get("exit") not in steps:
		report.call(q.id,"dangling start or exit")
		return errors
	for id in steps:
		var step: Dictionary = steps[id]
		if not text(step.get("goal")) or (step.get("place") not in ["route","destination"] and step.get("place") not in groups.locations):
			report.call(id,"unknown step location or empty goal")
		if not step.get("links") is Array:
			report.call(id,"missing links")
			continue
		if (id == q.exit) != step.links.is_empty():
			report.call(id,"path has no exit or leaves its terminal step")
		var actions := []
		for link in step.links:
			if not link is Dictionary or link.get("action") not in ACTIONS or link.get("action") in actions:
				report.call(id,"unknown or duplicate interaction")
				continue
			actions.append(link.action)
			if link.get("to") not in steps or not link.get("requires") is Array or not link.requires.all(func(pre): return steps.has(pre)):
				report.call(id,"dangling step link or prerequisite")
			if link.has("grant"):
				var grant = link.grant
				if not grant is Dictionary or grant.get("once") != true or (grant.get("reward") not in groups.rewards and (grant.get("reward") != "destination" or link.action != "post_letter")):
					report.call(id,"repeatable one-time grant or unknown reward")
	if not errors.is_empty():
		return errors
	var seen := {}
	trace(q.start,q.exit,steps,[],[],seen,report)
	for id in steps:
		if not seen.has(id):
			report.call(id,"unreachable step")
	return errors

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
