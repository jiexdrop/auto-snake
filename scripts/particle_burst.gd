extends Node2D

func _ready():
	spawn_particles()
	
	var timer = Timer.new()
	timer.wait_time = 1.0
	timer.one_shot = true
	timer.timeout.connect(queue_free)
	add_child(timer)
	timer.start()

func spawn_particles():
	for i in range(30):
		var particle = ColorRect.new()
		var size = randf_range(6, 14)
		particle.size = Vector2(size, size)
		particle.pivot_offset = particle.size / 2
		
		var hue = randf()
		particle.color = Color.from_hsv(hue, 0.9, 1.0)
		
		var angle = randf() * TAU
		var speed = randf_range(150, 400)
		var velocity = Vector2(cos(angle), sin(angle)) * speed
		
		particle.position = Vector2.ZERO
		add_child(particle)
		
		animate_particle(particle, velocity)

func animate_particle(particle, velocity):
	var lifetime = randf_range(0.3, 0.7)
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	var end_pos = particle.position + velocity * lifetime / 60.0
	tween.tween_property(particle, "position", end_pos, lifetime)
	tween.tween_property(particle, "scale", Vector2.ZERO, lifetime)
	tween.tween_property(particle, "modulate:a", 0.0, lifetime)
	tween.tween_property(particle, "rotation", randf_range(-PI, PI), lifetime)
