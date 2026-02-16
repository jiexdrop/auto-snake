extends Node2D

const CELL_SIZE = 30
const SCREEN_WIDTH = 540
const SCREEN_HEIGHT = 960

var time_passed = 0.0

func _ready():
	draw_grid()

func _process(delta):
	time_passed += delta
	queue_redraw()

func draw_grid():
	queue_redraw()

func _draw():
	var pulse = sin(time_passed * 2.0) * 0.5 + 0.5
	var alpha = 0.05 + pulse * 0.05
	
	for x in range(0, int(SCREEN_WIDTH / CELL_SIZE) + 1):
		var start = Vector2(x * CELL_SIZE, 0)
		var end = Vector2(x * CELL_SIZE, SCREEN_HEIGHT)
		draw_line(start, end, Color(0.3, 0.5, 0.7, alpha), 1.0)
	
	for y in range(0, int(SCREEN_HEIGHT / CELL_SIZE) + 1):
		var start = Vector2(0, y * CELL_SIZE)
		var end = Vector2(SCREEN_WIDTH, y * CELL_SIZE)
		draw_line(start, end, Color(0.3, 0.5, 0.7, alpha), 1.0)
