extends Control

# 训练记录查询页：
# - 展示全部训练记录（含满分），滚动列表：任务名/时间/得分/扣分点按钮
# - 单独点选删除：每行左侧常驻圆形选择圈，点一下即选中该条（自动唤出底部操作条），
#   可继续点多选，或直接“删除 (N)”二次确认后删除选中记录
# - 删除记录会同时删除其录像目录

var _delete_mode := false
var _selected: Dictionary = {}   # 记录 ts -> true
var _row_meta: Dictionary = {}   # 记录 ts -> {panel, circle, name, time, btn}


func _ready() -> void:
	# 丢弃未归档的训练录像（中途退出不留帧）
	Global.discard_unfinalized_video()
	# 内容区可拖动滚动；未拖动的抬手按命中测试当作点击
	$ScrollContainer.tap.connect(_on_list_tap)
	_refresh_list()


# 重新构建列表
func _refresh_list() -> void:
	var box := $ScrollContainer/VBoxContainer
	for c in box.get_children():
		c.queue_free()
	_row_meta.clear()
	var records := Global.get_records()
	var empty: bool = records.is_empty()
	$EmptyLabel.visible = empty
	$EmptyHintLabel.visible = empty
	$CountLabel.text = "共 " + str(records.size()) + " 条记录"
	for i in range(records.size()):
		_add_row(box, records[i])
	_apply_delete_mode()


# 添加一行记录
func _add_row(box: VBoxContainer, rec: Dictionary) -> void:
	var ts := int(rec.get("ts", 0))
	var row := Panel.new()
	row.custom_minimum_size = Vector2(0, 92)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 允许滑动滚动内容区
	row.add_theme_stylebox_override("panel", _card_style(false))
	box.add_child(row)
	row.set_meta("ts", ts)

	# 选中圈（仅删除模式显示）：点一下即单独选中该条记录
	var circle := Button.new()
	circle.name = "SelCircle"
	circle.focus_mode = Control.FOCUS_NONE
	circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	circle.position = Vector2(16, 30)
	circle.size = Vector2(32, 32)
	circle.add_theme_stylebox_override("normal", _circle_style(false))
	circle.add_theme_stylebox_override("hover", _circle_style(false, true))
	circle.add_theme_stylebox_override("pressed", _circle_style(true))
	circle.visible = false
	# 选中勾标记（选中时显示）
	var mark := Label.new()
	mark.name = "CheckMark"
	mark.text = "✓"
	mark.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	mark.add_theme_font_size_override("font_size", 20)
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.visible = false
	circle.add_child(mark)
	row.add_child(circle)

	# 任务名
	var name_l := Label.new()
	name_l.text = String(rec.get("task", "未知任务"))
	name_l.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	name_l.add_theme_font_size_override("font_size", 20)
	name_l.position = Vector2(16, 10)
	name_l.size = Vector2(264, 28)
	row.add_child(name_l)

	# 训练时间（有录像时标注）
	var time_l := Label.new()
	var has_video: bool = int(rec.get("frames", 0)) > 0
	time_l.text = String(rec.get("time_text", "")) + (" · 含录像" if has_video else "")
	time_l.add_theme_color_override("font_color", Color(0.6, 0.67, 0.76, 1))
	time_l.add_theme_font_size_override("font_size", 13)
	time_l.position = Vector2(16, 44)
	time_l.size = Vector2(264, 20)
	row.add_child(time_l)

	# 成绩（100 分绿色，非 100 红色）
	var score := int(rec.get("score", 0))
	var score_l := Label.new()
	score_l.text = "得分 " + str(score)
	score_l.add_theme_color_override("font_color", Color(0.35, 0.78, 0.5, 1) if score >= 100 else Color(0.93, 0.45, 0.38, 1))
	score_l.add_theme_font_size_override("font_size", 22)
	score_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_l.position = Vector2(288, 10)
	score_l.size = Vector2(128, 32)
	row.add_child(score_l)

	_row_meta[ts] = {"panel": row, "circle": circle, "check": mark, "name": name_l, "time": time_l}


# 列表区轻点（DragScroll 发出；拖动滚动不会触发）-> 命中测试到具体某一行
func _on_list_tap(view_pos: Vector2) -> void:
	var ts := _hit_test_row(view_pos)
	if ts >= 0:
		_on_row_clicked(ts)


# 把点击坐标换算成命中行的 ts，未命中返回 -1
# 注意：DragScroll 发出的是相对 ScrollContainer 的局部坐标
func _hit_test_row(local_pos: Vector2) -> int:
	var sc := $ScrollContainer as ScrollContainer
	var box := $ScrollContainer/VBoxContainer as VBoxContainer
	if sc == null or box == null:
		return -1
	if local_pos.x < 0.0 or local_pos.x > sc.size.x or local_pos.y < 0.0 or local_pos.y > sc.size.y:
		return -1
	var y := local_pos.y + sc.scroll_vertical
	for child in box.get_children():
		var c := child as Control
		if c and y >= c.position.y and y <= c.position.y + c.size.y:
			return int(c.get_meta("ts", -1))
	return -1


