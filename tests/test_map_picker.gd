extends RefCounted
## The image, MapPicker, and adding a province with data alone: tests I1 to I5,
## P1 to P10, A1 and A2 of hub/specs/map.md.
## Expected answers come from the PNG file itself (the "true image") and from
## provinces.json read directly, never from the imported texture or SimMap.

const DATA_PATH := "res://assets/data/provinces.json"
const IMAGE_PATH := "res://assets/map/regions.png"
const SIZE := Vector2i(1536, 1024)
## Scale, offset.
const VIEWS := [
	[1.0, Vector2(0, 0)],
	[0.5, Vector2(13, 7)],
	[0.73, Vector2(-21.3, 40.6)],
	[1.7, Vector2(-300.25, -80.5)],
	[2.0, Vector2(5, -9)],
]
const PIXELS := {
	"dolj": 57882, "gorj": 44585, "mehedinti": 41931,
	"olt": 33867, "oltenia_plains": 72236, "severin": 97051,
}
const PIXELS_BY_FOUR := {
	"dolj": 3620, "gorj": 2784, "mehedinti": 2615,
	"olt": 2113, "oltenia_plains": 4517, "severin": 6061,
}
const IMPORT_SETTINGS := {
	"compress/mode": 0,
	"mipmaps/generate": false,
	"process/size_limit": 0,
	"process/fix_alpha_border": false,
	"process/premult_alpha": false,
	"detect_3d/compress_to": 0,
}
const PART := Rect2i(29, 41, 860, 820)
const DOLJ_POINT := Vector2(200.5, 668.5)

var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
var _true_image := _read_png()
var _true_bytes := _true_image.get_data()
var _id_by_color := _read_colors()  # packed colour to region id, loaded or not
var _stage_1_ids := _read_stage_1_ids()
var _map := _load_map(_data)
var _picker := MapPicker.new(_imported_image(), _map)


## Collects what Godot prints as errors or warnings while it is added.
class ErrorCatcher extends Logger:
	var caught: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String,
			rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		caught.append("%s %s" % [code, rationale])


func test_i1_import_settings() -> String:
	var config := ConfigFile.new()
	if config.load(IMAGE_PATH + ".import") != OK:
		return "cannot read the .import file"
	if config.get_value("remap", "importer", "") != "texture":
		return "importer is %s" % config.get_value("remap", "importer", "")
	for key in IMPORT_SETTINGS:
		if not config.has_section_key("params", key):
			return "%s is missing" % key
		var value: Variant = config.get_value("params", key)
		var wanted: Variant = IMPORT_SETTINGS[key]
		if typeof(value) != typeof(wanted) or value != wanted:
			return "%s is %s, should be %s" % [key, value, wanted]
	return ""


func test_i2_imported_image_equals_the_file() -> String:
	var image := _imported_image()
	if image == null or image.is_compressed() or image.has_mipmaps():
		return "missing, compressed or with mipmaps"
	if image.get_size() != SIZE or _true_image.get_size() != SIZE:
		return "sizes: imported %s, file %s" % [image.get_size(), _true_image.get_size()]
	image.convert(Image.FORMAT_RGB8)
	return "" if image.get_data() == _true_bytes else "the pixels differ"


func test_i3_colours_and_pixel_counts() -> String:
	var image := _imported_image()
	image.convert(Image.FORMAT_RGB8)
	var bytes := image.get_data()
	var counts := {}
	for at in range(0, bytes.size(), 3):
		var color := (bytes[at] << 16) | (bytes[at + 1] << 8) | bytes[at + 2]
		counts[color] = counts.get(color, 0) + 1
	if counts.size() != 25 or not counts.has(0):
		return "%d colours" % counts.size()
	for color in _id_by_color:
		if not counts.has(color):
			return "%s has no pixel" % _id_by_color[color]
		var id: String = _id_by_color[color]
		if PIXELS.has(id) and counts[color] != PIXELS[id]:
			return "%s has %d pixels" % [id, counts[color]]
	return ""


func test_i4_imported_image_is_accepted() -> String:
	return "" if _picker.errors.is_empty() else "errors: %s" % [_picker.errors]


func test_i5_row_1_no_image() -> String:
	for image in [null, Image.new()]:
		var problem := _expect_error(image, "regions.png: cannot be read")
		if problem != "":
			return problem
	return ""


