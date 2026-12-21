extends SceneTree

const PICNIC = preload("res://core/picnic.gd")
const FLOW = preload("res://core/quest_flow.gd")
const POST = preload("res://core/delivery.gd")
const RAIN = preload("res://core/rain_bell.gd")
const GROUND = preload("res://core/walk_ground.gd")
const SCENE = preload("res://ui/pebblebrook.tscn")
const EXAMPLE = preload("res://tests/fixtures/post_quest_example.json")
const FILE = "res://content/firefly_post.json"

var checks := 0
var failures := 0

func _initialize():
	call_deferred("run")

func check(passed: bool, reason: String):
	checks += 1
	if not passed:
		failures += 1
		printerr("FAIL: ",reason)

func graph() -> Dictionary:
	var world := SCENE.instantiate()
	var areas: Array[Rect2] = []
	var corners: Array[Vector2] = []
	var points := {}
	for region in world.get_node("Obstacles/Walkable").get_children():
		areas.append(region.get_rect())
	for marker in world.get_node("Obstacles/Waypoints").get_children():
		corners.append(marker.position)
	for marker in world.get_node("InteractionPoints").get_children():
		var approach: Marker2D = marker.get_node_or_null("Approach")
		if approach != null:
			points[String(marker.name)] = marker.position+approach.position
	var origin: Vector2 = world.get_node("Actors/Leader").position
	world.free()
	return {"areas":areas,"corners":corners,"points":points,"origin":origin}

func reachable(g: Dictionary) -> Dictionary:
	var flags := {}
	for id in g.points:
		flags[id] = not GROUND.path(g.areas,g.corners,g.origin,g.points[id]).is_empty()
	return flags

func test_routes(g: Dictionary):
	var quest: Dictionary = POST.CONTENT.data
	var origin: Vector2 = g.points.mail_post
	for route in quest.routes:
		var from := origin
		for id in route.markers:
			var point: Vector2 = g.points[POST.location(id).marker]
			check(not GROUND.path(g.areas,g.corners,from,point).is_empty(),route.id+" can reach "+id)
			from = point
		for home in quest.destinations:
			var point: Vector2 = g.points[POST.location(home.location).marker]
			check(not GROUND.path(g.areas,g.corners,from,point).is_empty() and not GROUND.path(g.areas,g.corners,point,origin).is_empty(),
				route.id+" links both ways to "+home.id)

func deliberate_broken(flags: Dictionary):
	var source: Dictionary = POST.CONTENT.data
	for fault in ["duplicate","dangling","unknown_action","unknown_asset","inaccessible","unreachable","no_exit","cycle","counts","options","answer","initial","grant","repeat_grant","review","prerequisite"]:
		var bad: Dictionary = source.duplicate(true)
		var key := ""
		match fault:
			"duplicate":
				bad.clues.append(bad.clues[0])
				key = "duplicate ID"
			"dangling":
				bad.steps[0].links[0].to = "unknown"
				key = "dangling"
			"unknown_action":
				bad.steps[0].links[0].action = "evaluate"
				key = "unknown or duplicate interaction"
			"unknown_asset":
				bad.locations[0].art = "res://assets/post/unknown.svg"
				key = "asset"
			"inaccessible":
				FLOW.rows(bad.locations).acorn.marker = "under_the_brook"
				key = "reachable scene marker"
			"unreachable":
				bad.steps.append({"id":"orphan","place":"post","goal":"Lost","links":[{"action":"touch","to":"home","requires":[]}]})
				key = "unreachable step"
			"no_exit":
				bad.steps[3].links = []
				key = "path has no exit"
			"cycle":
				bad.steps[3].links[0].to = "read"
				key = "cycle"
			"counts":
				bad.counts[0].capacity = 1
				key = "impossible counts"
			"options":
				bad.clues[0].options = ["acorn","acorn","moon"]
				key = "duplicate or missing options"
			"answer":
				bad.clues[0].answer = "daisy"
				key = "invalid answer key"
			"initial":
				bad.clues[0].initial = "B"
				key = "printed initial"
			"grant":
				bad.steps[4].links[0].grant.once = false
				key = "repeatable one-time grant"
			"repeat_grant":
				bad.steps[1].links[0].grant = {"reward":"acorn_stamp","once":true}
				bad.steps[4].links[0].grant = {"reward":"acorn_stamp","once":true}
				key = "grant repeated"
			"review":
				bad.clues[0].review = "probably reviewed"
				key = "editorial status"
			"prerequisite":
				bad.steps[0].links[0].requires = ["home"]
				key = "cannot satisfy prerequisites"
		var errors := FLOW.validate(bad,"broken_"+fault+".json",flags)
		check(errors.any(func(error): return error.begins_with("broken_"+fault+".json [") and key in error),"reject "+fault+" with a file and ID")

