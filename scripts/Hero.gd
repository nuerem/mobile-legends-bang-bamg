class_name Hero
extends Node3D

enum AnimState { IDLE, RUN, ATTACK, SKILL, RECALL, DEATH }

var hero_id: String = "valen"
var hero_name: String = "Valen"
var role_name: String = "Fighter / Tank"
var team: int = 0
var is_player: bool = false
var unit_radius: float = 0.72

# Core stats
var level: int = 1
var xp: float = 0.0
var xp_to_next: float = 120.0
var gold: int = 150
var kills: int = 0
var deaths: int = 0
var owned_items: Array[String] = []

var max_hp: float = 1220.0
var hp: float = 1220.0
var max_mana: float = 320.0
var mana: float = 320.0
var hp_per_lvl: float = 145.0
var dmg_per_lvl: float = 12.0
var move_speed: float = 6.7
var attack_dmg: float = 82.0
var attack_range: float = 3.0
var attack_cd: float = 0.66
var is_ranged: bool = false
var proj_color: Color = Color(0.4, 0.85, 1.0)
var weapon_type: String = "sword_shield"
var base_color: Color = Color(0.18, 0.56, 0.96)
var accent_color: Color = Color(0.98, 0.8, 0.25)
var skills_data: Array = []

# Item bonuses
var skill_dmg_mult: float = 1.0
var lifesteal_pct: float = 0.0
var cdr_pct: float = 0.0

var skill_cds: Array[float] = [0.0, 0.0, 0.0]
var attack_timer: float = 0.0
var respawn_timer: float = 0.0
var stun_timer: float = 0.0
var recall_timer: float = 0.0
var is_recalling: bool = false

var move_input: Vector2 = Vector2.ZERO
var _dash_vel: Vector3 = Vector3.ZERO
var _dash_timer: float = 0.0
var _anim_state: AnimState = AnimState.IDLE
var _anim_t: float = 0.0
var _action_anim_timer: float = 0.0
var _flash_timer: float = 0.0
var _dead: bool = false
var _spawn_pos: Vector3 = Vector3.ZERO
var _main: Node = null
var _passive_gold_t: float = 0.0
var _recall_ring_t: float = 0.0

# Procedural articulated rig nodes (swap build_visual_rig() later for KayKit/Quaternius .glb!)
var _rig_root: Node3D = null
var _torso: MeshInstance3D = null
var _head: MeshInstance3D = null
var _left_arm: Node3D = null
var _right_arm: Node3D = null
var _left_leg: Node3D = null
var _right_leg: Node3D = null
var _body_mat: StandardMaterial3D = null

func setup(p_main: Node, p_hero_index: int, p_team: int, p_pos: Vector3, p_is_player: bool) -> void:
	_main = p_main
	team = p_team
	is_player = p_is_player
	_spawn_pos = p_pos
	global_position = p_pos
	apply_hero_data(p_hero_index)

func apply_hero_data(p_hero_index: int) -> void:
	var data: Dictionary = HeroData.get_hero(p_hero_index)
	hero_id = data["id"]
	hero_name = data["name"]
	role_name = data["role"]
	base_color = data["color"] if team == 0 else data["color"].lerp(Color(0.95, 0.22, 0.22), 0.55)
	accent_color = data["accent"]

	level = 1
	xp = 0.0
	xp_to_next = 120.0
	gold = 150
	owned_items.clear()
	skill_dmg_mult = 1.0
	lifesteal_pct = 0.0
	cdr_pct = 0.0

	max_hp = data["max_hp"]
	hp = max_hp
	hp_per_lvl = data["hp_per_lvl"]
	max_mana = data["max_mana"]
	mana = max_mana
	dmg_per_lvl = data["dmg_per_lvl"]
	move_speed = data["speed"]
	attack_dmg = data["attack_dmg"]
	attack_range = data["attack_range"]
	attack_cd = data["attack_cd"]
	is_ranged = data["is_ranged"]
	proj_color = data.get("proj_color", accent_color)
	weapon_type = data["weapon"]
	skills_data = data["skills"]

	skill_cds = [0.0, 0.0, 0.0]
	attack_timer = 0.0
	_dead = false
	respawn_timer = 0.0
	stun_timer = 0.0
	is_recalling = false
	recall_timer = 0.0
	visible = true

	if _rig_root:
		_rig_root.queue_free()
	build_visual_rig()