func test_i5_row_2_compressed() -> String:
	var image := _copy_of_true_image()
	if image.compress(Image.COMPRESS_S3TC) != OK:
		return "could not compress the copy"
	return _expect_error(image, "regions.png: imported with compression")


func test_i5_row_3_mipmaps() -> String:
	var image := _copy_of_true_image()
	image.generate_mipmaps()
	return _expect_error(image, "regions.png: imported with mipmaps")


func test_i5_row_4_size() -> String:
	var image := _copy_of_true_image()
	image.resize(768, 512, Image.INTERPOLATE_NEAREST)
	return _expect_error(image, "regions.png: is 768 by 512, should be 1536 by 1024")


func test_i5_row_5_blended_colours() -> String:
	var image := _copy_of_true_image()
	image.resize(768, 512, Image.INTERPOLATE_BILINEAR)
	image.resize(1536, 1024, Image.INTERPOLATE_BILINEAR)
	var picker := MapPicker.new(image, _map)
	var found := picker.errors.any(func(error: String) -> bool:
		return error.contains(" pixels of unknown colour, the first at "))
	if not found:
		return "errors: %s" % [picker.errors]
	return "" if picker.pick(DOLJ_POINT, 1.0, Vector2.ZERO) == "" else "it still picks"


func test_i5_row_5_count_and_first() -> String:
	# The first is the topmost, then the leftmost.
	var image := _copy_of_true_image()
	for pixel in [Vector2i(90, 300), Vector2i(701, 299), Vector2i(700, 299), Vector2i(1535, 299)]:
		image.set_pixelv(pixel, Color8(1, 2, 3))
	return _expect_error(image, "regions.png: 4 pixels of unknown colour, the first at 700, 299")


func test_i5_row_6_region_without_pixels() -> String:
	# Row 7 is skipped for a region that is not there at all.
	var bytes := _true_bytes.duplicate()
	for at in range(0, bytes.size(), 3):
		if bytes[at] == 102 and bytes[at + 1] == 0 and bytes[at + 2] == 255:
			bytes[at] = 0
			bytes[at + 2] = 0
	var image := Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8, bytes)
	return _expect_error(image, "olt: not in regions.png")


func test_i5_row_7_label_point_outside() -> String:
	var image := _copy_of_true_image()
	image.set_pixel(409, 745, Color8(0, 183, 255))
	return _expect_error(image, "olt: label point is outside it")


func test_i5_invalid_province_data() -> String:
	var map := SimMap.new()
	map.load_text("")
	var picker := MapPicker.new(_true_image, map)
	if picker.errors != ["regions.png: not checked, the province data is invalid"]:
		return "errors: %s" % [picker.errors]
	return "" if picker.pick(DOLJ_POINT, 1.0, Vector2.ZERO) == "" else "it still picks"


func test_p1_every_fourth_pixel_in_five_views() -> String:
	for view in VIEWS:
		var tested := 0
		var counts := {}
		for y in range(0, SIZE.y, 4):
			for x in range(0, SIZE.x, 4):
				var wanted := _expected_id(x, y)
				var got := _pick_centre(_picker, Vector2i(x, y), view)
				if got != wanted:
					return "view %s, pixel %d, %d: '%s', should be '%s'" % [view, x, y, got, wanted]
				tested += 1
				if got != "":
					counts[got] = counts.get(got, 0) + 1
		if tested != 98304:
			return "view %s: %d pixels tested" % [view, tested]
		if counts.size() != PIXELS_BY_FOUR.size():
			return "view %s: counts %s" % [view, counts]
		for id in PIXELS_BY_FOUR:
			if counts.get(id, 0) != PIXELS_BY_FOUR[id]:
				return "view %s: %s matched %d times" % [view, id, counts.get(id, 0)]
	return ""


func test_p2_label_points() -> String:
	var tested := 0
	for entry in _data["provinces"]:
		if not entry["stage_1"]:
			continue
		tested += 1
		var problem := _expect_everywhere(_label_point(entry), entry["id"])
		if problem != "":
			return problem
	return "" if tested == 6 else "%d provinces tested" % tested


func test_p3_black() -> String:
	for pixel in [Vector2i(10, 10), Vector2i(1535, 1023), Vector2i(740, 263)]:
		if _true_color(pixel.x, pixel.y) != 0:
			return "%s is not black" % pixel
		var problem := _expect_everywhere(pixel, "")
		if problem != "":
			return problem
	return ""


