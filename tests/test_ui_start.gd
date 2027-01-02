extends RefCounted
## The first screen, the layout and everything that is only looked at: B1 to B10
## of hub/specs/play-screen.md, by real clicks and keys.

const UiHelper := preload("res://tests/ui_helper.gd")
const NAMES_PATH := "res://assets/data/names.json"
const PROVINCES_PATH := "res://assets/data/provinces.json"
const EVENTS_PATH := "res://assets/data/events.json"
const OPENING := "June 986\nYou wake in your hall. They already know to bar their doors."
## A corner of the map's background.
const NOWHERE := Vector2(3, 3)

## Every label of P6, P8 and P9 at the start, written out. ț is U+021B.
const AT_THE_START := {
	"DateLabel": "June 986",
	"ActionsLabel": "Actions left: 3",
	"MoonsLabel": "Moons awake: 0 of 36",
	"IronLabel": "Iron 0",
	"FoodLabel": "Food 0",
	"LordNameLabel": "Radu",
	"BodyLabel": "Body 5 of 10",
	"MindLabel": "Mind 5 of 10",
	"SoulLabel": "Soul 5 of 10",
	"BloodLabel": "Blood 2 of 5: Hungry",
	"TetherLabel": "Tether 7 of 10",
	"WoundLabel": "Not wounded",
	"FortificationLabel": "Hall fortified: 0 of 3",
	"SleepLengthLabel": "At your present Tether you would sleep 1 moon.",
	"SleepChanceLabel": "Nobody suspects where you sleep. As things stand you cannot be found.",
	"ProvinceNameLabel": "Severin",
	"ProvinceHeldLabel": "Held",
	"GripLabel": "Grip 9 of 9",
	"SuspicionLabel": "Suspicion 0 of 10",
	"PeopleLabel": "People 100",
	"PaysLabel": "Pays 3 Iron",
	"DefenceLabel": "Defence 3",
	"LastActionLabel": "",
	"LogText": OPENING,
}

## Every tooltip of P8 and P9 in the first game.
const TIPS := {
	"LordNameLabel": "Radu",
	"GripLabel": "Your hold on this province. It is yours at 9.",
	"SuspicionLabel": "How much they suspect you. At 10 they send hunters.",
	"PaysLabel": "Paid when a moon ends and you are awake, if you hold it. 1 more for every 50 people above 100.",
	"DefenceLabel": "The higher it is, the harder it is to bind, and the more Grip it takes to hold.",
	"BodyLabel": "For hunting, binding by fear and fighting.",
	"MindLabel": "For study, binding by bargain and hiding.",
	"SoulLabel": "For meditation, binding by awe and facing them down.",
	"BloodLabel": "It falls every moon. With none you are Starving and cannot feed gently.",
	"TetherLabel": "What still ties you to the living. The less is left, the longer you sleep in Nemi\u0219carea (the Stillness). With none you do not wake to anything you knew.",
	"WoundLabel": "",
	"SleepLengthLabel": "How long Nemi\u0219carea (the Stillness) would last if it began now. This moon ends first, and what happens in it can change both.",
	"SleepChanceLabel": "How long Nemi\u0219carea (the Stillness) would last if it began now. This moon ends first, and what happens in it can change both.",
}

## Name, held, Grip, pays and defence of each province at the start.
const PROVINCES := {
	"dolj": ["Dolj", "Not held", "Grip 0 of 5", "Pays 1 Food", "Defence 1"],
	"gorj": ["Gorj", "Not held", "Grip 0 of 9", "Pays 2 Iron", "Defence 3"],
	"mehedinti": ["Mehedin\u021Bi", "Not held", "Grip 0 of 7", "Pays 2 Iron and Food", "Defence 2"],
	"olt": ["Olt", "Not held", "Grip 0 of 5", "Pays 1 Food", "Defence 1"],
	"oltenia_plains": ["Oltenia Plains", "Not held", "Grip 0 of 3", "Pays 0 Food", "Defence 0"],
	"severin": ["Severin", "Held", "Grip 9 of 9", "Pays 3 Iron", "Defence 3"],
}


# --- The first screen ---

