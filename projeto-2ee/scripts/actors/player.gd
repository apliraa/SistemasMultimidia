extends CharacterBody3D

const SPEED = 5.0
const MAX_STARS = 5

@export var walk_bob_height: float = 0.12
@export var walk_bob_speed: float = 14.0

signal stars_changed(current_stars: int, max_stars: int)

@onready var hold_point: Marker3D = $HoldPoint
@onready var interaction_ray: RayCast3D = $InteractionRay
@onready var interaction_area: Area3D = $InteractionArea
@onready var model: Node3D = get_node_or_null("Chef2")

var held_item: Node3D = null
var is_busy: bool = false
var stars: int = MAX_STARS
var _model_base_y: float = 0.0
var _walk_bob_time: float = 0.0

func _ready() -> void:
	add_to_group("player")
	if model:
		_model_base_y = model.position.y

func _physics_process(delta: float) -> void:
	if is_busy:
		_update_walk_bob(delta, false)
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Input.get_vector("left", "right", "up", "down")
	var direction := _get_camera_relative_direction(input_dir)
	
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		var target_angle = atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 15.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	_update_walk_bob(delta, Vector2(velocity.x, velocity.z).length() > 0.1)

func _update_walk_bob(delta: float, is_moving: bool) -> void:
	if model == null:
		return
	if is_moving and not is_busy:
		_walk_bob_time += delta * walk_bob_speed
		model.position.y = _model_base_y + absf(sin(_walk_bob_time)) * walk_bob_height
	else:
		model.position.y = move_toward(model.position.y, _model_base_y, walk_bob_height * 10.0 * delta)
		if is_equal_approx(model.position.y, _model_base_y):
			_walk_bob_time = 0.0

func _get_camera_relative_direction(input_dir: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3(input_dir.x, 0, input_dir.y).normalized()

	var cam_right := cam.global_transform.basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()

	var cam_forward := -cam.global_transform.basis.z
	cam_forward.y = 0.0
	cam_forward = cam_forward.normalized()

	return (cam_right * input_dir.x + cam_forward * (-input_dir.y)).normalized()

func _unhandled_input(event: InputEvent) -> void:
	if is_busy:
		return

	if event.is_action_pressed("interact") and not event.is_echo():
		_try_interact()
	elif event.is_action_pressed("action") and not event.is_echo():
		_try_action()

func get_target() -> Node:
	if interaction_ray.is_colliding():
		var col = interaction_ray.get_collider()
		if col != self and col != held_item and col.has_method("interact"):
			return col

#Utiliza a área 3d caso o raycast dê errado
	if interaction_area:
		var best_target: Node = null
		var best_dist := INF
		var ref_pos := interaction_area.global_position

		for body in interaction_area.get_overlapping_bodies():
			if body != self and body != held_item and body.has_method("interact"):
				var dist := ref_pos.distance_squared_to(body.global_position)
				if dist < best_dist:
					best_dist = dist
					best_target = body
		for area in interaction_area.get_overlapping_areas():
			if area != self and area != held_item and area.has_method("interact"):
				var dist := ref_pos.distance_squared_to(area.global_position)
				if dist < best_dist:
					best_dist = dist
					best_target = area
		if best_target:
			return best_target

	return null

func _try_interact() -> void:
	var target = get_target()
	if target:
		target.interact(self)
		return

	if held_item:
		drop_item_in_front()

func _try_action() -> void:
	var target = get_target()
	if target and target.has_method("interact_action"):
		target.interact_action(self)

func hold_item(item: Node3D) -> void:
	held_item = item
	if item.has_method("set_held"):
		item.set_held(true)
	if item.get_parent():
		item.get_parent().remove_child(item)
	hold_point.add_child(item)
	item.position = Vector3.ZERO
	item.rotation = Vector3.ZERO
	SoundManager.play_pickup_item()

func drop_item() -> Node3D:
	var item = held_item
	held_item = null
	if item:
		if item.get_parent():
			item.get_parent().remove_child(item)
		if item.has_method("set_held"):
			item.set_held(false)
	return item

func drop_item_in_front() -> void:
	var item = drop_item()
	if item:
		get_tree().current_scene.add_child(item)
		var forward = -global_transform.basis.z.normalized()
		var drop_pos = global_position + forward * 1.2
		drop_pos.y = 0.7 # No chão
		item.global_position = drop_pos
		item.rotation = Vector3.ZERO
		SoundManager.play_drop_item()

func lose_star() -> void:
	set_stars(stars - 1)

func gain_star() -> void:
	set_stars(stars + 1)

func set_stars(value: int) -> void:
	var clamped := clampi(value, 0, MAX_STARS)
	if clamped == stars:
		return
	stars = clamped
	stars_changed.emit(stars, MAX_STARS)
