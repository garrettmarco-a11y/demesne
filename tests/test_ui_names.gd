extends RefCounted
## The words and the font: A1 to A8 of hub/specs/play-screen.md, and the
## runner's promise that a test may wait for a frame.

const NAMES_PATH := "res://assets/data/names.json"
const PROVINCES_PATH := "res://assets/data/provinces.json"
const EVENTS_PATH := "res://assets/data/events.json"

## P2, written out. ș is U+0219.
const TERMS := {
	"term.game": "Demesne",
	"term.body": "Body",
	"term.mind": "Mind",
	"term.soul": "Soul",
	"term.blood": "Blood",
	"term.tether": "Tether",
	"term.stillness": "Nemi\u0219carea",
	"term.stillness_gloss": "the Stillness",
	"term.ataraxia": "Ataraxia",
	"term.iron": "Iron",
	"term.food": "Food",
	"term.grip": "Grip",
	"term.suspicion": "Suspicion",
	"term.people": "People",
	"term.fortification": "Fortification",
	"term.starving_moons": "Starving moons",
	"month.1": "January",
	"month.2": "February",
	"month.3": "March",
	"month.4": "April",
	"month.5": "May",
	"month.6": "June",
	"month.7": "July",
	"month.8": "August",
	"month.9": "September",
	"month.10": "October",
	"month.11": "November",
	"month.12": "December",
	"blood.starving": "Starving",
	"blood.hungry": "Hungry",
	"blood.satiated": "Satiated",
	"resource.iron": "Iron",
	"resource.food": "Food",
	"resource.goods": "Iron and Food",
}

## The value of every placeholder a reason may use (the end of P3). ț is U+021B.
const REASON_VALUES := {
	"iron": 11,
	"food": 12,
	"blood": 13,
	"grip": 14,
	"cost": 15,
	"province": "Mehedin\u021Bi",
	"attribute": "Mind",
}

## Every reason of P3, as it reads with REASON_VALUES. Copied from the specs
## that P3 names, not read from the file under test.
const REASONS := {
	"reason.game_over": "The story has ended.",
	"reason.choice_pending": "Something else needs your answer first.",
	"reason.bind_fear.game_over": "The reign is over.",
	"reason.bind_bargain.game_over": "The reign is over.",
	"reason.bind_awe.game_over": "The reign is over.",
	"reason.bind_fear.choice_pending": "Something is waiting for your answer first.",
	"reason.bind_bargain.choice_pending": "Something is waiting for your answer first.",
	"reason.bind_awe.choice_pending": "Something is waiting for your answer first.",
	"reason.hunt_gentle.out_of_reach": "Mehedin\u021Bi is not yours and does not border anything you hold.",
	"reason.hunt_kill.out_of_reach": "Mehedin\u021Bi is not yours and does not border anything you hold.",
	"reason.bind_fear.out_of_reach": "Out of reach. Mehedin\u021Bi is not yours and borders nothing you hold.",
	"reason.bind_bargain.out_of_reach": "Out of reach. Mehedin\u021Bi is not yours and borders nothing you hold.",
	"reason.bind_awe.out_of_reach": "Out of reach. Mehedin\u021Bi is not yours and borders nothing you hold.",
	"reason.bounty.out_of_reach": "You can give bounty only in a province you hold, or one beside it.",
	"reason.starving": "You are starving. You could not stop before they were dead.",
	"reason.attribute_full": "Your Mind is already 10, as high as it can go.",
	"reason.tether_full": "Meditation cannot strengthen your Tether any further.",
	"reason.grip_full": "Your Grip on Mehedin\u021Bi is as strong as it can be (14).",
	"reason.bind_bargain.not_enough_either": "A bargain costs 2 Iron or 2 Food. You have 11 Iron and 12 Food.",
	"reason.bind_bargain.not_enough_iron": "Not enough Iron. A bargain costs 2 and you have 11.",
	"reason.bind_bargain.not_enough_food": "Not enough Food. A bargain costs 2 and you have 12.",
	"reason.bind_awe.not_enough_blood": "Awe costs 1 Blood and you have none.",
	"reason.fortification_full": "The hall is as strong as it can be made.",
	"reason.fortify.not_enough_iron": "This costs 6 Iron. You have 11.",
	"reason.no_suspicion": "Nobody here suspects you.",
	"reason.bounty.not_enough_food": "This costs 3 Food. You have 12.",
	"reason.not_enough_iron": "This costs 15 Iron. You have 11.",
	"reason.not_enough_food": "This costs 15 Food. You have 12.",
	"reason.not_enough_blood": "This costs 15 Blood. You have 13.",
	"reason.no_province": "Choose a province first.",
}