func test_b1_no_name_starts_nothing() -> String:
	var ui := UiHelper.new()
	await ui.open()
	var problem := _first_screen_problem(ui)
	if problem == "" and ui.text("NamePrompt") != "What were you called?":
		problem = "the prompt is '%s'" % ui.text("NamePrompt")
	if problem == "" and ui.viewport.gui_get_focus_owner() != ui.find("NameEdit"):
		problem = "the cursor is not in the field"
	# An Enter must not take the cursor out of the field either.
	for key: Key in [KEY_ENTER, KEY_SPACE, KEY_ENTER]:
		if key == KEY_SPACE:
			for i in 3:
				ui._send_key(key, 0x20)
		else:
			await ui.press(key)
		if problem == "":
			problem = _first_screen_problem(ui)
	if problem == "" and ui.text("NameEdit") != "   ":
		problem = "the field has '%s'" % ui.text("NameEdit")
	ui._send_key(KEY_NONE, "x".unicode_at(0))
	await ui.frame()
	if problem == "" and (ui.find("BeginButton").disabled or ui.text("NameHint") != ""):
		problem = "'%s' cannot begin" % ui.text("NameEdit")
	(ui.find("NameEdit") as LineEdit).clear()
	(ui.find("NameEdit") as LineEdit).text_changed.emit("")  # clear() does not send it
	if problem == "" and await ui.click("BeginButton"):
		problem = "the disabled button works"
	if problem == "" and ui.main.engine.phase != "none":
		problem = "a game was started"
	ui.close()
	return problem


