class_name GreyboxHUD
extends CanvasLayer

## Minimal 480x270 arcade HUD showing P1 HP, Mana (35% tick / 100% Ultimate), Armor Lv.0-3, Overcharge, and Pads.

const BAR_WIDTH: float = 110.0

var _hero: Node = null
var _popup_timer: float = 0.0

@onready var hp_fill: ColorRect = $Root/TopLeftPanel/HpBg/HpFill
@onready var hp_label: Label = $Root/TopLeftPanel/HpLabel
@onready var mana_fill: ColorRect = $Root/TopLeftPanel/ManaBg/ManaFill
@onready var mana_label: Label = $Root/TopLeftPanel/ManaLabel
@onready var armor_label: Label = $Root/TopLeftPanel/ArmorLabel
@onready var overcharge_bg: ColorRect = $Root/TopLeftPanel/OverchargeBg
@onready var overcharge_fill: ColorRect = $Root/TopLeftPanel/OverchargeBg/OverchargeFill
@onready var overcharge_label: Label = $Root/TopLeftPanel/OverchargeLabel
@onready var pads_label: Label = $Root/TopRightPanel/PadsLabel
@onready var status_label: Label = $Root/StatusLabel


func _ready() -> void:
	InputRouter.pad_assignments_changed.connect(_on_pad_assignments_changed)
	_on_pad_assignments_changed(InputRouter.connected_pads)


func bind_hero(hero: Node) -> void:
	_hero = hero
	if _hero == null:
		return
	var hero_health: HealthComponent = _hero.get("health") as HealthComponent
	if hero_health != null:
		hero_health.health_changed.connect(_on_health_changed)
		_on_health_changed(hero_health.current_hp, hero_health.max_hp)
	var hero_mana: ManaComponent = _hero.get("mana") as ManaComponent
	if hero_mana != null:
		hero_mana.mana_changed.connect(_on_mana_changed)
		_on_mana_changed(hero_mana.current_mana, hero_mana.max_mana)
	if _hero.has_signal("armor_level_changed"):
		_hero.connect("armor_level_changed", _on_armor_level_changed)
	if _hero.has_signal("status_popup"):
		_hero.connect("status_popup", _on_status_popup)
	var lvl_val: Variant = _hero.get("armor_level")
	var oc_val: Variant = _hero.get("overcharge_timer")
	_on_armor_level_changed(int(lvl_val) if lvl_val != null else 0, float(oc_val) if oc_val != null else 0.0)


func _process(delta: float) -> void:
	if _popup_timer > 0.0:
		_popup_timer = maxf(0.0, _popup_timer - delta)
		if _popup_timer <= 0.0 and status_label != null:
			status_label.text = ""
	var hero_mana: ManaComponent = _hero.get("mana") as ManaComponent if _hero != null else null
	if hero_mana != null and hero_mana.is_full() and mana_fill != null:
		var pulse: bool = int(Time.get_ticks_msec() / 120) % 2 == 0
		mana_fill.color = Color(1.0, 0.9, 0.25, 1.0) if pulse else Color(0.95, 0.72, 0.15, 1.0)


func _on_health_changed(current: int, maximum: int) -> void:
	if hp_fill != null and maximum > 0:
		hp_fill.size.x = roundf(BAR_WIDTH * clampf(float(current) / float(maximum), 0.0, 1.0))
	if hp_label != null:
		hp_label.text = "HP %d/%d" % [current, maximum]


func _on_mana_changed(current: float, maximum: float) -> void:
	if mana_fill != null and maximum > 0.0:
		var ratio: float = clampf(current / maximum, 0.0, 1.0)
		mana_fill.size.x = roundf(BAR_WIDTH * ratio)
		if current < maximum:
			mana_fill.color = Color(0.25, 0.78, 1.0, 1.0) if current >= 35.0 else Color(0.18, 0.45, 0.88, 1.0)
	if mana_label != null:
		mana_label.text = "MP %d%%" % roundi(current)


func _on_armor_level_changed(level: int, overcharge_remaining: float) -> void:
	if armor_label != null:
		armor_label.text = "LV.%d" % level
		match level:
			0:
				armor_label.modulate = Color(0.85, 0.85, 0.9, 1.0)
			1:
				armor_label.modulate = Color(0.75, 0.9, 1.0, 1.0)
			2:
				armor_label.modulate = Color(1.0, 0.82, 0.28, 1.0)
			3:
				armor_label.modulate = Color(1.0, 0.96, 0.45, 1.0)

	var oc_duration: float = float(_hero.get("overcharge_duration")) if (_hero != null and _hero.get("overcharge_duration") != null) else 0.0
	var is_overcharge: bool = level == 3 and oc_duration > 0.0
	if overcharge_bg != null:
		overcharge_bg.visible = is_overcharge
	if overcharge_label != null:
		overcharge_label.visible = is_overcharge
		if is_overcharge:
			overcharge_label.text = "OC %.1fs" % overcharge_remaining
	if overcharge_fill != null and is_overcharge:
		var ratio: float = clampf(overcharge_remaining / oc_duration, 0.0, 1.0)
		overcharge_fill.size.x = roundf(BAR_WIDTH * ratio)


func _on_pad_assignments_changed(connected_pads: Array[int]) -> void:
	if pads_label != null:
		pads_label.text = "Pads: %d" % connected_pads.size()


func _on_status_popup(text: String, color: Color) -> void:
	if status_label == null:
		return
	status_label.text = text
	status_label.modulate = color
	_popup_timer = 1.6
