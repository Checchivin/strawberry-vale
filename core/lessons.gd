extends RefCounted

const READING = preload("res://content/reading.json")
const LEVELS = ["Getting started", "Growing", "Exploring"]
const READ_TYPES = [
	["Letter sounds", "Rhymes"], ["Missing words", "Short stories"],
	["Short stories", "Story clues"]
]
const MATH_TYPES = [
	["Counting", "Addition", "Comparing", "Subtraction", "Patterns"],
	["Addition", "Subtraction", "Patterns", "Comparing", "Word problems"],
	["Subtraction", "Word problems", "Patterns", "Addition", "Missing addends"]
]

# A seed and curriculum cursor are enough to reproduce a pending question on reload.
func make(subject: String, level: int, index: int, roll: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = roll
	var task: Dictionary
	if subject == "reading":
		var kind: String = READ_TYPES[level][index % 2]
		var deck: Array = READING.data[kind]
		var offset := 5 if level == 2 else 0
		task = deck[(floori(index / 2.0) + offset) % deck.size()].duplicate(true)
		task.type = kind
	else:
		task = _math(level, index, rng)
	task.level = level
	task.subject = subject
	var choices: Array = task.others.duplicate()
	choices.insert(rng.randi_range(0,2), task.answer)
	if rng.randi_range(0,1) == 1:
		choices.reverse()
	task.options = choices
	return task

func _math(level: int, index: int, rng: RandomNumberGenerator) -> Dictionary:
	var limit: int = [5,10,20][level]
	var kind: String = MATH_TYPES[level][index % 5]
	var n := rng.randi_range(2,limit)
	var b := rng.randi_range(1,n-1)
	var q := {"type":kind, "line":"", "marks":0, "cross":0, "split":0}
	var answer := n
	var low := -1
	match kind:
		"Counting":
			q.title = "How many stars are there?"
			q.marks = n
			q.hint = "Tap each star as you count. Start at one."
		"Comparing":
			q.title = "Which number is biggest?"
			answer = maxi(n,3)
			low = answer-2
			q.hint = "Count up from one. Which number comes last?"
		"Addition", "Word problems":
			q.title = "How many in all?"
			if kind == "Addition":
				q.line = "%d + %d = ?" % [n-b,b]
			else:
				var noun := "nut" if n-b == 1 else "nuts"
				q.line = "Pip has %d %s. He finds %d more." % [n-b,noun,b]
			q.marks = n
			q.split = n-b
			q.hint = "Start at %d and count up %d more." % [n-b,b]
		"Subtraction":
			q.title = "How many are left?"
			q.line = "%d − %d = ?" % [n,b]
			q.marks = n
			q.cross = b
			answer = n-b
			q.hint = "Count only the bright stars."
		"Missing addends":
			q.title = "Find the missing number."
			q.line = "%d + ? = %d" % [b,n]
			answer = n-b
			q.hint = "Count up from %d to %d. How many steps did you take?" % [b,n]
		"Patterns":
			var step := 2 if level == 2 else 1
			answer = rng.randi_range(3,limit/step) * step
			q.title = "What comes next?"
			q.line = "%d,    %d,    ?" % [answer-2*step,answer-step]
			q.hint = "Count forward by %d from %d." % [step,answer-step]
	if low < 0:
		low = clampi(answer-rng.randi_range(0,2),0,limit-2)
	q.answer = str(answer)
	q.others = []
	for v in range(low,low+3):
		if v != answer:
			q.others.append(str(v))
	return q
