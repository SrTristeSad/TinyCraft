class_name TinyCrafting
extends RefCounted

const RECIPES := {
	"axe": {"size": 2, "pattern": ["stone", "stone", "wood", "stone"], "output": "axe", "count": 1},
	"pickaxe": {"size": 3, "pattern": ["stone", "stone", "stone", "", "wood", "", "", "wood", ""], "output": "pickaxe", "count": 1}
}

static func match_recipe(grid: Array, size: int) -> String:
	if size not in [2, 3] or grid.size() != size * size:
		return ""
	for id in RECIPES:
		var recipe: Dictionary = RECIPES[id]
		if recipe["size"] == size and recipe["pattern"] == grid:
			return id
	return ""

static func ingredients(id: String) -> Dictionary:
	var result: Dictionary = {}
	if not RECIPES.has(id):
		return result
	for item in RECIPES[id]["pattern"]:
		if item != "":
			result[item] = int(result.get(item, 0)) + 1
	return result

static func can_craft(inventory, id: String) -> bool:
	if not RECIPES.has(id):
		return false
	var required := ingredients(id)
	for item in required:
		if inventory.count(item) < required[item]:
			return false
	return true

static func craft(inventory, id: String) -> bool:
	if not can_craft(inventory, id):
		return false
	var backup: Array = inventory.slots.duplicate(true)
	var required := ingredients(id)
	for item in required:
		if not inventory.remove(item, required[item]):
			inventory.slots.assign(backup)
			return false
	var recipe: Dictionary = RECIPES[id]
	if not inventory.add(recipe["output"], recipe["count"]):
		inventory.slots.assign(backup)
		return false
	return true
