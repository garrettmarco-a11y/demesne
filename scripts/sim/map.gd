class_name SimMap
extends RefCounted
## The provinces: loads and checks provinces.json, and holds each loaded
## province's data and state. See hub specs, map.md sections 2 (M3 to M5).
## It never touches the image; MapPicker does.

const FILE_LABEL := "provinces.json"
const RESOURCES: Array[String] = ["iron", "food", "goods"]
const COLOR_MAX := 255
## The largest whole number a float (and so JSON in Godot) holds exactly.
const WHOLE_MAX := 9007199254740991.0
## Vector2i holds 32-bit numbers.
const SIZE_MAX := 2147483647.0

## The result of the last load, empty if the data is good.
var errors: Array[String] = []
var map_size := Vector2i.ZERO
## Ids of the loaded provinces, in list order.
var ids: Array[String] = []
## Loaded id to its fields and its state (people, grip, suspicion).
var provinces: Dictionary = {}
## Every region of the file, loaded or not, in file order.
var regions: Array[Dictionary] = []


func load_file(path: String = "res://assets/data/provinces.json") -> Array[String]:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_clear()
		errors.append("%s: cannot be read" % FILE_LABEL)
		return errors
	return load_text(file.get_as_text())


func load_text(text: String) -> Array[String]:
	_clear()
	# JSON.parse_string would print its errors; an instance does not.
	var json := JSON.new()
	if json.parse(text) != OK:
		return _not_a_map("not JSON")
	if not json.data is Dictionary:
		return _not_a_map("not an object")
	var data: Dictionary = json.data
	var size: Variant = data.get("map_size")
	if not (_are_whole(size, 2, SIZE_MAX) and size[0] > 0 and size[1] > 0):
		return _not_a_map("map_size is not two whole numbers above 0")
	if not data.get("provinces") is Array:
		return _not_a_map("provinces is not an array")

	map_size = Vector2i(int(size[0]), int(size[1]))
	var entries: Array = data["provinces"]
	errors.append_array(_check(entries))
	if errors.is_empty():
		_keep(entries)
	else:
		map_size = Vector2i.ZERO
	return errors


func _clear() -> void:
	# New containers, so that a caller's copy of an earlier result stays as it was.
	errors = []
	map_size = Vector2i.ZERO
	ids = []
	provinces = {}
	regions = []


func _not_a_map(what: String) -> Array[String]:
	errors.append("%s: not a map file (%s)" % [FILE_LABEL, what])
	return errors


## Checks 3 to 12 of M5. Each pass over the regions is one row of the table, so
## the errors come out in the table's order.
func _check(entries: Array) -> Array[String]:
	var found: Array[String] = []
	var known := {}  # every readable id, also of regions that fail check 3
	var good: Array[Dictionary] = []

	for i in entries.size():
		var region: Dictionary = entries[i] if entries[i] is Dictionary else {}
		var label := "#%d" % i
		if _is_text(region.get("id")):
			label = region["id"]
			known[label] = true
		var bad := _bad_fields(region)
		for field in bad:
			found.append("%s: bad or missing %s" % [label, field])
		if bad.is_empty():
			good.append(region)

	var seen_ids := {}
	for region in good:
		if seen_ids.has(region["id"]):
			found.append("%s: id used twice" % region["id"])
		seen_ids[region["id"]] = true

	var color_owner := {}
	for region in good:
		var color := _ints(region["color_key"])
		if color_owner.has(color):
			found.append("%s: same colour as %s" % [region["id"], color_owner[color]])
		else:
			color_owner[color] = region["id"]

	for region in good:
		if _ints(region["color_key"]) == [0, 0, 0]:
			found.append("%s: black cannot be a region's colour" % region["id"])

	for region in good:
		for other in _unique(region["neighbors"]):
			if not known.has(other):
				found.append("%s: unknown neighbour %s" % [region["id"], other])

	for region in good:
		if region["neighbors"].has(region["id"]):
			found.append("%s: is its own neighbour" % region["id"])

	for region in good:
		for other in _unique(region["neighbors"]):
			if region["neighbors"].count(other) > 1:
				found.append("%s: neighbour %s listed twice" % [region["id"], other])

	# Only regions that passed check 3 can be blamed for not pointing back.
	var listed_by := {}
	for region in good:
		if not listed_by.has(region["id"]):
			listed_by[region["id"]] = []
		listed_by[region["id"]].append_array(region["neighbors"])
	for region in good:
		for other in _unique(region["neighbors"]):
			if listed_by.has(other) and not listed_by[other].has(region["id"]):
				found.append("%s: %s does not list it as a neighbour" % [region["id"], other])

	var loaded := 0
	var homes := 0
	var loaded_homes := 0
	for region in good:
		var is_home := _is_true(region.get("home"))
		loaded += int(region["stage_1"])
		homes += int(is_home)
		loaded_homes += int(is_home and region["stage_1"])
	if loaded == 0:
		found.append("%s: no province to load" % FILE_LABEL)
	elif homes != 1 or loaded_homes != 1:
		found.append("%s: needs exactly one home among the loaded provinces" % FILE_LABEL)
	return found