func build_visual_rig() -> void:
	_rig_root = Node3D.new()
	add_child(_rig_root)

	# Ground blob shadow
	var shadow := MeshInstance3D.new()
	var sdisc := CylinderMesh.new()
	sdisc.top_radius = 0.78
	sdisc.bottom_radius = 0.78
	sdisc.height = 0.03
	shadow.mesh = sdisc
	shadow.position = Vector3(0, 0.02, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0, 0, 0, 0.40)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = smat
	_rig_root.add_child(shadow)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = base_color
	_body_mat.roughness = 0.42

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.95, 0.80, 0.68)
	skin_mat.roughness = 0.6

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = accent_color
	accent_mat.metallic = 0.45
	accent_mat.roughness = 0.32

	# Team base ring
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.86
	torus.rings = 22
	torus.ring_segments = 6
	ring.mesh = torus
	ring.position = Vector3(0, 0.06, 0)
	var rmat := StandardMaterial3D.new()
	var rcol := Color(0.20, 0.85, 1.0) if is_player else (Color(0.22, 0.62, 1.0) if team == 0 else Color(1.0, 0.25, 0.25))
	rmat.albedo_color = rcol
	rmat.emission_enabled = true
	rmat.emission = rcol
	rmat.emission_energy_multiplier = 1.9 if is_player else 1.4
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	_rig_root.add_child(ring)

	# Torso
	_torso = MeshInstance3D.new()
	var t_box := BoxMesh.new()
	t_box.size = Vector3(0.78, 0.94, 0.48)
	_torso.mesh = t_box
	_torso.position = Vector3(0, 1.16, 0)
	_torso.material_override = _body_mat
	_rig_root.add_child(_torso)

	# Flowing cape
	var cape := MeshInstance3D.new()
	var cp_box := BoxMesh.new()
	cp_box.size = Vector3(0.66, 0.85, 0.08)
	cape.mesh = cp_box
	cape.position = Vector3(0, -0.08, 0.28)
	cape.rotation = Vector3(0.18, 0, 0)
	cape.material_override = accent_mat if is_player else _body_mat
	_torso.add_child(cape)

	# Shoulder pads
	var trim := MeshInstance3D.new()
	var trim_box := BoxMesh.new()
	trim_box.size = Vector3(1.02, 0.22, 0.54)
	trim.mesh = trim_box
	trim.position = Vector3(0, 0.39, 0)
	trim.material_override = accent_mat
	_torso.add_child(trim)

	# Head
	_head = MeshInstance3D.new()
	var h_sphere := SphereMesh.new()
	h_sphere.radius = 0.33
	h_sphere.height = 0.66
	_head.mesh = h_sphere
	_head.position = Vector3(0, 1.90, 0)
	_head.material_override = skin_mat
	_rig_root.add_child(_head)

	# Helm / crown
	var crest := MeshInstance3D.new()
	var c_box := BoxMesh.new()
	c_box.size = Vector3(0.58, 0.18, 0.60)
	crest.mesh = c_box
	crest.position = Vector3(0, 0.22, 0)
	crest.material_override = _body_mat if weapon_type != "staff" else accent_mat
	_head.add_child(crest)

	# Arms & Legs
	_left_arm = _make_limb(Vector3(-0.56, 1.48, 0), Vector3(0.24, 0.68, 0.24), _body_mat)
	_right_arm = _make_limb(Vector3(0.56, 1.48, 0), Vector3(0.24, 0.68, 0.24), _body_mat)
	_left_leg = _make_limb(Vector3(-0.22, 0.72, 0), Vector3(0.26, 0.72, 0.26), accent_mat if weapon_type == "sword_shield" else _body_mat)
	_right_leg = _make_limb(Vector3(0.22, 0.72, 0), Vector3(0.26, 0.72, 0.26), accent_mat if weapon_type == "sword_shield" else _body_mat)

	# Weapon silhouettes
	if weapon_type == "sword_shield":
		var sword := MeshInstance3D.new()
		var s_box := BoxMesh.new()
		s_box.size = Vector3(0.14, 0.14, 1.42)
		sword.mesh = s_box
		sword.position = Vector3(0, -0.52, -0.62)
		sword.material_override = accent_mat
		_right_arm.add_child(sword)

		var shield := MeshInstance3D.new()
		var sh_box := BoxMesh.new()
		sh_box.size = Vector3(0.16, 0.78, 0.64)
		shield.mesh = sh_box
		shield.position = Vector3(-0.18, -0.40, -0.15)
		shield.material_override = accent_mat
		_left_arm.add_child(shield)
	elif weapon_type == "bow":
		var bow := MeshInstance3D.new()
		var b_torus := TorusMesh.new()
		b_torus.inner_radius = 0.46
		b_torus.outer_radius = 0.57
		bow.mesh = b_torus
		bow.position = Vector3(0, -0.42, -0.35)
		bow.rotation = Vector3(0, 0, PI * 0.5)
		bow.scale = Vector3(0.6, 1.0, 1.0)
		bow.material_override = accent_mat
		_left_arm.add_child(bow)
	elif weapon_type == "staff":
		var staff := MeshInstance3D.new()
		var st_cyl := CylinderMesh.new()
		st_cyl.top_radius = 0.06
		st_cyl.bottom_radius = 0.06
		st_cyl.height = 1.95
		staff.mesh = st_cyl
		staff.position = Vector3(0, -0.35, -0.28)
		staff.rotation = Vector3(0.2, 0, 0)
		staff.material_override = accent_mat
		_right_arm.add_child(staff)

		var orb := MeshInstance3D.new()
		var o_sph := SphereMesh.new()
		o_sph.radius = 0.24
		o_sph.height = 0.48
		orb.mesh = o_sph
		orb.position = Vector3(0, 1.0, 0)
		var orb_mat := StandardMaterial3D.new()
		orb_mat.albedo_color = accent_color
		orb_mat.emission_enabled = true
		orb_mat.emission = accent_color
		orb_mat.emission_energy_multiplier = 2.8
		orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		orb.material_override = orb_mat
		staff.add_child(orb)

