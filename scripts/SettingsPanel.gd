extends PanelContainer
## 设置面板：背景音乐 / 音效 / 震动 三个开关，真实生效并持久化

signal closed

var _cb_music: CheckBox
var _cb_sfx: CheckBox
var _cb_vib: CheckBox

func _init() -> void:
	custom_minimum_size = Vector2(430, 0)
	add_theme_stylebox_override("panel", UITheme.panel())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)
	var title := Label.new()
	title.text = "设置"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	_cb_music = _make_row(vb, "背景音乐")
	_cb_sfx = _make_row(vb, "音效")
	_cb_vib = _make_row(vb, "震动反馈")
	var btn := Button.new()
	btn.text = "完成"
	btn.add_theme_font_size_override("font_size", 24)
	btn.custom_minimum_size = Vector2(0, 52)
	UITheme.style_primary(btn)
	btn.pressed.connect(func() -> void:
		AM.sfx("click")
		hide()
		emit_signal("closed"))
	vb.add_child(btn)
	_cb_music.toggled.connect(func(on: bool) -> void:
		GS.settings["music"] = on
		GS.save_settings()
		AM.apply_music())
	_cb_sfx.toggled.connect(func(on: bool) -> void:
		GS.settings["sfx"] = on
		GS.save_settings()
		AM.sfx("click"))
	_cb_vib.toggled.connect(func(on: bool) -> void:
		GS.settings["vibrate"] = on
		GS.save_settings()
		AM.vibrate(40))
	refresh()

func _make_row(parent: VBoxContainer, text: String) -> CheckBox:
	var hb := HBoxContainer.new()
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", 24)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lb)
	var cb := CheckBox.new()
	cb.custom_minimum_size = Vector2(56, 44)
	hb.add_child(cb)
	parent.add_child(hb)
	return cb

func refresh() -> void:
	_cb_music.button_pressed = bool(GS.settings.get("music", true))
	_cb_sfx.button_pressed = bool(GS.settings.get("sfx", true))
	_cb_vib.button_pressed = bool(GS.settings.get("vibrate", true))
