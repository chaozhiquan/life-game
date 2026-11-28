extends CanvasLayer
## 时光蒙太奇：黑场卡片，一行一行把几年过完（点按可加速，自动推进）

signal finished

var _root: Control
var _lb: Label
var _lines: Array = []
var _idx: int = -1
var _t: float = 0.0
var _active: bool = false
var _done: bool = false
var _hold: float = 2.4

func _init() -> void:
	layer = 46
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.gui_input.connect(_on_tap)
	_root.add_child(bg)
	_lb = Label.new()
	_lb.add_theme_font_size_override("font_size", 34)
	_lb.add_theme_color_override("font_color", Color(1, 0.97, 0.92))
	_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lb.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lb.offset_left = 120
	_lb.offset_right = -120
	_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_lb)

func is_playing() -> bool:
	return _active and not _done

func play(lines: Array, hold: float = 2.4) -> void:
	_lines = lines
	_hold = hold
	_idx = -1
	_done = false
	_active = true
	_root.visible = true
	_next()

func _next() -> void:
	_idx += 1
	if _idx >= _lines.size():
		_finish()
		return
	_t = 0.0
	_lb.text = String(_lines[_idx])
	_lb.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_lb, "modulate:a", 1.0, 0.5)

func _process(delta: float) -> void:
	if not _active or _done:
		return
	_t += delta
	if _t >= _hold:
		_next()

func _on_tap(event: InputEvent) -> void:
	if not _active or _done:
		return
	var pressed := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		pressed = true
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed = true
	if pressed and _t > 0.5:
		_next()

func skip() -> void:
	_finish()

func _finish() -> void:
	if _done or not _active:
		return
	_done = true
	_active = false
	_root.visible = false
	emit_signal("finished")
