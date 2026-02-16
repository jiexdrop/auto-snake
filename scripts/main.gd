extends Node2D

# Snake AI: Greedy Solver + Longest Path Heuristic
# Prevents loops by "stretching" the path when following the tail.

const CELL_SIZE = 30
const SCREEN_WIDTH = 540
const SCREEN_HEIGHT = 960

var snake_body = []
var snake_direction = Vector2.RIGHT
var food_position = Vector2.ZERO
var score = 0
var game_speed = 0.05 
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
	for segment in snake_body:
		segment.queue_free()
	snake_body.clear()
	
	var start_x = int(grid_width / 4)
	var start_y = int(grid_height / 2)
	for i in range(3):
		var segment = create_snake_segment()
		segment.position = Vector2((start_x - i) * CELL_SIZE, start_y * CELL_SIZE)
		snake_body.append(segment)
		add_child(segment)
	snake_direction = Vector2.RIGHT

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
	queue_redraw()

# ===== AI LOGIC =====

func ai_decide_direction():
	var head = grid_position(snake_body[0].position)
	var food = grid_position(food_position)
	var snake_cells = []
	for s in snake_body: 
		snake_cells.append(grid_position(s.position))

	# 1. Try to find path to food
	var path_to_food = find_path(head, food, snake_cells)
	
	if path_to_food.size() > 1:
		# Simulate eating the food to see if it's a trap
		var virtual_snake = simulate_path(snake_cells, path_to_food)
		var virtual_head = virtual_snake[0]
		var virtual_tail = virtual_snake[-1]
		
		# If after eating, we can still reach our tail, it's safe
		if find_path(virtual_head, virtual_tail, virtual_snake).size() > 1:
			snake_direction = path_to_food[1] - head
			return

	# 2. If food is unreachable or unsafe, follow the tail
	var tail = grid_position(snake_body[-1].position)
	var path_to_tail = find_longest_path(head, tail, snake_cells)
	if path_to_tail.size() > 1:
		snake_direction = path_to_tail[1] - head
		return

	# 3. Last resort: Move to any valid space with most room
	snake_direction = get_most_open_direction(head, snake_cells)

func find_path(start: Vector2, goal: Vector2, snake_cells: Array) -> Array:
	var open_set = [start]
	var came_from = {}
	var g_score = {start: 0}
	var f_score = {start: manhattan(start, goal)}

	while open_set.size() > 0:
		var current = open_set[0]
		for node in open_set:
			if f_score.get(node, INF) < f_score.get(current, INF): 
				current = node
		
		if current == goal: 
			return reconstruct_path(came_from, current)
			
		open_set.erase(current)

		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var neighbor = current + dir
			if is_valid(neighbor, snake_cells) or neighbor == goal:
				var tg = g_score[current] + 1
				if tg < g_score.get(neighbor, INF):
					came_from[neighbor] = current
					g_score[neighbor] = tg
					f_score[neighbor] = tg + manhattan(neighbor, goal)
					if neighbor not in open_set: 
						open_set.append(neighbor)
	return []

func find_longest_path(start: Vector2, goal: Vector2, snake_cells: Array) -> Array:
	# Heuristic for stalling: move to valid neighbor furthest from goal
	var neighbors = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	neighbors.shuffle()
	
	var best_neighbor = Vector2.ZERO
	var max_dist = -1
	
	for dir in neighbors:
		var n = start + dir
		if is_valid(n, snake_cells):
			var d = manhattan(n, goal)
			if d > max_dist:
				max_dist = d
				best_neighbor = n
	
	if best_neighbor != Vector2.ZERO:
		return [start, best_neighbor]
	return []

func simulate_path(current_snake: Array, path: Array) -> Array:
	var virtual_snake = current_snake.duplicate()
	# Simulate the movement along the path
	for i in range(1, path.size()):
		virtual_snake.insert(0, path[i])
		virtual_snake.pop_back()
	return virtual_snake

func get_most_open_direction(head: Vector2, snake_cells: Array) -> Vector2:
	var best_dir = snake_direction
	var max_space = -1
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var n = head + dir
		if is_valid(n, snake_cells):
			var space = flood_fill_count(n, snake_cells)
			if space > max_space:
				max_space = space
				best_dir = dir
	return best_dir

