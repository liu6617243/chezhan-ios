extends Control

# 信号
signal closed  # 弹窗关闭

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/TitleLabel
@onready var info_label: Label = $Panel/InfoLabel
@onready var confirm_button: Button = $Panel/ConfirmButton
@onready var close_button: Button = $Panel/CloseButton

# 当前显示的车次
var current_train_number: String = "101"

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	confirm_button.pressed.connect(_on_confirm_pressed)
	close_button.pressed.connect(_on_close_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示弹窗，传入车次号
func show_dialog(train_number: String = "101") -> void:
	current_train_number = train_number
	_update_dialog_content()
	visible = true
	print("显示列车到达报告弹窗，车次：" + train_number)

# 更新弹窗内容
func _update_dialog_content() -> void:
	var title_text = "列车到达报告"
	var info_text = "A站上行" + current_train_number + "次列车20点26分到"
	
	if title_label:
		title_label.text = title_text
	if info_label:
		info_label.text = info_text
	if confirm_button:
		confirm_button.text = "复诵后，挂断电话"

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏列车到达报告弹窗")

# 确认按钮点击
func _on_confirm_pressed() -> void:
	print("用户点击：复诵后，挂断电话")
	hide_dialog()
	closed.emit()

# 关闭按钮点击
func _on_close_pressed() -> void:
	print("用户点击：关闭列车到达报告弹窗")
	hide_dialog()
	closed.emit()
