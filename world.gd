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
var inventory = preload("res://inventory.gd").new()
var hud := Label.new()
var selected := 0
var bag := GridContainer.new()
var bag_buttons: Array[Button] = []
var source_slot := -1
var hotbar := HBoxContainer.new()
var buttons: Array[Button] = []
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
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(hud)
	hud.position = Vector2(16, 16)
	var root := Control.new()
	overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hotbar)
	hotbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.offset_top = -72
	hotbar.offset_bottom = -12
	for i in range(9):
		var button := Button.new()
		button.custom_minimum_size = Vector2(64, 56)
		button.pressed.connect(select_slot.bind(i))
		hotbar.add_child(button)
		buttons.append(button)
	hotbar.offset_left = -304
	hotbar.offset_right = 304
	root.add_child(bag)
	bag.columns = 9
	bag.position = Vector2(16, 100)
	for i in range(36):
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 48)
		b.pressed.connect(move_slot.bind(i))
		bag.add_child(b)
		bag_buttons.append(b)
	bag.hide()
	update_hud()

func move_slot(index: int) -> void:
	if source_slot < 0:
		source_slot = index
	else:
		inventory.transfer(source_slot, index)
		source_slot = -1
		dirty = true
	update_hud()

func select_slot(index: int) -> void:
	selected = index
	update_hud()

func craft(item: String) -> void:
	if inventory.count(item) > 0 or inventory.count("wood") < 2 or inventory.count("stone") < 3:
		return
	var backup: Array = inventory.slots.duplicate(true)
	inventory.remove("wood", 2)
	inventory.remove("stone", 3)
	if not inventory.add(item, 1):
		inventory.slots.assign(backup)
		return
	dirty = true
	update_hud()

func slot_text(i: int) -> String:
	var slot: Dictionary = inventory.slots[i]
	return "-" if slot.is_empty() else "%s %d" % [slot["item"], slot["count"]]

func update_hud() -> void:
	for i in range(buttons.size()):
		buttons[i].text = "%d\n%s" % [i + 1, slot_text(i)]
		buttons[i].modulate = Color.WHITE if i == selected else Color(0.7, 0.7, 0.7)
	for i in range(bag_buttons.size()):
		bag_buttons[i].text = slot_text(i)
		bag_buttons[i].modulate = Color.YELLOW if i == source_slot else Color.WHITE
	hud.text = "Madeira: %d | Pedra: %d | E: inventario | Z/X: fabricar" % [inventory.count("wood"), inventory.count("stone")]

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i((p / TILE).floor())

func chunk_at(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / CHUNK).floor())

func ground(cell: Vector2i) -> int:
	return 0 if noise.get_noise_2d(cell.x, cell.y) < -0.25 else 1

func obstacle(cell: Vector2i) -> int:
	if edits.has(cell):
		return int(edits[cell])
	var value := noise.get_noise_2d(cell.x, cell.y)
	if value > 0.35:
		return 2
	if value > 0.05 and posmod(hash(cell), 17) == 0:
		return 4
	return 0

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
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			select_slot(event.keycode - KEY_1)
		elif event.keycode == KEY_E:
			bag.visible = not bag.visible
			source_slot = -1
			update_hud()
		elif event.keycode == KEY_Z:
			craft("axe")
		elif event.keycode == KEY_X:
			craft("pickaxe")
	if event is InputEventMouseButton and event.pressed and not bag.visible:
		var target := get_global_mouse_position()
		if player.distance_to(target) > REACH:
			return
		var cell := cell_at(target)
		if event.button_index == MOUSE_BUTTON_LEFT:
			var block := obstacle(cell)
			if block == 0:
				return
			if block == 2:
				if not inventory.add("stone", 2 if inventory.slots[selected].get("item") == "pickaxe" else 1):
					return
			elif block == 4:
				if not inventory.add("wood", 5 if inventory.slots[selected].get("item") == "axe" else 3):
					return
			elif block == 3:
				if not inventory.add("wood", 2):
					return
			edits[cell] = 0
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE,TILE))
			if rect.grow(9).has_point(player) or ground(cell) == 0 or obstacle(cell) != 0:
				return
			if not inventory.remove("wood", 2):
				return
			edits[cell] = 3
		else:
			return
		dirty = true
		update_hud()
		queue_redraw()

func save_world() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file == null:
		return
	file.store_var({"version": 1, "player": player, "edits": edits, "inventory_slots": inventory.slots})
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
		if data.get("inventory_slots") is Array:
			var saved: Array = data["inventory_slots"]
			for i in range(mini(saved.size(), 36)):
				if saved[i] is Dictionary:
					var item: Variant = saved[i].get("item")
					var amount: Variant = saved[i].get("count")
					if item is String and item in ["wood", "stone", "axe", "pickaxe"] and amount is int and amount > 0 and amount <= inventory.limit(item):
						inventory.slots[i] = {"item": item, "count": amount}
		elif data.get("inventory") is Dictionary:
			for item in ["wood", "stone", "axe", "pickaxe"]:
				var amount: Variant = data["inventory"].get(item, 0)
				if amount is int and amount > 0:
					inventory.add(item, mini(amount, inventory.capacity(item)))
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
				4: draw_circle(rect.get_center(), 13.0, Color("#285c32"))
	draw_circle(player, 10.0, Color("#f6dfaa"))
