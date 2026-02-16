extends ColorRect

var time_passed = 0.0
var glow_rect: ColorRect

func _ready():
	size = Vector2(24, 24)
	pivot_offset = size / 2
	color = Color(1.0, 0.3, 0.3)

	glow_rect = ColorRect.new()
	glow_rect.size = size
	glow_rect.position = Vector2.ZERO
	glow_rect.color = Color(1.0, 0.5, 0.3, 0.4)
	glow_rect.z_index = -1

	add_child(glow_rect)

func _process(delta):
	time_passed += delta * 4.0
	
	var pulse = 1.0 + sin(time_passed) * 0.3
	#scale = Vector2(pulse, pulse)
	
	#rotation = sin(time_passed * 0.5) * 0.4
	
	var hue = 0.0 + sin(time_passed * 2.0) * 0.15
	color = Color.from_hsv(hue, 0.9, 1.0)
	
	if glow_rect:
		var glow_pulse = 1.0 + sin(time_passed * 1.5) * 0.5
		glow_rect.scale = Vector2(glow_pulse, glow_pulse)
		glow_rect.color.a = 0.3 + sin(time_passed * 2.0) * 0.2
