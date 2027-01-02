class_name UiNames
extends RefCounted
## Every fixed word the game shows: loads names.json and fills in its texts.
## See hub specs, play-screen.md P1 to P3.

const FILE_LABEL := "names.json"
const MONTHS_PER_YEAR := 12
## {term:word}, {word} or {WORD}; the groups are in that order.
const PLACEHOLDER := "\\{(?:term:([a-z0-9_]+)|([a-z][a-z0-9_]*)|([A-Z][A-Z0-9_]*))\\}"

## The result of the last load, empty if the file is good.
var errors: Array[String] = []
## While true, {term:stillness} is followed by what it means. Turned off after
## the first sleep of a game, and on again by the next game.
var gloss := true

var _texts: Dictionary = {}
var _placeholder := RegEx.create_from_string(PLACEHOLDER)
var _constants: Dictionary = _balance_constants()


func load_file(path: String = "res://assets/data/names.json") -> Array[String]:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_texts = {}
		errors = ["%s: cannot be read" % FILE_LABEL]
		return errors
	return load_text(file.get_as_text())


func load_text(text_to_load: String) -> Array[String]:
	_texts = {}
	errors = []
	# JSON.parse_string would print its errors; an instance does not.
	var json := JSON.new()
	if json.parse(text_to_load) != OK or not json.data is Dictionary:
		errors.append("%s: not a list of texts" % FILE_LABEL)
		return errors
	var data: Dictionary = json.data
	for key: String in data:
		if not data[key] is String:
			errors.append("%s: %s is not a text" % [FILE_LABEL, key])
	if errors.is_empty():
		_texts = data
	return errors


func has(key: String) -> bool:
	return _texts.has(key)


## The text of a key with its placeholders filled in. With the value `count` 1
## the text of `key.one` is used, if there is one.
func text(key: String, values: Dictionary = {}) -> String:
	return _text(key, values, gloss)


## The same for a tooltip, which always has the gloss.
func tip(key: String, values: Dictionary = {}) -> String:
	return _text(key, values, true)


## The text of the first key that exists. If none does, the first is reported.
func first(keys: Array, values: Dictionary = {}) -> String:
	for key: String in keys:
		if has(key):
			return text(key, values)
	return _missing(keys[0] if not keys.is_empty() else "")


## The month and year after so many calendar months (time-and-moon.md R3).
func date(months_passed: int) -> String:
	var months := SimBalance.START_MONTH - 1 + months_passed
	@warning_ignore("integer_division")
	var year := SimBalance.START_YEAR + months / MONTHS_PER_YEAR
	var month := months % MONTHS_PER_YEAR + 1
	return text("date", {"month": text("month.%d" % month), "year": year})


func _text(key: String, values: Dictionary, with_gloss: bool) -> String:
	if _is_one(values.get("count")) and has(key + ".one"):
		key += ".one"
	if not has(key):
		return _missing(key)
	return _fill(_texts[key], values, with_gloss)


## Replaces every placeholder in one pass, so braces in a value stay as they are.
func _fill(template: String, values: Dictionary, with_gloss: bool) -> String:
	var filled := ""
	var done := 0
	for found in _placeholder.search_all(template):
		filled += template.substr(done, found.get_start() - done)
		filled += _replacement(found, values, with_gloss)
		done = found.get_end()
	return filled + template.substr(done)


func _replacement(found: RegExMatch, values: Dictionary, with_gloss: bool) -> String:
	var term := found.get_string(1)
	var value := found.get_string(2)
	var constant := found.get_string(3)
	if term != "":
		return _term(term, with_gloss)
	if value != "" and values.has(value):
		return _written(value, values[value])
	if constant != "" and _constants.has(constant):
		return str(_constants[constant])
	push_error("UiNames: nothing to put in %s" % found.get_string())
	return found.get_string()


func _term(word: String, with_gloss: bool) -> String:
	var key := "term." + word
	if not has(key):
		return _missing(key)
	if word == "stillness" and with_gloss:
		return "%s (%s)" % [_texts[key], text("term.stillness_gloss")]
	return _texts[key]


## A change has its sign and `n` is a size without one; the rest is as given.
func _written(word: String, value: Variant) -> String:
	if value is int and word == "change":
		return "%+d" % value
	if value is int and word == "n":
		return str(absi(value))
	return str(value)


func _missing(key: String) -> String:
	push_error("UiNames: no text for %s" % key)
	return "[%s]" % key


static func _is_one(count: Variant) -> bool:
	# A String cannot be compared with a number.
	return (count is int or count is float) and count == 1


static func _balance_constants() -> Dictionary:
	var script: Script = SimBalance
	return script.get_script_constant_map()
