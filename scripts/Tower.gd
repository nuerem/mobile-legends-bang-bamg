class_name Tower
extends Node3D

var team: int = 0
var is_core: bool = false
var max_hp: float = 1600.0
var hp: float = 1600.0
var attack_dmg: float = 82.0
var attack_range: float = 8.2
var attack_cd: float = 1.25
var unit_radius: float = 1.4

var _attack_timer: float = 0.0
var _main: Node = null
var _crystal: MeshInstance3D = null
var _base_mat: StandardMaterial3D = null
var _team_color: Color = Color.WHITE
var _flash_timer: float = 0.0
var _dead: bool = false

func setup(p_main: Node, p_team: int, p_pos: Vector3, p_is_core: bool = false) -> void:
	_main = p_main
	team = p_team
	is_core = p_is_core
	global_position = p_pos
	max_hp = 2800.0 if is_core else 1600.0
	hp = max_hp
	attack_dmg = 102.0 if is_core else 82.0
	attack_range = 8.8 if is_core else 7.8
	unit_radius = 1.8 if is_core else 1.35
	_team_color = Color(0.22, 0.65, 1.0) if team == 0 else Color(1.0, 0.28, 0.28)
	_build_mesh()

func _build_mesh() -> void:
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.28, 0.32, 0.40)
	stone_mat.roughness = 0.85
	_base_mat = stone_mat

	var scale_mult := 1.35 if is_core else 1.0

	var pedestal := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.05 * scale_mult
	cyl.bottom_radius = 1.45 * scale_mult
	cyl.height = 1.1 * scale_mult
	pedestal.mesh = cyl
	pedestal.position = Vector3(0, 0.55 * scale_mult, 0)
	pedestal.material_override = stone_mat
	add_child(pedestal)

	var pillar := MeshInstance3D.new()
	var p_cyl := CylinderMesh.new()
	p_cyl.top_radius = 0.58 * scale_mult
	p_cyl.bottom_radius = 0.85 * scale_mult
	p_cyl.height = 2.6 * scale_mult
	pillar.mesh = p_cyl
	pillar.position = Vector3(0, 2.2 * scale_mult, 0)
	pillar.material_override = stone_mat
	add_child(pillar)

	_crystal = MeshInstance3D.new()
	var oct := BoxMesh.new()
	oct.size = Vector3(0.95, 1.35, 0.95) * scale_mult
	_crystal.mesh = oct
	_crystal.position = Vector3(0, 4.3 * scale_mult, 0)
	_crystal.rotation = Vector3(0.45, 0.4, 0.45)

	var cry_mat := StandardMaterial3D.new()
	cry_mat.albedo_color = _team_color
	cry_mat.emission_enabled = true
	cry_mat.emission = _team_color
	cry_mat.emission_energy_multiplier = 2.1
	_crystal.material_override = cry_mat
	add_child(_crystal)

	# Ground range ring
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = attack_range - 0.12
	torus.outer_radius = attack_range
	torus.rings = 36
	torus.ring_segments = 6
	ring.mesh = torus
	ring.position = Vector3(0, 0.04, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(_team_color.r, _team_color.g, _team_color.b, 0.16)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	add_child(ring)

func is_alive() -> bool:
	return not _dead and hp > 0.0

func get_hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

func get_bar_height() -> float:
	return 6.8 if is_core else 5.2

func take_damage(amount: float, _attacker: Node = null, attacker_team: int = -1) -> void:
	if _dead:
		return
	hp -= amount
	_flash_timer = 0.1
	if _main and _main.has_method("spawn_damage_text"):
		_main.spawn_damage_text(global_position + Vector3(0, 4.0, 0), int(amount), Color(1.0, 0.85, 0.35))
	if hp <= 0.0:
		_die(attacker_team)

func _die(killer_team: int) -> void:
	_dead = true
	VFX.spawn_ring(_main, global_position, _team_color, 5.8, 0.55)
	VFX.spawn_burst(_main, global_position + Vector3(0, 2.5, 0), _team_color, 4.8, 0.45)
	if _main:
		if _main.has_method("shake_camera"):
			_main.shake_camera(0.45, 0.35)
		if _main.has_method("play_sfx"):
			_main.play_sfx("ult")
		if _main.has_method("award_gold_xp"):
			_main.award_gold_xp(killer_team, 260, 180, global_position)
		if _main.has_method("announce") and not is_core:
			_main.announce("TURRET DESTROYED!", Color(1.0, 0.82, 0.25))
		if is_core and _main.has_method("on_core_destroyed"):
			_main.on_core_destroyed(team)
		if _main.has_method("unregister_unit"):
			_main.unregister_unit(self)
	queue_free()

func _process(delta: float) -> void:
	if _dead or _main == null:
		return

	if _crystal:
		_crystal.rotation.y += delta * (1.8 if is_core else 1.2)
		_crystal.position.y = (4.3 if not is_core else 5.8) + sin(Time.get_ticks_msec() * 0.003) * 0.2

	if _flash_timer > 0.0:
		_flash_timer -= delta
		_base_mat.albedo_color = Color(0.85, 0.85, 0.85) if _flash_timer > 0.0 else Color(0.28, 0.32, 0.40)

	_attack_timer = maxf(0.0, _attack_timer - delta)
	if _attack_timer > 0.0:
		return

	var target: Node3D = _main.find_tower_target(team, global_position, attack_range)
	if is_instance_valid(target):
		_attack_timer = attack_cd
		var spawn_pos := _crystal.global_position if _crystal else global_position + Vector3(0, 4.0, 0)
		var dir := target.global_position - spawn_pos
		_main.spawn_projectile(team, spawn_pos, dir, attack_dmg, 16.0, _team_color, target, 0.32, false, 0.0, 0.0, self)