func test_b2_a_name_has_24_characters() -> String:
	var ui := UiHelper.new()
	await ui.open()
	await ui.type("abcdefghijklmnopqrstuvwxyzabcd")
	var typed := ui.text("NameEdit")
	var edit: LineEdit = ui.find("NameEdit")
	edit.clear()
	edit.insert_text_at_caret("abcdefghijklmnopqrstuvwxyzabcd")  # as pasting does
	var pasted := edit.text
	edit.clear()
	var long_name := "W".repeat(24)
	await ui.start(long_name)
	var label: Label = ui.find("LordNameLabel")
	var width := label.get_theme_font("font").get_string_size(
			long_name, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	var problem := ""
	if typed != "abcdefghijklmnopqrstuvwx" or pasted != typed:
		problem = "typed '%s', pasted '%s'" % [typed, pasted]
	elif ui.main.engine.lord_name != long_name or label.tooltip_text != long_name:
		problem = "the lord is '%s', the tooltip '%s'" % [
			ui.main.engine.lord_name, label.tooltip_text]
	elif width <= label.size.x or label.get_line_count() != 1 \
			or label.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS:
		problem = "the name is not cut: %s wide in %s" % [width, label.size]
	elif ui.find("LordPanel").size.x != 300:
		problem = "the panel is %s wide" % ui.find("LordPanel").size.x
	ui.close()
	return problem


func test_b3_enter_begins_and_names_are_never_markup() -> String:
	var ui := UiHelper.new()
	var problem := ""
	for typed: String in ["  Radu ", "{blood}", "[b]x[/b]", "{term:iron}", "\u0218tefan %s"]:
		await ui.open()
		await ui.type(typed)
		await ui.press(KEY_ENTER)
		var wanted := typed.strip_edges()
		if ui.main.engine.lord_name != wanted or ui.text("LordNameLabel") != wanted:
			problem = "'%s' gives '%s', shown as '%s'" % [
				typed, ui.main.engine.lord_name, ui.text("LordNameLabel")]
		elif not ui.shown("PlayArea") or ui.shown("StartScreen") or ui.shown("ErrorScreen"):
			problem = "after '%s' the play area is not shown alone" % typed
		ui.close()
		if problem != "":
			break
	return problem


# --- The numbers ---

func test_b4_the_starting_state() -> String:
	var ui := UiHelper.new()
	await ui.open()
	await ui.start()
	var problem := _compare(ui, AT_THE_START)
	for name: String in TIPS:
		if problem == "" and ui.find(name).tooltip_text != TIPS[name]:
			problem = "the tooltip of %s is '%s'" % [name, ui.find(name).tooltip_text]
		# A label that ignores the mouse never shows its tooltip.
		if problem == "" and ui.find(name).mouse_filter == Control.MOUSE_FILTER_IGNORE:
			problem = "%s has no tooltip, because it ignores the mouse" % name
	if problem == "" and ui.find("MapView").selected != "severin":
		problem = "'%s' is chosen" % ui.find("MapView").selected
	for name: String in ["StarvingLabel", "HunterWarningLabel", "HoverPanel"]:
		if problem == "" and ui.shown(name):
			problem = "%s is shown" % name
	if problem == "" and (ui.main.rng == null or ui.main.rng != ui.main.engine.rng):
		problem = "rng is not the generator of the game"
	if problem == "" and ui.find("LogText").bbcode_enabled:
		problem = "the log reads markup"
	ui.close()
	return problem


func test_b4_a_changed_state() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	await ui.start()
	main.engine.months_passed = 7
	main.engine.waking_moons_ended = 5
	main.engine.actions_left = 1
	main.engine.iron = 12
	main.engine.food = 4
	main.engine.fortification = 2
	main.engine.lord.body = 8
	main.engine.lord.mind = 0
	main.engine.lord.soul = 10
	main.engine.lord.blood = 0
	main.engine.lord.tether = 0
	main.engine.lord.wounded = true
	main.engine.lord.starving_moons = 2
	main.engine.map.provinces["severin"]["people"] = 1234
	main.engine.map.provinces["severin"]["grip"] = 12
	main.refresh()
	var problem := _compare(ui, {
		"DateLabel": "January 987",
		"ActionsLabel": "Actions left: 1",
		"MoonsLabel": "Moons awake: 5 of 36",
		"IronLabel": "Iron 12",
		"FoodLabel": "Food 4",
		"BodyLabel": "Body 8 of 10",
		"MindLabel": "Mind 0 of 10",
		"SoulLabel": "Soul 10 of 10",
		"BloodLabel": "Blood 0 of 5: Starving",
		"TetherLabel": "Tether 0 of 10",
		"WoundLabel": "Wounded",
		"StarvingLabel": "Starving moons: 2 of 3",
		"FortificationLabel": "Hall fortified: 2 of 3",
		"SleepLengthLabel": "At your present Tether you would sleep 12,000 moons.",
		"PeopleLabel": "People 1234",
		"GripLabel": "Grip 12 of 9",
	})
	var tips := {
		"WoundLabel": "10 less against hunters. Another wound destroys you. A sleep that nobody disturbs heals it.",
		"StarvingLabel": "Moons in a row that ended without Blood. At 3, Nemi\u0219carea (the Stillness) takes you.",
	}
	for name: String in tips:
		if problem == "" and ui.find(name).tooltip_text != tips[name]:
			problem = "the tooltip of %s is '%s'" % [name, ui.find(name).tooltip_text]
	if problem == "" and ui.find("MapView").labels["severin"]["lines"][1] != "Grip 12/9":
		problem = "the map was not refreshed"
	ui.close()
	return problem


func test_b5_the_sleep() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	await ui.start()
	var problem := ""
	var wanted := {10: "1 moon", 9: "1 moon", 8: "1 moon", 7: "1 moon", 6: "1 moon",
		5: "3 moons", 4: "6 moons", 3: "12 moons", 2: "60 moons", 1: "600 moons"}
	for tether: int in wanted:
		main.engine.lord.tether = tether
		main.refresh()
		var line := "At your present Tether you would sleep %s." % wanted[tether]
		if ui.text("SleepLengthLabel") != line \
				or int(wanted[tether]) != SimStillness.preview(main.engine)["length"]:
			problem = "Tether %d: %s" % [tether, ui.text("SleepLengthLabel")]
			break
	var chances := {
		4: "Chance of being found: 4% each moon, falling as Suspicion fades.",
		0: "Nobody suspects where you sleep. As things stand you cannot be found.",
	}
	for suspicion: int in chances:
		main.engine.map.provinces["severin"]["suspicion"] = suspicion
		main.refresh()
		if problem == "":
			problem = _compare(ui, {"SleepChanceLabel": chances[suspicion]})
	ui.close()
	return problem


# --- The map ---

func test_b6_choosing_and_hovering() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	await ui.start()
	var problem := ""
	# Severin last, because it is chosen already.
	for id: String in PROVINCES:
		await ui.click_at(_point_of(ui, id))
		if problem == "":
			problem = _province_problem(ui, id)
	await ui.move_to(_point_of(ui, "dolj"))
	var dolj: Array = PROVINCES["dolj"]
	if problem == "":
		problem = _province_problem(ui, "severin")
	if problem == "" and not ui.shown("HoverPanel"):
		problem = "the hover panel is not shown"
	if problem == "":
		problem = _compare(ui, {
			"HoverNameLabel": dolj[0], "HoverHeldLabel": dolj[1], "HoverGripLabel": dolj[2],
			"HoverSuspicionLabel": "Suspicion 0 of 10", "HoverPeopleLabel": "People 100",
			"HoverPaysLabel": dolj[3], "HoverDefenceLabel": dolj[4]})
	main.engine.map.provinces["dolj"]["grip"] = 2
	main.refresh()
	if problem == "":
		problem = _compare(ui, {"HoverGripLabel": "Grip 2 of 5"})
	# The panel lets the mouse through: what is behind it is hovered.
	var behind := ui.middle(ui.find("HoverPanel"))
	await ui.move_to(behind)
	var map_view: MapView = ui.find("MapView")
	var fit := MapPicker.fit(main.picker.part_in_view, map_view.size)
	if problem == "" and map_view.hovered != main.picker.pick(
			behind - map_view.global_position, fit["scale"], fit["offset"]):
		problem = "behind the hover panel '%s' is hovered" % map_view.hovered

	await ui.move_to(_point_of(ui, "dolj"))
	await ui.move_to(map_view.global_position + NOWHERE)
	if problem == "" and ui.shown("HoverPanel"):
		problem = "the hover panel is shown over nothing"
	await ui.move_to(_point_of(ui, "dolj"))
	await ui.move_to(ui.middle(ui.find("LordPanel")))
	if problem == "" and ui.shown("HoverPanel"):
		problem = "the hover panel is shown with the mouse off the map"

	await ui.click_at(map_view.global_position + NOWHERE)
	if problem == "":
		problem = _compare(ui, {"ProvinceNameLabel": "Choose a province on the map."})
	for name: String in ["ProvinceHeldLabel", "GripLabel", "SuspicionLabel", "PeopleLabel",
			"PaysLabel", "DefenceLabel", "HunterWarningLabel"]:
		if problem == "" and ui.shown(name):
			problem = "%s is shown with nothing chosen" % name
	main.refresh()
	await ui.click_at(_point_of(ui, "olt"))
	if problem == "":
		problem = _province_problem(ui, "olt")
	ui.close()
	return problem


func test_b6_looking_changes_nothing_in_the_game() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	await ui.start()
	main.rng.seed = 986
	main.engine.add_entry({"kind": "note", "what": "woke", "province": "", "why": "waking"})
	var before := _snapshot(main)
	for id: String in PROVINCES:
		await ui.move_to(_point_of(ui, id))
		await ui.click_at(_point_of(ui, id))
		main.refresh()
	await ui.click_at(ui.find("MapView").global_position + NOWHERE)
	main.refresh()
	var after := _snapshot(main)
	ui.close()
	return "" if before == after else "before %s, after %s" % [before, after]


func test_b7_the_warning_at_full_suspicion() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	await ui.start()
	await ui.click_at(_point_of(ui, "gorj"))
	var problem := ""
	for suspicion: int in [9, 10, 9]:
		main.engine.map.provinces["gorj"]["suspicion"] = suspicion
		main.refresh()
		if problem == "" and ui.shown("HunterWarningLabel") != (suspicion == 10):
			problem = "at %d the warning is wrong" % suspicion
		if problem == "":
			problem = _compare(ui, {"SuspicionLabel": "Suspicion %d of 10" % suspicion})
		if problem == "" and suspicion == 10:
			problem = _compare(ui, {"HunterWarningLabel":
				"Hunters will come from here when the moon ends, unless you bring this below 10 first."})
	# Another province that is at 10 does not warn here.
	main.engine.map.provinces["olt"]["suspicion"] = 10
	main.refresh()
	if problem == "" and ui.shown("HunterWarningLabel"):
		problem = "the warning is shown for another province"
	ui.close()
	return problem


# --- The layout ---

func test_b8_the_map_takes_the_rest() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	await ui.start("W".repeat(24))
	await ui.click_at(_point_of(ui, "mehedinti"))
	# The fullest panels there are so far.
	main.engine.lord.wounded = true
	main.engine.lord.starving_moons = 2
	main.engine.map.provinces["severin"]["suspicion"] = 4
	main.engine.map.provinces["mehedinti"]["suspicion"] = 10
	main.refresh()
	var problem := ""
	for size: Vector2i in [Vector2i(1440, 900), Vector2i(1600, 900), Vector2i(1440, 1100)]:
		ui.viewport.size = size
		await ui.frame()
		await ui.frame()
		await ui.move_to(_point_of(ui, "oltenia_plains"))
		var width := float(size.x)
		var height := float(size.y)
		var wanted := {
			"TopPanel": Rect2(0, 0, width, 48),
			"LordPanel": Rect2(0, 48, 300, height - 208),
			"MapView": Rect2(300, 48, width - 660, height - 208),
			"ProvincePanel": Rect2(width - 360, 48, 360, height - 208),
			"LogPanel": Rect2(0, height - 160, width, 160),
		}
		for name: String in wanted:
			if problem == "" and ui.find(name).get_global_rect() != wanted[name]:
				problem = "at %s %s is at %s" % [size, name, ui.find(name).get_global_rect()]
		if problem == "":
			problem = _outside_problem(ui, Rect2(Vector2.ZERO, size))
		if problem == "" and not ui.shown("HoverPanel"):
			problem = "at %s the hover panel is not shown" % size
		if problem == "" and (ui.find("MapView").selected != "mehedinti"
				or ui.text("ProvinceNameLabel") != PROVINCES["mehedinti"][0]):
			problem = "at %s the choice is lost" % size
	ui.close()
	return problem


func test_b8_the_window_settings() -> String:
	var wanted := {
		"display/window/size/viewport_width": 1440,
		"display/window/size/viewport_height": 900,
		"display/window/size/mode": 2,
		"display/window/stretch/mode": "canvas_items",
		"display/window/stretch/aspect": "expand",
	}
	for setting: String in wanted:
		if ProjectSettings.get_setting(setting) != wanted[setting]:
			return "%s is %s" % [setting, ProjectSettings.get_setting(setting)]
	var ui := UiHelper.new()
	var main := await ui.open()
	var least := main.get_window().min_size
	ui.close()
	return "" if least == Vector2i(1152, 720) else "the window can be %s" % least


func test_b8_long_tooltips_wrap() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	for tip_text: String in TIPS.values():
		var tip := TipLabel.wrapped_tip(tip_text)
		tree.root.add_child(tip)  # only there does it know its font
		await tree.process_frame
		var least := tip.get_combined_minimum_size()
		var lines := tip.get_line_count()
		var shown := tip.text
		tip.free()
		if shown != tip_text or least.x > TipLabel.TIP_WIDTH:
			return "'%s' is %s wide" % [tip_text, least.x]
		if (tip_text.length() > 80 and lines < 2) or least.y > 120:
			return "'%s' has %d lines and is %s high" % [tip_text, lines, least.y]
	return ""


func test_b8_every_name_is_there_once() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	var counts := {}
	for node in main.find_children("*", "", true, false):
		if node.owner != main:
			continue  # the parts Godot gives its own controls
		counts[str(node.name)] = counts.get(str(node.name), 0) + 1
	ui.close()
	for name: String in counts:
		if counts[name] > 1:
			return "%d nodes are called %s" % [counts[name], name]
	return "" if counts.size() > 40 else "only %d nodes" % counts.size()


# --- The data ---

func test_b9_bad_data_shows_only_the_errors() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	var problem := ""
	print("  (the next error lines about the data are expected)")
	var cases := [
		[main.names, NAMES_PATH, '{"a": 1, "b": 2}',
			["names.json: a is not a text", "names.json: b is not a text"]],
		[main.engine.map, PROVINCES_PATH, "[]",
			["provinces.json: not a map file (not an object)",
			"regions.png: not checked, the province data is invalid"]],
		[main.engine.events, EVENTS_PATH, "nonsense", []],
	]
	for case: Array in cases:
		var loader: RefCounted = case[0]
		loader.load_text(case[2])
		var lines: Array = case[3] if not case[3].is_empty() else loader.errors.duplicate()
		main.check_data()
		await ui.frame()
		if problem == "" and lines.is_empty():
			problem = "%s loaded without errors" % case[1]
		if problem == "" and (not ui.shown("ErrorScreen") or ui.shown("StartScreen")
				or ui.shown("PlayArea")):
			problem = "%s: the error screen is not shown alone" % case[1]
		if problem == "":
			problem = _compare(ui, {"ErrorTitle": "The game data cannot be used.",
				"ErrorList": "\n".join(lines)})
		main.refresh()  # must not fail without words or provinces
		loader.load_text(FileAccess.get_file_as_string(case[1]))
		main.check_data()
		await ui.frame()
		if problem == "":
			problem = _first_screen_problem(ui)
	await ui.start()
	if problem == "":
		problem = _compare(ui, AT_THE_START)
	await ui.click_at(_point_of(ui, "dolj"))
	if problem == "":
		problem = _province_problem(ui, "dolj")
	ui.close()
	return problem


func test_b9_a_game_that_is_refused() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	print("  (the next error line, bad_event_data, is expected)")
	main.engine.events.load_text("nonsense")
	await ui.start()
	var problem := _compare(ui, {"ErrorList": "bad_event_data"})
	if problem == "" and (not ui.shown("ErrorScreen") or ui.shown("StartScreen")
			or ui.shown("PlayArea")):
		problem = "the error screen is not shown alone"
	ui.close()
	return problem


func test_b10_every_word_comes_from_the_data() -> String:
	var typed_in := RegEx.create_from_string(
			"(?m)^(text|tooltip_text|placeholder_text) = (?!\"\"$)")
	var scenes := _files_in("res://scenes", ".tscn")
	if scenes.is_empty():
		return "there are no scenes"
	for path in scenes:
		if typed_in.search(FileAccess.get_file_as_string(path)) != null:
			return "%s has a text" % path

	var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NAMES_PATH))
	for key: String in texts:
		texts[key] += "#"
	var marked := JSON.stringify(texts)
	var ui := UiHelper.new()
	var main := await ui.open()
	main.names.load_text(marked)
	main.refresh()
	var problem := _unmarked_problem(ui, 3)
	main.names.load_file()
	await ui.start()
	main.engine.lord.wounded = true
	main.engine.lord.starving_moons = 1
	main.engine.map.provinces["severin"]["suspicion"] = 10
	await ui.move_to(_point_of(ui, "dolj"))
	main.names.load_text(marked)
	main.refresh()
	if problem == "":
		problem = _unmarked_problem(ui, 30)
	await ui.click_at(ui.find("MapView").global_position + NOWHERE)
	main.refresh()
	if problem == "":
		problem = _unmarked_problem(ui, 15)
	ui.close()
	return problem


