extends Control

# 信号
signal notify_receive_train    # 通知站台接车
signal notify_dispatch_train   # 通知站台填写路票并发车
signal training_failed         # 训练失败，需要结束
signal closed                  # 弹窗关闭

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var receive_train_button: Button = $Panel/ReceiveTrainButton
@onready var dispatch_train_button: Button = $Panel/DispatchTrainButton
@onready var close_button: Button = $Panel/CloseButton

# 是否允许点击"通知站台填写路票并发车"按钮
var can_dispatch_train: bool = false

# 是否允许点击"通知站台接车"按钮（A站通知列车出发后才有效）
var can_receive_train: bool = false

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	receive_train_button.pressed.connect(_on_receive_train_pressed)
	dispatch_train_button.pressed.connect(_on_dispatch_train_pressed)
	close_button.pressed.connect(_on_close_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示弹窗
# c_station_agreed: C站是否已同意闭塞
# a_station_notified: A站是否已通知列车出发
func show_dialog(title: String = "800M - 选择操作", c_station_agreed: bool = false, a_station_notified: bool = false) -> void:
	if title:
		title_label.text = title
	can_dispatch_train = c_station_agreed
	can_receive_train = a_station_notified
	
	# 按钮不禁用，但点击后会检查条件
	receive_train_button.disabled = false
	dispatch_train_button.disabled = false
	
	visible = true
	print("显示800M弹窗，C站同意闭塞：" + str(c_station_agreed) + "，A站已通知出发：" + str(a_station_notified))

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏800M弹窗")

# 通知站台接车按钮点击
func _on_receive_train_pressed() -> void:
	print("用户点击：通知站台接车")
	# 检查A站是否已通知列车出发
	if not can_receive_train:
		print("A站未通知列车出发，点击无效，扣5分")
		Global.deduct_score(5, "A站未发车，无效点击'通知站台接车'按钮，扣5分")
		hide_dialog()
		return
	hide_dialog()
	notify_receive_train.emit()

# 通知站台填写路票并发车按钮点击
func _on_dispatch_train_pressed() -> void:
	print("用户点击：通知站台填写路票并发车")
	if can_dispatch_train:
		print("C站已同意闭塞，执行通知")
		hide_dialog()
		notify_dispatch_train.emit()
	else:
		print("C站未同意闭塞，训练失败")
		# 记录扣分原因
		Global.add_deduction_reason("必须先获得C站同意才能发车")
		hide_dialog()
		training_failed.emit()

# 关闭按钮点击
func _on_close_pressed() -> void:
	print("用户点击：关闭800M弹窗")
	hide_dialog()
	closed.emit()
