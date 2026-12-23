class_name DiceOverlay
extends PanelContainer

var _title_lbl: Label
var _atk_row: HBoxContainer
var _def_row: HBoxContainer
var _summary_lbl: Label
var _hide_tween: Tween

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.06, 0.08, 0.13, 0.96), UITheme.BORDER_GOLD, 12, 2, 14))
	custom_minimum_size = Vector2(360, 0)

	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 14)
	_title_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	root.add_child(_title_lbl)

	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 18)
	root.add_child(grid)

	var atk_col := VBoxContainer.new()
	atk_col.add_theme_constant_override("separation", 4)
	grid.add_child(atk_col)
	var atk_h := Label.new()
	atk_h.text = "ATAQUE"
	atk_h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	atk_h.add_theme_font_size_override("font_size", 11)
	atk_h.add_theme_color_override("font_color", Color(1.0, 0.48, 0.48))
	atk_col.add_child(atk_h)
	_atk_row = HBoxContainer.new()
	_atk_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_atk_row.add_theme_constant_override("separation", 6)
	atk_col.add_child(_atk_row)

	var vs_lbl := Label.new()
	vs_lbl.text = "VS"
	vs_lbl.add_theme_font_size_override("font_size", 15)
	vs_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	grid.add_child(vs_lbl)

	var def_col := VBoxContainer.new()
	def_col.add_theme_constant_override("separation", 4)
	grid.add_child(def_col)
	var def_h := Label.new()
	def_h.text = "DEFESA"
	def_h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	def_h.add_theme_font_size_override("font_size", 11)
	def_h.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
	def_col.add_child(def_h)
	_def_row = HBoxContainer.new()
	_def_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_def_row.add_theme_constant_override("separation", 6)
	def_col.add_child(_def_row)

	_summary_lbl = Label.new()
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_lbl.add_theme_font_size_override("font_size", 13)
	root.add_child(_summary_lbl)

func show_battle(battle: Dictionary, from_name: String, to_name: String, hold_time: float = 1.15) -> void:
	if hold_time <= 0.02:
		return

	if _hide_tween and _hide_tween.is_valid():
		_hide_tween.kill()

	visible = true
	modulate.a = 1.0
	_title_lbl.text = "%s  ⚔  %s" % [from_name, to_name]

	for c in _atk_row.get_children():
		c.queue_free()
	for c in _def_row.get_children():
		c.queue_free()

	var atk_dice: Array = battle["attack_dice"]
	var def_dice: Array = battle["defense_dice"]
	var comps: Array = battle["comparisons"]

	for i in range(atk_dice.size()):
		var won := i < comps.size() and bool(comps[i]["attacker_won"])
		var lost := i < comps.size() and not bool(comps[i]["attacker_won"])
		_atk_row.add_child(_make_die_box(int(atk_dice[i]), Color(0.76, 0.16, 0.16), Color.WHITE, won, lost))

	for i in range(def_dice.size()):
		var won := i < comps.size() and not bool(comps[i]["attacker_won"])
		var lost := i < comps.size() and bool(comps[i]["attacker_won"])
		_def_row.add_child(_make_die_box(int(def_dice[i]), Color(0.86, 0.68, 0.14), Color(0.08, 0.08, 0.10), won, lost))

	var atk_l := int(battle["attacker_losses"])
	var def_l := int(battle["defender_losses"])
	if bool(battle["conquered"]):
		_summary_lbl.text = "CONQUISTADO! (Atacante -%d | Defensor -%d)" % [atk_l, def_l]
		_summary_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	else:
		_summary_lbl.text = "Atacante -%d  •  Defensor -%d" % [atk_l, def_l]
		_summary_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)

	scale = Vector2(0.92, 0.92)
	pivot_offset = size * 0.5
	_hide_tween = create_tween()
	_hide_tween.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hide_tween.tween_interval(hold_time)
	_hide_tween.tween_property(self, "modulate:a", 0.0, 0.22)
	_hide_tween.tween_callback(func(): visible = false)

func _make_die_box(val: int, bg: Color, fg: Color, won: bool, lost: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(40, 40)
	var border := Color(0.32, 0.94, 0.50) if won else (Color(0.35, 0.38, 0.44) if lost else Color(0.85, 0.85, 0.85))
	var bw := 3 if won else 1
	var fill := bg.darkened(0.32) if lost else bg
	p.add_theme_stylebox_override("panel", UITheme.panel_box(fill, border, 8, bw, 4))

	var lbl := Label.new()
	lbl.text = str(val)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", fg)
	p.add_child(lbl)
	return p
