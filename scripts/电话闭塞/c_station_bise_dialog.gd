extends Control

# 信号
signal closed  # 弹窗关闭
signal agreed  # 同意闭塞

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/TitleLabel
@onready var info_label: Label = $Panel/InfoLabel
@onready var confirm_button: Button = $Panel/ConfirmButton
@onready var close_button: Button = $Panel/CloseButton

# 当前显示的车次
var current_train_number: String = "101"
# 当前步骤：0=初始请求，1=同意闭塞
var current_step: int = 0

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
	current_step = 0  # 重置为初始步骤
	_update_dialog_content()
	visible = true
	print("显示向C站请求闭塞弹窗，车次：" + train_number)

# 更新弹窗内容
func _update_dialog_content() -> void:
	if current_step == 0:
		# 初始步骤：请求闭塞
		var title_text = "向C站请求闭塞"
		var info_text = "B站上行" + current_train_number + "次列车请求闭塞"
		
		if title_label:
			title_label.text = title_text
		if info_label:
			info_label.text = info_text
		if confirm_button:
			confirm_button.text = "复诵"
	elif current_step == 1:
		# 第二步：同意闭塞（101列车20点27分，102列车时间根据逻辑设定）
		var title_text = "向C站请求闭塞"
		var agree_time = "20点27分"
		var info_text = "电话记录10300号" + agree_time + "同意B站上行" + current_train_number + "次闭塞"
		
		if title_label:
			title_label.text = title_text
		if info_label:
			info_label.text = info_text
		if confirm_button:
			confirm_button.text = "挂断电话"

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏向C站请求闭塞弹窗")

# 确认按钮点击
func _on_confirm_pressed() -> void:
	if current_step == 0:
		# 第一步：点击复诵，进入第二步
		print("用户点击：复诵，进入同意闭塞步骤")
		current_step = 1
		_update_dialog_content()
	elif current_step == 1:
		# 第二步：点击挂断电话，关闭弹窗
		print("用户点击：挂断电话，C站同意闭塞")
		hide_dialog()
		agreed.emit()  # 发送同意闭塞信号
		closed.emit()

# 关闭按钮点击
func _on_close_pressed() -> void:
	print("用户点击：关闭向C站请求闭塞弹窗")
	hide_dialog()
	closed.emit()
