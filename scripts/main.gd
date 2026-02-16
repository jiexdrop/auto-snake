extends Node2D

# Snake AI using GreedySolver Algorithm
# Implements the strategy of finding longest path to tail for safety

const GRID_SIZE = 20
const CELL_SIZE = 30
const SCREEN_WIDTH = 540
const SCREEN_HEIGHT = 960

var snake_body = []
var snake_direction = Vector2.RIGHT
var food_position = Vector2.ZERO
var score = 0
var game_speed = 0.15
var move_timer = 0.0
var grid_width = 0
var grid_height = 0

@onready var food_sprite = $Food
@onready var score_label = $UI/ScoreLabel

func _ready():
	randomize()
	grid_width = int(SCREEN_WIDTH / CELL_SIZE)
	grid_height = int(SCREEN_HEIGHT / CELL_SIZE)
	
	initialize_snake()
	spawn_food()
	update_score_display()

func initialize_snake():
	snake_body.clear()
	var start_x = grid_width / 2
	var start_y = grid_height / 2
	
	# Create initial snake with 3 segments
	for i in range(3):
		var segment = create_snake_segment()
		segment.position = Vector2((start_x - i) * CELL_SIZE, start_y * CELL_SIZE)
		snake_body.append(segment)
		add_child(segment)
		
func create_snake_segment():
	var segment = ColorRect.new()
	segment.z_index = -10
	segment.size = Vector2(CELL_SIZE, CELL_SIZE)
	segment.color = Color(0.2, 0.8, 0.3)
	return segment
	
func _process(delta):
	move_timer += delta
	
	if move_timer >= game_speed:
		move_timer = 0.0
		ai_decide_direction()
		move_snake()
	
	# Request redraw every frame for outlines
	queue_redraw()

func _draw():
	if snake_body.size() == 0:
		return

	# 1. Map grid positions to their index in the snake array
	var grid_to_index = {}
	for i in range(snake_body.size()):
		var g_pos = grid_position(snake_body[i].position)
		grid_to_index[g_pos] = i
	
	var border_color = Color(0.1, 0.4, 0.15)
	var border_width = 3
	
	# 2. Iterate through each segment
	for i in range(snake_body.size()):
		var pos = snake_body[i].position
		var g_pos = grid_position(pos)
		
		# Define the 4 directions to check
		var checks = [
			{"dir": Vector2.UP,    "start": Vector2(0, 0), "end": Vector2(CELL_SIZE, 0)},
			{"dir": Vector2.DOWN,  "start": Vector2(0, CELL_SIZE), "end": Vector2(CELL_SIZE, CELL_SIZE)},
			{"dir": Vector2.LEFT,  "start": Vector2(0, 0), "end": Vector2(0, CELL_SIZE)},
			{"dir": Vector2.RIGHT, "start": Vector2(CELL_SIZE, 0), "end": Vector2(CELL_SIZE, CELL_SIZE)}
		]
		
		for check in checks:
			var neighbor_grid_pos = g_pos + check.dir
			var should_draw_line = true
			
			if grid_to_index.has(neighbor_grid_pos):
				var neighbor_idx = grid_to_index[neighbor_grid_pos]
				
				# CRITICAL LOGIC: 
				# Only skip drawing the line if the neighbor on the grid 
				# is the segment immediately before or after this one in the body list.
				if neighbor_idx == i - 1 or neighbor_idx == i + 1:
					should_draw_line = false
			
			if should_draw_line:
				draw_line(
					pos + check.start, 
					pos + check.end, 
					border_color, 
					border_width
				)
# ===== GREEDY SOLVER ALGORITHM =====
func ai_decide_direction():
	var head_pos = grid_position(snake_body[0].position)
	var food_pos = grid_position(food_position)
	var tail_pos = grid_position(snake_body[-1].position)
	
	# Step 1: Find shortest path to food
	var path_to_food = find_shortest_path(head_pos, food_pos)
	
	if path_to_food.size() > 1:
		# Step 2: Check if board will be full after eating
		if is_board_full_after_eating():
			snake_direction = path_to_food[1] - head_pos
			return
		
		# Step 3: Simulate eating the food and check if we can reach tail
		var virtual_snake = get_virtual_snake_after_eating(path_to_food)
		var virtual_head = virtual_snake[0]
		var virtual_tail = virtual_snake[-1]
		
		# Just check if ANY path exists to tail after eating
		var path_to_tail_after_eating = find_shortest_path_with_snake(virtual_head, virtual_tail, virtual_snake)
		
		if path_to_tail_after_eating.size() > 1:
			# Safe to go to food
			snake_direction = path_to_food[1] - head_pos
			return
	
	# Step 4: Follow tail
	var path_to_tail = find_shortest_path(head_pos, tail_pos)
	if path_to_tail.size() > 1:
		snake_direction = path_to_tail[1] - head_pos
		return
	
	# Step 5: Last resort - move away from food
	snake_direction = find_move_away_from_food(head_pos, food_pos)

# ===== SHORTEST PATH (A* Algorithm) =====
func find_shortest_path(start: Vector2, goal: Vector2) -> Array:
	return find_shortest_path_with_snake(start, goal, [])

