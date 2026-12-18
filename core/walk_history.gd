extends RefCounted
## Distances are measured along the leader's actual path. Turns get exact samples.

const SPACING = 12.0
const GAP = 102.0
const CLEARANCE = 60.0
const RETAIN = 360.0
const SAMPLE_LIMIT = 256
const FOLLOW_SPEED = 560.0

var points: Array[Vector2] = []
var lengths: Array[float] = []
var head := Vector2.ZERO
var total := 0.0
var direction := Vector2.ZERO
var cursor := 0.0

func reset(spawn: Vector2, staging: Vector2):
	var offset := -spawn.distance_to(staging)
	points.assign([staging,spawn])
	lengths.assign([offset,0.0])
	head = spawn
	total = 0.0
	direction = Vector2.ZERO
	cursor = offset

func record(p: Vector2):
	var distance := head.distance_to(p)
	if is_zero_approx(distance):
		return
	var heading := (p-head)/distance
	if direction != Vector2.ZERO and heading.dot(direction) < 0.99999 and total > lengths[-1]:
		add_sample(head,total)
	var mark := lengths[-1]+SPACING
	while mark <= total+distance:
		add_sample(head+heading*(mark-total),mark)
		mark += SPACING
	head = p
	total += distance
	direction = heading
	while points.size() > 2 and (lengths[1] < total-RETAIN or points.size() > SAMPLE_LIMIT):
		points.pop_front()
		lengths.pop_front()
	cursor = maxf(cursor,lengths[0])

func add_sample(p: Vector2, at: float):
	points.append(p)
	lengths.append(at)

func point_at(at: float) -> Vector2:
	at = maxf(at,lengths[0])
	var upper := lengths.bsearch(at)
	if upper == 0:
		return points[0]
	if upper < lengths.size():
		var t := inverse_lerp(lengths[upper-1],lengths[upper],at)
		return points[upper-1].lerp(points[upper],t)
	return points[-1].lerp(head,inverse_lerp(lengths[-1],total,at))

func follow(delta: float) -> Vector2:
	var desired := maxf(total-GAP,lengths[0])
	# During a reversal the nominal lag can put the two actors at the same spot.
	# Use another spot on the same trail and ease along its bends.
	if head.distance_to(point_at(desired)) < CLEARANCE:
		var best := desired
		var clearance := head.distance_to(point_at(best))
		for at in lengths:
			var separation := head.distance_to(point_at(at))
			if (separation >= CLEARANCE and (clearance < CLEARANCE or absf(at-desired) < absf(best-desired))
				or (clearance < CLEARANCE and separation > clearance)):
				best = at
				clearance = separation
		desired = best
	cursor = move_toward(cursor,desired,FOLLOW_SPEED*delta)
	return point_at(cursor)
