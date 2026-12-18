extends RefCounted

# ID -> display name, subject, bands, prerequisite IDs, source, response styles,
# distractor policy, guided feedback.
const SKILLS = {
	"count": ["Counting","math",[0],[],"math",["choice","counter"],"nearby","Touch each star once."],
	"add": ["Addition","math",[0,1,2],["count"],"math",["choice","counter"],"nearby","Start with the berries already in the basket. Count on as you add more."],
	"compare": ["Comparing","math",[0,1],["count"],"math",["choice","counter"],"ordered","Count on. The biggest number comes last."],
	"subtract": ["Subtraction","math",[0,1,2],["count"],"math",["choice","counter"],"nearby","Move the berries you give away. Count only the ones still in the basket."],
	"pattern": ["Patterns","math",[0,1,2],["count"],"math",["choice","counter"],"nearby","Find the jump from the first number to the second. Make that jump again."],
	"word_math": ["Word problems","math",[1,2],["add"],"math",["choice","counter"],"nearby","Start with what Pip already has. Count on as he finds more."],
	"missing_addend": ["Missing addends","math",[2],["add"],"math",["choice","counter"],"nearby","Count the extra berries you need to reach the target."],
	"bonds": ["Number bonds to ten","math",[1,2],["add"],"math",["choice","counter"],"nearby","Blue berries are fixed. Fill the empty spaces with gold berries."],
	"teens": ["Composing teen numbers","math",[2],["bonds"],"math",["choice","counter"],"nearby","Use one group of ten. Count on with the loose stars."],
	"letters": ["Letter recognition","reading",[0],[],"letters",["choice","tiles"],"authored","Compare the shapes of the big and small letters."],
	"initial": ["Initial-letter matching","reading",[0],["letters"],"Letter sounds",["choice","tiles"],"authored","Look at the first printed letter."],
	"rhyme": ["Rhymes","reading",[0],["initial"],"Rhymes",["choice","tiles"],"authored","Look for the matching ending."],
	"blend": ["Short-vowel blending","reading",[0,1],["initial"],"blend",["choice","tiles"],"authored","Start at the left. Blend the letters smoothly in order."],
	"missing_word": ["Missing words","reading",[1],["initial"],"Missing words",["choice","tiles"],"authored","Read the words around the blank."],
	"sentence": ["Simple sentences","reading",[1,2],["missing_word"],"sentence",["choice","tiles"],"authored","Find the piece that starts with a capital. The period goes at the end."],
	"story": ["Story comprehension","reading",[1,2],["sentence"],"Short stories",["choice","evidence"],"authored","Find the part of the story that gives the detail."],
	"clue": ["Story clues","reading",[2],["story"],"Story clues",["choice","evidence"],"authored","Look for the detail that connects the clue to the answer."]
}
const LEGACY = {
	"Counting":"count","Addition":"add","Comparing":"compare","Subtraction":"subtract",
	"Patterns":"pattern","Word problems":"word_math","Missing addends":"missing_addend",
	"Letter sounds":"initial","Rhymes":"rhyme","Missing words":"missing_word",
	"Short stories":"story","Story clues":"clue"
}
const STYLES = ["choice","counter","tiles","evidence"]
const RULES = ["nearby","ordered","authored"]

static func ids(subject: String, band := -1, catalogue := SKILLS) -> Array:
	return catalogue.keys().filter(func(id):
		return catalogue[id][1] == subject and (band == -1 or band in catalogue[id][2]))

# Use rows as input so duplicate IDs can be detected before insertion into a dictionary.
static func validate(rows: Array, sources: Array) -> bool:
	var seen := {}
	for row in rows:
		if not row is Array or row.size() != 2 or not row[0] is String or not row[0].is_valid_identifier() or seen.has(row[0]):
			return false
		var entry = row[1]
		if not entry is Array or entry.size() != 8 or not entry[0] is String or entry[0].is_empty() or entry[1] not in ["math","reading"]:
			return false
		if not entry[2] is Array or entry[2].is_empty() or not entry[3] is Array or entry[3].size() != ArrayTools.unique_count(entry[3]):
			return false
		if entry[2].size() != ArrayTools.unique_count(entry[2]) or not entry[2].all(func(b): return b is int and b in [0,1,2]):
			return false
		if entry[4] not in sources or not entry[5] is Array or entry[5].size() != 2 or entry[5][0] != "choice" or entry[5][1] not in STYLES.slice(1):
			return false
		if entry[6] not in RULES or not entry[7] is String or entry[7].is_empty():
			return false
		if entry[1] == "math" and (entry[4] != "math" or entry[5][1] != "counter" or entry[6] == "authored"):
			return false
		if entry[1] == "reading" and (entry[4] == "math" or entry[5][1] == "counter" or entry[6] != "authored"):
			return false
		seen[row[0]] = entry
	for id in seen:
		for pre in seen[id][3]:
			if not seen.has(pre) or seen[pre][1] != seen[id][1] or seen[pre][2].min() > seen[id][2].min():
				return false
		if not acyclic(id, seen, []):
			return false
	for subject in ["math","reading"]:
		for band in 3:
			if ids(subject,band,seen).is_empty():
				return false
	return true

static func acyclic(id: String, rows: Dictionary, path: Array) -> bool:
	if id in path:
		return false
	for pre in rows[id][3]:
		if not rows.has(pre) or not acyclic(pre,rows,path+[id]):
			return false
	return true

class ArrayTools:
	static func unique_count(values: Array) -> int:
		var set_of_values := {}
		for value in values:
			set_of_values[value] = true
		return set_of_values.size()
