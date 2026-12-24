class_name Projectile
extends Node3D

var team: int = 0
var source_unit: Node3D = null
var target: Node3D = null
var direction: Vector3 = Vector3.FORWARD
var speed: float = 18.0
var damage: float = 50.0
var max_life: float = 1.6
var hit_radius: float = 1.1
var pierce: bool = false
var splash_radius: float = 0.0
var stun_time: float = 0.0
var proj_color: Color = Color(1, 0.8, 0.2)
var hit_ids: Dictionary = {}

var _life: float = 0.0
var _main: Node = null

func setup(p_main: Node, p_team: int, p_pos: Vector3, p_dir: Vector3, p_dmg: float, p_speed: float, p_color: Color, p_target: Node3D = null, p_radius: float = 0.26, p_pierce: bool = false, p_splash: float = 0.0, p_stun: float = 0.0, p_source: Node3D = null) -> void:
	_main = p_main
	team = p_team
	source_unit = p_source
	global_position = p_pos
	direction = Vector3(p_dir.x, 0.0, p_dir.z).normalized()
	damage = p_dmg
	speed = p_speed
	proj_color = p_color
	target = p_target
	pierce = p_pierce
	splash_radius = p_splash
	stun_time = p_stun
	hit_radius = maxf(0.9, p_radius * 3.5)

	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = p_radius
	sphere.height = p_radius * 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	mesh_inst.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = proj_color
	mat.emission_enabled = true
	mat.emission = proj_color
	mat.emission_energy_multiplier = 2.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat
	add_child(mesh_inst)

func _apply_lifesteal(dmg_dealt: float) -> void:
	if is_instance_valid(source_unit) and source_unit.has_method("on_dealt_damage"):
		source_unit.on_dealt_damage(dmg_dealt)

func _process(delta: float) -> void:
	_life += delta
	if _life >= max_life:
		queue_free()
		return

	if is_instance_valid(target) and target.has_method("is_alive") and target.is_alive():
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.1:
			direction = to_t.normalized()

	global_position += direction * speed * delta

	if _main == null or not _main.has_method("get_enemies_in_radius"):
		return

	var enemies: Array = _main.get_enemies_in_radius(team, global_position, hit_radius)
	if enemies.is_empty():
		return

	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var eid: int = enemy.get_instance_id()
		if hit_ids.has(eid):
			continue
		hit_ids[eid] = true

		if splash_radius > 0.0:
			VFX.spawn_ring(_main, global_position, proj_color, splash_radius, 0.32)
			VFX.spawn_burst(_main, global_position, proj_color, splash_radius * 0.72, 0.25)
			var splash_targets: Array = _main.get_enemies_in_radius(team, global_position, splash_radius)
			for st in splash_targets:
				if is_instance_valid(st) and st.has_method("take_damage"):
					st.take_damage(damage, source_unit if is_instance_valid(source_unit) else self, team)
					_apply_lifesteal(damage)
					if stun_time > 0.0 and st.has_method("apply_stun"):
						st.apply_stun(stun_time)
			if _main.has_method("play_sfx"):
				_main.play_sfx("hit")
			queue_free()
			return
		else:
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage, source_unit if is_instance_valid(source_unit) else self, team)
				_apply_lifesteal(damage)
			if stun_time > 0.0 and enemy.has_method("apply_stun"):
				enemy.apply_stun(stun_time)
			VFX.spawn_burst(_main, global_position, proj_color, 0.9, 0.18)
			if _main.has_method("play_sfx"):
				_main.play_sfx("hit")
			if not pierce:
				queue_free()
				return
