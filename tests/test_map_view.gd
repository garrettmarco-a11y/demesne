extends RefCounted
## MapStyle and MapView: tests V1 to V9 of hub/specs/map.md, and the parts of A1
## and A2 about shapes. The view gets its events by hand; no window is needed.

const DATA_PATH := "res://assets/data/provinces.json"
const IMAGE_PATH := "res://assets/map/regions.png"
const SIZE := Vector2(1000, 820)
## With SIZE the scale is 1 and the offset 41, -41.
const IN_DOLJ := Vector2(241.5, 627.5)
const IN_OLT := Vector2(450.5, 704.5)
const NOWHERE := Vector2(5, 5)

var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
var _map := _load_map(_data)
var _picker := MapPicker.new((load(IMAGE_PATH) as Texture2D).get_image(), _map)
var _hovers: Array[String] = []
var _selections: Array[String] = []


func test_v1_hover() -> String:
	var view := _make_view()
	_move(view, IN_DOLJ)
	_move(view, IN_DOLJ + Vector2(1, 0))
	_move(view, NOWHERE)
	_move(view, NOWHERE + Vector2(1, 0))
	_move(view, IN_DOLJ)
	view.notification(Control.NOTIFICATION_MOUSE_EXIT)
	view.notification(Control.NOTIFICATION_MOUSE_EXIT)
	var now := view.hovered
	view.free()
	if _hovers != ["dolj", "", "dolj", ""] or now != "":
		return "hovered %s, now '%s'" % [_hovers, now]
	return "" if _selections.is_empty() else "hovering selects %s" % [_selections]


func test_v2_select_with_the_left_button() -> String:
	var view := _make_view()
	var problem := ""
	# Point, button, pressed, the signals so far.
	var steps := [
		[IN_OLT, MOUSE_BUTTON_RIGHT, true, []],
		[IN_DOLJ, MOUSE_BUTTON_LEFT, true, ["dolj"]],
		[IN_DOLJ, MOUSE_BUTTON_LEFT, false, ["dolj"]],
		[IN_DOLJ, MOUSE_BUTTON_LEFT, true, ["dolj"]],
		[IN_OLT, MOUSE_BUTTON_LEFT, false, ["dolj"]],
		[IN_OLT, MOUSE_BUTTON_RIGHT, true, ["dolj"]],
		[IN_OLT, MOUSE_BUTTON_MIDDLE, true, ["dolj"]],
		[IN_OLT, MOUSE_BUTTON_WHEEL_UP, true, ["dolj"]],
		[NOWHERE, MOUSE_BUTTON_LEFT, true, ["dolj", ""]],
		[NOWHERE, MOUSE_BUTTON_LEFT, false, ["dolj", ""]],
		[NOWHERE, MOUSE_BUTTON_LEFT, true, ["dolj", ""]],
	]
	for i in steps.size():
		_button(view, steps[i][0], steps[i][1], steps[i][2])
		var wanted: Array = steps[i][3]
		if _selections != wanted or view.selected != ("" if wanted.is_empty() else wanted[-1]):
			problem = "step %d: sent %s, selected '%s'" % [i, _selections, view.selected]
			break
	view.free()
	return problem


func test_v3_select_from_outside() -> String:
	var view := _make_view()
	for id in ["olt", "olt", "teleorman", "olt", "nonsense", ""]:
		view.select(id)
	var now := view.selected
	view.free()
	if _selections != ["olt", "", "olt", ""] or now != "":
		return "sent %s, selected '%s'" % [_selections, now]
	return ""


func test_v4_change_of_size() -> String:
	var view := _make_view()
	view.select("olt")
	view.size = Vector2(645, 615)
	var kept := view.selected
	_button(view, Vector2(128.625, 470.625), MOUSE_BUTTON_LEFT, true)
	var now := view.selected
	view.free()
	if kept != "olt":
		return "after the change '%s' is selected" % kept
	return "" if now == "dolj" and _selections == ["olt", "dolj"] else "sent %s" % [_selections]