## ă â î ș ț Ă Â Î Ș Ț
const ROMANIAN := "\u0103\u00E2\u00EE\u0219\u021B\u0102\u00C2\u00CE\u0218\u021A"
## Each letter with a comma below, and its partner with a cedilla.
const COMMA_TO_CEDILLA := {0x0218: 0x015E, 0x0219: 0x015F, 0x021A: 0x0162, 0x021B: 0x0163}


# --- The font ---

func test_a1_every_letter_is_in_the_font() -> String:
	var font := _font()
	var texts := _shown_texts()
	# Each group must really have been read.
	for start: String in ["provinces.json: mehedinti name", "provinces.json: unnamed_1 suggested_name",
			"names.json: term.stillness", "events.json: gates_of_trajan title",
			"events.json: gates_of_trajan text", "events.json: gates_of_trajan choice 0",
			"events.json: ending_sleep"]:
		if not texts.has(start):
			return "nothing was read for %s" % start
	for source: String in texts:
		var message := _first_missing(font, texts[source], source)
		if message != "":
			return message
	return ""


func test_a2_the_font_check_can_fail() -> String:
	var font := _font()
	if font.has_char(0x4E2D):
		return "the font says it has U+4E2D, so it borrows from other fonts"
	var message := _first_missing(font, "a\u4E2D", "a sample")
	if message != "\u4E2D (U+4E2D) from a sample is not in the font":
		return "wrong message: '%s'" % message
	return ""


func test_a3_comma_below_and_never_cedilla() -> String:
	for path: String in [NAMES_PATH, PROVINCES_PATH, EVENTS_PATH]:
		# The raw file, and the parsed data in case a letter is written as an escape.
		var raw := FileAccess.get_file_as_string(path)
		var all := raw + str(JSON.parse_string(raw))
		for cedilla: int in COMMA_TO_CEDILLA.values():
			if all.contains(char(cedilla)):
				return "%s has U+%04X, a letter with a cedilla" % [path, cedilla]
	var server := TextServerManager.get_primary_interface()
	var font := _font()  # kept, because its RID dies with it
	var rid: RID = font.get_rids()[0]
	for comma: int in COMMA_TO_CEDILLA:
		var glyph := server.font_get_glyph_index(rid, 16, comma, 0)
		var partner := server.font_get_glyph_index(rid, 16, COMMA_TO_CEDILLA[comma], 0)
		if glyph == 0 or glyph == partner:
			return "U+%04X has glyph %d and its cedilla partner %d" % [comma, glyph, partner]
	return ""


# --- Loading ---

func test_a4_the_real_file_has_every_fixed_term() -> String:
	var names := UiNames.new()
	var errors := names.load_file()
	if not errors.is_empty() or not names.errors.is_empty():
		return "errors: %s" % [errors]
	return _compare(names, TERMS, {})


func test_a4_bad_files_give_their_error_and_keep_nothing() -> String:
	var unusable := "names.json: not a list of texts"
	var cases := {
		"{\"a\": \"b\"": [unusable],
		"": [unusable],
		"[\"a\"]": [unusable],
		"{\"good\": \"text\", \"a.b\": 3, \"c\": null}":
			["names.json: a.b is not a text", "names.json: c is not a text"],
	}
	for bad: String in cases:
		var names := _names_with({"old": "text"})
		var errors := names.load_text(bad)
		if errors != Array(cases[bad], TYPE_STRING, "", null) or names.errors != errors:
			return "%s gave %s" % [bad, errors]
		if names.has("old") or names.has("good"):
			return "%s: texts were kept" % bad
	var unread := _names_with({"old": "text"})
	if unread.load_file("res://assets/data/no_such_file.json") != ["names.json: cannot be read"]:
		return "a file that is not there gave %s" % [unread.errors]
	if unread.has("old"):
		return "a file that is not there: texts were kept"
	if not unread.load_file().is_empty() or not unread.errors.is_empty():
		return "the errors stayed after a good load"
	return ""


# --- Placeholders ---

