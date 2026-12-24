class_name VFX
extends RefCounted

static func spawn_ring(parent: Node, pos: Vector3, color: Color, end_radius: float = 3.5, duration: float = 0.35) -> void:
	var mesh_inst := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 1.0
	torus.rings = 16
	torus.ring_segments = 8
	mesh_inst.mesh = torus

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(pos.x, 0.12, pos.z)
	mesh_inst.scale = Vector3(0.3, 0.25, 0.3)

	var tween := parent.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh_inst, "scale", Vector3(end_radius, 0.2, end_radius), duration)
	tween.tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(mesh_inst.queue_free)

static func spawn_burst(parent: Node, pos: Vector3, color: Color, end_scale: float = 1.8, duration: float = 0.28) -> void:
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 10
	sphere.rings = 6
	mesh_inst.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = pos
	mesh_inst.scale = Vector3(0.3, 0.3, 0.3)

	var tween := parent.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh_inst, "scale", Vector3.ONE * end_scale, duration)
	tween.tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(mesh_inst.queue_free)

static func spawn_meteor(parent: Node, target_pos: Vector3, color: Color) -> void:
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.15
	sphere.height = 2.3
	mesh_inst.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.65, 0.15)
	mat.emission_energy_multiplier = 3.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(target_pos.x, 12.0, target_pos.z)

	var tween := parent.create_tween()
	tween.tween_property(mesh_inst, "global_position", Vector3(target_pos.x, 0.8, target_pos.z), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		spawn_ring(parent, target_pos, color, 4.6, 0.45)
		spawn_burst(parent, target_pos + Vector3(0, 0.8, 0), Color(1.0, 0.6, 0.15), 3.8, 0.35)
		mesh_inst.queue_free()
	)
