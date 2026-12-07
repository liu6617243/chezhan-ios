extends Control

# 信号
signal agreed
signal disagreed

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var content_label: Label = $Panel/Content
@onready var agree_button: Button = $Panel/AgreeButton
@onready var disagree_button: Button = $Panel/DisagreeButton

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	agree_button.pressed.connect(_on_agree_pressed)
	disagree_button.pressed.connect(_on_disagree_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示弹窗
func show_dialog(title: String = "", content: String = "") -> void:
	if title:
		title_label.text = title
	if content:
		content_label.text = content
	
	visible = true
	print("显示弹窗")

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏弹窗")

# 设置标题
func set_title(text: String) -> void:
	title_label.text = text

# 设置内容
func set_content(text: String) -> void:
	content_label.text = text

# 同意按钮点击
func _on_agree_pressed() -> void:
	print("用户点击：同意闭塞")
	hide_dialog()
	agreed.emit()

# 不同意按钮点击
func _on_disagree_pressed() -> void:
	print("用户点击：不同意闭塞")
	hide_dialog()
	disagreed.emit()