func test_no_script_of_the_interface_knows_a_province() -> String:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROVINCES_PATH))
	for path in _files_in("res://scripts/ui", ".gd"):
		var source := FileAccess.get_file_as_string(path)
		for province: Dictionary in data["provinces"]:
			for word: Variant in [province["id"], province["name"], province["suggested_name"]]:
				if word != null and RegEx.create_from_string("(?i)\\b%s\\b" % word).search(source):
					return "%s has the word %s" % [path, word]
	return ""


# --- A second game ---

func test_a_second_game_has_nothing_of_the_first() -> String:
	var ui := UiHelper.new()
	var main := await ui.open()
	await ui.start("Vlad")
	var first_rng := main.rng
	main.names.gloss = false
	main.engine.iron = 9
	main.engine.months_passed = 30
	main.engine.lord.blood = 5
	ui.find("LogText").text += "\nsomething"
	ui.find("LastActionLabel").text = "something"
	await ui.click_at(_point_of(ui, "olt"))
	main.check_data()
	(ui.find("NameEdit") as LineEdit).clear()
	await ui.start("Radu")
	var problem := _compare(ui, AT_THE_START)
	if problem == "" and ui.find("MapView").selected != "severin":
		problem = "'%s' is chosen" % ui.find("MapView").selected
	if problem == "" and not main.names.gloss:
		problem = "the gloss is still off"
	if problem == "" and main.rng == first_rng:
		problem = "the generator is the old one"
	ui.close()
	return problem