func test_v5_shapes() -> String:
	var counts := _count_pixels()
	var view := _make_view()
	var problem := "" if view.shapes.size() == 24 else "%d shapes" % view.shapes.size()
	for entry in _data["provinces"]:
		if problem == "":
			problem = _check_shape(view, entry, counts[_color_of(entry)],
					_picker.bounds[entry["id"]])
	view.free()
	return problem


func test_v6_grip() -> String:
	# Grip, fill, tower, text, numbers.
	var rows := [
		[0, "33373e", false, "f2efe6", "0/7"],
		[6, "", false, "f2efe6", "6/7"],
		[7, "c9a227", true, "16130d", "7/7"],
		[10, "f0cc55", true, "16130d", "10/7"],
	]
	for row in rows:
		var style := MapStyle.province(row[0], 7, 10, 0, 10)
		var fill: String = style["fill"].to_html(false)
		if (row[1] != "" and fill != row[1]) or style["tower"] != row[2] \
				or style["text"].to_html(false) != row[3] or style["grip_numbers"] != row[4]:
			return "Grip %d gives %s" % [row[0], style]
	# The example in M15: 4 of 5 is 0.8 of the way along the slate range.
	var wanted := Color("#33373E").lerp(Color("#4F5661"), 0.8)
	var found: Color = MapStyle.province(4, 5, 8, 0, 10)["fill"]
	return "" if found.is_equal_approx(wanted) else "4 of 5 is %s" % found.to_html(false)


func test_v7_suspicion() -> String:
	var rows := [
		[0, "closed", "a8a8a8", "0/10"],
		[1, "open", "ffb347", "1/10"],
		[5, "open", "ffb347", "5/10"],
		[9, "open", "ffb347", "9/10"],
		[10, "alarm", "ff7a6b", "10/10"],
	]
	for row in rows:
		for grip in [0, 7]:
			var style := MapStyle.province(grip, 7, 10, row[0], 10)
			if style["mark"] != row[1] or style["mark_color"].to_html(false) != row[2] \
					or style["mark_numbers"] != row[3]:
				return "Suspicion %d gives %s" % [row[0], style]
	return ""


func test_v8_contrast_of_held_and_not_held() -> String:
	var slates: Array[Color] = []
	var golds: Array[Color] = []
	for id in _map.ids:
		var needed: int = 3 + 2 * _map.provinces[id]["defence"]
		var maximum := needed + 3
		for grip in range(0, maximum + 1):
			var style := MapStyle.province(grip, needed, maximum, 0, 10)
			if style["tower"] != (grip >= needed):
				return "%s at Grip %d: tower is %s" % [id, grip, style["tower"]]
			(golds if grip >= needed else slates).append(style["fill"])
	if _map.ids.size() != 6 or golds.size() != 24:
		return "%d provinces, %d held" % [_map.ids.size(), golds.size()]
	for slate in slates:
		for gold in golds:
			var ratio := _contrast(slate, gold)
			if ratio < 3.0:
				return "%s and %s: %.2f to 1" % [slate.to_html(false), gold.to_html(false), ratio]
	return ""


func test_v9_state_is_never_changed() -> String:
	var before := _map.provinces.duplicate(true)
	for test: Callable in [test_v1_hover, test_v2_select_with_the_left_button,
			test_v3_select_from_outside, test_v4_change_of_size]:
		var problem: String = test.call()
		if problem != "":
			return problem
	return "" if before.size() == 6 and _map.provinces == before else "the state changed"


func test_labels_at_the_start() -> String:
	var map := _load_map(_data)
	map.start_game()
	var view := _make_view(map, _picker, _load_names())
	var labels := view.labels
	view.free()
	if labels.keys() != map.ids or labels.size() != 6:
		return "labels for %s" % [labels.keys()]
	for entry in _data["provinces"]:
		if not entry["stage_1"]:
			continue
		var id: String = entry["id"]
		var held: bool = id == "severin"
		var grip := "Grip %d/%d" % [map.provinces[id]["grip"], 3 + 2 * int(entry["defence"])]
		if labels[id]["lines"] != [entry["name"], grip, "0/10"] \
				or labels[id]["style"]["tower"] != held or labels[id]["style"]["mark"] != "closed":
			return "%s has %s" % [id, labels[id]]
	if labels["severin"]["lines"][1] != "Grip 9/9" or labels["gorj"]["lines"][1] != "Grip 0/9":
		return "%s, %s" % [labels["severin"], labels["gorj"]]
	return "" if labels["mehedinti"]["lines"][0] == "Mehedin\u021Bi" else "the ț is wrong"


