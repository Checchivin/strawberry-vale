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

const Catalogue = preload("res://core/catalogue.gd")
const PRACTICE_READING = preload("res://content/practice_reading.json")

# Recipes are versioned. Keep make() and the original deck order for legacy recipes.
func from_recipe(t: Dictionary) -> Dictionary:
	if t.v == 0:
		return make(t.subject,t.band,t.index,t.seed)
	var spec: Array = Catalogue.SKILLS[t.skill]
	var q := _new_math(t) if spec[1] == "math" else _new_reading(t,spec[4])
	q.merge({"type":spec[0],"subject":spec[1],"level":t.band,"style":t.style,"skill":t.skill})
	var rng := RandomNumberGenerator.new()
	rng.seed = t.seed
	q.options = [q.answer]+q.others
	_shuffle(q.options,rng)
	if q.has("tiles"):
		_shuffle(q.tiles,rng)
	return q

func _shuffle(values: Array, rng: RandomNumberGenerator):
	for i in range(values.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var temp = values[i]
		values[i] = values[j]
		values[j] = temp

# Enumerate the small legal ranges so consecutive practice items vary even at band 0.
func _new_math(t: Dictionary) -> Dictionary:
	var cap: int = [5,10,20][t.band]
	if t.aid and t.skill in ["add","subtract"]:
		cap = 4
	var n: int = 2+t.index%(cap-1)
	var b: int = 1+floori(float(t.index)/(cap-1))%(n-1)
	var answer := n
	var goal := n
	var fixed := 0
	var start := 0
	var frame := false
	var bundle := false
	var operation := "fill"
	var q := {"title":"","line":"","marks":0,"cross":0,"split":0,"hint":Catalogue.SKILLS[t.skill][7]}
	match t.skill:
		"count":
			q.title = "How many stars are there?"
			q.marks = n
			q.action = "Put one berry in the basket for each star."
		"add","word_math":
			fixed = n-b
			goal = b
			q.title = "How many in all?"
			q.line = "%d + %d = ?" % [fixed,b] if t.skill == "add" else "Pip has %d berries. He finds %d more." % [fixed,b]
			q.action = "Start with %d in the basket. Add %d more, then count them all." % [fixed,b]
			if t.aid:
				q.marks = n
				q.split = fixed
		"subtract":
			answer = n-b
			goal = b
			start = n
			operation = "take"
			q.title = "How many are left?"
			q.line = "%d − %d = ?" % [n,b]
			q.action = "Give Clover %d of the %d berries. Then count what is left." % [b,n]
			if t.aid:
				q.marks = n
				q.cross = b
		"compare":
			answer = 3+t.index%(cap-2)
			goal = answer
			q.title = "Which number is biggest?"
			q.line = "%d,    %d,    %d" % [answer-1,answer,answer-2]
			q.action = "Fill the basket up to the biggest of these numbers."
		"pattern":
			var jump := 2 if t.band == 2 else 1
			answer = (3+t.index%(floori(float(cap)/jump)-2))*jump
			goal = jump
			fixed = answer-jump
			q.title = "What comes next?"
			q.line = "%d,    %d,    ?" % [answer-2*jump,answer-jump]
			q.action = "The basket shows the second number. Add berries to make the next number."
			q.hint = "Count forward by %d from %d." % [jump,fixed]
		"missing_addend","bonds":
			if t.skill == "bonds":
				n = 10
				b = 1+t.index%9
				frame = true
			fixed = b
			answer = n-b
			goal = answer
			q.title = "How many more make ten?" if frame else "Find the missing number."
			q.line = "%d + ? = %d" % [fixed,n]
			q.action = "Start with %d fixed berries. Add more to make %d." % [fixed,n]
		"teens":
			goal = 1+t.index%9
			answer = 10+goal
			bundle = true
			q.title = "Which number is made?"
			q.line = "One ten and %d ones" % goal
			q.action = "Put one bundle of ten and %d loose stars on the mat." % goal
			q.hint = "The bundle counts as ten. Count on from ten with the loose stars."
	var low := clampi(answer-(1+t.index%2),0,cap-2)
	if Catalogue.SKILLS[t.skill][6] == "ordered":
		low = answer-2
	elif t.skill == "teens":
		low = clampi(answer-1,11,17)
	q.answer = str(answer)
	q.others = []
	for val in range(low,low+3):
		if val != answer:
			q.others.append(str(val))
	if t.style == "counter":
		q.counter = {"goal":goal,"fixed":fixed,"start":start,"frame":frame,"bundle":bundle,
			"operation":operation,"max":start if start else (10-fixed if frame else (9 if bundle else cap-fixed))}
		# Comparing and counting are answered by the size of the group itself.
		q.counter.direct = t.skill in ["compare","count"]
	return q

func _new_reading(t: Dictionary, source: String) -> Dictionary:
	var q: Dictionary
	var extra: Array = PRACTICE_READING.data.get(source,[])
	if t.skill in ["letters","blend","sentence"] or (not extra.is_empty() and (t.style == "evidence" or t.index%2 == 1)):
		q = _authored(t,extra[t.index%extra.size()])
	else:
		var deck: Array = READING.data[source]
		q = deck[t.index%deck.size()].duplicate(true)
		if t.style == "tiles":
			match t.skill:
				"initial":
					q.action = "Build the printed word. Put its first letter before the ending."
					q.tiles = [q.line.substr(1),q.answer]+q.others
					q.solution = [q.answer,q.line.substr(1)]
					q.tile_hint = q.answer
				"rhyme":
					var suffix: String = q.answer.substr(1)
					q.action = "Build a rhyme for the word above. Start with a new letter."
					q.tiles = [q.answer[0],suffix,"x","q"]
					q.solution = [q.answer[0],suffix]
					q.tile_hint = suffix
				"missing_word":
					var chunks: PackedStringArray = q.line.split("___")
					q.action = "Build the sentence. Put the missing word where the blank was."
					q.solution = []
					if not chunks[0].strip_edges().is_empty():
						q.solution.append(chunks[0].strip_edges())
					q.solution.append(q.answer)
					if not chunks[1].strip_edges().is_empty():
						q.solution.append(chunks[1].strip_edges())
					q.tiles = q.solution+q.others
					q.tile_hint = q.solution.back() if q.solution.back() != q.answer else q.solution.front()
	q.silent = t.skill in ["letters","initial","rhyme","blend","sentence"]
	return q

func _authored(t: Dictionary, row: Array) -> Dictionary:
	var hint: String = Catalogue.SKILLS[t.skill][7]
	match t.skill:
		"letters":
			var q := {"title":"Find the small letter.","line":row[0],"answer":row[1],"others":row.slice(2),"hint":hint}
			if t.style == "tiles":
				q.merge({"action":"Make a pair. Put the big letter first, then its small letter.",
					"tiles":row.duplicate(),"solution":row.slice(0,2),"tile_hint":row[0]})
			return q
		"blend":
			var word: String = row[1]
			var q := {"title":"Which word fits the clue?","line":row[0],"answer":word,"others":row.slice(2),"hint":hint}
			if t.style == "tiles":
				var letters: Array = Array(word.split(""))
				q.merge({"action":"Build the word that fits the clue.",
					"tiles":letters+["e" if word[1] != "e" else "a","z"],"solution":letters,"tile_hint":word[0]})
				q.hint = "Start with “%s”. Blend the letters from left to right." % word[0]
			return q
		"sentence":
			var q := {"title":"Which sentence is in order?","line":"","answer":" ".join(row),
				"others":[" ".join([row[1],row[0],row[2]])," ".join([row[2],row[1],row[0]])],"hint":hint}
			if t.style == "tiles":
				q.merge({"action":"Put the pieces in order.","tiles":row.duplicate(),"solution":row.duplicate(),"tile_hint":row[0]})
			return q
		_:
			var q := {"title":row[1],"line":row[0],"answer":row[2],"others":row.slice(3,5),
				"hint":"Read the part with “%s” again." % row[5]}
			if t.style == "evidence":
				var sentences: Array = Array(row[0].split(". "))
				sentences[0] += "."
				q.evidence = sentences
				q.detail = row[5]
				q.evidence_answer = 0 if row[5] in sentences[0] else 1
				q.action = "Tap the sentence with the clue. Then choose an answer."
			return q

func content_valid() -> bool:
	var rows := []
	for id in Catalogue.SKILLS:
		rows.append([id,Catalogue.SKILLS[id]])
	if not Catalogue.validate(rows,["math"]+READING.data.keys()+PRACTICE_READING.data.keys()):
		return false
	for source in READING.data:
		if READING.data[source].size() != 12:
			return false
		for item in READING.data[source]:
			if not _valid_words(item) or (source == "Letter sounds" and item.line[0] != item.answer):
				return false
	for source in PRACTICE_READING.data:
		var deck: Array = PRACTICE_READING.data[source]
		if deck.size() < 3 or Catalogue.ArrayTools.unique_count(deck) != deck.size():
			return false
		var id: String = Catalogue.LEGACY.get(source,source)
		for row in deck:
			if not row is Array or not row.all(func(s): return s is String and not s.is_empty()):
				return false
			var shape: int = {"letters":4,"blend":4,"sentence":3,"story":6,"clue":6}[id]
			if row.size() != shape:
				return false
			if id == "letters" and (row[0].length() != 1 or row[0].to_lower() != row[1]):
				return false
			if id == "blend" and (row[1].length() != 3 or not row[1][1] in "aeiou".split("")):
				return false
			if id in ["story","clue"]:
				var parts: PackedStringArray = row[0].split(". ")
				if parts.size() != 2 or ((row[5] in parts[0]) == (row[5] in parts[1])):
					return false
			if not _valid_words(_authored({"skill":id,"style":"choice"},row)):
				return false
	return true

func _valid_words(q: Dictionary) -> bool:
	return q.answer is String and not q.answer.is_empty() and q.others.size() == 2 and q.others[0] != q.others[1] and q.answer not in q.others
