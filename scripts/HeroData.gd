class_name HeroData
extends RefCounted

const HEROES := [
	{
		"id": "valen",
		"name": "Valen",
		"role": "Fighter / Tank",
		"color": Color(0.18, 0.56, 0.96),
		"accent": Color(0.98, 0.80, 0.25),
		"max_hp": 1220.0,
		"hp_per_lvl": 145.0,
		"max_mana": 320.0,
		"speed": 6.7,
		"attack_dmg": 82.0,
		"dmg_per_lvl": 12.0,
		"attack_range": 3.0,
		"attack_cd": 0.66,
		"is_ranged": false,
		"weapon": "sword_shield",
		"skills": [
			{"name": "Dash", "cd": 4.2, "mana": 30.0, "dmg": 125.0, "range": 6.2, "color": Color(0.25, 0.68, 1.0)},
			{"name": "Spin", "cd": 5.8, "mana": 45.0, "dmg": 175.0, "range": 4.0, "color": Color(1.0, 0.72, 0.20)},
			{"name": "Leap", "cd": 13.0, "mana": 75.0, "dmg": 310.0, "range": 7.8, "color": Color(1.0, 0.42, 0.18)},
		],
	},
	{
		"id": "kira",
		"name": "Kira",
		"role": "Marksman",
		"color": Color(0.16, 0.84, 0.58),
		"accent": Color(0.98, 0.92, 0.45),
		"max_hp": 800.0,
		"hp_per_lvl": 95.0,
		"max_mana": 360.0,
		"speed": 7.4,
		"attack_dmg": 92.0,
		"dmg_per_lvl": 14.0,
		"attack_range": 8.8,
		"attack_cd": 0.46,
		"is_ranged": true,
		"proj_color": Color(0.45, 1.0, 0.72),
		"weapon": "bow",
		"skills": [
			{"name": "Roll", "cd": 3.8, "mana": 28.0, "dmg": 98.0, "range": 5.6, "color": Color(0.25, 0.95, 0.68)},
			{"name": "Pierce", "cd": 5.2, "mana": 42.0, "dmg": 195.0, "range": 12.0, "color": Color(1.0, 0.92, 0.35)},
			{"name": "Barrage", "cd": 12.5, "mana": 75.0, "dmg": 340.0, "range": 11.5, "color": Color(0.20, 0.95, 0.85)},
		],
	},
	{
		"id": "lyra",
		"name": "Lyra",
		"role": "Mage",
		"color": Color(0.68, 0.36, 0.96),
		"accent": Color(0.35, 0.92, 1.0),
		"max_hp": 740.0,
		"hp_per_lvl": 88.0,
		"max_mana": 460.0,
		"speed": 6.9,
		"attack_dmg": 70.0,
		"dmg_per_lvl": 10.0,
		"attack_range": 9.4,
		"attack_cd": 0.60,
		"is_ranged": true,
		"proj_color": Color(0.75, 0.45, 1.0),
		"weapon": "staff",
		"skills": [
			{"name": "Fireball", "cd": 3.5, "mana": 38.0, "dmg": 205.0, "range": 11.8, "color": Color(1.0, 0.45, 0.12)},
			{"name": "Frost", "cd": 6.5, "mana": 55.0, "dmg": 145.0, "range": 5.4, "color": Color(0.30, 0.88, 1.0)},
			{"name": "Meteor", "cd": 14.0, "mana": 90.0, "dmg": 390.0, "range": 11.0, "color": Color(1.0, 0.25, 0.35)},
		],
	},
]

const ITEMS := [
	{"id": "swift_boots", "name": "Swift Boots", "cost": 350, "desc": "+1.3 Move Speed", "bonus": {"speed": 1.3}},
	{"id": "blade_valor", "name": "Blade of Valor", "cost": 500, "desc": "+28 Attack Dmg", "bonus": {"dmg": 28.0}},
	{"id": "aegis_plate", "name": "Aegis Plate", "cost": 550, "desc": "+320 Max HP", "bonus": {"hp": 320.0}},
	{"id": "arcane_staff", "name": "Arcane Staff", "cost": 600, "desc": "+22% Skill Dmg", "bonus": {"skill_mult": 0.22}},
	{"id": "vamp_blade", "name": "Vamp Blade", "cost": 650, "desc": "+18% Lifesteal", "bonus": {"lifesteal": 0.18}},
	{"id": "frost_crown", "name": "Frost Crown", "cost": 700, "desc": "+180 HP, +15% CDR", "bonus": {"hp": 180.0, "cdr": 0.15}},
]

static func get_hero(index: int) -> Dictionary:
	return HEROES[clampi(index, 0, HEROES.size() - 1)]

static func get_item(index: int) -> Dictionary:
	return ITEMS[clampi(index, 0, ITEMS.size() - 1)]

static func count() -> int:
	return HEROES.size()

static func item_count() -> int:
	return ITEMS.size()
