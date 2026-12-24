extends Node3D

var all_units: Array = []
var player_hero: Hero = null
var ally_hero: Hero = null
var enemy_heroes: Array[Hero] = []
var blue_kills: int = 0
var red_kills: int = 0
var first_blood_done: bool = false
var match_time: float = 0.0
var match_over: bool = false

var _camera: Camera3D = null
var _hud: HUD = null
var _audio: AudioManager = null
var _wave_timer: float = 1.5
var _projectiles_root: Node3D = null
var _shake_amp: float = 0.0
var _shake_timer: float = 0.0

# Healing shrines (top & bottom river alcoves)
var _shrine_positions: Array[Vector3] = [Vector3(0.0, 0.0, -5.8), Vector3(0.0, 0.0, 5.8)]
var _shrine_cds: Array[float] = [0.0, 0.0]
var _shrine_meshes: Array[MeshInstance3D] = []

func _ready() -> void:
	_setup_lighting_and_sky()
	_build_arena()

	_audio = AudioManager.new()
	add_child(_audio)

	_projectiles_root = Node3D.new()
	add_child(_projectiles_root)

	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.position = Vector3(-16, 16, 14)
	add_child(_camera)

	# Blue Team Structures (left)
	_spawn_tower(0, Vector3(-26.0, 0.0, 0.0), true)
	_spawn_tower(0, Vector3(-12.5, 0.0, 0.0), false)

	# Red Team Structures (right)
	_spawn_tower(1, Vector3(26.0, 0.0, 0.0), true)
	_spawn_tower(1, Vector3(12.5, 0.0, 0.0), false)

	# 2v2 Brawl Teams
	player_hero = _spawn_hero(0, 0, Vector3(-21.0, 0.0, -1.6), true)
	ally_hero = _spawn_hero(1, 0, Vector3(-21.0, 0.0, 1.8), false)
	enemy_heroes.append(_spawn_hero(2, 1, Vector3(21.0, 0.0, -1.6), false))
	enemy_heroes.append(_spawn_hero(0, 1, Vector3(21.0, 0.0, 1.8), false))

	_hud = HUD.new()
	add_child(_hud)
	_hud.setup(self, _camera)

func _setup_lighting_and_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.16, 0.28)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.84, 0.96)
	env.ambient_light_energy = 0.68

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_energy = 1.18
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = false
	add_child(sun)

func _build_arena() -> void:
	# Outer grass platform
	_add_box(Vector3(0, -0.5, 0), Vector3(74, 1.0, 23), Color(0.15, 0.34, 0.22))
	# Stone Brawl lane
	_add_box(Vector3(0, -0.44, 0), Vector3(64, 0.92, 14.5), Color(0.28, 0.32, 0.37))
	# Lane edge trim strips
	_add_box(Vector3(0, -0.41, -7.2), Vector3(64, 0.92, 0.45), Color(0.42, 0.46, 0.52))
	_add_box(Vector3(0, -0.41, 7.2), Vector3(64, 0.92, 0.45), Color(0.42, 0.46, 0.52))
	# Glowing center river
	_add_box(Vector3(0, -0.40, 0), Vector3(3.8, 0.90, 15.2), Color(0.15, 0.58, 0.82))

	# Blue & Red Spawn Fountains
	_add_cylinder(Vector3(-22.0, 0.02, 0.0), 3.6, 0.12, Color(0.18, 0.55, 0.98))
	_add_cylinder(Vector3(22.0, 0.02, 0.0), 3.6, 0.12, Color(0.95, 0.24, 0.24))

	# Side walls
	_add_box(Vector3(0, 0.9, -9.4), Vector3(68, 2.2, 2.2), Color(0.18, 0.24, 0.28))
	_add_box(Vector3(0, 0.9, 9.4), Vector3(68, 2.2, 2.2), Color(0.18, 0.24, 0.28))

	# Stylized trees & lanterns
	for x in range(-28, 30, 7):
		_add_cylinder(Vector3(x, 2.6, -9.4), 1.15, 2.5, Color(0.13, 0.46, 0.24))
		if x % 14 == 0:
			_add_glow_orb(Vector3(x, 1.3, -8.1), 0.28, Color(1.0, 0.85, 0.35))
			_add_glow_orb(Vector3(x, 1.3, 8.1), 0.28, Color(1.0, 0.85, 0.35))

	# Two river Healing Shrines
	_shrine_meshes.clear()
	for pos in _shrine_positions:
		_add_cylinder(pos + Vector3(0, 0.04, 0), 1.25, 0.12, Color(0.22, 0.32, 0.26))
		var orb := _add_glow_orb(pos + Vector3(0, 0.85, 0), 0.42, Color(0.25, 1.0, 0.55))
		_shrine_meshes.append(orb)

