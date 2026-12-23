class_name TinyInventory
extends RefCounted

const SIZE := 36
var slots: Array[Dictionary] = []

func _init() -> void:
	for i in range(SIZE):
		slots.append({})

func limit(item: String) -> int:
	return 1 if item in ["axe", "pickaxe"] else 64

func count(item: String) -> int:
	var total := 0
	for slot in slots:
		if slot.get("item") == item:
			total += int(slot.get("count", 0))
	return total

func capacity(item: String) -> int:
	var total := 0
	for slot in slots:
		if slot.is_empty():
			total += limit(item)
		elif slot.get("item") == item:
			total += limit(item) - int(slot["count"])
	return total

func add(item: String, amount: int) -> bool:
	if amount <= 0 or capacity(item) < amount:
		return false
	for pass_index in range(2):
		for i in range(SIZE):
			var slot := slots[i]
			if (pass_index == 0 and slot.get("item") != item) or (pass_index == 1 and not slot.is_empty()):
				continue
			var current := int(slot.get("count", 0))
			var moved := mini(amount, limit(item) - current)
			if moved > 0:
				slots[i] = {"item": item, "count": current + moved}
				amount -= moved
			if amount == 0:
				return true
	return false

func remove(item: String, amount: int) -> bool:
	if amount <= 0 or count(item) < amount:
		return false
	for i in range(SIZE):
		if slots[i].get("item") != item:
			continue
		var moved := mini(amount, int(slots[i]["count"]))
		slots[i]["count"] -= moved
		amount -= moved
		if slots[i]["count"] == 0:
			slots[i] = {}
		if amount == 0:
			return true
	return false

func transfer(source: int, target: int) -> void:
	if source == target or source < 0 or target < 0 or source >= SIZE or target >= SIZE:
		return
	var a := slots[source]
	var b := slots[target]
	if a.is_empty():
		return
	if a.get("item") == b.get("item"):
		var moved := mini(int(a["count"]), limit(str(a["item"])) - int(b["count"]))
		b["count"] += moved
		a["count"] -= moved
		if a["count"] == 0:
			slots[source] = {}
	else:
		slots[source] = b
		slots[target] = a
