class_name Art
extends RefCounted
## Atlas lookups for the painted character and prop sheets.

const PROP_REGIONS: Array[Rect2] = [
	Rect2(0, 0, 650, 610),      # 0 flowering tree
	Rect2(680, 0, 410, 600),    # 1 garden lamp
	Rect2(1100, 0, 436, 600),   # 2 copper mechanism
	Rect2(10, 630, 630, 380),   # 3 handheld concept
	Rect2(700, 630, 410, 390),  # 4 memory token
	Rect2(1170, 600, 366, 424), # 5 batteries
]
const PROP_HEIGHTS: Array[float] = [210.0, 130.0, 130.0, 210.0, 55.0, 55.0]

static var _cache := {}


static func atlas(sheet: String, region: Rect2) -> AtlasTexture:
	var key := "%s:%s" % [sheet, region]
	if _cache.has(key):
		return _cache[key]
	var texture := AtlasTexture.new()
	texture.atlas = load("res://assets/%s.png" % sheet)
	texture.region = region
	_cache[key] = texture
	return texture


static func prop(index: int) -> AtlasTexture:
	return atlas("props", PROP_REGIONS[index])


static func _cast_cell() -> Vector2:
	var sheet: Texture2D = load("res://assets/cast.png")
	return Vector2(sheet.get_width() / 4.0, sheet.get_height() / 2.0)


## Full-body frame of Pip or Nia. Expressions: 0 idle, 1 alert, 2 carrying/listening, 3 happy.
static func cast_frame(person: String, expression: int = 0) -> AtlasTexture:
	var cell := _cast_cell()
	var row := 0 if person == "pip" else 1
	var height := cell.y - 22 if person == "pip" else cell.y
	return atlas("cast", Rect2(Vector2(expression, row) * cell, Vector2(cell.x, height)))


## Head-and-shoulders crop used by dialogue and menus.
static func portrait(person: String, expression: int = 0) -> AtlasTexture:
	if person == "milo":
		var sheet: Texture2D = load("res://assets/milo.png")
		return atlas("milo", Rect2(0, 0, sheet.get_width() / 6.0, sheet.get_height() / 4.0 * 0.73))
	var cell := _cast_cell()
	return atlas("cast", Rect2(Vector2(expression, 0 if person == "pip" else 1) * cell, Vector2(cell.x, cell.y * 0.7)))