func second_quest(flags: Dictionary):
	var fixture: Dictionary = EXAMPLE.data
	check(FLOW.validate(fixture,"post_quest_example.json",flags,true).is_empty(),"second quest passes the same validator")
	var state := {"step":fixture.start,"visited":[]}
	var earned := []
	check(not FLOW.advance(fixture,state,earned,"touch"),"fixture starts with inspection instead of address selection")
	check(FLOW.advance(fixture,state,earned,"inspect") and state.step == "visit_post","fixture links the bloom to the post")
	check(FLOW.advance(fixture,state,earned,"touch") and state.step == "done" and earned == ["test_leaf"],"fixture grants a different reward at a different target")
	check(not FLOW.advance(fixture,state,earned,"touch") and earned.size() == 1,"terminal step rejects repeat grants")

func review():
	var rain: Dictionary = RAIN.CONTENT.data.duplicate(true)
	check(RAIN.content_valid(rain),"all nine Rain Bell v1 clues validate while pending")
	rain.review = "reviewed"
	check(RAIN.content_valid(rain),"adult review status can change without changing clue IDs")
	rain.clues[0].id = "new_id"
	check(not RAIN.content_valid(rain),"review status cannot bypass stable clue IDs")
	rain = RAIN.CONTENT.data.duplicate(true)
	rain.review = "unknown"
	check(not RAIN.content_valid(rain),"unknown Rain Bell editorial status is rejected")

func review_sheet(flags: Dictionary):
	var manuscript := FileAccess.get_file_as_string("res://docs/firefly-post-review.md")
	var synthetic: Dictionary = POST.CONTENT.data.duplicate(true)
	synthetic.clues[0].review = "reviewed"
	check(FLOW.validate(synthetic,FILE,flags).is_empty(),"delivery accepts an editorial update")
	for row in POST.CONTENT.data.clues:
		var line := Array(manuscript.split("\n")).filter(func(candidate): return candidate.begins_with("| `"+row.id+"`"))
		var distractors := ", ".join(row.options.filter(func(id): return id != row.answer).map(func(id): return id.capitalize()))
		check(line.size() == 1 and row.text in line[0] and row.answer.capitalize() in line[0]
			and distractors in line[0] and row.hint in line[0] and row.review in line[0],
			"review sheet includes the current clue and key for "+row.id)

func totals(q: Dictionary):
	if q.get("id") == "starlight_picnic":
		print(q.id,": ",q.clues.size()," clues, ",q.layouts.size()," layouts, ",q.choices.size()," fabrics")
		return
	if q.get("kind") == "marsh":
		print(q.id,": ",q.scores.size()," scores, ",q.layouts.size()," layouts, ",q.rewards.size()," memento")
		return
	var skills := {}
	var bands := {}
	var statuses := {}
	for row in q.clues:
		skills[row.skill] = skills.get(row.skill,0)+1
		bands[int(row.band)] = bands.get(int(row.band),0)+1
		statuses[row.review] = statuses.get(row.review,0)+1
	for row in q.counts:
		skills[row.skill] = skills.get(row.skill,0)+1
		bands[int(row.band)] = bands.get(int(row.band),0)+1
	print(q.id,": ",q.steps.size()," steps, ",q.locations.size()," locations, ",q.routes.size()," routes, ",
		q.rewards.size()," rewards, ",q.clues.size()," clues, ",q.counts.size()," math recipes")
	print("  By skill ",skills," | by band ",bands," | clue review ",statuses)

func run():
	var g := graph()
	var flags := reachable(g)
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		var candidate = JSON.parse_string(FileAccess.get_file_as_string(arguments[0]))
		var problems := PICNIC.validate(candidate,arguments[0]) if candidate is Dictionary and candidate.get("id") == "starlight_picnic" else FLOW.validate(candidate,arguments[0],flags,candidate == EXAMPLE.data)
		for error in problems:
			printerr(error)
		if problems.is_empty():
			totals(candidate)
		quit(0 if problems.is_empty() else 1)
		return
	var problems := FLOW.validate(POST.CONTENT.data,FILE,flags)
	for error in problems:
		printerr(error)
	check(problems.is_empty(),"production content")
	totals(POST.CONTENT.data)
	test_routes(g)
	deliberate_broken(flags)
	second_quest(flags)
	review()
	review_sheet(flags)
	print("Content validation: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
