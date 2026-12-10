@tool
extends Node3D

@export var build_room: bool = false:
	set(value):
		if value:
			generate_arena()
		build_room = false

func generate_arena() -> void:
	# Clear existing generated children if re-running
	for child in get_children():
		child.queue_free()

	# Create shared materials for visual contrast
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.22, 0.24, 0.28)
	floor_mat.roughness = 0.8

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.35, 0.38, 0.42)

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.85, 0.42, 0.18) # Warm orange for ramps & platforms

	# Root CSGCombiner3D enables collision for all child CSG shapes at once
	var combiner := CSGCombiner3D.new()
	combiner.name = "ArenaGeometry"
	combiner.use_collision = true
	add_child(combiner)
	combiner.owner = get_tree().edited_scene_root

	# 1. Main Floor (30m x 30m)
	_add_box(combiner, "Floor", Vector3(30, 1, 30), Vector3(0, -0.5, 0), floor_mat)

	# 2. Outer Perimeter Walls
	_add_box(combiner, "WallNorth", Vector3(30, 5, 1), Vector3(0, 2.5, -15), wall_mat)
	_add_box(combiner, "WallSouth", Vector3(30, 5, 1), Vector3(0, 2.5, 15), wall_mat)
	_add_box(combiner, "WallEast", Vector3(1, 5, 30), Vector3(15, 2.5, 0), wall_mat)
	_add_box(combiner, "WallWest", Vector3(1, 5, 30), Vector3(-15, 2.5, 0), wall_mat)

	# 3. Raised Mezzanine Platform (North side)
	_add_box(combiner, "UpperPlatform", Vector3(28, 2.5, 7), Vector3(0, 1.25, -11), accent_mat)

	# 4. Walkable Ramp leading up to the Mezzanine (Polygon extruded along X)
	var ramp := CSGPolygon3D.new()
	ramp.name = "RampWest"
	ramp.polygon = PackedVector2Array([
		Vector2(0, 0),
		Vector2(6, 0),
		Vector2(6, 2.5)
	])
	ramp.depth = 3.5
	ramp.material = accent_mat
	combiner.add_child(ramp)
	ramp.owner = get_tree().edited_scene_root
	# Rotate so the slope climbs toward -Z
	ramp.rotation_degrees = Vector3(0, 90, 0)
	ramp.position = Vector3(-11.5, 0, -1.5)

	# 5. Stepped Jump Blocks (East side alternative path)
	_add_box(combiner, "Step1", Vector3(3, 0.8, 3), Vector3(10, 0.4, -2), accent_mat)
	_add_box(combiner, "Step2", Vector3(3, 1.6, 3), Vector3(10, 0.8, -5.5), accent_mat)

	# 6. Central Archway / Cover Structure
	_add_box(combiner, "ArchPillarL", Vector3(1.5, 4, 1.5), Vector3(-3.5, 2, 2), wall_mat)
	_add_box(combiner, "ArchPillarR", Vector3(1.5, 4, 1.5), Vector3(3.5, 2, 2), wall_mat)
	_add_box(combiner, "ArchTop", Vector3(8.5, 1, 2), Vector3(0, 4.5, 2), accent_mat)

	# 7. Waist-High Tactical Cover Blocks
	_add_box(combiner, "Cover1", Vector3(3.5, 1.2, 1), Vector3(-6, 0.6, 7), wall_mat)
	_add_box(combiner, "Cover2", Vector3(1, 1.2, 3.5), Vector3(6, 0.6, 7), wall_mat)

	# 8. Cylindrical Pillars
	for x_pos in [-9, 9]:
		var pillar := CSGCylinder3D.new()
		pillar.name = "Pillar_%d" % x_pos
		pillar.radius = 0.8
		pillar.height = 5.0
		pillar.sides = 16
		pillar.material = wall_mat
		combiner.add_child(pillar)
		pillar.owner = get_tree().edited_scene_root
		pillar.position = Vector3(x_pos, 2.5, 10)

	# 9. Basic Directional Light & WorldEnvironment so you can see immediately
	if not has_node("Sun"):
		var sun := DirectionalLight3D.new()
		sun.name = "Sun"
		sun.shadow_enabled = true
		add_child(sun)
		sun.owner = get_tree().edited_scene_root
		sun.rotation_degrees = Vector3(-45, 35, 0)

func _add_box(parent: Node, box_name: String, size: Vector3, pos: Vector3, mat: Material) -> void:
	var box := CSGBox3D.new()
	box.name = box_name
	box.size = size
	box.material = mat
	parent.add_child(box)
	box.owner = get_tree().edited_scene_root
	box.position = pos
