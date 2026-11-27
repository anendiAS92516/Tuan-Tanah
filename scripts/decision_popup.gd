class_name DecisionPopup extends CanvasLayer

signal chosen(index: int)

var _label: Label
var _grid: GridContainer
var _time_label: Label
var _bar: ProgressBar
var _active := false      # sedang menunggu pilihan
var _counting := false    # hitung mundur berjalan
var _remaining := 0.0
var _default := 0

func _ready() -> void:
	layer = 10
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 14)
	v.add_child(_bar)
	_time_label = Label.new()
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_time_label)
	_grid = GridContainer.new()
	_grid.columns = 4
	v.add_child(_grid)
	hide()

func _process(delta: float) -> void:
	if not _active or not _counting:
		return
	_remaining -= delta
	_bar.value = maxf(_remaining, 0.0)
	_time_label.text = "Sisa waktu: %d detik" % ceili(maxf(_remaining, 0.0))
	if _remaining <= 0.0:
		_emit_choice(_default)

func _emit_choice(i: int) -> void:
	if not _active:
		return
	_active = false
	chosen.emit(i)

func ask(text: String, options: Array, timeout := 20.0, default_index := 0) -> int:
	_label.text = text
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.pressed.connect(func(): _emit_choice(i))
		_grid.add_child(b)
	_counting = timeout > 0.0
	_bar.visible = _counting
	_time_label.visible = _counting
	_remaining = timeout
	_bar.max_value = maxf(timeout, 1.0)
	_bar.value = timeout
	_default = default_index
	_active = true
	show()
	for c in get_children():
		if c is CanvasItem:
			c.modulate.a = 0.0
			create_tween().tween_property(c, "modulate:a", 1.0, 0.18)
	var result: int = await chosen
	hide()
	return result