func _make_limb(pivot_pos: Vector3, size: Vector3, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	_rig_root.add_child(pivot)
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.position = Vector3(0, -size.y * 0.5, 0)
	mesh_inst.material_override = mat
	pivot.add_child(mesh_inst)
	return pivot

func is_alive() -> bool:
	return not _dead and hp > 0.0

func get_hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

func get_mana_ratio() -> float:
	return clampf(mana / max_mana, 0.0, 1.0)

func get_bar_height() -> float:
	return 2.75

func is_ult_unlocked() -> bool:
	return level >= 3

func add_gold_xp(g: int, x: float) -> void:
	gold += g
	xp += x
	while level < 12 and xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = 120.0 + float(level - 1) * 75.0
		max_hp += hp_per_lvl
		hp = minf(max_hp, hp + hp_per_lvl + 80.0)
		attack_dmg += dmg_per_lvl
		VFX.spawn_ring(_main, global_position, Color(1.0, 0.88, 0.22), 3.4, 0.55)
		if is_player and _main:
			if _main.has_method("play_sfx"):
				_main.play_sfx("levelup")
			if level == 3 and _main.has_method("announce"):
				_main.announce("ULTIMATE UNLOCKED!", Color(1.0, 0.86, 0.24))
			elif _main.has_method("spawn_damage_text"):
				_main.spawn_damage_text(global_position + Vector3(0, 2.8, 0), level, Color(1.0, 0.92, 0.25))

func buy_item(item_idx: int) -> bool:
	var item: Dictionary = HeroData.get_item(item_idx)
	var iid: String = item["id"]
	var cost: int = int(item["cost"])
	if owned_items.has(iid) or gold < cost:
		return false
	gold -= cost
	owned_items.append(iid)
	var bonus: Dictionary = item["bonus"]
	if bonus.has("speed"):
		move_speed += float(bonus["speed"])
	if bonus.has("dmg"):
		attack_dmg += float(bonus["dmg"])
	if bonus.has("hp"):
		max_hp += float(bonus["hp"])
		hp = minf(max_hp, hp + float(bonus["hp"]))
	if bonus.has("skill_mult"):
		skill_dmg_mult += float(bonus["skill_mult"])
	if bonus.has("lifesteal"):
		lifesteal_pct += float(bonus["lifesteal"])
	if bonus.has("cdr"):
		cdr_pct = minf(0.40, cdr_pct + float(bonus["cdr"]))
	VFX.spawn_ring(_main, global_position, Color(0.45, 1.0, 0.55), 2.5, 0.4)
	if is_player and _main and _main.has_method("play_sfx"):
		_main.play_sfx("buy")
	return true

func on_dealt_damage(dmg: float) -> void:
	if lifesteal_pct > 0.0 and is_alive():
		hp = minf(max_hp, hp + dmg * lifesteal_pct)

func start_recall() -> void:
	if _dead or is_recalling or _stun_timer > 0.0:
		return
	is_recalling = true
	recall_timer = 2.5
	_anim_state = AnimState.RECALL
	VFX.spawn_ring(_main, global_position, Color(0.28, 0.78, 1.0), 2.2, 0.55)
	if is_player and _main and _main.has_method("play_sfx"):
		_main.play_sfx("recall")

func apply_stun(dur: float) -> void:
	_stun_timer = maxf(_stun_timer, dur)
	is_recalling = false
	VFX.spawn_ring(_main, global_position, Color(0.3, 0.9, 1.0), 1.4, 0.28)

func take_damage(amount: float, _attacker: Node = null, attacker_team: int = -1) -> void:
	if _dead:
		return
	is_recalling = false
	hp -= amount
	_flash_timer = 0.14
	if _main and _main.has_method("spawn_damage_text"):
		var col := Color(1.0, 0.35, 0.35) if is_player else Color(1.0, 0.95, 0.45)
		_main.spawn_damage_text(global_position + Vector3(0, 2.35, 0), int(amount), col)
	if hp <= 0.0:
		_die(attacker_team)

func _die(killer_team: int) -> void:
	_dead = true
	hp = 0.0
	deaths += 1
	is_recalling = false
	respawn_timer = 5.0 + float(level - 1) * 0.6
	_anim_state = AnimState.DEATH
	VFX.spawn_ring(_main, global_position, base_color, 3.4, 0.45)
	VFX.spawn_burst(_main, global_position + Vector3(0, 1.0, 0), accent_color, 2.6, 0.35)
	if _main and _main.has_method("on_hero_killed"):
		_main.on_hero_killed(self, killer_team)
	visible = false

func _respawn() -> void:
	_dead = false
	hp = max_hp
	mana = max_mana
	global_position = _spawn_pos
	skill_cds = [0.0, 0.0, 0.0]
	stun_timer = 0.0
	_dash_timer = 0.0
	is_recalling = false
	visible = true
	VFX.spawn_ring(_main, global_position, Color(0.35, 1.0, 0.55), 2.5, 0.45)

func _process(delta: float) -> void:
	if _main == null or _main.match_over:
		return

	if _dead:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			_respawn()
		return

	# Passive gold trickle (like MLBB)
	_passive_gold_t += delta
	if _passive_gold_t >= 1.0:
		_passive_gold_t -= 1.0
		gold += 14

	# Timers & regen
	attack_timer = maxf(0.0, attack_timer - delta)
	for i in range(3):
		skill_cds[i] = maxf(0.0, skill_cds[i] - delta)
	hp = minf(max_hp, hp + 9.0 * delta)
	mana = minf(max_mana, mana + 22.0 * delta)

	# Base fountain rapid heal
	if global_position.distance_to(_spawn_pos) < 4.5:
		hp = minf(max_hp, hp + 170.0 * delta)
		mana = minf(max_mana, mana + 120.0 * delta)

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _body_mat:
			_body_mat.albedo_color = Color.WHITE if _flash_timer > 0.0 else base_color

	if _action_anim_timer > 0.0:
		_action_anim_timer -= delta

	# Handle channeled Recall
	if is_recalling:
		if is_player and move_input.length() > 0.15:
			is_recalling = false
		else:
			recall_timer -= delta
			_recall_ring_t -= delta
			if _recall_ring_t <= 0.0:
				_recall_ring_t = 0.55
				VFX.spawn_ring(_main, global_position, Color(0.28, 0.80, 1.0), 2.0, 0.45)
			if recall_timer <= 0.0:
				is_recalling = false
				global_position = _spawn_pos
				VFX.spawn_ring(_main, _spawn_pos, Color(0.28, 0.90, 1.0), 3.0, 0.5)
			_update_animation(delta, false)
			return

	if _stun_timer > 0.0:
		_stun_timer -= delta
		_update_animation(delta, false)
		return

	if _dash_timer > 0.0:
		_dash_timer -= delta
		global_position += _dash_vel * delta
		_clamp_to_arena()
		_update_animation(delta, true)
		return

	var moving := false
	if is_player:
		if move_input.length() > 0.08:
			var move_dir := Vector3(move_input.x, 0.0, move_input.y)
			global_position += move_dir * move_speed * delta
			rotation.y = lerp_angle(rotation.y, atan2(-move_dir.x, -move_dir.z), clampf(delta * 14.0, 0.0, 1.0))
			moving = true
	else:
		moving = _run_ai(delta)

	_clamp_to_arena()
	_update_animation(delta, moving)

func _clamp_to_arena() -> void:
	global_position.x = clampf(global_position.x, -30.5, 30.5)
	global_position.z = clampf(global_position.z, -7.4, 7.4)

func _ai_try_buy_items() -> void:
	for i in range(HeroData.item_count()):
		var item: Dictionary = HeroData.get_item(i)
		if not owned_items.has(item["id"]) and gold >= int(item["cost"]):
			buy_item(i)
			return

func _run_ai(delta: float) -> bool:
	_ai_try_buy_items()

	if hp < max_hp * 0.28:
		var to_home := _spawn_pos - global_position
		to_home.y = 0.0
		if to_home.length() > 2.2:
			var d := to_home.normalized()
			global_position += d * move_speed * delta
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(delta * 10.0, 0.0, 1.0))
			return true
		return false

	var target: Node3D = _main.find_nearest_enemy(team, global_position, 14.5)
	if is_instance_valid(target):
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		var dist := to_t.length()
		if dist > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-to_t.x, -to_t.z), clampf(delta * 12.0, 0.0, 1.0))

		if is_ult_unlocked() and skill_cds[2] <= 0.0 and dist <= float(skills_data[2]["range"]):
			trigger_skill(2)
			return false
		if skill_cds[1] <= 0.0 and dist <= float(skills_data[1]["range"]):
			trigger_skill(1)
			return false
		if skill_cds[0] <= 0.0 and dist <= float(skills_data[0]["range"]):
			trigger_skill(0)
			return false

		if dist <= attack_range:
			trigger_basic_attack()
			return false
		else:
			var dir := to_t.normalized()
			global_position += dir * move_speed * delta
			return true
	else:
		var push_x := 22.0 if team == 0 else -22.0
		var to_p := Vector3(push_x - global_position.x, 0.0, -global_position.z * 0.5)
		if to_p.length() > 1.2:
			var d := to_p.normalized()
			global_position += d * move_speed * 0.85 * delta
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(delta * 10.0, 0.0, 1.0))
			return true
	return false