func flood_fill_count(start: Vector2, snake_cells: Array) -> int:
	var stack = [start]
	var visited = {} # Use a Dictionary for speed
	var snake_lookup = {}
	for s in snake_cells: snake_lookup[s] = true
	
	var count = 0
	while stack.size() > 0:
		var curr = stack.pop_back()
		if visited.has(curr) or snake_lookup.has(curr): continue
		
		visited[curr] = true
		count += 1
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var n = curr + dir
			if n.x >= 0 and n.x < grid_width and n.y >= 0 and n.y < grid_height:
				stack.append(n)
	return count

# ===== UTILS =====

func is_valid(pos: Vector2, snake_cells: Array) -> bool:
	return pos.x >= 0 and pos.x < grid_width and pos.y >= 0 and pos.y < grid_height and not pos in snake_cells

func manhattan(a, b): 
	return abs(a.x - b.x) + abs(a.y - b.y)

func reconstruct_path(came_from, current):
	var p = [current]
	while current in came_from:
		current = came_from[current]
		p.insert(0, current)
	return p

func grid_position(pixel_pos: Vector2) -> Vector2:
	return Vector2(floor(pixel_pos.x / CELL_SIZE), floor(pixel_pos.y / CELL_SIZE))

func move_snake():
	var head_pos = snake_body[0].position
	var new_head_pos = head_pos + snake_direction * CELL_SIZE
	var g_head = grid_position(new_head_pos)
	
	# Collision check
	var body_cells = []
	for i in range(snake_body.size() - 1): 
		body_cells.append(grid_position(snake_body[i].position))
		
	if g_head.x < 0 or g_head.x >= grid_width or g_head.y < 0 or g_head.y >= grid_height or g_head in body_cells:
		reset_game()
		return

	if new_head_pos.distance_to(food_position) < 5:
		score += 1
		update_score_display()
		var new_seg = create_snake_segment()
		new_seg.position = new_head_pos
		snake_body.insert(0, new_seg)
		add_child(new_seg)
		spawn_food()
	else:
		var tail = snake_body.pop_back()
		tail.position = new_head_pos
		snake_body.insert(0, tail)

func spawn_food():
	var occupied = []
	for s in snake_body: 
		occupied.append(grid_position(s.position))
	
	var possible_positions = []
	for x in range(grid_width):
		for y in range(grid_height):
			var p = Vector2(x, y)
			if not p in occupied:
				possible_positions.append(p)
	
	if possible_positions.size() > 0:
		var pos = possible_positions[randi() % possible_positions.size()]
		food_position = pos * CELL_SIZE
		food_sprite.position = food_position
	else:
		print("Game Won!")

func update_score_display():
	score_label.text = "SCORE: " + str(score)

func reset_game():
	score = 0
	initialize_snake()
	spawn_food()
	update_score_display()

func _draw():
	if snake_body.size() == 0: return
	var grid_to_index = {}
	for i in range(snake_body.size()):
		grid_to_index[grid_position(snake_body[i].position)] = i
	
	var border_color = Color(0.1, 0.4, 0.15)
	for i in range(snake_body.size()):
		var pos = snake_body[i].position
		var g_pos = grid_position(pos)
		var checks = [
			{"dir": Vector2.UP, "s": Vector2(0,0), "e": Vector2(CELL_SIZE,0)},
			{"dir": Vector2.DOWN, "s": Vector2(0,CELL_SIZE), "e": Vector2(CELL_SIZE,CELL_SIZE)},
			{"dir": Vector2.LEFT, "s": Vector2(0,0), "e": Vector2(0,CELL_SIZE)},
			{"dir": Vector2.RIGHT, "s": Vector2(CELL_SIZE,0), "e": Vector2(CELL_SIZE,CELL_SIZE)}
		]
		for c in checks:
			if not grid_to_index.has(g_pos + c.dir) or abs(grid_to_index[g_pos + c.dir] - i) != 1:
				draw_line(pos + c.s, pos + c.e, border_color, 3)