# 点整行（扩大后的点击范围）：
# - 选择/删除状态下：切换该条的选中状态
# - 普通状态：打开该次训练的扣分点详情
func _on_row_clicked(ts: int) -> void:
	if _delete_mode:
		_toggle_select(ts)
		return
	var rec := _find_record(ts)
	if rec.is_empty():
		return
	Global.selected_record = rec.duplicate()
	get_tree().change_scene_to_file("res://screne/deduction_detail.tscn")


# 点选中圈：单独点选该条记录（首次点选自动唤出底部操作条）
func _on_circle_click(ts: int) -> void:
	if not _delete_mode:
		_delete_mode = true
		_apply_delete_mode()
	_toggle_select(ts)


func _find_record(ts: int) -> Dictionary:
	for r in Global.training_records:
		var d: Dictionary = r
		if int(d.get("ts", 0)) == ts:
			return d
	return {}


# ==================== 删除模式 ====================

# 进入/退出删除模式
func _on_delete_mode_click() -> void:
	_delete_mode = not _delete_mode
	if not _delete_mode:
		_selected.clear()
	_apply_delete_mode()


# 应用删除模式的界面状态
func _apply_delete_mode() -> void:
	$ActionBar.visible = _delete_mode
	$DeleteEnterButton.text = "取消删除" if _delete_mode else "删除"
	# 删除模式下压缩列表区域，给底部操作条腾位置
	$ScrollContainer.offset_bottom = -170.0 if _delete_mode else -60.0
	for ts in _row_meta:
		var meta: Dictionary = _row_meta[ts]
		# 选中圈仅删除模式显示
		(meta["circle"] as Control).visible = _delete_mode
		# 有圆点时文字右移让位
		(meta["name"] as Label).position = Vector2(56 if _delete_mode else 16, 10)
		(meta["time"] as Label).position = Vector2(56 if _delete_mode else 16, 44)
		_update_row_selected(ts)
	_update_action_bar()


# 切换某条记录的选中状态
func _toggle_select(ts: int) -> void:
	if _selected.has(ts):
		_selected.erase(ts)
	else:
		_selected[ts] = true
	_update_row_selected(ts)
	_update_action_bar()


func _update_row_selected(ts: int) -> void:
	if not _row_meta.has(ts):
		return
	var meta: Dictionary = _row_meta[ts]
	var sel: bool = _selected.has(ts)
	(meta["panel"] as Panel).add_theme_stylebox_override("panel", _card_style(sel))
	var circle := meta["circle"] as Button
	circle.add_theme_stylebox_override("normal", _circle_style(sel))
	circle.add_theme_stylebox_override("hover", _circle_style(sel, true))
	circle.add_theme_stylebox_override("pressed", _circle_style(true))
	var mark := meta["check"] as Label
	if mark:
		mark.visible = sel


func _update_action_bar() -> void:
	var del := $ActionBar/DeleteButton as Button
	del.text = "删除 (" + str(_selected.size()) + ")"
	del.disabled = _selected.is_empty()


# 全选
func _on_select_all_click() -> void:
	for ts in _row_meta:
		_selected[ts] = true
	for ts in _row_meta:
		_update_row_selected(ts)
	_update_action_bar()


# 点击删除 -> 弹出二次确认
func _on_delete_selected_click() -> void:
	if _selected.is_empty():
		return
	$ConfirmDialog.visible = true
	$ConfirmDialog/DialogPanel/MessageLabel.text = "确认删除选中的 " + str(_selected.size()) + " 条训练记录？删除后不可恢复。"


# 确认删除
func _on_confirm_delete_click() -> void:
	for ts in _selected.keys():
		Global.delete_record(int(ts))
	_selected.clear()
	$ConfirmDialog.visible = false
	_delete_mode = false
	_refresh_list()
	print("记录页：已删除选中记录")


# 取消删除（退出删除模式）
func _on_cancel_delete_click() -> void:
	_selected.clear()
	_delete_mode = false
	_refresh_list()


# 取消二次确认
func _on_cancel_confirm_click() -> void:
	$ConfirmDialog.visible = false


# 返回首页
func _on_back_click() -> void:
	get_tree().change_scene_to_file("res://screne/Home.tscn")


# ==================== 样式 ====================

func _card_style(selected: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.22, 0.34, 0.92) if selected else Color(0.11, 0.17, 0.27, 0.88)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_right = 12
	sb.corner_radius_bottom_left = 12
	if selected:
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.35, 0.66, 0.9, 1)
	else:
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(1, 1, 1, 0.08)
	return sb


func _circle_style(selected: bool, hover := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if selected:
		sb.bg_color = Color(0.28, 0.53, 0.81, 1) if hover else Color(0.216, 0.443, 0.71, 1)
	else:
		sb.bg_color = Color(1, 1, 1, 0.12) if hover else Color(1, 1, 1, 0.06)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(1, 1, 1, 0.6) if hover else Color(1, 1, 1, 0.35)
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_right = 16
	sb.corner_radius_bottom_left = 16
	return sb


func _btn_style(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_right = 8
	sb.corner_radius_bottom_left = 8
	return sb
