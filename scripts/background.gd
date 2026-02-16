extends ColorRect

var time_passed = 0.0

func _ready():
	size = Vector2(540, 960)

func _process(delta):
	time_passed += delta * 0.5
	
	var hue1 = 0.6 + sin(time_passed) * 0.1
	var hue2 = 0.55 + cos(time_passed * 0.7) * 0.1
	
	var color1 = Color.from_hsv(hue1, 0.3, 0.15)
	var color2 = Color.from_hsv(hue2, 0.4, 0.1)
	
	var gradient = Gradient.new()
	gradient.add_point(0.0, color1)
	gradient.add_point(1.0, color2)
	
	var gradient_texture = GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.fill_from = Vector2(0, 0)
	gradient_texture.fill_to = Vector2(0, 1)
	
	material = ShaderMaterial.new()
