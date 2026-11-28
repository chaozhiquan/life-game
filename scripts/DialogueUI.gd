extends CanvasLayer
## 对话框：底部面板 + 打字机 + 选项；执行 DLG 数据，效果经 GS.apply_fx 落地

signal finished(ctx_id: String)
signal dlg_event(id: String)
signal fx_applied(summary: Array)

var _root: Control
var _name_lb: Label
var _text_lb: Label
var _hint_lb: Label
var _choice_box: VBoxContainer
var _steps: Array = []
var _idx: int = 0
var _ctx: String = ""
var _active: bool = false
var _typing: bool = false
var _shown: int = 0
var _full_text: String = ""
var _type_t: float = 0.0

func _init() -> void:
	layer = 30
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var catcher := ColorRect.new()
	catcher.color = Color(0, 0, 0, 0.25)
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(_on_catcher_input)
	_root.add_child(catcher)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 60
	panel.offset_right = -60
	panel.offset_top = -218
	panel.offset_bottom = -28
	panel.add_theme_stylebox_override("panel", UITheme.panel())
	_root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	_name_lb = Label.new()
	_name_lb.add_theme_font_size_override("font_size", 24)
	_name_lb.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	vb.add_child(_name_lb)
	_text_lb = Label.new()
	_text_lb.add_theme_font_size_override("font_size", 27)
	_text_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lb.custom_minimum_size = Vector2(0, 96)
	_text_lb.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	vb.add_child(_text_lb)
	_hint_lb = Label.new()
	_hint_lb.text = "点击继续 ▼"
	_hint_lb.add_theme_font_size_override("font_size", 18)
	_hint_lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_hint_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_hint_lb)
	_choice_box = VBoxContainer.new()
	_choice_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_choice_box.add_theme_constant_override("separation", 10)
	_root.add_child(_choice_box)

func is_active() -> bool:
	return _active

func run_dialogue(id: String) -> void:
	run_steps(DLG.get_dialogue(id), id)

func run_steps(steps: Array, ctx: String) -> void:
	_steps = steps.duplicate()
	_idx = 0
	_ctx = ctx
	_active = true
	_root.visible = true
	_next()

func _next() -> void:
	_clear_choices()
	if _idx >= _steps.size():
		_active = false
		_root.visible = false
		emit_signal("finished", _ctx)
		return
	var step: Dictionary = _steps[_idx]
	_idx += 1
	match String(step.get("k", "line")):
		"fx":
			var summary := GS.apply_fx(step.get("fx", {}))
			if not summary.is_empty():
				emit_signal("fx_applied", summary)
			_next()
		"event":
			emit_signal("dlg_event", String(step.get("id", "")))
			_next()
		"choice":
			_show_choices(step.get("opts", []))
		_:
			_show_line(String(step.get("who", "")), String(step.get("text", "")))

func _show_line(who: String, text: String) -> void:
	_name_lb.text = who
	_name_lb.visible = who != ""
	_full_text = text
	_shown = 0
	_type_t = 0.0
	_typing = true
	_text_lb.text = ""
	_hint_lb.visible = false

func _process(delta: float) -> void:
	if _active and _typing:
		_type_t += delta
		var target := int(_type_t * 42.0)
		if target > _shown:
			_shown = mini(target, _full_text.length())
			_text_lb.text = _full_text.substr(0, _shown)
			if _shown >= _full_text.length():
				_typing = false
				_hint_lb.visible = true

func _on_catcher_input(event: InputEvent) -> void:
	if not _active:
		return
	var pressed := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		pressed = true
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed = true
	if not pressed:
		return
	if not _choice_box.get_children().is_empty():
		return # 有选项时必须点选项
	if _typing:
		_shown = _full_text.length()
		_text_lb.text = _full_text
		_typing = false
		_hint_lb.visible = true
	else:
		AM.sfx("pop", -6.0)
		_next()

func _clear_choices() -> void:
	for c in _choice_box.get_children():
		c.queue_free()

func _show_choices(opts: Array) -> void:
	_name_lb.visible = false
	_text_lb.text = "（请选择）"
	_hint_lb.visible = false
	_typing = false
	for o in opts:
		var opt: Dictionary = o
		var b := Button.new()
		b.text = String(opt.get("text", ""))
		b.add_theme_font_size_override("font_size", 25)
		b.custom_minimum_size = Vector2(620, 58)
		UITheme.style_button(b, UITheme.ACCENT_DARK, 14)
		b.pressed.connect(_on_choice.bind(opt))
		_choice_box.add_child(b)
	_choice_box.reset_size()
	_choice_box.position = (Vector2(1152, 648) - _choice_box.size) * 0.5 - Vector2(0, 60)

func _on_choice(opt: Dictionary) -> void:
	AM.sfx("click")
	AM.vibrate(25)
	if opt.has("fx"):
		var summary := GS.apply_fx(opt["fx"])
		if not summary.is_empty():
			emit_signal("fx_applied", summary)
	if opt.has("flag"):
		GS.set_flag(String(opt["flag"]), opt.get("flag_value", true))
	# 把选项的后续台词插入到当前位置继续播放
	var lines: Array = opt.get("lines", [])
	for i in range(lines.size() - 1, -1, -1):
		_steps.insert(_idx, lines[i])
	if opt.has("event"):
		_steps.insert(_idx + lines.size(), {"k": "event", "id": String(opt["event"])})
	_next()
