class_name MapView
extends Control
## Draws the map and reports the province under the mouse and the chosen one.
## See the map spec, M12 to M18. What lies under a point is decided by MapPicker
## alone; the shapes here are only for drawing. The view never changes the state
## of a province and never calls an action.

## `hovered` changed.
signal province_hovered(id: String)
## `selected` changed.
signal province_selected(id: String)

## How far, in image pixels, a shape may cut the corners of the pixels.
const SHAPE_EPSILON := 1.0
## Up to this width, in screen pixels, the corners of a polyline look right.
const POLYLINE_MAX_WIDTH := 2.0
## Straight pieces in one curved line of an eye.
const EYE_STEPS := 12

## The loaded province under the mouse, or "". Only to be read from outside.
var hovered := ""
## The chosen loaded province, or "". From outside, change it with select().
var selected := ""
## Every region's id, loaded or not, to its outlines in image pixels: an Array
## of PackedVector2Array, normally of one. Only to be read from outside.
var shapes: Dictionary = {}
## What the label of each loaded province shows, as of the last refresh(): id to
## {"lines": Array[String], "point": Vector2, "style": Dictionary}. `lines` are
## its three texts, `point` is its middle on the screen at the present size, and
## `style` comes from MapStyle.province. A copy, only to be read.
var labels: Dictionary:
	get:
		return _place_labels()

var _sim_map: SimMap
var _picker: MapPicker
var _names: UiNames
var _shown: Dictionary = {}  # loaded id to the lines and style of its label
var _plate := StyleBoxFlat.new()


func _init() -> void:
	clip_contents = true
	_plate.bg_color = MapStyle.PLATE
	_plate.set_corner_radius_all(MapStyle.PLATE_RADIUS)


## Called once, when none has errors. Without names the labels leave out the
## word for Grip.
func setup(sim_map: SimMap, picker: MapPicker, names: UiNames = null) -> void:
	_sim_map = sim_map
	_picker = picker
	_names = names
	var bytes := picker.checked_image().get_data()
	for region in sim_map.regions:
		shapes[region["id"]] = _make_shape(bytes, sim_map.map_size.x,
				picker.bounds[region["id"]], region["color_key"])
	refresh()


## Reads the present state and words, and draws again.
func refresh() -> void:
	_shown = {}
	if _sim_map != null:
		for id in _sim_map.ids:
			_shown[id] = _read_province(id)
	queue_redraw()


## Selects a loaded province. Any other id clears the selection.
func select(id: String) -> void:
	var wanted := id if _sim_map != null and _sim_map.provinces.has(id) else ""
	if wanted == selected:
		return
	selected = wanted
	queue_redraw()
	province_selected.emit(selected)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(_pick(event.position))
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		select(_pick(event.position))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_MOUSE_EXIT:
			_hover("")
		NOTIFICATION_RESIZED:
			queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), MapStyle.BACKGROUND)
	if _picker == null:
		return
	var view := _view()
	if view["scale"] <= 0.0:
		return
	# All fills of a layer come before its outlines, so that no fill covers half
	# of a neighbour's outline.
	var unloaded: Array[String] = []
	for region in _sim_map.regions:
		if not region["stage_1"]:
			unloaded.append(region["id"])
	for id in unloaded:
		_draw_fill(id, MapStyle.UNLOADED_FILL, view)
	for id in unloaded:
		_draw_outline(id, MapStyle.UNLOADED_OUTLINE, MapStyle.UNLOADED_OUTLINE_WIDTH, view)
	for id in _sim_map.ids:
		_draw_fill(id, _fill_color(id), view)
	for id in _sim_map.ids:
		_draw_outline(id, MapStyle.PROVINCE_OUTLINE, MapStyle.PROVINCE_OUTLINE_WIDTH, view)
	if hovered != "" and hovered != selected:
		_draw_outline(hovered, MapStyle.HIGHLIGHT_EDGE, MapStyle.HOVER_EDGE_WIDTH, view)
		_draw_outline(hovered, MapStyle.HIGHLIGHT, MapStyle.HOVER_WIDTH, view)
	if selected != "":
		_draw_outline(selected, MapStyle.HIGHLIGHT_EDGE, MapStyle.SELECTED_EDGE_WIDTH, view)
		_draw_outline(selected, MapStyle.HIGHLIGHT, MapStyle.SELECTED_WIDTH, view)
	var placed := labels
	for id in placed:
		_draw_label(placed[id])


