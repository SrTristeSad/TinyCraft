extends Node2D

const TILE := 32
const CHUNK := 16
const RADIUS := 2
const REACH := 128.0
const SAVE := "user://world.save"
var noise := FastNoiseLite.new()
var chunks: Dictionary = {}
var edits: Dictionary = {}
var player := Vector2(16, 16)
var camera := Camera2D.new()
var center := Vector2i(999999, 999999)
var dirty := false
var save_elapsed := 0.0

func _ready() -> void:
	noise.seed = 2026
	noise.frequency = 0.045
	load_world()
	add_child(camera)
	camera.position = player
	camera.make_current()
	refresh_chunks()

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i((p / TILE).floor())

func chunk_at(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / CHUNK).floor())

func ground(cell: Vector2i) -> int:
	return 0 if noise.get_noise_2d(cell.x, cell.y) < -0.25 else 1

func obstacle(cell: Vector2i) -> int:
	if edits.has(cell):
		return int(edits[cell])
	return 2 if noise.get_noise_2d(cell.x, cell.y) > 0.35 else 0

func refresh_chunks() -> void:
	var next := chunk_at(cell_at(player))
	if next == center:
		return
	center = next
	var wanted: Dictionary = {}
	for y in range(-RADIUS, RADIUS + 1):
		for x in range(-RADIUS, RADIUS + 1):
			var key := center + Vector2i(x, y)
			wanted[key] = true
			if not chunks.has(key):
				var cells: Array[Vector2i] = []
				for cy in range(CHUNK):
					for cx in range(CHUNK):
						cells.append(key * CHUNK + Vector2i(cx, cy))
				chunks[key] = cells
	for key in chunks.keys():
		if not wanted.has(key):
			chunks.erase(key)
	queue_redraw()

func walkable(p: Vector2) -> bool:
	for offset in [Vector2(-8,-8), Vector2(8,-8), Vector2(-8,8), Vector2(8,8)]:
		if obstacle(cell_at(p + offset)) != 0:
			return false
	return true

func _physics_process(delta: float) -> void:
	var d := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	if Input.is_physical_key_pressed(KEY_W): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S): d.y += 1
	if d.length_squared() > 0:
		var step := d.normalized() * 160.0 * delta
		if walkable(player + Vector2(step.x, 0)):
			player.x += step.x
		if walkable(player + Vector2(0, step.y)):
			player.y += step.y
		camera.position = player
		refresh_chunks()
		dirty = true
		queue_redraw()
	save_elapsed += delta
	if save_elapsed >= 10.0:
		save_elapsed = 0.0
		if dirty:
			save_world()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var target := get_global_mouse_position()
		if player.distance_to(target) > REACH:
			return
		var cell := cell_at(target)
		if event.button_index == MOUSE_BUTTON_LEFT:
			edits[cell] = 0
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE,TILE))
			if rect.grow(9).has_point(player) or ground(cell) == 0 or obstacle(cell) != 0:
				return
			edits[cell] = 3
		else:
			return
		dirty = true
		queue_redraw()

func save_world() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file == null:
		return
	file.store_var({"version": 1, "player": player, "edits": edits})
	file.close()
	dirty = false

func load_world() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var file := FileAccess.open(SAVE, FileAccess.READ)
	if file == null:
		return
	var data: Variant = file.get_var(false)
	if data is Dictionary and data.get("version") == 1:
		if data.get("player") is Vector2:
			player = data["player"]
		if data.get("edits") is Dictionary:
			for key in data["edits"]:
				var value: Variant = data["edits"][key]
				if key is Vector2i and value is int and value in [0, 3]:
					edits[key] = value

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and dirty:
		save_world()

func _draw() -> void:
	for cells in chunks.values():
		for cell in cells:
			var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE,TILE))
			draw_rect(rect, Color("#427da4") if ground(cell) == 0 else Color("#79a84f"))
			match obstacle(cell):
				2: draw_rect(rect.grow(-3), Color("#858b8b"))
				3: draw_rect(rect.grow(-1), Color("#96633d"))
	draw_circle(player, 10.0, Color("#f6dfaa"))
