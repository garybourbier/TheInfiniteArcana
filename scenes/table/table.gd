extends Node3D
## Small, asset-free interaction sandbox. Game rules are intentionally absent.

const CARD_SCRIPT := preload("res://scenes/cards/card_3d.gd")
const CARD_NAMES := ["Le Mat", "Le Bateleur", "La Papesse", "L'Impératrice", "L'Empereur", "Le Pape"]
const CARD_W := 0.62
const CARD_H := 0.92

var camera: Camera3D
var hand: Array[Area3D] = []
var selected_index := 0
var inspected := false
var played_count := 0
var dragging_card: Area3D
var drag_start_position := Vector2.ZERO
var drag_origin := Vector3.ZERO
var status_label: Label

func _ready() -> void:
	_build_room()
	_build_camera()
	_build_hud()
	_build_hand()
	_refresh_hand()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_room() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("100d18")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("786b8b")
	environment.ambient_light_energy = 0.45
	world.environment = environment
	add_child(world)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-48, -22, 0)
	key_light.light_energy = 1.4
	add_child(key_light)

	_add_box("Table", Vector3(0, 0.72, -0.75), Vector3(4.4, 0.18, 3.2), Color("342638"))
	_add_box("TableEdge", Vector3(0, 0.58, -0.75), Vector3(4.55, 0.12, 3.34), Color("6c3e42"))
	_add_box("Floor", Vector3(0, -0.12, -0.75), Vector3(12, 0.12, 12), Color("17131d"))

func _add_box(node_name: String, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.mesh = box
	mesh_instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	mesh_instance.material_override = material
	add_child(mesh_instance)
	return mesh_instance

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "FirstPersonCamera"
	camera.position = Vector3(0, 1.58, 3.6)
	camera.rotation_degrees = Vector3(-10, 0, 0)
	camera.current = true
	add_child(camera)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	status_label = Label.new()
	status_label.position = Vector2(24, 20)
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color("f4dfb2"))
	canvas.add_child(status_label)
	var help := Label.new()
	help.text = "Clic : sélectionner / poser  •  Molette ou A/D : parcourir  •  I : inspection  •  Échap : libérer la souris"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help.position.y = -42
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_color_override("font_color", Color("d0c3d8"))
	canvas.add_child(help)

func _build_hand() -> void:
	for i in CARD_NAMES.size():
		var card := Area3D.new()
		card.set_script(CARD_SCRIPT)
		card.set("card_title", CARD_NAMES[i])
		card.set("card_number", i + 1)
		card.name = "Card_%02d" % (i + 1)
		var face := MeshInstance3D.new()
		face.name = "Face"
		var face_mesh := BoxMesh.new()
		face_mesh.size = Vector3(CARD_W, CARD_H, 0.035)
		face.mesh = face_mesh
		var face_material := StandardMaterial3D.new()
		face_material.albedo_color = Color("d9c8a4")
		face_material.roughness = 0.9
		face.material_override = face_material
		card.add_child(face)
		var title := Label3D.new()
		title.text = "%02d\n%s" % [i + 1, CARD_NAMES[i]]
		title.position = Vector3(0, 0, 0.025)
		title.font_size = 30
		title.pixel_size = 0.0025
		title.modulate = Color("291c28")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card.add_child(title)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(CARD_W, CARD_H, 0.12)
		collision.shape = shape
		card.add_child(collision)
		add_child(card)
		hand.append(card)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_A:
				_move_selection(-1)
			KEY_D:
				_move_selection(1)
			KEY_I:
			inspected = not inspected
				_refresh_hand()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_move_selection(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move_selection(1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_handle_click()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_finish_drag()
	elif event is InputEventMouseMotion and dragging_card != null:
		_update_drag()

func _move_selection(direction: int) -> void:
	if hand.is_empty():
		return
	selected_index = posmod(selected_index + direction, hand.size())
	inspected = false
	_refresh_hand()

func _handle_click() -> void:
	if hand.is_empty():
		return
	var from := camera.project_ray_origin(get_viewport().get_mouse_position())
	var to := from + camera.project_ray_normal(get_viewport().get_mouse_position()) * 20.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider in hand:
		selected_index = hand.find(hit.collider)
		dragging_card = hit.collider
		drag_start_position = get_viewport().get_mouse_position()
		drag_origin = dragging_card.position
		inspected = false
		_refresh_hand()

func _update_drag() -> void:
	var mouse_position := get_viewport().get_mouse_position()
	var ray_origin := camera.project_ray_origin(mouse_position)
	var ray_direction := camera.project_ray_normal(mouse_position)
	var hit_position = Plane(Vector3.UP, 0.84).intersects_ray(ray_origin, ray_direction)
	if hit_position != null:
		dragging_card.position = hit_position
		dragging_card.rotation = Vector3.ZERO

func _finish_drag() -> void:
	if dragging_card == null:
		return
	var distance := get_viewport().get_mouse_position().distance_to(drag_start_position)
	if distance < 8.0:
		inspected = true
		dragging_card.position = drag_origin
		dragging_card = null
		_refresh_hand()
		return
	var pos := dragging_card.position
	if absf(pos.x) < 1.95 and pos.z > -2.15 and pos.z < 0.55:
		_play_dragged_card()
	else:
		dragging_card = null
		inspected = false
		_refresh_hand()

func _play_dragged_card() -> void:
	var card := dragging_card
	hand.erase(card)
	card.position.y = 0.86
	card.rotation = Vector3.ZERO
	played_count += 1
	selected_index = clampi(selected_index, 0, maxi(0, hand.size() - 1))
	dragging_card = null
	inspected = false
	_refresh_hand()

func _refresh_hand() -> void:
	var count := hand.size()
	for i in count:
		var card := hand[i]
		var centered := float(i) - (float(count - 1) / 2.0)
		var focus := i == selected_index
		var x := centered * 0.72
		var y := 1.12 + 0.10 * absf(centered)
		var z := 2.06 - 0.045 * absf(centered)
		if focus:
			y += 0.18
		if focus and inspected:
			x = 0.0
			y = 1.7
			z = 1.35
			card.scale = Vector3(1.35, 1.35, 1.0)
		else:
			card.scale = Vector3.ONE
		card.position = Vector3(x, y, z)
		card.rotation = Vector3(deg_to_rad(-12), 0, deg_to_rad(-centered * 5.0))
		card.get_node("Face").material_override.albedo_color = Color("f4d18c") if focus else Color("d9c8a4")
	status_label.text = "Infinite Arcana — prototype de table\nCartes en main : %d   |   Carte active : %s" % [count, hand[selected_index].get("card_title") if count > 0 else "aucune"]
