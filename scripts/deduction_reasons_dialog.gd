extends Control

# 信号
signal closed  # 关闭按钮点击

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var close_button: Button = $Panel/CloseButton

# 动态获取ScrollContainer和VBoxContainer
var scroll_container: ScrollContainer = null
var content_container: VBoxContainer = null

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 动态获取ScrollContainer和VBoxContainer
	if panel:
		scroll_container = panel.get_node_or_null("ScrollContainer")
		if scroll_container:
			content_container = scroll_container.get_node_or_null("VBoxContainer")
			print("扣分原因弹窗：成功获取ScrollContainer和VBoxContainer")
		else:
			print("扣分原因弹窗：错误 - 无法获取ScrollContainer")
	else:
		print("扣分原因弹窗：错误 - 无法获取Panel")
	
	# 连接按钮信号
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	if overlay:
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	print("扣分原因弹窗：_ready完成")

# 显示扣分原因弹窗
# reasons: 扣分原因列表
func show_dialog(reasons: Array[String]) -> void:
	print("扣分原因弹窗：show_dialog被调用，原因数量=" + str(reasons.size()))
	
	# 重新获取节点引用（确保节点存在）
	if not content_container:
		if panel:
			scroll_container = panel.get_node_or_null("ScrollContainer")
			if scroll_container:
				content_container = scroll_container.get_node_or_null("VBoxContainer")
	
	# 确保节点准备好
	if not content_container:
		print("扣分原因弹窗：错误 - content_container 未找到")
		return
	
	# 清空容器
	var children = content_container.get_children()
	for child in children:
		if child.is_inside_tree():
			child.queue_free()
	print("扣分原因弹窗：已清空容器")
	
	# 添加扣分原因
	if reasons.size() == 0:
		var label = Label.new()
		label.text = "无扣分记录"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
		label.add_theme_font_size_override("font_size", 24)
		content_container.add_child(label)
		print("扣分原因弹窗：已添加'无扣分记录'")
	else:
		for i in range(reasons.size()):
			var label = Label.new()
			label.text = str(i + 1) + ". " + reasons[i]
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2, 1))
			label.add_theme_font_size_override("font_size", 24)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size = Vector2(500, 40)
			content_container.add_child(label)
			print("扣分原因弹窗：添加项目 - " + str(i + 1) + ". " + reasons[i])
		print("扣分原因弹窗：已添加" + str(reasons.size()) + "条记录")
	
	visible = true
	print("扣分原因弹窗：已设置为可见，当前子节点数=" + str(content_container.get_child_count()))

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏扣分原因弹窗")

# 关闭按钮点击
func _on_close_pressed() -> void:
	print("用户点击：关闭扣分原因弹窗")
	hide_dialog()
	closed.emit()
