class_name DishRecipes
extends RefCounted

static var recipes: Dictionary = {}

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