# --- Helpers ---

func _first_screen_problem(ui: UiHelper) -> String:
	if not ui.shown("StartScreen") or ui.shown("PlayArea") or ui.shown("ErrorScreen"):
		return "the first screen is not shown alone"
	if not ui.find("BeginButton").disabled or ui.text("BeginButton") != "Begin":
		return "without a name the button is enabled, or reads '%s'" % ui.text("BeginButton")
	return _compare(ui, {"NameHint": "A lord needs a name."})


## The first label that has another text, or is hidden although it has one.
func _compare(ui: UiHelper, wanted: Dictionary) -> String:
	for name: String in wanted:
		if ui.text(name) != wanted[name]:
			return "%s is '%s', not '%s'" % [name, ui.text(name), wanted[name]]
		if not ui.shown(name):
			return "%s is not shown" % name
	return ""


func _province_problem(ui: UiHelper, id: String) -> String:
	var wanted: Array = PROVINCES[id]
	if ui.find("MapView").selected != id:
		return "%s is not chosen" % id
	return _compare(ui, {
		"ProvinceNameLabel": wanted[0], "ProvinceHeldLabel": wanted[1], "GripLabel": wanted[2],
		"SuspicionLabel": "Suspicion 0 of 10", "PeopleLabel": "People 100",
		"PaysLabel": wanted[3], "DefenceLabel": wanted[4]})


