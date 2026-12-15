class_name GreyboxHUD
extends CanvasLayer

## Minimal 480x270 arcade HUD showing P1 HP, Mana (35% tick / 100% Ultimate), Armor Lv.0-3, Overcharge, and Pads.

const BAR_WIDTH: float = 110.0

var _hero: GreyboxHero = null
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


func bind_hero(hero: GreyboxHero) -> void:
	_hero = hero
	if _hero == null:
		return
	if _hero.health != null:
		_hero.health.health_changed.connect(_on_health_changed)
		_on_health_changed(_hero.health.current_hp, _hero.health.max_hp)
	if _hero.mana != null:
		_hero.mana.mana_changed.connect(_on_mana_changed)
		_on_mana_changed(_hero.mana.current_mana, _hero.mana.max_mana)
	_hero.armor_level_changed.connect(_on_armor_level_changed)
	_hero.status_popup.connect(_on_status_popup)
	_on_armor_level_changed(_hero.armor_level, _hero.overcharge_timer)


func _process(delta: float) -> void:
	if _popup_timer > 0.0:
		_popup_timer = maxf(0.0, _popup_timer - delta)
		if _popup_timer <= 0.0 and status_label != null:
			status_label.text = ""
	if _hero != null and _hero.mana != null and _hero.mana.is_full() and mana_fill != null:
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

	var is_overcharge: bool = level == 3 and _hero != null and _hero.overcharge_duration > 0.0
	if overcharge_bg != null:
		overcharge_bg.visible = is_overcharge
	if overcharge_label != null:
		overcharge_label.visible = is_overcharge
		if is_overcharge:
			overcharge_label.text = "OC %.1fs" % overcharge_remaining
	if overcharge_fill != null and is_overcharge:
		var ratio: float = clampf(overcharge_remaining / _hero.overcharge_duration, 0.0, 1.0)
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
