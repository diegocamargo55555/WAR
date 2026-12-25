class_name CombatLogPanel
extends PanelContainer

var _collapsed: bool = false
var _filter: String = "all" # "all" | "combat" | "conquest"
var _entries: Array[Dictionary] = []

var _title: Label
var _content_box: VBoxContainer
var _toggle_btn: Button
var _rich_text: RichTextLabel
var _filter_btns: Dictionary = {}

func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 10, 1, 10))
	custom_minimum_size = Vector2(252, 0)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# Cabeçalho
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	_title = Label.new()
	_title.text = "LOG DE COMBATE"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 14)
	_title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD)
	header.add_child(_title)

	_toggle_btn = Button.new()
	_toggle_btn.text = "»"
	_toggle_btn.tooltip_text = "Recolher / Expandir Log"
	UITheme.style_button(_toggle_btn)
	_toggle_btn.custom_minimum_size = Vector2(32, 26)
	_toggle_btn.pressed.connect(_on_toggle_collapsed)
	header.add_child(_toggle_btn)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 8)
	root.add_child(_content_box)

	# Filtros
	var filter_bar := HBoxContainer.new()
	filter_bar.add_theme_constant_override("separation", 4)
	_content_box.add_child(filter_bar)

	var defs := [
		["all", "Tudo"],
		["combat", "Combates"],
		["conquest", "Conquistas"],
	]
	for d in defs:
		var b := Button.new()
		b.text = d[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(_set_filter.bind(d[0]))
		filter_bar.add_child(b)
		_filter_btns[d[0]] = b
	_refresh_filter_styles()

	# Área de texto com rolagem automática
	var log_bg := PanelContainer.new()
	log_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_bg.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.04, 0.055, 0.085, 0.92), Color(0.18, 0.24, 0.34, 0.6), 8, 1, 8))
	_content_box.add_child(log_bg)

	_rich_text = RichTextLabel.new()
	_rich_text.bbcode_enabled = true
	_rich_text.scroll_following = true
	_rich_text.fit_content = false
	_rich_text.selection_enabled = true
	_rich_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rich_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rich_text.add_theme_font_size_override("normal_font_size", 12)
	_rich_text.add_theme_font_size_override("bold_font_size", 12)
	_rich_text.add_theme_color_override("default_color", UITheme.TEXT_PRIMARY)
	log_bg.add_child(_rich_text)

func set_entries(entries: Array[Dictionary]) -> void:
	_entries = entries.duplicate()
	_rebuild_text()

func append_entry(entry: Dictionary) -> void:
	_entries.append(entry)
	if _entries.size() > 350:
		_entries.pop_front()
	if _matches_filter(entry):
		_rich_text.append_text(str(entry["bbcode"]) + "\n")

func clear_log() -> void:
	_entries.clear()
	_rich_text.clear()

func _set_filter(f: String) -> void:
	_filter = f
	_refresh_filter_styles()
	_rebuild_text()

func _refresh_filter_styles() -> void:
	for k in _filter_btns.keys():
		var b: Button = _filter_btns[k]
		if k == _filter:
			UITheme.style_gold_button(b)
		else:
			UITheme.style_button(b, UITheme.BG_CARD, UITheme.BORDER_SUBTLE, UITheme.TEXT_MUTED, 6)

func _matches_filter(entry: Dictionary) -> bool:
	if _filter == "all":
		return true
	var cat := str(entry.get("category", "system"))
	if _filter == "combat":
		return cat == "combat" or cat == "conquest"
	return cat == _filter

func _rebuild_text() -> void:
	_rich_text.clear()
	var lines: PackedStringArray = []
	for e in _entries:
		if _matches_filter(e):
			lines.append(str(e["bbcode"]))
	_rich_text.append_text("\n".join(lines) + ("\n" if not lines.is_empty() else ""))

func _on_toggle_collapsed() -> void:
	_collapsed = not _collapsed
	_content_box.visible = not _collapsed
	_title.visible = not _collapsed
	_toggle_btn.text = "«" if _collapsed else "»"
	_toggle_btn.tooltip_text = "Expandir Log de Combate" if _collapsed else "Recolher Log de Combate"

	if _collapsed:
		add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 8, 1, 6))
		anchor_bottom = 0.0
		offset_bottom = offset_top + 40.0
		custom_minimum_size = Vector2(44, 0)
		offset_left = offset_right - 44.0
		reset_size()
	else:
		add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 10, 1, 10))
		anchor_bottom = 1.0
		offset_bottom = -14.0
		custom_minimum_size = Vector2(252, 0)
		offset_left = offset_right - 252.0
		reset_size()
