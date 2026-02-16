extends ColorRect

func _ready():
	size = Vector2(26, 26)
	pivot_offset = size / 2
	color = Color(0.4, 1.0, 0.5, 0.7)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.4)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_property(self, "rotation", randf_range(-PI, PI), 0.4)
	tween.tween_callback(queue_free)
