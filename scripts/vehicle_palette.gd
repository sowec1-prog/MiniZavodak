extends RefCounted
class_name VehiclePalette

const COLOR_COUNT := 256
const COLUMNS := 16
const ROWS := 16

static func color_for_index(index: int) -> Color:
	var safe_index := posmod(index, COLOR_COUNT)
	var column := safe_index % COLUMNS
	var row := safe_index / COLUMNS
	var hue := float(column) / float(COLUMNS)
	var value := lerpf(1.0, 0.40, float(row) / float(ROWS - 1))
	return Color.from_hsv(hue, 0.86, value, 1.0)

static func colors() -> Array[Color]:
	var result: Array[Color] = []
	for index in range(COLOR_COUNT):
		result.append(color_for_index(index))
	return result

static func color_index(color: Color) -> int:
	for index in range(COLOR_COUNT):
		if color_for_index(index).is_equal_approx(color):
			return index
	return -1

static func unique_npc_colors(player_color: Color, count: int, seed_value: int) -> Array[Color]:
	var result: Array[Color] = []
	var used: Array[Color] = [player_color]
	var cursor := posmod(seed_value, COLOR_COUNT)
	while result.size() < count:
		var candidate := color_for_index(cursor)
		var duplicate := false
		for prior in used:
			if candidate.is_equal_approx(prior):
				duplicate = true
				break
		if not duplicate:
			result.append(candidate)
			used.append(candidate)
		cursor = posmod(cursor + 29, COLOR_COUNT)
	return result