func test_labels_and_fill_follow_refresh() -> String:
	var map := _load_map(_data)
	map.start_game()
	var view := _make_view(map, _picker, _load_names())
	var problem := ""
	# Grip, Suspicion, fill, text colour, tower, line 2, line 3, mark.
	var rows := [
		[6, 0, "", "f2efe6", false, "Grip 6/7", "0/10", "closed"],
		[7, 1, "c9a227", "16130d", true, "Grip 7/7", "1/10", "open"],
		[10, 10, "f0cc55", "16130d", true, "Grip 10/7", "10/10", "alarm"],
	]
	for row in rows:
		var before := view.labels
		map.provinces["mehedinti"]["grip"] = row[0]
		map.provinces["mehedinti"]["suspicion"] = row[1]
		if view.labels != before:
			problem = "the labels change without refresh()"
			break
		view.refresh()
		var label: Dictionary = view.labels["mehedinti"]
		var style: Dictionary = label["style"]
		var fill: Color = Color(row[2]) if row[2] != "" \
				else Color("#33373E").lerp(Color("#4F5661"), 6.0 / 7.0)
		if not style["fill"].is_equal_approx(fill) \
				or view._fill_color("mehedinti") != style["fill"] \
				or style["text"].to_html(false) != row[3] or style["tower"] != row[4] \
				or label["lines"].slice(1) != [row[5], row[6]] or style["mark"] != row[7]:
			problem = "Grip %d, Suspicion %d: %s" % [row[0], row[1], label]
			break
	view.free()
	return problem


func test_label_points() -> String:
	var view := _make_view()
	var problem := ""
	# Size, scale, offset: the table in M11.
	for row in [[SIZE, 1.0, Vector2(41, -41)],
			[Vector2(645, 615), 0.75, Vector2(-21.75, -30.75)]]:
		view.size = row[0]
		var labels := view.labels
		for id in _map.ids:
			var pixel: Array = _map.provinces[id]["label_point"]
			var wanted: Vector2 = row[2] + (Vector2(pixel[0], pixel[1]) + Vector2(0.5, 0.5)) * row[1]
			if labels[id]["point"].distance_to(wanted) > 0.001:
				problem = "%s at %s: %s, not %s" % [id, row[0], labels[id]["point"], wanted]
	view.free()
	return problem


func test_the_word_for_grip() -> String:
	var view := _make_view()
	var without: String = view.labels["gorj"]["lines"][1]
	view.free()
	if without != "0/9":
		return "without names line 2 is '%s'" % without
	var names := UiNames.new()
	names.load_text('{"term.grip": "Hold"}')
	view = _make_view(_map, _picker, names)
	var first: String = view.labels["gorj"]["lines"][1]
	names.load_text('{"term.grip": "Grasp"}')
	view.refresh()
	var second: String = view.labels["gorj"]["lines"][1]
	view.free()
	return "" if first == "Hold 0/9" and second == "Grasp 0/9" else "'%s', '%s'" % [first, second]


func test_labels_never_change_the_state() -> String:
	var map := _load_map(_data)
	map.start_game()
	var before := map.provinces.duplicate(true)
	var view := _make_view(map, _picker, _load_names())
	view.refresh()
	# What a reader does to its copy reaches neither the state nor the view.
	var labels := view.labels
	labels["gorj"]["lines"][0] = "changed"
	labels["gorj"]["style"]["tower"] = true
	labels.erase("olt")
	var again := view.labels
	view.free()
	if again.size() != 6 or again["gorj"]["lines"][0] != "Gorj" or again["gorj"]["style"]["tower"]:
		return "the view uses the copy: %s" % again
	return "" if before.size() == 6 and map.provinces == before else "the state changed"