func test_p4_regions_not_loaded() -> String:
	var tested := {}
	for entry in _data["provinces"]:
		if entry["stage_1"]:
			continue
		var point := _label_point(entry)
		tested[point] = entry["id"]
		if _id_by_color.get(_true_color(point.x, point.y), "") != entry["id"]:
			return "%s is not at its label point" % entry["id"]
		var problem := _expect_everywhere(point, "")
		if problem != "":
			return problem
	if tested.size() != 18 or tested.get(Vector2i(427, 417)) != "unnamed_4" \
			or tested.get(Vector2i(672, 763)) != "teleorman":
		return "tested %s" % tested
	return ""


func test_p5_outside_the_image() -> String:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var problem := _check_outside()
	OS.remove_logger(catcher)
	if problem == "" and not catcher.caught.is_empty():
		return "printed: %s" % [catcher.caught]
	return problem


func test_p5_made_up_image() -> String:
	# One loaded colour everywhere, so that black cannot hide a mistake.
	var map := _load_map({"map_size": [2, 2], "provinces": [{
		"id": "testland", "name": "Testland", "resource": "food", "yield": 1, "defence": 1,
		"home": true, "stage_1": true, "color_key": [1, 2, 3], "label_point": [1, 1],
		"neighbors": []}]})
	var image := Image.create_empty(2, 2, false, Image.FORMAT_RGB8)
	image.fill(Color8(1, 2, 3))
	var picker := MapPicker.new(image, map)
	if not map.errors.is_empty() or not picker.errors.is_empty():
		return "errors: %s %s" % [map.errors, picker.errors]
	for y in range(-1, 3):
		for x in range(-1, 3):
			var inside := x >= 0 and x < 2 and y >= 0 and y < 2
			var wanted := "testland" if inside else ""
			if picker.province_at(Vector2i(x, y)) != wanted:
				return "pixel %d, %d gives '%s'" % [x, y, picker.province_at(Vector2i(x, y))]
			for view in VIEWS:
				if _pick_centre(picker, Vector2i(x, y), view) != wanted:
					return "view %s, pixel %d, %d is not '%s'" % [view, x, y, wanted]
	# So far away that the pixel does not fit in 32 bits.
	for far in [4294967296.0, -4294967296.0, 1e30, -1e30]:
		for point in [Vector2(far, 0.5), Vector2(0.5, far)]:
			if picker.pick(point, 1.0, Vector2.ZERO) != "":
				return "the point %s picks something" % point
	return ""


func test_p6_borders() -> String:
	var pixels := {
		Vector2i(285, 740): "dolj", Vector2i(286, 740): "olt",
		Vector2i(290, 618): "dolj", Vector2i(291, 618): "oltenia_plains",
		Vector2i(362, 551): "mehedinti", Vector2i(362, 552): "oltenia_plains",
		Vector2i(424, 353): "severin", Vector2i(424, 354): "",
		Vector2i(139, 420): "mehedinti", Vector2i(138, 420): "",
	}
	for pixel: Vector2i in pixels:
		if _expected_id(pixel.x, pixel.y) != pixels[pixel]:
			return "the file has '%s' at %s" % [_expected_id(pixel.x, pixel.y), pixel]
		var problem := _expect_everywhere(pixel, pixels[pixel])
		if problem != "":
			return problem
	if _picker.pick(Vector2(285.75, 740.5), 1.0, Vector2.ZERO) != "dolj":
		return "285.75, 740.5 is not dolj"
	if _picker.pick(Vector2(286.0, 740.5), 1.0, Vector2.ZERO) != "olt":
		return "286.0, 740.5 is not olt"
	return ""


func test_p7_impossible_views() -> String:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var problem := ""
	for scale in [0.0, -1.0, NAN, INF]:
		if MapPicker.screen_to_pixel(DOLJ_POINT, scale, Vector2.ZERO) != Vector2i(-1, -1) \
				or _picker.pick(DOLJ_POINT, scale, Vector2.ZERO) != "":
			problem = "scale %s gives a pixel" % scale
	for bad in [Vector2(NAN, 668.5), Vector2(200.5, NAN), Vector2(INF, 668.5)]:
		if MapPicker.screen_to_pixel(bad, 1.0, Vector2.ZERO) != Vector2i(-1, -1) \
				or _picker.pick(bad, 1.0, Vector2.ZERO) != "":
			problem = "the point %s gives a pixel" % bad
		if MapPicker.screen_to_pixel(DOLJ_POINT, 1.0, bad) != Vector2i(-1, -1):
			problem = "the offset %s gives a pixel" % bad
	OS.remove_logger(catcher)
	if problem == "" and not catcher.caught.is_empty():
		return "printed: %s" % [catcher.caught]
	return problem


