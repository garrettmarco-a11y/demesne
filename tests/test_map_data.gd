extends RefCounted
## SimMap and the two files it stands on: tests D1 to D7 of hub/specs/map.md.
## Each test returns "" to pass, or a message to fail.

const DATA_PATH := "res://assets/data/provinces.json"
const IDS := ["dolj", "gorj", "mehedinti", "olt", "oltenia_plains", "severin"]
## M2: name, colour, label point.
const STAGE_1 := {
	"dolj": ["Dolj", [0, 183, 255], [200, 668]],
	"gorj": ["Gorj", [0, 255, 187], [651, 333]],
	"mehedinti": ["Mehedin\u021bi", [255, 242, 0], [269, 469]],
	"olt": ["Olt", [102, 0, 255], [409, 745]],
	"oltenia_plains": ["Oltenia Plains", [225, 97, 97], [441, 587]],
	"severin": ["Severin", [0, 17, 255], [210, 215]],
}
const NEIGHBORS := {
	"dolj": ["mehedinti", "olt", "oltenia_plains"],
	"gorj": ["severin"],
	"mehedinti": ["dolj", "oltenia_plains", "severin"],
	"olt": ["dolj", "oltenia_plains"],
	"oltenia_plains": ["dolj", "mehedinti", "olt"],
	"severin": ["gorj", "mehedinti"],
}
const MANY_HOMES := "provinces.json: needs exactly one home among the loaded provinces"


func test_d1_real_file_loads() -> String:
	var map := SimMap.new()
	var errors := map.load_file()
	if not errors.is_empty() or not map.errors.is_empty():
		return "errors: %s" % [errors]
	if map.map_size != Vector2i(1536, 1024):
		return "map_size is %s" % map.map_size
	if map.ids != IDS:
		return "ids are %s" % [map.ids]
	if map.provinces.keys() != IDS:
		return "provinces are %s" % [map.provinces.keys()]
	for id in IDS:
		var province: Dictionary = map.provinces[id]
		var found := [province["name"], province["color_key"], province["label_point"]]
		if found != STAGE_1[id]:
			return "%s is %s" % [id, found]
		if province["home"] != (id == "severin"):
			return "%s: home is %s" % [id, province["home"]]
		for key in ["people", "grip", "suspicion"]:
			if not (province[key] is int and province[key] == 0):
				return "%s: %s is %s after loading" % [id, key, province[key]]
	return ""


func test_d2_neighbours_and_regions() -> String:
	var map := SimMap.new()
	map.load_file()
	for id in IDS:
		if map.provinces[id]["neighbors"] != NEIGHBORS[id]:
			return "%s has neighbours %s" % [id, map.provinces[id]["neighbors"]]
	if map.regions.size() != 24:
		return "%d regions" % map.regions.size()
	var entries: Array = _real_data()["provinces"]
	for i in entries.size():
		for key in ["id", "stage_1"]:
			if map.regions[i][key] != entries[i][key]:
				return "region %d: %s is %s" % [i, key, map.regions[i][key]]
	return ""


func test_d3_whole_numbers_and_letters() -> String:
	var map := SimMap.new()
	map.load_file()
	for id in map.ids:
		var province: Dictionary = map.provinces[id]
		var numbers: Array = [province["yield"], province["defence"]]
		numbers.append_array(province["color_key"])
		numbers.append_array(province["label_point"])
		if numbers.size() != 7 or not numbers.all(func(n: Variant) -> bool: return n is int):
			return "%s: not all int: %s" % [id, numbers]
	for region in map.regions:
		var numbers: Array = region["color_key"] + region["label_point"]
		if numbers.size() != 5 or not numbers.all(func(n: Variant) -> bool: return n is int):
			return "%s: not all int: %s" % [region["id"], numbers]
	var name: String = map.provinces["mehedinti"]["name"]
	if name.unicode_at(name.length() - 2) != 0x021B or not name.ends_with("i"):
		return "the name is %s" % name
	return ""


func test_d4_row_1_unreadable_file() -> String:
	var map := SimMap.new()
	map.load_file()
	map.load_file("res://assets/data/no_such_file.json")
	if map.errors != ["provinces.json: cannot be read"]:
		return "errors: %s" % [map.errors]
	return _not_empty(map)