func test_a1_label_of_a_region_already_drawn() -> String:
	var data: Dictionary = _data.duplicate(true)
	var wanted := ""
	for entry in data["provinces"]:
		if entry["id"] == "teleorman":
			entry["stage_1"] = true
			wanted = entry["name"]
	var map := _load_map(data)
	map.start_game()
	var picker := MapPicker.new(_true_image(), map)
	var view := _make_view(map, picker, _load_names())
	var labels := view.labels
	view.free()
	if labels.size() != 7 or not labels.has("teleorman"):
		return "labels for %s" % [labels.keys()]
	var label: Dictionary = labels["teleorman"]
	var fit := MapPicker.fit(picker.part_in_view, SIZE)
	if picker.pick(label["point"], fit["scale"], fit["offset"]) != "teleorman":
		return "its label is at %s" % label["point"]
	return "" if wanted != "" and label["lines"][0] == wanted else "it reads %s" % [label["lines"]]


func test_a1_shape_of_a_region_already_drawn() -> String:
	var data: Dictionary = _data.duplicate(true)
	for entry in data["provinces"]:
		if entry["id"] == "teleorman":
			entry["stage_1"] = true
	var map := _load_map(data)
	var picker := MapPicker.new((load(IMAGE_PATH) as Texture2D).get_image(), map)
	return _expect_shape_and_click(map, picker, "teleorman", Vector2i(672, 763))


func test_a2_shape_of_a_new_region() -> String:
	var image := _true_image()
	image.fill_rect(Rect2i(1495, 400, 30, 30), Color8(1, 2, 3))
	var data: Dictionary = _data.duplicate(true)
	data["provinces"].append({
		"id": "testland", "name": "Testland", "resource": "food", "yield": 1, "defence": 1,
		"stage_1": true, "color_key": [1, 2, 3], "label_point": [1510, 415], "neighbors": []})
	var map := _load_map(data)
	return _expect_shape_and_click(map, MapPicker.new(image, map), "testland", Vector2i(1510, 415))


func test_outside_the_control() -> String:
	# A drag out of the control goes on sending moves, also over provinces that
	# are not shown. The part in view is made small here to have some outside it.
	var picker := MapPicker.new(_true_image(), _map)
	picker.part_in_view = Rect2i(200, 600, 100, 100)
	var view := _make_view(_map, picker)
	view.size = Vector2(100, 100)
	_move(view, Vector2(50, 50))
	var outside := Vector2(150.5, 50.5)
	if picker.pick(outside, 1.0, Vector2(-200, -600)) == "" or view.hovered == "":
		view.free()
		return "nothing is there to pick"
	_move(view, outside)
	_button(view, outside, MOUSE_BUTTON_LEFT, true)
	var found := view.hovered + view.selected
	view.free()
	return "" if found == "" else "it picks %s" % found


func test_before_setup_and_without_room() -> String:
	var view := MapView.new()
	view.size = SIZE
	_move(view, IN_DOLJ)
	_button(view, IN_DOLJ, MOUSE_BUTTON_LEFT, true)
	view.select("dolj")
	view.refresh()
	var early := view.hovered + view.selected
	if not view.labels.is_empty():
		early += "labels"
	var clips := view.clip_contents
	view.free()
	if early != "" or not clips:
		return "before setup: '%s', clip_contents %s" % [early, clips]
	view = _make_view()
	view.size = Vector2.ZERO
	_move(view, Vector2.ZERO)
	_button(view, Vector2.ZERO, MOUSE_BUTTON_LEFT, true)
	view.free()
	return "" if _hovers.is_empty() and _selections.is_empty() else "it picks at size 0"


func test_checked_image() -> String:
	var image := _picker.checked_image()
	if image == null or image.get_data() != _true_image().get_data():
		return "it is not the image"
	image.fill(Color.BLACK)
	if _picker.province_at(Vector2i(200, 668)) != "dolj":
		return "changing the copy changes the picker"
	return "" if MapPicker.new(null, _map).checked_image() == null else "an image despite errors"


