extends Control

# 信号
signal call_station_a(station_name: String)
signal call_station_c(station_name: String)
signal closed

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/Title
@onready var call_a_button: Button = $Panel/CallAButton
@onready var call_c_button: Button = $Panel/CallCButton
@onready var close_button: Button = $Panel/CloseButton

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	call_a_button.pressed.connect(_on_call_a_pressed)
	call_c_button.pressed.connect(_on_call_c_pressed)
	close_button.pressed.connect(_on_close_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示弹窗
func show_dialog() -> void:
	visible = true
	print("显示电话拨打弹窗")

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏电话拨打弹窗")

# 拨打A站电话按钮点击
func _on_call_a_pressed() -> void:
	print("用户点击：拨打A站电话")
	hide_dialog()
	call_station_a.emit("A站")
	closed.emit()

# 拨打C站电话按钮点击
func _on_call_c_pressed() -> void:
	print("用户点击：拨打C站电话")
	hide_dialog()
	call_station_c.emit("C站")
	closed.emit()

# 关闭按钮点击
func _on_close_pressed() -> void:
	print("用户点击：关闭弹窗")
	hide_dialog()
	closed.emit()