func test_p8_part_in_view_and_fit() -> String:
	if _picker.part_in_view != PART:
		return "the part in view is %s" % _picker.part_in_view
	var rows := [
		[Vector2(1000, 820), 1.0, Vector2(41, -41)],
		[Vector2(645, 615), 0.75, Vector2(-21.75, -30.75)],
		[Vector2(1720, 1700), 2.0, Vector2(-58, -52)],
	]
	for row in rows:
		var view := MapPicker.fit(PART, row[0])
		var scale: float = view["scale"]
		var offset: Vector2 = view["offset"]
		if absf(scale - row[1]) > 0.001 or absf(offset.x - row[2].x) > 0.001 \
				or absf(offset.y - row[2].y) > 0.001:
			return "area %s gives %s" % [row[0], view]
		for corner in [PART.position, PART.end, Vector2i(PART.position.x, PART.end.y),
				Vector2i(PART.end.x, PART.position.y)]:
			var at := offset + Vector2(corner) * scale
			if at.x < -0.001 or at.y < -0.001 \
					or at.x > row[0].x + 0.001 or at.y > row[0].y + 0.001:
				return "area %s: the corner %s is at %s" % [row[0], corner, at]
	return ""


func test_p9_pick_with_fit() -> String:
	var view := MapPicker.fit(_picker.part_in_view, Vector2(1000, 820))
	var got := _picker.pick(Vector2(241.5, 627.5), view["scale"], view["offset"])
	if got != "dolj":
		return "241.5, 627.5 gives '%s'" % got
	for area in [Vector2.ZERO, Vector2(0, 820), Vector2(1000, -1)]:
		view = MapPicker.fit(_picker.part_in_view, area)
		if view["scale"] != 0.0:
			return "area %s gives scale %s" % [area, view["scale"]]
		for point in [Vector2.ZERO, DOLJ_POINT, Vector2(241.5, 627.5)]:
			if _picker.pick(point, view["scale"], view["offset"]) != "":
				return "area %s: %s picks something" % [area, point]
	return ""


func test_p10_neighbours_are_the_regions_that_touch() -> String:
	var touching := {}
	for id in _id_by_color.values():
		touching[id] = {}
	var row := SIZE.x * 3
	for y in SIZE.y:
		for x in SIZE.x:
			var at := y * row + x * 3
			var here := (_true_bytes[at] << 16) | (_true_bytes[at + 1] << 8) | _true_bytes[at + 2]
			if here == 0:
				continue
			if x + 1 < SIZE.x:
				_note_touching(touching, here, _true_color(x + 1, y))
			if y + 1 < SIZE.y:
				_note_touching(touching, here, _true_color(x, y + 1))
	if touching.size() != 24:
		return "%d regions" % touching.size()
	for entry in _data["provinces"]:
		var found: Array = touching[entry["id"]].keys()
		var listed: Array = entry["neighbors"].duplicate()
		found.sort()
		listed.sort()
		if found != listed:
			return "%s touches %s but lists %s" % [entry["id"], found, listed]
	return ""


func test_a1_load_a_region_already_drawn() -> String:
	var data: Dictionary = _data.duplicate(true)
	for entry in data["provinces"]:
		if entry["id"] == "teleorman":
			entry["stage_1"] = true
	var map := _load_map(data)
	var picker := MapPicker.new(_imported_image(), map)
	if not map.errors.is_empty() or not picker.errors.is_empty():
		return "errors: %s %s" % [map.errors, picker.errors]
	if map.ids != _stage_1_ids + ["teleorman"]:
		return "ids are %s" % [map.ids]
	for id in ["olt", "oltenia_plains"]:
		if not map.provinces[id]["neighbors"].has("teleorman"):
			return "%s does not have the new neighbour" % id
	if map.provinces["teleorman"]["neighbors"] != ["olt", "oltenia_plains"]:
		return "its neighbours are %s" % [map.provinces["teleorman"]["neighbors"]]
	if picker.province_at(Vector2i(672, 763)) != "teleorman":
		return "it is not picked"
	if picker.province_at(Vector2i(427, 417)) != "":
		return "a region that is not loaded is picked"
	if picker.part_in_view != Rect2i(29, 41, 860, 858):
		return "the part in view is %s" % picker.part_in_view
	return ""