func _load_names() -> UiNames:
	var names := UiNames.new()
	names.load_file()
	return names


func _make_view(map := _map, picker := _picker, names: UiNames = null) -> MapView:
	_hovers = []
	_selections = []
	var view := MapView.new()
	view.size = SIZE
	view.setup(map, picker, names)
	view.province_hovered.connect(func(id: String) -> void: _hovers.append(id))
	view.province_selected.connect(func(id: String) -> void: _selections.append(id))
	return view


func _move(view: MapView, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	view._gui_input(event)


func _button(view: MapView, point: Vector2, button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	view._gui_input(event)


func _expect_shape_and_click(map: SimMap, picker: MapPicker, id: String, pixel: Vector2i) -> String:
	if not map.errors.is_empty() or not picker.errors.is_empty():
		return "errors: %s %s" % [map.errors, picker.errors]
	var view := _make_view(map, picker)
	var fit := MapPicker.fit(picker.part_in_view, SIZE)
	var centre := Vector2(pixel) + Vector2(0.5, 0.5)
	_button(view, fit["offset"] + centre * fit["scale"], MOUSE_BUTTON_LEFT, true)
	var polygons: Array = view.shapes.get(id, [])
	view.free()
	if polygons.size() != 1 or not Geometry2D.is_point_in_polygon(centre, polygons[0]):
		return "%s has the shapes %s" % [id, polygons]
	return "" if _selections == [id] else "a click sends %s" % [_selections]


func _check_shape(view: MapView, entry: Dictionary, pixels: int, bounds: Rect2i) -> String:
	var id: String = entry["id"]
	var polygons: Array = view.shapes.get(id, [])
	if polygons.size() != 1:
		return "%s has %d polygons" % [id, polygons.size()]
	var polygon: PackedVector2Array = polygons[0]
	var point := Vector2(entry["label_point"][0], entry["label_point"][1]) + Vector2(0.5, 0.5)
	if not Geometry2D.is_point_in_polygon(point, polygon):
		return "%s does not contain its label point" % id
	if absf(_area(polygon) - pixels) > pixels * 0.01:
		return "%s has area %.1f for %d pixels" % [id, _area(polygon), pixels]
	if Geometry2D.triangulate_polygon(polygon).is_empty():
		return "%s does not triangulate" % id
	# It lies where the region lies, not only has its size.
	var box := Rect2(polygon[0], Vector2.ZERO)
	for corner in polygon:
		box = box.expand(corner)
	if box.position.distance_to(bounds.position) > 2.0 \
			or box.end.distance_to(bounds.end) > 2.0:
		return "%s is at %s, its pixels at %s" % [id, box, bounds]
	return ""


func _area(polygon: PackedVector2Array) -> float:
	var twice := 0.0
	for i in polygon.size():
		twice += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return absf(twice) / 2.0


## Packed colour to its number of pixels, from the PNG file itself.
func _count_pixels() -> Dictionary:
	var bytes := _true_image().get_data()
	var counts := {}
	for at in range(0, bytes.size(), 3):
		var color := (bytes[at] << 16) | (bytes[at + 1] << 8) | bytes[at + 2]
		counts[color] = counts.get(color, 0) + 1
	return counts


func _color_of(entry: Dictionary) -> int:
	var key: Array = entry["color_key"]
	return (int(key[0]) << 16) | (int(key[1]) << 8) | int(key[2])


## The contrast of two colours by the WCAG formula.
func _contrast(one: Color, other: Color) -> float:
	var a := _luminance(one)
	var b := _luminance(other)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


func _luminance(color: Color) -> float:
	var parts: Array[float] = []
	for part: float in [color.r, color.g, color.b]:
		parts.append(part / 12.92 if part <= 0.04045 else pow((part + 0.055) / 1.055, 2.4))
	return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


func _true_image() -> Image:
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(IMAGE_PATH))
	image.convert(Image.FORMAT_RGB8)
	return image


func _load_map(data: Dictionary) -> SimMap:
	var map := SimMap.new()
	map.load_text(JSON.stringify(data))
	return map
