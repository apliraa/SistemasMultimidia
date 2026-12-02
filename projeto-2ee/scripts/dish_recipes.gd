class_name DishRecipes
extends RefCounted

static var recipes: Dictionary = {}

const DISPLAY_NAMES := {
	"pao": "Pão",
	"carne": "Carne",
	"bacon": "Bacon",
	"ovo": "Ovo",
	"alface": "Alface",
	"tomate": "Tomate",
	"picles": "Picles"
}

const FILLING_SPECS := [
	{"type": "carne", "states": ["cooked", "cut_cooked"]},
	{"type": "bacon", "states": ["cooked", "cut_cooked"]},
	{"type": "ovo", "states": ["cooked", "cut_cooked"]},
	{"type": "alface", "states": ["cut", "cut_cooked"]},
	{"type": "tomate", "states": ["cut", "cut_cooked"]},
	{"type": "picles", "states": ["cut", "cut_cooked"]}
]

static func generate_random_sandwich(min_fillings: int = 1, max_fillings: int = 2) -> String:
	var pool := FILLING_SPECS.duplicate()
	pool.shuffle()
	var clamped_min := clampi(min_fillings, 1, pool.size())
	var clamped_max := clampi(max_fillings, clamped_min, pool.size())
	var count := randi_range(clamped_min, clamped_max)

	var recipe: Array = [{"type": "pao", "states": []}]
	var names: Array[String] = [DISPLAY_NAMES["pao"]]

	for i in range(count):
		var spec: Dictionary = pool[i]
		recipe.append(spec.duplicate(true))
		names.append(DISPLAY_NAMES.get(spec["type"], spec["type"]))

	recipe.append({"type": "pao", "states": []})
	names.append(DISPLAY_NAMES["pao"])

	var dish_name := " + ".join(names)
	recipes[dish_name] = recipe
	return dish_name

static func is_ingredient_ready_for_dish(item: Object) -> bool:
	if item == null or not ("food_type" in item):
		return false
	match item.food_type:
		"tomate", "alface", "picles":
			return "is_cut" in item and item.is_cut
		"carne", "bacon", "ovo":
			return "is_cooked" in item and item.is_cooked
		"pao":
			return true
		_:
			return false

static func matches_dish(dish_name: String, ingredients: Array) -> bool:
	if dish_name.is_empty() or not recipes.has(dish_name):
		return false

	var required: Array = recipes[dish_name]
	if ingredients.size() != required.size():
		return false

	var remaining: Array = ingredients.duplicate()
	for req in required:
		var req_type: String = req.get("type", "")
		var req_states: Array = req.get("states", [])
		var matched_index: int = -1

		for i in range(remaining.size()):
			if _ingredient_matches(remaining[i], req_type, req_states):
				matched_index = i
				break

		if matched_index == -1:
			return false
		remaining.remove_at(matched_index)

	return true

static func _ingredient_matches(ingredient: Variant, req_type: String, req_states: Array) -> bool:
	var ing_type: String = ""
	var ing_state: String = ""

	if ingredient is Dictionary:
		ing_type = ingredient.get("type", "")
		ing_state = ingredient.get("state", "raw")
	elif ingredient is Object:
		if "food_type" in ingredient:
			ing_type = ingredient.food_type
		if ingredient.has_method("get_state_string"):
			ing_state = ingredient.get_state_string()
	else:
		return false

	if ing_type != req_type:
		return false
	if req_states.is_empty():
		return true
	return req_states.has(ing_state)