func test_a5_a_value_a_constant_and_a_term_in_one_text() -> String:
	var names := _names_with({
		"all": "{who} has {iron} of {IRON_START} {term:iron}, {who}.",
		"term.iron": "Iron",
	})
	return _same(names.text("all", {"who": "Radu", "iron": 4}), "Radu has 4 of 0 Iron, Radu.")


func test_a5_braces_in_a_value_are_shown_as_typed() -> String:
	var names := _real_names()
	# The lord's name and a province's are both plain values.
	for typed: String in ["{blood}", "{term:iron}", "{ATTRIBUTE_MAX}", "{province}", "$1 \\1 %s"]:
		var message := _same(
			names.text("reason.not_enough_blood", {"cost": typed, "blood": 2}),
			"This costs %s Blood. You have 2." % typed)
		if message != "":
			return message
	var own := _names_with({"lord": "{name}: {blood}", "term.iron": "Iron"})
	for typed: String in ["{blood}", "{term:iron}"]:
		var message := _same(own.text("lord", {"name": typed, "blood": 2}), "%s: 2" % typed)
		if message != "":
			return message
	return ""


func test_a5_count_one_takes_the_text_for_one() -> String:
	var names := _names_with({
		"length": "{count} moons", "length.one": "One moon", "plain": "{count} in all",
	})
	var got := [
		names.text("length", {"count": 1}), names.text("length", {"count": 2}),
		names.text("plain", {"count": 1}), names.text("length", {"count": "1"}),
		names.tip("length", {"count": 1}), names.first(["none", "length"], {"count": 1}),
	]
	return _same(str(got), str(["One moon", "2 moons", "1 in all", "1 moons", "One moon", "One moon"]))


func test_a5_a_missing_key_is_shown_in_brackets() -> String:
	var names := _names_with({"a": "{term:iron}!"})
	print("  (the next five error lines are expected)")
	var got := [
		names.text("term.iron"), names.tip("b.c"), names.text("a"),
		names.first(["x.y", "y"]), names.first([]),
	]
	return _same(str(got), str(["[term.iron]", "[b.c]", "[term.iron]!", "[x.y]", "[]"]))


func test_first_takes_the_first_key_that_exists() -> String:
	var names := _real_names()
	var for_bounty := names.first(["reason.bounty.game_over", "reason.game_over"])
	var for_fear := names.first(["reason.bind_fear.game_over", "reason.game_over"])
	return _same(str([for_bounty, for_fear]), str(["The story has ended.", "The reign is over."]))


func test_a_change_has_its_sign_and_n_has_none() -> String:
	var names := _names_with({"a": "{change} {n}"})
	var got := [
		names.text("a", {"change": 3, "n": 3}), names.text("a", {"change": -2, "n": -2}),
		names.text("a", {"change": "+3", "n": "3"}),
	]
	return _same(str(got), str(["+3 3", "-2 2", "+3 3"]))


# --- The gloss and the date ---

func test_a6_the_gloss_can_be_switched_off_but_not_in_tips() -> String:
	var texts := {"a": "{term:stillness}"}
	texts.merge(TERMS)
	var names := _names_with(texts)
	var with_gloss := "Nemi\u0219carea (the Stillness)"
	var got := [names.text("a"), names.tip("a")]
	names.gloss = false
	got.append_array([names.text("a"), names.tip("a")])
	names.gloss = true
	got.append(names.text("a"))
	return _same(str(got),
		str([with_gloss, with_gloss, "Nemi\u0219carea", with_gloss, with_gloss]))


func test_a7_date() -> String:
	var names := _real_names()
	var table := {
		0: "June 986", 1: "July 986", 2: "August 986", 6: "December 986",
		7: "January 987", 12: "June 987", 605: "November 1036",
	}
	for months: int in table:
		var message := _same(names.date(months), table[months])
		if message != "":
			return "%d months: %s" % [months, message]
	var month := 6
	var year := 986
	for months in range(0, 1301):
		var wanted := "%s %d" % [TERMS["month.%d" % month], year]
		if names.date(months) != wanted:
			return "%d months: got %s, wanted %s" % [months, names.date(months), wanted]
		month += 1
		if month == 13:
			month = 1
			year += 1
	return ""


# --- The texts of the real file ---

