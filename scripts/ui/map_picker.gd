class_name MapPicker
extends RefCounted
## Turns a point on the map view into a province id by the colour of the pixel
## under it, and works out which part of the image is in view. See the map spec,
## M7 to M11. Colours are compared as whole bytes, never as floats.

const FILE_LABEL := "regions.png"
const BLACK := 0
## Image pixels kept free around the loaded provinces.
const VIEW_MARGIN := 24
const OUTSIDE := Vector2i(-1, -1)
const INT32_MIN := -2147483648.0
const INT32_MAX := 2147483647.0

## What is wrong with the image. With any error every pick gives "".
var errors: Array[String] = []
## Every region's id to the smallest rectangle around its pixels.
var bounds: Dictionary = {}
## The part of the image the map view has to show, in image pixels.
var part_in_view := Rect2i()

var _size := Vector2i.ZERO
var _bytes := PackedByteArray()
var _loaded_by_color: Dictionary = {}  # packed colour to loaded id


func _init(image: Image, sim_map: SimMap) -> void:
	if not sim_map.errors.is_empty():
		errors.append("%s: not checked, the province data is invalid" % FILE_LABEL)
		return
	_check_format(image, sim_map.map_size)
	if not errors.is_empty():
		return
	_size = image.get_size()
	_bytes = _rgb_bytes(image)
	_check_pixels(sim_map.regions)
	if not errors.is_empty():
		return
	for region in sim_map.regions:
		if region["stage_1"]:
			_loaded_by_color[_pack(region["color_key"])] = region["id"]
	part_in_view = _find_part_in_view(sim_map.ids)


## The image pixel under a point of the map view, or -1, -1 if there is no
## sensible answer. The result can lie outside the image.
static func screen_to_pixel(point: Vector2, scale: float, offset: Vector2) -> Vector2i:
	if not (is_finite(scale) and scale > 0.0 and point.is_finite() and offset.is_finite()):
		return OUTSIDE
	return Vector2i(
		_floor_to_int32((point.x - offset.x) / scale),
		_floor_to_int32((point.y - offset.y) / scale))


## The loaded province a pixel belongs to, or "".
func province_at(pixel: Vector2i) -> String:
	if not errors.is_empty():
		return ""
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= _size.x or pixel.y >= _size.y:
		return ""
	return _loaded_by_color.get(_color_at(pixel), "")


## The loaded province under a point of the map view, or "".
func pick(point: Vector2, scale: float, offset: Vector2) -> String:
	return province_at(screen_to_pixel(point, scale, offset))


## A copy of the checked image, in FORMAT_RGB8, or null if there are errors.
func checked_image() -> Image:
	if not errors.is_empty():
		return null
	return Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGB8, _bytes)


## The scale and offset that show the whole part, centred, in a view of this size.
static func fit(part: Rect2i, area: Vector2) -> Dictionary:
	if not (area.is_finite() and area.x > 0.0 and area.y > 0.0 and part.has_area()):
		return {"scale": 0.0, "offset": Vector2.ZERO}
	var scale := minf(area.x / part.size.x, area.y / part.size.y)
	var offset := (area - Vector2(part.size) * scale) / 2.0 - Vector2(part.position) * scale
	return {"scale": scale, "offset": offset}


## Checks 1 to 4 of M7. Each stops the checking.
func _check_format(image: Image, map_size: Vector2i) -> void:
	if image == null or image.is_empty():
		errors.append("%s: cannot be read" % FILE_LABEL)
	elif image.is_compressed():
		errors.append("%s: imported with compression" % FILE_LABEL)
	elif image.has_mipmaps():
		errors.append("%s: imported with mipmaps" % FILE_LABEL)
	elif image.get_size() != map_size:
		errors.append("%s: is %d by %d, should be %d by %d" % [
			FILE_LABEL, image.get_width(), image.get_height(), map_size.x, map_size.y])


## Checks 5 to 7 of M7, and the bounds, in one pass over all pixels. Pixels are
## taken in runs of one colour, so that most of them cost one comparison.
func _check_pixels(regions: Array[Dictionary]) -> void:
	var boxes := {BLACK: Rect2i()}
	for region in regions:
		boxes[_pack(region["color_key"])] = Rect2i()
	var unknown := 0
	var first_unknown := OUTSIDE
	var at := 0
	for y in _size.y:
		var run_start := 0
		var run_color := (_bytes[at] << 16) | (_bytes[at + 1] << 8) | _bytes[at + 2]
		for x in range(1, _size.x + 1):
			at += 3
			var color := -1  # ends the last run of the row
			if x < _size.x:
				color = (_bytes[at] << 16) | (_bytes[at + 1] << 8) | _bytes[at + 2]
			if color == run_color:
				continue
			if boxes.has(run_color):
				var run := Rect2i(run_start, y, x - run_start, 1)
				var box: Rect2i = boxes[run_color]
				boxes[run_color] = box.merge(run) if box.has_area() else run
			else:
				if unknown == 0:
					first_unknown = Vector2i(run_start, y)
				unknown += x - run_start
			run_start = x
			run_color = color

	if unknown > 0:
		errors.append("%s: %d pixels of unknown colour, the first at %d, %d" % [
			FILE_LABEL, unknown, first_unknown.x, first_unknown.y])
	for region in regions:
		var box: Rect2i = boxes[_pack(region["color_key"])]
		if box.has_area():
			bounds[region["id"]] = box
		else:
			errors.append("%s: not in %s" % [region["id"], FILE_LABEL])
	for region in regions:
		var point := Vector2i(region["label_point"][0], region["label_point"][1])
		if bounds.has(region["id"]) and _color_at(point) != _pack(region["color_key"]):
			errors.append("%s: label point is outside it" % region["id"])


func _find_part_in_view(ids: Array[String]) -> Rect2i:
	var part: Rect2i = bounds[ids[0]]
	for id in ids:
		part = part.merge(bounds[id])
	return part.grow(VIEW_MARGIN).intersection(Rect2i(Vector2i.ZERO, _size))


func _color_at(pixel: Vector2i) -> int:
	var at := 3 * (pixel.y * _size.x + pixel.x)
	return (_bytes[at] << 16) | (_bytes[at + 1] << 8) | _bytes[at + 2]


static func _rgb_bytes(image: Image) -> PackedByteArray:
	if image.get_format() == Image.FORMAT_RGB8:
		return image.get_data()
	var copy: Image = image.duplicate()  # the caller's image stays as it is
	copy.convert(Image.FORMAT_RGB8)
	return copy.get_data()


static func _pack(color_key: Array[int]) -> int:
	return (color_key[0] << 16) | (color_key[1] << 8) | color_key[2]


## Vector2i holds 32-bit numbers. Without the limit a point very far away would
## wrap round and could land inside the image.
static func _floor_to_int32(value: float) -> int:
	return floori(clampf(value, INT32_MIN, INT32_MAX))
