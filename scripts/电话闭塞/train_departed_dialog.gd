extends Control

# 信号
signal closed  # 弹窗关闭

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/TitleLabel
@onready var info_label: Label = $Panel/InfoLabel
@onready var confirm_button: Button = $Panel/ConfirmButton

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	confirm_button.pressed.connect(_on_confirm_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示弹窗
func show_dialog() -> void:
	visible = true
	print("显示列车已启动弹窗")

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏列车已启动弹窗")

# 确认按钮点击
func _on_confirm_pressed() -> void:
	print("用户点击：确认")
	hide_dialog()
	closed.emit()