func _get_forward_dir() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y)).normalized()

func trigger_basic_attack() -> void:
	if _dead or _stun_timer > 0.0 or attack_timer > 0.0:
		return
	is_recalling = false
	attack_timer = attack_cd
	_anim_state = AnimState.ATTACK
	_action_anim_timer = 0.22

	var target: Node3D = _main.find_nearest_enemy(team, global_position, attack_range + 1.4)
	var dir := _get_forward_dir()
	if is_instance_valid(target):
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.05:
			dir = to_t.normalized()
			rotation.y = atan2(-dir.x, -dir.z)

	if is_ranged:
		if is_player and _main.has_method("play_sfx"):
			_main.play_sfx("shoot")
		_main.spawn_projectile(team, global_position + Vector3(0, 1.15, 0) + dir * 0.7, dir, attack_dmg, 22.0, proj_color, target, 0.24, false, 0.0, 0.0, self)
	else:
		if is_player and _main.has_method("play_sfx"):
			_main.play_sfx("hit")
		var hit_center := global_position + dir * 1.45
		VFX.spawn_ring(_main, hit_center, accent_color, 1.8, 0.2)
		var enemies: Array = _main.get_enemies_in_radius(team, hit_center, 2.3)
		for e in enemies:
			if is_instance_valid(e):
				e.take_damage(attack_dmg, self, team)
				on_dealt_damage(attack_dmg)