func test_d4_row_2_not_a_map_file() -> String:
	var no_size := _real_data()
	no_size.erase("map_size")
	var zero_size := _real_data()
	zero_size["map_size"] = [1536, 0]
	var broken_size := _real_data()
	broken_size["map_size"] = [1536.5, 1024]
	var no_array := _real_data()
	no_array["provinces"] = {}
	var size_text := "map_size is not two whole numbers above 0"
	var cases := [
		["", "not JSON"],
		["{\"map_size\": [", "not JSON"],
		["[1, 2]", "not an object"],
		[JSON.stringify(no_size), size_text],
		[JSON.stringify(zero_size), size_text],
		[JSON.stringify(broken_size), size_text],
		[JSON.stringify(no_array), "provinces is not an array"],
	]
	for case in cases:
		var map := SimMap.new()
		map.load_text(case[0])
		if map.errors != ["provinces.json: not a map file (%s)" % case[1]]:
			return "wanted '%s', got %s" % [case[1], map.errors]
	return ""


func test_d4_row_3_bad_fields() -> String:
	# A wrong type for each field, then out of range and not whole.
	var cases := [
		["id", 7], ["id", ""], ["stage_1", "yes"], ["color_key", [1, 2]],
		["label_point", "here"], ["neighbors", "gorj"], ["neighbors", [1]],
		["name", null], ["name", ""], ["resource", "gold"], ["resource", null],
		["yield", "1"], ["yield", true], ["defence", null], ["home", "yes"],
		["yield", 1.5], ["yield", -1], ["defence", -1], ["defence", 0.5],
		["color_key", [0, 183, 256]], ["color_key", [0, 183, -1]], ["color_key", [0, 183, 0.5]],
		["label_point", [1536, 668]], ["label_point", [200, 1024]],
		["label_point", [-1, 668]], ["label_point", [200.5, 668]],
	]
	for case in cases:
		var data := _real_data()
		_entry(data, "dolj")[case[0]] = case[1]
		var label := "#0" if case[0] == "id" else "dolj"
		var problem := _expect(data, "%s: bad or missing %s" % [label, case[0]])
		if problem != "":
			return "%s = %s: %s" % [case[0], case[1], problem]
	for field in ["id", "stage_1", "color_key", "label_point", "neighbors",
			"name", "resource", "yield", "defence"]:
		var data := _real_data()
		_entry(data, "dolj").erase(field)
		var label := "#0" if field == "id" else "dolj"
		var problem := _expect(data, "%s: bad or missing %s" % [label, field])
		if problem != "":
			return "without %s: %s" % [field, problem]
	return ""


func test_d4_row_3_something_else_than_a_region() -> String:
	var data := _real_data()
	data["provinces"].append("nonsense")
	return _expect(data, "#24: bad or missing id")


func test_d4_row_3_leaves_the_region_out_of_later_checks() -> String:
	# Its id still counts as known, and nobody is blamed for naming it.
	var data := _real_data()
	_entry(data, "dolj")["yield"] = 1.5
	_entry(data, "dolj")["color_key"] = [0, 0, 0]
	return _expect_only(data, ["dolj: bad or missing yield"])


func test_d4_row_4_id_used_twice() -> String:
	var data := _real_data()
	_entry(data, "gorj")["id"] = "dolj"
	return _expect(data, "dolj: id used twice")


func test_d4_row_5_same_colour() -> String:
	var data := _real_data()
	_entry(data, "gorj")["color_key"] = _entry(data, "dolj")["color_key"]
	return _expect_only(data, ["gorj: same colour as dolj"])


func test_d4_row_6_black() -> String:
	var data := _real_data()
	_entry(data, "gorj")["color_key"] = [0, 0, 0]
	return _expect_only(data, ["gorj: black cannot be a region's colour"])


func test_d4_row_7_unknown_neighbour() -> String:
	var data := _real_data()
	_entry(data, "gorj")["neighbors"].append("atlantis")
	return _expect_only(data, ["gorj: unknown neighbour atlantis"])


func test_d4_row_8_own_neighbour() -> String:
	var data := _real_data()
	_entry(data, "gorj")["neighbors"].append("gorj")
	return _expect_only(data, ["gorj: is its own neighbour"])


func test_d4_row_9_neighbour_twice() -> String:
	var data := _real_data()
	_entry(data, "gorj")["neighbors"].append("severin")
	return _expect_only(data, ["gorj: neighbour severin listed twice"])


func test_d4_row_10_not_pointing_back() -> String:
	var data := _real_data()
	_entry(data, "olt")["neighbors"].erase("dolj")
	return _expect_only(data, ["dolj: olt does not list it as a neighbour"])