func _read_province(id: String) -> Dictionary:
	var province: Dictionary = _sim_map.provinces[id]
	var style := MapStyle.province(province["grip"], _sim_map.grip_needed(id),
			_sim_map.grip_max(id), province["suspicion"], SimBalance.SUSPICION_MAX)
	var grip_line: String = style["grip_numbers"]
	if _names != null:
		grip_line = "%s %s" % [_names.text("term.grip"), grip_line]
	var lines: Array[String] = [province["name"], grip_line, style["mark_numbers"]]
	return {"lines": lines, "style": style}


func _place_labels() -> Dictionary:
	var placed := {}
	if _shown.is_empty():
		return placed
	var view := _view()
	for id in _shown:
		var pixel: Array[int] = _sim_map.provinces[id]["label_point"]
		var label: Dictionary = _shown[id].duplicate(true)
		label["point"] = view["offset"] \
				+ (Vector2(pixel[0], pixel[1]) + Vector2(0.5, 0.5)) * view["scale"]
		placed[id] = label
	return placed


## The fill of a loaded province (M15).
func _fill_color(id: String) -> Color:
	return _shown[id]["style"]["fill"]


## Three lines, centred together on the label's point (M16).
func _draw_label(label: Dictionary) -> void:
	var lines: Array[String] = label["lines"]
	var style: Dictionary = label["style"]
	var font := ThemeDB.fallback_font
	var name_height := font.get_height(MapStyle.NAME_SIZE)
	var line_height := font.get_height(MapStyle.NUMBERS_SIZE)
	var middle: Vector2 = label["point"]
	middle.y -= line_height
	_draw_line_of_label(lines[0], MapStyle.NAME_SIZE, style["text"], middle)

	middle.y += (name_height + line_height) / 2.0
	var icon_width := MapStyle.TOWER_SIZE.x if style["tower"] else 0.0
	var icon := _draw_line_of_label(lines[1], MapStyle.NUMBERS_SIZE, style["text"], middle,
			icon_width)
	if style["tower"]:
		_draw_tower(icon, style["text"])

	middle.y += line_height
	var plate_size := Vector2(MapStyle.MARK_WIDTH + MapStyle.ICON_GAP \
			+ _text_width(lines[2], MapStyle.NUMBERS_SIZE) + 2.0 * MapStyle.PLATE_PADDING,
			line_height)
	draw_style_box(_plate, Rect2(middle - plate_size / 2.0, plate_size))
	icon = _draw_line_of_label(lines[2], MapStyle.NUMBERS_SIZE, style["mark_color"], middle,
			MapStyle.MARK_WIDTH)
	_draw_mark(style["mark"], icon, style["mark_color"])


## Writes one line centred on a point, with room for an icon before the text.
## Returns the middle of that room.
func _draw_line_of_label(text: String, font_size: int, color: Color, middle: Vector2,
		icon_width := 0.0) -> Vector2:
	var font := ThemeDB.fallback_font
	var before_text := icon_width + MapStyle.ICON_GAP if icon_width > 0.0 else 0.0
	var left := middle.x - (before_text + _text_width(text, font_size)) / 2.0
	var baseline := middle.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(left + before_text, baseline), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return Vector2(left + icon_width / 2.0, middle.y)