func test_a8_every_placeholder_in_the_file_can_be_filled() -> String:
	var balance: Script = SimBalance
	var constants := balance.get_script_constant_map()
	var texts := _json(NAMES_PATH)
	var braces := RegEx.create_from_string("\\{([^{}]*)\\}")
	var value_name := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	for key: String in texts:
		var rest: String = texts[key]
		for found in braces.search_all(texts[key]):
			var word := found.get_string(1)
			rest = rest.replace(found.get_string(), "")
			if word.begins_with("term:"):
				if not texts.has("term." + word.trim_prefix("term:")):
					return "%s: there is no term for {%s}" % [key, word]
			elif value_name.search(word) == null and not constants.has(word):
				return "%s: {%s} is not a constant of SimBalance" % [key, word]
		if rest.contains("{") or rest.contains("}"):
			return "%s has a brace that belongs to no placeholder" % key
	return ""


func test_every_reason_has_the_sentence_of_its_spec() -> String:
	var names := _real_names()
	for key: String in REASONS:
		if not names.has(key):
			return "%s is missing from names.json" % key
		var shown := names.text(key, REASON_VALUES)
		for mark: String in ["{", "}", "[", "]"]:
			if shown.contains(mark):
				return "%s has %s in it: %s" % [key, mark, shown]
	return _compare(names, REASONS, REASON_VALUES)


func test_no_reason_has_a_number_typed_in() -> String:
	var texts := _json(NAMES_PATH)
	var digit := RegEx.create_from_string("[0-9]")
	for key: String in texts:
		if key.begins_with("reason.") and digit.search(texts[key]) != null:
			return "%s has a number in it: %s" % [key, texts[key]]
	return ""


# --- The runner ---

func test_a_test_can_wait_for_a_frame() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var node := Node.new()
	var seen := {"ready": false}
	node.ready.connect(func() -> void: seen["ready"] = true)
	tree.root.add_child(node)
	var before := Engine.get_process_frames()
	await tree.process_frame
	await tree.process_frame
	var passed := Engine.get_process_frames() - before
	node.free()
	if not seen["ready"]:
		return "a node added to the root did not become ready"
	if passed < 1:
		return "no frame went by"
	return ""


# --- Helpers ---

## Godot's own font, unable to borrow letters from the computer's fonts (P20).
func _font() -> FontFile:
	var font: FontFile = ThemeDB.fallback_font.duplicate()
	font.allow_system_fallback = false
	return font


func _first_missing(font: Font, shown: String, source: String) -> String:
	for letter in shown:
		if not font.has_char(letter.unicode_at(0)):
			return "%s (U+%04X) from %s is not in the font" % [letter, letter.unicode_at(0), source]
	return ""


## Everything A1 names: where it is from, to the text.
func _shown_texts() -> Dictionary:
	var texts := {"the letters of Romanian": ROMANIAN}
	var ascii := ""
	for code in range(0x20, 0x7F):
		ascii += char(code)
	texts["the characters U+0020 to U+007E"] = ascii
	for province: Dictionary in _json(PROVINCES_PATH)["provinces"]:
		for field: String in ["name", "suggested_name"]:
			if province[field] != null:
				texts["provinces.json: %s %s" % [province["id"], field]] = province[field]
	var names := _json(NAMES_PATH)
	for key: String in names:
		texts["names.json: %s" % key] = names[key]
	var events := _json(EVENTS_PATH)
	for event: Dictionary in events["events"]:
		texts["events.json: %s title" % event["id"]] = event["title"]
		texts["events.json: %s text" % event["id"]] = event["text"]
		for i: int in event["choices"].size():
			texts["events.json: %s choice %d" % [event["id"], i]] = event["choices"][i]["text"]
	for ending: String in events["endings"]:
		texts["events.json: %s" % ending] = events["endings"][ending]
	return texts


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _real_names() -> UiNames:
	var names := UiNames.new()
	names.load_file()
	return names


func _names_with(texts: Dictionary) -> UiNames:
	var names := UiNames.new()
	names.load_text(JSON.stringify(texts))
	return names


func _compare(names: UiNames, wanted: Dictionary, values: Dictionary) -> String:
	for key: String in wanted:
		if not names.has(key):
			return "%s is missing from names.json" % key
		var message := _same(names.text(key, values), wanted[key])
		if message != "":
			return "%s: %s" % [key, message]
	return ""


func _same(got: String, wanted: String) -> String:
	return "" if got == wanted else "got '%s', wanted '%s'" % [got, wanted]
