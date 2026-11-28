extends Control
## 左侧虚拟摇杆：触摸/鼠标拖动，value 为归一化方向（本作主要用 x 分量）
## 注意：中心点每次按当前 size 动态计算，不缓存 _ready 时的尺寸（锚点偏移在入树前设置时 size 可能还是 0）

var value: Vector2 = Vector2.ZERO
var _touch_id: int = -1
var _knob_off: Vector2 = Vector2.ZERO
const RADIUS := 105.0

func _ready() -> void:
	custom_minimum_size = Vector2(280, 280)
	mouse_filter = MOUSE_FILTER_STOP

func _center() -> Vector2:
	return size * 0.5

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _touch_id == -1:
			_touch_id = t.index
			_update_knob(t.position)
		elif not t.pressed and t.index == _touch_id:
			_release()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _touch_id:
			_update_knob(d.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _touch_id == -1:
				_touch_id = -2
				_update_knob(mb.position)
			elif not mb.pressed and _touch_id == -2:
				_release()
	elif event is InputEventMouseMotion:
		if _touch_id == -2:
			_update_knob((event as InputEventMouseMotion).position)

func _update_knob(p: Vector2) -> void:
	var off := p - _center()
	if off.length() > RADIUS:
		off = off.normalized() * RADIUS
	_knob_off = off
	value = off / RADIUS
	queue_redraw()

func _release() -> void:
	_touch_id = -1
	value = Vector2.ZERO
	_knob_off = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var c := _center()
	draw_circle(c, RADIUS, Color(0, 0, 0, 0.20))
	draw_circle(c, RADIUS, Color(1, 1, 1, 0.10))
	draw_arc(c, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.55), 3.0)
	var k := c + _knob_off
	draw_circle(k, 40, Color(1, 1, 1, 0.38))
	draw_arc(k, 40, 0, TAU, 32, Color(1, 1, 1, 0.65), 2.0)