func _text_width(text: String, font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _draw_tower(middle: Vector2, color: Color) -> void:
	var tower := MapStyle.TOWER_SIZE
	var tooth := MapStyle.TOWER_TOOTH_SIZE
	# On whole pixels, so that the teeth are equally wide.
	var corner := (middle - tower / 2.0).round()
	draw_rect(Rect2(corner + Vector2(0, tooth.y), tower - Vector2(0, tooth.y)), color)
	var step := (tower.x - tooth.x) / (MapStyle.TOWER_TEETH - 1)
	for i in MapStyle.TOWER_TEETH:
		draw_rect(Rect2(corner + Vector2(i * step, 0), tooth), color)


func _draw_mark(mark: String, middle: Vector2, color: Color) -> void:
	match mark:
		MapStyle.MARK_CLOSED:
			var lid := _eye_line(middle - Vector2(0, MapStyle.CLOSED_EYE_DEPTH / 2.0),
					MapStyle.CLOSED_EYE_DEPTH)
			draw_polyline(lid, color, MapStyle.MARK_LINE_WIDTH, true)
		MapStyle.MARK_OPEN:
			for height: float in [-MapStyle.OPEN_EYE_HALF_HEIGHT, MapStyle.OPEN_EYE_HALF_HEIGHT]:
				draw_polyline(_eye_line(middle, height), color, MapStyle.MARK_LINE_WIDTH, true)
			draw_circle(middle, MapStyle.PUPIL_RADIUS, color, true, -1.0, true)
		MapStyle.MARK_ALARM:
			var top := (middle - Vector2(0, MapStyle.ALARM_HEIGHT / 2.0)).round()
			var half := MapStyle.MARK_WIDTH / 2.0
			draw_colored_polygon(PackedVector2Array([top,
					top + Vector2(half, MapStyle.ALARM_HEIGHT),
					top + Vector2(-half, MapStyle.ALARM_HEIGHT)]), color)
			# In the plate's colour, which makes it a hole in the triangle.
			for part: Rect2 in [MapStyle.ALARM_BAR, MapStyle.ALARM_DOT]:
				draw_rect(Rect2(top + part.position, part.size), MapStyle.PLATE)


## A curve as wide as a mark, from corner to corner of an eye. Its middle is
## `height` below the corners, or above them if that is negative.
func _eye_line(middle: Vector2, height: float) -> PackedVector2Array:
	var half := (MapStyle.MARK_WIDTH - MapStyle.MARK_LINE_WIDTH) / 2.0
	var line := PackedVector2Array()
	for i in EYE_STEPS + 1:
		var along := 2.0 * i / EYE_STEPS - 1.0
		line.append(middle + Vector2(along * half, height * (1.0 - along * along)))
	return line


## Fills are drawn in image pixels and scaled by the canvas, so that a very
## small view cannot make a shape that does not triangulate.
func _draw_fill(id: String, color: Color, view: Dictionary) -> void:
	var scale_now: float = view["scale"]
	draw_set_transform(view["offset"], 0.0, Vector2(scale_now, scale_now))
	for polygon: PackedVector2Array in shapes[id]:
		draw_colored_polygon(polygon, color)
	draw_set_transform(Vector2.ZERO)


## Outlines are drawn in screen pixels: their width does not follow the scale.
## A wide line that turns sharply gets spikes from draw_polyline, so the wide
## ones are separate sides with a disc on every corner.
func _draw_outline(id: String, color: Color, width: float, view: Dictionary) -> void:
	var scale_now: float = view["scale"]
	var to_screen := Transform2D(0.0, Vector2(scale_now, scale_now), 0.0, view["offset"])
	for polygon: PackedVector2Array in shapes[id]:
		var line := to_screen * polygon
		line.append(line[0])
		if width <= POLYLINE_MAX_WIDTH:
			draw_polyline(line, color, width, true)
			continue
		for i in line.size() - 1:
			draw_line(line[i], line[i + 1], color, width, true)
			# The sides are smoothed; smooth discs would take many times as long.
			draw_circle(line[i], width / 2.0, color)


## The scale and offset for the present size, for drawing and picking alike.
func _view() -> Dictionary:
	return MapPicker.fit(_picker.part_in_view, size)


## While a button is held down Godot goes on sending the mouse's moves from
## outside the control, where the map has pixels that are not shown.
func _pick(point: Vector2) -> String:
	if _picker == null or not Rect2(Vector2.ZERO, size).has_point(point):
		return ""
	var view := _view()
	return _picker.pick(point, view["scale"], view["offset"])


func _hover(id: String) -> void:
	if id == hovered:
		return
	hovered = id
	queue_redraw()
	province_hovered.emit(hovered)


## The outlines of one region. `bytes` has three bytes for each pixel.
static func _make_shape(bytes: PackedByteArray, width: int, box: Rect2i,
		color_key: Array[int]) -> Array[PackedVector2Array]:
	var red := color_key[0]
	var green := color_key[1]
	var blue := color_key[2]
	var mask := BitMap.new()
	mask.create(box.size)
	for y in box.size.y:
		var at := 3 * ((box.position.y + y) * width + box.position.x)
		for x in box.size.x:
			if bytes[at] == red and bytes[at + 1] == green and bytes[at + 2] == blue:
				mask.set_bit(x, y, true)
			at += 3
	var outlines: Array[PackedVector2Array] = []
	var to_image := Transform2D(0.0, Vector2(box.position))
	for polygon in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, box.size), SHAPE_EPSILON):
		outlines.append(to_image * polygon)
	return outlines