func trigger_skill(idx: int) -> void:
	if _dead or _stun_timer > 0.0 or idx < 0 or idx > 2:
		return
	if idx == 2 and not is_ult_unlocked():
		return
	if skill_cds[idx] > 0.0:
		return

	var sk: Dictionary = skills_data[idx]
	var mana_cost: float = float(sk.get("mana", 30.0))
	if mana < mana_cost:
		return

	is_recalling = false
	mana -= mana_cost
	skill_cds[idx] = float(sk["cd"]) * (1.0 - cdr_pct)
	var dmg: float = float(sk["dmg"]) * skill_dmg_mult * (1.0 + float(level - 1) * 0.08)
	var rng: float = float(sk["range"])
	var scol: Color = sk["color"]

	_anim_state = AnimState.SKILL
	_action_anim_timer = 0.36
	if is_player and _main.has_method("play_sfx"):
		_main.play_sfx("ult" if idx == 2 else "skill")
	if idx == 2 and _main.has_method("shake_camera"):
		_main.shake_camera(0.32, 0.24)

	var target: Node3D = _main.find_nearest_enemy(team, global_position, rng + 1.0)
	var dir := _get_forward_dir()
	if is_instance_valid(target):
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.05:
			dir = to_t.normalized()
			rotation.y = atan2(-dir.x, -dir.z)

	if hero_id == "valen":
		if idx == 0:
			_dash_vel = dir * 20.0
			_dash_timer = 0.22
			VFX.spawn_ring(_main, global_position + dir * 2.5, scol, 2.7, 0.3)
			_deal_aoe(global_position + dir * 2.8, 3.3, dmg, 0.45)
		elif idx == 1:
			VFX.spawn_ring(_main, global_position, scol, rng, 0.35)
			VFX.spawn_burst(_main, global_position + Vector3(0, 0.9, 0), scol, 2.9, 0.25)
			_deal_aoe(global_position, rng, dmg, 0.0)
		else:
			var slam_pos := global_position + dir * minf(rng * 0.7, 5.4)
			slam_pos.x = clampf(slam_pos.x, -29.0, 29.0)
			slam_pos.z = clampf(slam_pos.z, -6.8, 6.8)
			global_position = slam_pos
			VFX.spawn_ring(_main, slam_pos, scol, 5.2, 0.48)
			VFX.spawn_burst(_main, slam_pos + Vector3(0, 0.5, 0), scol, 4.0, 0.32)
			_deal_aoe(slam_pos, 5.0, dmg, 1.15)
	elif hero_id == "kira":
		if idx == 0:
			_dash_vel = dir * 18.0
			_dash_timer = 0.18
			VFX.spawn_burst(_main, global_position + Vector3(0, 0.6, 0), scol, 1.6, 0.22)
			_main.spawn_projectile(team, global_position + Vector3(0, 1.15, 0), dir, dmg, 26.0, scol, target, 0.28, false, 0.0, 0.0, self)
		elif idx == 1:
			_main.spawn_projectile(team, global_position + Vector3(0, 1.15, 0), dir, dmg, 29.0, scol, null, 0.38, true, 0.0, 0.0, self)
		else:
			for i in range(5):
				var angle := (i - 2) * 0.14
				var rot_dir := dir.rotated(Vector3.UP, angle)
				_main.spawn_projectile(team, global_position + Vector3(0, 1.2, 0), rot_dir, dmg * 0.44, 26.0, scol, null, 0.30, true, 0.0, 0.0, self)
			VFX.spawn_ring(_main, global_position, scol, 3.0, 0.3)
	elif hero_id == "lyra":
		if idx == 0:
			_main.spawn_projectile(team, global_position + Vector3(0, 1.25, 0), dir, dmg, 19.0, scol, target, 0.42, false, 3.2, 0.0, self)
		elif idx == 1:
			var center := target.global_position if is_instance_valid(target) else global_position
			VFX.spawn_ring(_main, center, scol, rng, 0.42)
			_deal_aoe(center, rng, dmg, 1.3)
		else:
			var drop_pos := target.global_position if is_instance_valid(target) else (global_position + dir * 6.5)
			VFX.spawn_meteor(_main, drop_pos, scol)
			_deal_aoe(drop_pos, 5.0, dmg, 0.9)

