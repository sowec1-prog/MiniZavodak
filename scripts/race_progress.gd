extends RefCounted
class_name RaceProgress

var checkpoint_count: int
var total_laps: int
var next_checkpoint: int = 1
var laps_completed: int = 0
var finished: bool = false

func _init(p_checkpoint_count: int = 8, p_total_laps: int = 3) -> void:
    checkpoint_count = maxi(2, p_checkpoint_count)
    total_laps = maxi(1, p_total_laps)
    next_checkpoint = 1 % checkpoint_count

func hit_checkpoint(index: int) -> bool:
    if finished or index != next_checkpoint:
        return false
    _advance_from(index)
    return true

func hit_shortcut_checkpoint(index: int) -> bool:
    if finished or index == 0 or index != (next_checkpoint + 1) % checkpoint_count:
        return false
    _advance_from(index)
    return true

func _advance_from(index: int) -> void:
    if index == 0:
        laps_completed += 1
        if laps_completed >= total_laps:
            finished = true
    next_checkpoint = (index + 1) % checkpoint_count