func _add_box(pos: Vector3, sz: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	mi.material_override = mat
	add_child(mi)

func _add_cylinder(pos: Vector3, radius: float, height: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.75
	mi.material_override = mat
	add_child(mi)

func _add_glow_orb(pos: Vector3, radius: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	mi.mesh = sph
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	add_child(mi)
	return mi

func _spawn_hero(hero_idx: int, team: int, pos: Vector3, is_player: bool) -> Hero:
	var h := Hero.new()
	add_child(h)
	h.setup(self, hero_idx, team, pos, is_player)
	all_units.append(h)
	return h

func _spawn_tower(team: int, pos: Vector3, is_core: bool) -> Tower:
	var t := Tower.new()
	add_child(t)
	t.setup(self, team, pos, is_core)
	all_units.append(t)
	return t

func _spawn_minion_wave() -> void:
	for z_off in [-1.9, 0.0, 1.9]:
		var mb := Minion.new()
		add_child(mb)
		mb.setup(self, 0, Vector3(-20.0, 0.0, z_off))
		all_units.append(mb)

		var mr := Minion.new()
		add_child(mr)
		mr.setup(self, 1, Vector3(20.0, 0.0, z_off))
		all_units.append(mr)

func select_player_hero(hero_idx: int) -> void:
	if player_hero:
		player_hero.apply_hero_data(hero_idx)
		player_hero.global_position = Vector3(-21.0, 0.0, -1.6)
	if ally_hero:
		ally_hero.apply_hero_data((hero_idx + 1) % HeroData.count())
		ally_hero.global_position = Vector3(-21.0, 0.0, 1.8)
	if enemy_heroes.size() >= 2:
		enemy_heroes[0].apply_hero_data((hero_idx + 2) % HeroData.count())
		enemy_heroes[1].apply_hero_data(hero_idx)

func play_sfx(sfx_name: String) -> void:
	if _audio:
		_audio.play(sfx_name)

func toggle_mute() -> bool:
	return _audio.toggle_mute() if _audio else false

func announce(text: String, col: Color) -> void:
	if _hud:
		_hud.announce(text, col)

func shake_camera(amp: float, dur: float) -> void:
	_shake_amp = maxf(_shake_amp, amp)
	_shake_timer = maxf(_shake_timer, dur)

func award_gold_xp(award_team: int, g: int, x: float, _pos: Vector3) -> void:
	for u in all_units:
		if is_instance_valid(u) and u is Hero and u.team == award_team:
			u.add_gold_xp(g, x)
	if award_team == 0:
		play_sfx("coin")

func unregister_unit(u: Node) -> void:
	all_units.erase(u)

func spawn_projectile(team: int, pos: Vector3, dir: Vector3, dmg: float, speed: float, col: Color, target: Node3D = null, radius: float = 0.25, pierce: bool = false, splash: float = 0.0, stun: float = 0.0, source: Node3D = null) -> void:
	var p := Projectile.new()
	_projectiles_root.add_child(p)
	p.setup(self, team, pos, dir, dmg, speed, col, target, radius, pierce, splash, stun, source)

func spawn_damage_text(world_pos: Vector3, amount: int, col: Color) -> void:
	if _hud:
		_hud.spawn_damage_text(world_pos, amount, col)

func get_enemies_in_radius(team: int, center: Vector3, radius: float) -> Array:
	var result: Array = []
	for u in all_units:
		if not is_instance_valid(u) or u.team == team or not u.is_alive():
			continue
		var d := Vector2(u.global_position.x - center.x, u.global_position.z - center.z).length()
		if d <= radius + u.unit_radius:
			result.append(u)
	return result

func find_nearest_enemy(team: int, pos: Vector3, max_range: float) -> Node3D:
	var best: Node3D = null
	var best_dist: float = max_range
	for u in all_units:
		if not is_instance_valid(u) or u.team == team or not u.is_alive():
			continue
		var d := Vector2(u.global_position.x - pos.x, u.global_position.z - pos.z).length()
		if d < best_dist:
			best_dist = d
			best = u
	return best

func find_tower_target(team: int, pos: Vector3, max_range: float) -> Node3D:
	var best_minion: Node3D = null
	var best_m_dist: float = max_range
	var best_hero: Node3D = null
	var best_h_dist: float = max_range
	for u in all_units:
		if not is_instance_valid(u) or u.team == team or not u.is_alive():
			continue
		var d := Vector2(u.global_position.x - pos.x, u.global_position.z - pos.z).length()
		if d > max_range:
			continue
		if u is Minion and d < best_m_dist:
			best_m_dist = d
			best_minion = u
		elif u is Hero and d < best_h_dist:
			best_h_dist = d
			best_hero = u
	return best_minion if best_minion != null else best_hero

func on_hero_killed(hero: Hero, killer_team: int) -> void:
	var scoring_team := killer_team if (killer_team == 0 or killer_team == 1) else (1 - hero.team)
	if scoring_team == 0:
		blue_kills += 1
		if player_hero:
			player_hero.kills += 1
	else:
		red_kills += 1

	award_gold_xp(scoring_team, 220, 175, hero.global_position)
	play_sfx("kill")
	shake_camera(0.35, 0.25)

	if not first_blood_done:
		first_blood_done = true
		announce("FIRST BLOOD!", Color(1.0, 0.32, 0.28))
	elif scoring_team == 0:
		announce("ENEMY SLAIN!", Color(0.35, 0.92, 1.0))
	else:
		announce("ALLY FALLEN!", Color(1.0, 0.42, 0.32))

func on_core_destroyed(destroyed_team: int) -> void:
	if match_over:
		return
	match_over = true
	var victory := (destroyed_team == 1)
	play_sfx("victory" if victory else "defeat")
	if _hud:
		_hud.show_match_end(victory, blue_kills, red_kills, player_hero)

func _update_shrines(delta: float) -> void:
	for i in range(_shrine_positions.size()):
		if _shrine_cds[i] > 0.0:
			_shrine_cds[i] -= delta
			_shrine_meshes[i].visible = false
		else:
			_shrine_meshes[i].visible = true
			_shrine_meshes[i].position.y = 0.85 + sin(Time.get_ticks_msec() * 0.004 + float(i)) * 0.16
			for u in all_units:
				if is_instance_valid(u) and u is Hero and u.is_alive() and u.hp < u.max_hp:
					if u.global_position.distance_to(_shrine_positions[i]) < 1.8:
						u.hp = minf(u.max_hp, u.hp + 260.0)
						u.mana = minf(u.max_mana, u.mana + 110.0)
						_shrine_cds[i] = 22.0
						VFX.spawn_ring(self, _shrine_positions[i], Color(0.25, 1.0, 0.55), 3.0, 0.45)
						if u.is_player:
							play_sfx("coin")
						break

func _process(delta: float) -> void:
	if match_over:
		return

	match_time += delta
	_update_shrines(delta)

	if player_hero and _hud:
		var mv := _hud.get_move_vector()
		if mv.length() < 0.05:
			mv = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		player_hero.move_input = mv

	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave_timer = 12.0
		_spawn_minion_wave()

	if player_hero and _camera:
		var target_cam := Vector3(clampf(player_hero.global_position.x, -21.0, 21.0), 15.5, 13.8)
		_camera.global_position = _camera.global_position.lerp(target_cam, clampf(delta * 6.5, 0.0, 1.0))
		if _shake_timer > 0.0:
			_shake_timer -= delta
			_camera.global_position += Vector3(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp), 0.0)
		_camera.look_at(Vector3(_camera.global_position.x, 0.8, 0.0), Vector3.UP)