func find_shortest_path_with_snake(start: Vector2, goal: Vector2, virtual_snake: Array) -> Array:
	var open_set = [start]
	var came_from = {}
	var g_score = {start: 0}
	var f_score = {start: manhattan_distance(start, goal)}
	var iterations = 0
	var MAX_ITERATIONS = 500  # Add this limit
	
	while open_set.size() > 0 and iterations < MAX_ITERATIONS:  # Add iteration check
		iterations += 1
		var current = get_lowest_f_score(open_set, f_score)
		
		if current == goal:
			return reconstruct_path(came_from, current)
		
		open_set.erase(current)
		
		for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var neighbor = current + direction
			
			if not is_valid_position(neighbor, virtual_snake):
				continue
			
			var tentative_g = g_score.get(current, INF) + 1
			
			if tentative_g < g_score.get(neighbor, INF):
				came_from[neighbor] = current
				g_score[neighbor] = tentative_g
				f_score[neighbor] = tentative_g + manhattan_distance(neighbor, goal)
				
				if neighbor not in open_set:
					open_set.append(neighbor)
	
	return []

# ===== HELPER FUNCTIONS =====
func is_board_full_after_eating() -> bool:
	var total_cells = grid_width * grid_height
	var snake_length_after_eating = snake_body.size() + 1
	return snake_length_after_eating >= total_cells

func get_virtual_snake_after_eating(path: Array) -> Array:
	var virtual_snake = []
	
	# The new head will be at the food position (last position in path)
	virtual_snake.append(path[-1])
	
	# Add current body positions (all segments stay since we ate food)
	for segment in snake_body:
		var pos = grid_position(segment.position)
		virtual_snake.append(pos)
	
	return virtual_snake

func find_move_away_from_food(head_pos: Vector2, food_pos: Vector2) -> Vector2:
	var directions = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	var best_direction = snake_direction
	var max_distance = -1
	
	for direction in directions:
		var next_pos = head_pos + direction
		if is_valid_position(next_pos, []):
			var dist = manhattan_distance(next_pos, food_pos)
			if dist > max_distance:
				max_distance = dist
				best_direction = direction
	
	return best_direction

func get_lowest_f_score(open_set: Array, f_score: Dictionary) -> Vector2:
	var lowest = open_set[0]
	var lowest_score = f_score.get(lowest, INF)
	
	for node in open_set:
		var score = f_score.get(node, INF)
		if score < lowest_score:
			lowest = node
			lowest_score = score
	
	return lowest

func reconstruct_path(came_from: Dictionary, current: Vector2) -> Array:
	var path = [current]
	while came_from.has(current):
		current = came_from[current]
		path.insert(0, current)
	return path

func manhattan_distance(a: Vector2, b: Vector2) -> float:
	return abs(a.x - b.x) + abs(a.y - b.y)

func is_valid_position(pos: Vector2, virtual_snake: Array) -> bool:
	# Check bounds
	if pos.x < 0 or pos.x >= grid_width or pos.y < 0 or pos.y >= grid_height:
		return false
	
	# Check collision with virtual snake if provided
	if virtual_snake.size() > 0:
		# For virtual snake, check all segments except the last one (tail will move)
		for i in range(virtual_snake.size() - 1):
			if pos == virtual_snake[i]:
				return false
	else:
		# Check collision with actual snake
		# Include all segments in the check during pathfinding
		for segment in snake_body:
			var segment_pos = grid_position(segment.position)
			if segment_pos == pos:
				return false
	
	return true

func grid_position(pixel_pos: Vector2) -> Vector2:
	return Vector2(int(pixel_pos.x / CELL_SIZE), int(pixel_pos.y / CELL_SIZE))

# ===== SNAKE MOVEMENT AND GAME LOGIC =====
func move_snake():
	var head = snake_body[0]
	var new_head_pos = head.position + snake_direction * CELL_SIZE
	
	# Check bounds
	if new_head_pos.x < 0 or new_head_pos.x >= SCREEN_WIDTH or \
	   new_head_pos.y < 0 or new_head_pos.y >= SCREEN_HEIGHT:
		reset_game()
		return
	
	# Check self collision
	for i in range(1, snake_body.size()):
		if snake_body[i].position.distance_to(new_head_pos) < CELL_SIZE / 2:
			reset_game()
			return
	
	# Check if food eaten
	var ate_food = new_head_pos.distance_to(food_position) < CELL_SIZE
	
	if ate_food:
		score += 1
		update_score_display()
		grow_snake(new_head_pos)
		spawn_food()
		game_speed = max(0.05, game_speed - 0.005)
	else:
		# Move snake
		var tail = snake_body.pop_back()
		tail.queue_free()
		
		var new_segment = create_snake_segment()
		new_segment.position = new_head_pos
		snake_body.insert(0, new_segment)
		add_child(new_segment)

func grow_snake(new_pos: Vector2):
	var new_segment = create_snake_segment()
	new_segment.position = new_pos
	snake_body.insert(0, new_segment)
	add_child(new_segment)

func spawn_food():
	var valid_position = false
	
	while not valid_position:
		var x = randi() % grid_width
		var y = randi() % grid_height
		food_position = Vector2(x * CELL_SIZE, y * CELL_SIZE)
		
		valid_position = true
		for segment in snake_body:
			if segment.position.distance_to(food_position) < CELL_SIZE:
				valid_position = false
				break
	
	food_sprite.position = food_position

func update_score_display():
	score_label.text = "SCORE: " + str(score)

func reset_game():
	for segment in snake_body:
		segment.queue_free()
	
	snake_body.clear()
	score = 0
	game_speed = 0.15
	snake_direction = Vector2.RIGHT
	
	initialize_snake()
	spawn_food()
	update_score_display()
