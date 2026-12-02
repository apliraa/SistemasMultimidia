class_name Customer
extends StaticBody3D

signal served(customer: Customer)
signal order_requested(customer: Customer, dish_name: String)
signal order_failed(customer: Customer)
signal left(customer: Customer)

@export var dish_name: String = ""
@export var leave_offset: Vector3 = Vector3(0.0, 0.0, -10.0)
@export var walk_bob_height: float = 0.12
@export var walk_bob_speed: float = 14.0

@onready var label: Label3D = $Label3D
@onready var floor_ring: MeshInstance3D = get_node_or_null("FloorRing")

var order_number: int = 0
var order_color: Color = Color.WHITE
var queue_index: int = -1
var queue_position: int = 0

var _model_instance: Node3D = null
var _move_tween: Tween = null
var _is_leaving: bool = false
var _is_highlighted: bool = false
var _ring_material: StandardMaterial3D = null
var _walk_bob_time: float = 0.0
var _last_pos_xz: Vector2 = Vector2.ZERO

func _ready() -> void:
	_last_pos_xz = Vector2(global_position.x, global_position.z)
	_setup_floor_ring()
	update_label()
	order_requested.emit(self, dish_name)

func _process(delta: float) -> void:
	var current_xz := Vector2(global_position.x, global_position.z)
	var speed := current_xz.distance_to(_last_pos_xz) / maxf(delta, 0.0001)
	_last_pos_xz = current_xz

	var visual: Node3D = _model_instance if is_instance_valid(_model_instance) else get_node_or_null("MeshInstance3D")
	if visual == null:
		return
	var base_y: float = -1.0 if visual == _model_instance else 0.0

	if speed > 0.1 and speed < 50.0:
		_walk_bob_time += delta * walk_bob_speed
		visual.position.y = base_y + absf(sin(_walk_bob_time)) * walk_bob_height
	else:
		visual.position.y = move_toward(visual.position.y, base_y, walk_bob_height * 10.0 * delta)
		if is_equal_approx(visual.position.y, base_y):
			_walk_bob_time = 0.0

func _setup_floor_ring() -> void:
	if floor_ring == null:
		return
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	floor_ring.material_override = _ring_material
	_apply_identity_visuals()

func set_order_identity(number: int, color: Color, col_index: int, pos_in_queue: int = 0) -> void:
	order_number = number
	order_color = color
	queue_index = col_index
	queue_position = pos_in_queue
	_apply_identity_visuals()

func set_queue_position(pos_in_queue: int) -> void:
	queue_position = pos_in_queue
	_apply_identity_visuals()

func set_highlighted(highlighted: bool) -> void:
	if _is_highlighted == highlighted:
		return
	_is_highlighted = highlighted
	_apply_identity_visuals()

func _apply_identity_visuals() -> void:
	var is_front := queue_position == 0
	if label:
		if order_number > 0:
			label.text = "#%d" % order_number
			label.modulate = Color.WHITE if _is_highlighted else order_color
		else:
			label.text = dish_name
			label.modulate = Color.WHITE
		var target_scale := 1.35 if _is_highlighted else (1.0 if is_front else 0.85)
		label.scale = Vector3.ONE * target_scale

	if _ring_material:
		var alpha := 0.95 if _is_highlighted else (0.85 if is_front else 0.4)
		var ring_col := order_color.lightened(0.35) if _is_highlighted else order_color
		ring_col.a = alpha
		_ring_material.albedo_color = ring_col
	if floor_ring:
		var ring_scale := 1.25 if _is_highlighted else (1.0 if is_front else 0.85)
		floor_ring.scale = Vector3(ring_scale, 1.0, ring_scale)

func set_model(model_scene: PackedScene, facing_yaw: float = 0.0) -> void:
	if model_scene == null:
		return
	if _model_instance and is_instance_valid(_model_instance):
		_model_instance.queue_free()
	var mesh := get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh:
		mesh.visible = false
	var instance := model_scene.instantiate()
	if instance is Node3D:
		_model_instance = instance
		_model_instance.position = Vector3(0.0, -1.0, 0.0)
		_model_instance.rotation.y = facing_yaw
		add_child(_model_instance)

func set_dish_name(new_dish: String) -> void:
	dish_name = new_dish
	update_label()

func update_label() -> void:
	_apply_identity_visuals()

func serve() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	served.emit(self)
	queue_free()

func fail_order() -> void:
	if _is_leaving:
		return
	order_failed.emit(self)
	leave()

func is_correct_food(food: Node3D) -> bool:
	var ingredients: Array = []
	if food.has_method("get_ingredients"):
		ingredients = food.get_ingredients()
	elif "ingredients" in food:
		ingredients = food.ingredients
	elif "food_type" in food:
		ingredients = [food]
	else:
		return false

	return DishRecipes.matches_dish(dish_name, ingredients)

func move_to(target_pos: Vector3, duration: float = 1.5) -> void:
	if _is_leaving:
		return
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "global_position", target_pos, duration)

func leave() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	left.emit(self)
	var col := get_node_or_null("CollisionShape3D")
	if col:
		col.set_deferred("disabled", true)
	var target_node: Node3D = _model_instance if is_instance_valid(_model_instance) else self
	_move_tween = create_tween()
	_move_tween.set_parallel(true)
	_move_tween.tween_property(target_node, "rotation:y", target_node.rotation.y + PI, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_move_tween.tween_property(self, "global_position", global_position + leave_offset, 1.0)
	_move_tween.chain().tween_callback(queue_free)
