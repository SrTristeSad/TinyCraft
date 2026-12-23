extends Node2D

const TILE: int = 32
const RADIUS: int = 32
const REACH: float = 128.0
var noise := FastNoiseLite.new()
var edits: Dictionary = {}
var player := Vector2(16, 16)
var camera := Camera2D.new()

func _ready() -> void:
	noise.seed = 2026
	noise.frequency = 0.045
	add_child(camera)
	camera.position = player
	camera.make_current()
	queue_redraw()

func terrain(cell: Vector2i) -> int:
	if edits.has(cell):
		return int(edits[cell])
	var value := noise.get_noise_2d(cell.x, cell.y)
	if value < -0.25:
		return 0
	if value > 0.35:
		return 2
	return 1

func _process(delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A): direction.x -= 1
	if Input.is_physical_key_pressed(KEY_D): direction.x += 1
	if Input.is_physical_key_pressed(KEY_W): direction.y -= 1
	if Input.is_physical_key_pressed(KEY_S): direction.y += 1
	if direction.length_squared() > 0:
		player += direction.normalized() * 160.0 * delta
		camera.position = player
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var target := get_global_mouse_position()
		if player.distance_to(target) > REACH:
			return
		var cell := Vector2i((target / TILE).floor())
		if event.button_index == MOUSE_BUTTON_LEFT:
			edits[cell] = 1
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			edits[cell] = 3
		queue_redraw()

func _draw() -> void:
	var center := Vector2i((player / TILE).floor())
	var colors: Array[Color] = [Color("#427da4"), Color("#79a84f"), Color("#858b8b"), Color("#96633d")]
	for y in range(center.y - RADIUS, center.y + RADIUS):
		for x in range(center.x - RADIUS, center.x + RADIUS):
			var cell := Vector2i(x, y)
			draw_rect(Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE)), colors[terrain(cell)])
	draw_circle(player, 10.0, Color("#f6dfaa"))