## Where the label point of a province is on the canvas (map.md, M11).
func _point_of(ui: UiHelper, id: String) -> Vector2:
	var map_view := ui.find("MapView")
	var fit := MapPicker.fit(ui.main.picker.part_in_view, map_view.size)
	var pixel: Array = ui.main.engine.map.provinces[id]["label_point"]
	return map_view.global_position + fit["offset"] \
			+ (Vector2(pixel[0], pixel[1]) + Vector2(0.5, 0.5)) * fit["scale"]


func _snapshot(main: MainScreen) -> Dictionary:
	var engine := main.engine
	var lord := {}
	for property in engine.lord.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["type"] != TYPE_CALLABLE:
			lord[property["name"]] = engine.lord.get(property["name"])
	return {
		"lord": lord,
		"provinces": engine.map.provinces.duplicate(true),
		"stores": [engine.iron, engine.food, engine.fortification, engine.actions_left],
		"time": [engine.months_passed, engine.waking_moons_ended, engine.phase, engine.pending],
		"log": engine.log.duplicate(true),
		"rng": main.rng.state,
	}


func _outside_problem(ui: UiHelper, canvas: Rect2) -> String:
	for node in ui.main.find_children("*", "Control", true, false):
		var control: Control = node
		if control.is_visible_in_tree() and not canvas.encloses(control.get_global_rect()):
			return "%s is at %s, outside %s" % [
				control.name, control.get_global_rect(), canvas.size]
	return ""


## Checks the labels and buttons that are shown, of which there are at least
## `least` with a letter in them.
func _unmarked_problem(ui: UiHelper, least: int) -> String:
	var letter := RegEx.create_from_string("\\p{L}")
	var only_names := [ui.main.engine.lord_name]
	for province: Dictionary in ui.main.engine.map.provinces.values():
		only_names.append(province["name"])
	var checked := 0
	for node in ui.main.find_children("*", "Control", true, false):
		if not (node is Label or node is Button) or not node.is_visible_in_tree():
			continue
		if letter.search(node.text) == null:
			continue
		checked += 1
		if not node.text.contains("#") and not only_names.has(node.text):
			return "%s has words of its own: '%s'" % [node.name, node.text]
	return "" if checked >= least else "only %d texts were checked" % checked


func _files_in(folder: String, ending: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(ending):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_files_in(folder.path_join(inner), ending))
	return found