func _deal_aoe(center: Vector3, radius: float, dmg: float, stun_dur: float) -> void:
	var enemies: Array = _main.get_enemies_in_radius(team, center, radius)
	for e in enemies:
		if is_instance_valid(e):
			e.take_damage(dmg, self, team)
			on_dealt_damage(dmg)
			if stun_dur > 0.0 and e.has_method("apply_stun"):
				e.apply_stun(stun_dur)

func _update_animation(delta: float, is_moving: bool) -> void:
	if _rig_root == null:
		return

	_anim_t += delta * (12.0 if is_moving else 3.2)

	if is_recalling:
		_rig_root.rotation.y += delta * 4.5
		_torso.position.y = 1.08 + sin(_anim_t * 2.0) * 0.06
		return

	if _action_anim_timer > 0.0:
		var p := 1.0 - (_action_anim_timer / 0.36)
		var swing := sin(p * PI)
		if _anim_state == AnimState.SKILL and hero_id == "valen":
			_rig_root.rotation.y = p * TAU
		else:
			_rig_root.rotation.y = 0.0
		_right_arm.rotation.x = -swing * 1.9
		_left_arm.rotation.x = swing * 0.7
		_torso.position.y = 1.16 + swing * 0.2
		return

	_rig_root.rotation.y = 0.0
	if is_moving:
		var s := sin(_anim_t)
		_left_leg.rotation.x = s * 0.65
		_right_leg.rotation.x = -s * 0.65
		_left_arm.rotation.x = -s * 0.5
		_right_arm.rotation.x = s * 0.5
		_torso.position.y = 1.16 + absf(s) * 0.09
		_head.position.y = 1.90 + absf(s) * 0.09
	else:
		var bob := sin(_anim_t) * 0.03
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, delta * 10.0)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, delta * 10.0)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, delta * 10.0)
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, delta * 10.0)
		_torso.position.y = 1.16 + bob
		_head.position.y = 1.90 + bob