func test_a2_add_a_new_region() -> String:
	var area := Rect2i(1495, 400, 30, 30)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if _true_color(x, y) != 0:
				return "%d, %d is not black in the file" % [x, y]
	var image := _copy_of_true_image()
	image.fill_rect(area, Color8(1, 2, 3))
	var data: Dictionary = _data.duplicate(true)
	data["provinces"].append({
		"id": "testland", "name": "Testland", "resource": "food", "yield": 1, "defence": 1,
		"stage_1": true, "color_key": [1, 2, 3], "label_point": [1510, 415], "neighbors": []})
	var map := _load_map(data)
	var picker := MapPicker.new(image, map)
	if not map.errors.is_empty() or not picker.errors.is_empty():
		return "errors: %s %s" % [map.errors, picker.errors]
	if map.ids != _stage_1_ids + ["testland"]:
		return "ids are %s" % [map.ids]
	var picked := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			picked += int(picker.province_at(Vector2i(x, y)) == "testland")
	if picked != 900:
		return "%d pixels pick it" % picked
	if picker.province_at(Vector2i(1494, 415)) != "":
		return "the pixel beside it is picked"
	if picker.part_in_view != Rect2i(29, 41, 1507, 820):
		return "the part in view is %s" % picker.part_in_view
	return ""


func _check_outside() -> String:
	for pixel in [Vector2i(-1, 500), Vector2i(500, -1), Vector2i(1536, 500), Vector2i(500, 1024)]:
		if _picker.province_at(pixel) != "":
			return "%s gives '%s'" % [pixel, _picker.province_at(pixel)]
	var found := MapPicker.screen_to_pixel(Vector2(4.5, 0), 2.0, Vector2(5, -9))
	return "" if found == Vector2i(-1, 4) else "4.5, 0 is pixel %s" % found


func _expect_error(image: Image, wanted: String) -> String:
	var picker := MapPicker.new(image, _map)
	if picker.errors != [wanted]:
		return "wanted '%s', got %s" % [wanted, picker.errors]
	return "" if picker.pick(DOLJ_POINT, 1.0, Vector2.ZERO) == "" else "it still picks"


func _expect_everywhere(pixel: Vector2i, wanted: String) -> String:
	for view in VIEWS:
		var got := _pick_centre(_picker, pixel, view)
		if got != wanted:
			return "view %s, pixel %s: '%s', should be '%s'" % [view, pixel, got, wanted]
	return ""


func _pick_centre(picker: MapPicker, pixel: Vector2i, view: Array) -> String:
	var scale: float = view[0]
	var offset: Vector2 = view[1]
	return picker.pick(offset + (Vector2(pixel) + Vector2(0.5, 0.5)) * scale, scale, offset)


func _note_touching(touching: Dictionary, one: int, other: int) -> void:
	if other != 0 and other != one:
		touching[_id_by_color[one]][_id_by_color[other]] = true
		touching[_id_by_color[other]][_id_by_color[one]] = true


func _true_color(x: int, y: int) -> int:
	var at := 3 * (y * SIZE.x + x)
	return (_true_bytes[at] << 16) | (_true_bytes[at + 1] << 8) | _true_bytes[at + 2]


## The id a pick has to give: that of a stage 1 region of this colour, or "".
func _expected_id(x: int, y: int) -> String:
	var id: String = _id_by_color.get(_true_color(x, y), "")
	return id if _stage_1_ids.has(id) else ""


func _label_point(entry: Dictionary) -> Vector2i:
	return Vector2i(int(entry["label_point"][0]), int(entry["label_point"][1]))


func _read_png() -> Image:
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(IMAGE_PATH))
	image.convert(Image.FORMAT_RGB8)
	return image


func _read_colors() -> Dictionary:
	var found := {}
	for entry in _data["provinces"]:
		var key: Array = entry["color_key"]
		found[(int(key[0]) << 16) | (int(key[1]) << 8) | int(key[2])] = entry["id"]
	return found


func _read_stage_1_ids() -> Array:
	var found := []
	for entry in _data["provinces"]:
		if entry["stage_1"]:
			found.append(entry["id"])
	return found


func _load_map(data: Dictionary) -> SimMap:
	var map := SimMap.new()
	map.load_text(JSON.stringify(data))
	return map


func _imported_image() -> Image:
	return (load(IMAGE_PATH) as Texture2D).get_image()


func _copy_of_true_image() -> Image:
	return _true_image.duplicate()
