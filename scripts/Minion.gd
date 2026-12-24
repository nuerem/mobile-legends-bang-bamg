class_name Minion
extends Node3D

var team: int = 0
var max_hp: float = 220.0
var hp: float = 220.0
var speed: float = 4.3
var attack_dmg: float = 22.0
var attack_range: float = 2.0
var attack_cd: float = 1.0
var unit_radius: float = 0.55
var is_minion: bool = true

var _attack_timer: float = 0.0
var _stun_timer: float = 0.0
var _anim_t: float = 0.0
var _main: Node = null
var _body: Node3D = null
var _body_mat: StandardMaterial3D = null
var _base_color: Color = Color.WHITE
var _flash_timer: float = 0.0
var _dead: bool = false

func setup(p_main: Node, p_team: int, p_pos: Vector3) -> void:
	_main = p_main
	team = p_team
	global_position = p_pos
	_base_color = Color(0.22, 0.55, 0.96) if team == 0 else Color(0.92, 0.25, 0.25)
	_build_mesh()

func _build_mesh() -> void:
	# Ground blob shadow
	var shadow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.52
	disc.bottom_radius = 0.52
	disc.height = 0.03
	shadow.mesh = disc
	shadow.position = Vector3(0, 0.02, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0, 0, 0, 0.35)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = smat
	add_child(shadow)

	_body = Node3D.new()
	add_child(_body)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = _base_color
	_body_mat.roughness = 0.55

	var torso := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.38
	cap.height = 1.15
	torso.mesh = cap
	torso.position = Vector3(0, 0.65, 0)
	torso.material_override = _body_mat
	_body.add_child(torso)

	var helm := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.42, 0.25, 0.42)
	helm.mesh = box
	helm.position = Vector3(0, 1.25, 0)
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color(0.96, 0.85, 0.32) if team == 0 else Color(1.0, 0.55, 0.25)
	helm.material_override = accent
	_body.add_child(helm)

	var weapon := MeshInstance3D.new()
	var wbox := BoxMesh.new()
	wbox.size = Vector3(0.14, 0.14, 0.72)
	weapon.mesh = wbox
	weapon.position = Vector3(0.45, 0.68, -0.32)
	weapon.material_override = accent
	_body.add_child(weapon)

func is_alive() -> bool:
	return not _dead and hp > 0.0

func get_hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

func get_bar_height() -> float:
	return 1.85

func apply_stun(dur: float) -> void:
	_stun_timer = maxf(_stun_timer, dur)

func take_damage(amount: float, _attacker: Node = null, attacker_team: int = -1) -> void:
	if _dead:
		return
	hp -= amount
	_flash_timer = 0.12
	if _main and _main.has_method("spawn_damage_text"):
		_main.spawn_damage_text(global_position + Vector3(0, 1.6, 0), int(amount), Color(1, 1, 0.85))
	if hp <= 0.0:
		_die(attacker_team)

func _die(killer_team: int) -> void:
	_dead = true
	VFX.spawn_burst(_main, global_position + Vector3(0, 0.6, 0), _base_color, 1.35, 0.25)
	if _main:
		if _main.has_method("award_gold_xp"):
			_main.award_gold_xp(killer_team, 65, 55, global_position)
		if _main.has_method("unregister_unit"):
			_main.unregister_unit(self)
	queue_free()

func _process(delta: float) -> void:
	if _dead or _main == null:
		return

	if _flash_timer > 0.0:
		_flash_timer -= delta
		_body_mat.albedo_color = Color.WHITE if _flash_timer > 0.0 else _base_color

	if _stun_timer > 0.0:
		_stun_timer -= delta
		return

	_attack_timer = maxf(0.0, _attack_timer - delta)

	var target: Node3D = _main.find_nearest_enemy(team, global_position, 9.2)
	if is_instance_valid(target):
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		var dist := to_t.length()
		if dist > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(-to_t.x, -to_t.z), clampf(delta * 10.0, 0.0, 1.0))
		if dist <= attack_range:
			if _attack_timer <= 0.0:
				_attack_timer = attack_cd
				target.take_damage(attack_dmg, self, team)
				var tween := create_tween()
				tween.tween_property(_body, "position:z", -0.25, 0.08)
				tween.tween_property(_body, "position:z", 0.0, 0.14)
		else:
			var move_dir := to_t.normalized()
			global_position += move_dir * speed * delta
			_animate_walk(delta)
	else:
		var goal_x: float = 28.0 if team == 0 else -28.0
		var to_goal := Vector3(goal_x - global_position.x, 0.0, -global_position.z * 0.6)
		if to_goal.length() > 0.5:
			var dir := to_goal.normalized()
			global_position += dir * speed * delta
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 8.0, 0.0, 1.0))
			_animate_walk(delta)

	global_position.z = clampf(global_position.z, -7.2, 7.2)

func _animate_walk(delta: float) -> void:
	_anim_t += delta * 11.0
	_body.position.y = absf(sin(_anim_t)) * 0.12
	_body.rotation.z = sin(_anim_t) * 0.08
