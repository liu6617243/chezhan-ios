extends Control

# 扣分点详情页：展示选中记录的扣分点列表 + 训练过程入口


func _ready() -> void:
	var rec := Global.selected_record
	if rec.is_empty():
		# 没有选中记录，退回记录列表
		get_tree().change_scene_to_file("res://screne/records_page.tscn")
		return
	$TaskLabel.text = String(rec.get("task", ""))
	$ScoreLabel.text = "得分：" + str(int(rec.get("score", 0))) + " 分"
	_build_deductions(rec)


# 构建扣分点列表
func _build_deductions(rec: Dictionary) -> void:
	var box := $ScrollContainer/VBoxContainer
	for c in box.get_children():
		c.queue_free()
	var deductions: Array = rec.get("deductions", [])
	$EmptyLabel.visible = deductions.is_empty()
	for d in deductions:
		var dd: Dictionary = d
		var row := Panel.new()
		row.custom_minimum_size = Vector2(0, 64)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 允许滑动滚动内容区
		row.add_theme_stylebox_override("panel", _card_style())
		box.add_child(row)

		# 扣分点描述
		var text_l := Label.new()
		text_l.text = "· " + String(dd.get("text", ""))
		text_l.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		text_l.add_theme_font_size_override("font_size", 18)
		text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_l.position = Vector2(16, 8)
		text_l.size = Vector2(300, 48)
		row.add_child(text_l)

		# 扣分分值
		var pts := int(dd.get("points", 0))
		var pts_l := Label.new()
		pts_l.text = ("-" + str(pts) + " 分") if pts > 0 else ""
		pts_l.add_theme_color_override("font_color", Color(0.93, 0.45, 0.38, 1))
		pts_l.add_theme_font_size_override("font_size", 18)
		pts_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pts_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pts_l.position = Vector2(320, 8)
		pts_l.size = Vector2(96, 48)
		row.add_child(pts_l)


# 查看训练过程
func _on_process_click() -> void:
	get_tree().change_scene_to_file("res://screne/training_process.tscn")


# 返回记录列表
func _on_back_click() -> void:
	get_tree().change_scene_to_file("res://screne/records_page.tscn")


func _card_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.17, 0.27, 0.88)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_right = 12
	sb.corner_radius_bottom_left = 12
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(1, 1, 1, 0.08)
	return sb
