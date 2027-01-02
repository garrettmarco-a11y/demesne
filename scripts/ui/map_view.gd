class_name MapView
extends Control
## Draws the map and reports the province under the mouse and the chosen one.
## See the map spec, M12 to M14. What lies under a point is decided by MapPicker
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

## The loaded province under the mouse, or "". Only to be read from outside.
var hovered := ""
## The chosen loaded province, or "". From outside, change it with select().
var selected := ""
## Every region's id, loaded or not, to its outlines in image pixels: an Array
## of PackedVector2Array, normally of one. Only to be read from outside.
var shapes: Dictionary = {}

var _sim_map: SimMap
var _picker: MapPicker


func _init() -> void:
	clip_contents = true


## Called once, when neither has errors.
func setup(sim_map: SimMap, picker: MapPicker) -> void:
	_sim_map = sim_map
	_picker = picker
	var bytes := picker.checked_image().get_data()
	for region in sim_map.regions:
		shapes[region["id"]] = _make_shape(bytes, sim_map.map_size.x,
				picker.bounds[region["id"]], region["color_key"])
	refresh()


## Draws again from the present state.
func refresh() -> void:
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


## The fill of a loaded province. For now the slate of Grip 0 for all of them;
## the fill by Grip (M15) changes only this function.
func _fill_color(_id: String) -> Color:
	return MapStyle.SLATE_LOW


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