func test_d4_row_11_nothing_to_load() -> String:
	# Without any loaded province, row 12 is skipped.
	var data := _real_data()
	for entry in data["provinces"]:
		entry["stage_1"] = false
	return _expect_only(data, ["provinces.json: no province to load"])


func test_d4_row_12_homes() -> String:
	var none := _real_data()
	_entry(none, "severin").erase("home")
	var two := _real_data()
	_entry(two, "dolj")["home"] = true
	var not_loaded := _real_data()
	_entry(not_loaded, "severin").erase("home")
	_entry(not_loaded, "teleorman")["home"] = true
	for data in [none, two, not_loaded]:
		var problem := _expect_only(data, [MANY_HOMES])
		if problem != "":
			return problem
	return ""


func test_d5_two_faults_in_table_order() -> String:
	# The later row is broken in the earlier region, so file order would be wrong.
	var data := _real_data()
	_entry(data, "dolj")["neighbors"].append("dolj")
	_entry(data, "severin")["color_key"] = [0, 0, 0]
	var map := SimMap.new()
	map.load_file()
	map.load_text(JSON.stringify(data))
	var wanted := ["severin: black cannot be a region's colour", "dolj: is its own neighbour"]
	if map.errors != wanted:
		return "errors: %s" % [map.errors]
	var problem := _not_empty(map)
	if problem != "":
		return problem
	var again := map.load_text(FileAccess.get_file_as_string(DATA_PATH))
	if not again.is_empty() or not map.errors.is_empty():
		return "the good text gives %s" % [again]
	return "" if map.ids == IDS and map.regions.size() == 24 else "the good text did not load"


func test_d6_null_is_allowed_only_where_not_loaded() -> String:
	var data := _real_data()
	var nulls := 0
	for entry in data["provinces"]:
		if not entry["stage_1"] and (entry["name"] == null or entry["defence"] == null):
			nulls += 1
	if nulls == 0:
		return "the file has no null to test with"
	var map := SimMap.new()
	map.load_text(JSON.stringify(data))
	if not map.errors.is_empty():
		return "errors: %s" % [map.errors]
	_entry(data, "olt")["name"] = null
	_entry(data, "olt")["defence"] = null
	return _expect_only(data, ["olt: bad or missing name", "olt: bad or missing defence"])


func test_d7_no_data_in_code() -> String:
	var files := _files_under("res://scripts") + _files_under("res://scenes")
	var map_files := 0
	var words := IDS.duplicate()
	for id in IDS:
		words.append(STAGE_1[id][0])
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		for forbidden in ["hub/", "walachia_visual"]:
			if text.contains(forbidden):
				return "%s contains %s" % [path, forbidden]
		if not (path.get_file().begins_with("map") and path.ends_with(".gd")):
			continue
		map_files += 1
		for word in words:
			if _has_word(text, word):
				return "%s contains %s" % [path, word]
	if map_files < 2:
		return "found %d map scripts" % map_files
	return "" if _has_word("an Olt.", "Olt") and not _has_word("Revolt", "olt") \
			else "the search for words is wrong"


func _real_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))


func _entry(data: Dictionary, id: String) -> Dictionary:
	for entry in data["provinces"]:
		if entry["id"] == id:
			return entry
	return {}


func _expect(data: Dictionary, error: String) -> String:
	var map := SimMap.new()
	var errors := map.load_text(JSON.stringify(data))
	if not errors.has(error) or map.errors != errors:
		return "wanted '%s', got %s" % [error, errors]
	return _not_empty(map)


func _expect_only(data: Dictionary, wanted: Array) -> String:
	var map := SimMap.new()
	map.load_text(JSON.stringify(data))
	if map.errors != wanted:
		return "wanted %s, got %s" % [wanted, map.errors]
	return _not_empty(map)


func _not_empty(map: SimMap) -> String:
	if map.ids.is_empty() and map.provinces.is_empty() and map.regions.is_empty():
		return ""
	return "something is held after an error"


func _has_word(text: String, word: String) -> bool:
	var regex := RegEx.create_from_string("(?<![\\p{L}\\p{N}_])%s(?![\\p{L}\\p{N}_])" % word)
	return regex.search(text) != null


func _files_under(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd") or file.ends_with(".tscn"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_files_under(folder.path_join(inner)))
	return found