## The fields of M3 that are missing, of the wrong type or out of range.
func _bad_fields(region: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	if not _is_text(region.get("id")):
		bad.append("id")
	if not region.get("stage_1") is bool:
		bad.append("stage_1")
	if not _are_whole(region.get("color_key"), 3, COLOR_MAX):
		bad.append("color_key")
	var point: Variant = region.get("label_point")
	if not (_are_whole(point, 2, SIZE_MAX) and point[0] < map_size.x and point[1] < map_size.y):
		bad.append("label_point")
	var neighbors: Variant = region.get("neighbors")
	if not (neighbors is Array and neighbors.all(_is_text)):
		bad.append("neighbors")
	if not _is_true(region.get("stage_1")):
		return bad

	if not _is_text(region.get("name")):
		bad.append("name")
	if not (region.get("resource") is String and RESOURCES.has(region["resource"])):
		bad.append("resource")
	if not _is_whole(region.get("yield"), WHOLE_MAX):
		bad.append("yield")
	if not _is_whole(region.get("defence"), WHOLE_MAX):
		bad.append("defence")
	if not region.get("home", false) is bool:
		bad.append("home")
	return bad


func _keep(entries: Array) -> void:
	for entry: Dictionary in entries:
		regions.append({
			"id": entry["id"],
			"color_key": _ints(entry["color_key"]),
			"label_point": _ints(entry["label_point"]),
			"stage_1": entry["stage_1"],
		})
		if entry["stage_1"]:
			ids.append(entry["id"])
	for entry: Dictionary in entries:
		if not entry["stage_1"]:
			continue
		var neighbors: Array[String] = []
		for other: String in entry["neighbors"]:
			if ids.has(other):
				neighbors.append(other)
		provinces[entry["id"]] = {
			"id": entry["id"],
			"stage_1": true,
			"color_key": _ints(entry["color_key"]),
			"label_point": _ints(entry["label_point"]),
			"neighbors": neighbors,
			"name": entry["name"],
			"resource": entry["resource"],
			"yield": int(entry["yield"]),
			"defence": int(entry["defence"]),
			"home": entry.get("home", false),
			"people": 0,
			"grip": 0,
			"suspicion": 0,
		}


static func _is_text(value: Variant) -> bool:
	return value is String and value != ""


static func _is_true(value: Variant) -> bool:
	return value is bool and value


## A number from 0 to highest with no fraction. JSON numbers arrive as floats.
static func _is_whole(value: Variant, highest: float) -> bool:
	if not (value is float or value is int):
		return false
	return value >= 0 and value <= highest and floorf(value) == value


static func _are_whole(value: Variant, count: int, highest: float) -> bool:
	if not (value is Array and value.size() == count):
		return false
	return value.all(func(number: Variant) -> bool: return _is_whole(number, highest))


static func _ints(numbers: Array) -> Array[int]:
	var result: Array[int] = []
	for number: Variant in numbers:
		result.append(int(number))
	return result


static func _unique(values: Array) -> Array:
	var result := []
	for value: Variant in values:
		if not result.has(value):
			result.append(value)
	return result
