extends Control

# 信号
signal closed  # 弹窗关闭

# 节点引用
@onready var overlay: ColorRect = $Overlay
@onready var panel: Panel = $Panel
@onready var title_label: Label = $Panel/TitleLabel
@onready var info_label: Label = $Panel/InfoLabel
@onready var confirm_button: Button = $Panel/ConfirmButton

# 当前显示的车次
var current_train_number: String = "102"

func _ready() -> void:
	# 初始隐藏
	visible = false
	
	# 连接按钮信号
	confirm_button.pressed.connect(_on_confirm_pressed)
	
	# 禁用遮罩的鼠标输入，防止点击关闭
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

# 显示弹窗，传入车次号
func show_dialog(train_number: String = "102") -> void:
	current_train_number = train_number
	_update_dialog_content()
	visible = true
	print("显示B站向C站报列车出发弹窗，车次：" + train_number)

# 更新弹窗内容
func _update_dialog_content() -> void:
	var title_text = "B站向C站报列车出发"
	var info_text = ""
	
	# 根据车次设置不同的记录号和时间
	if current_train_number == "101":
		info_text = "B站上行101次列车20点27分发"
	else:
		info_text = "B站上行102次列车20点24分发"
	
	if title_label:
		title_label.text = title_text
	if info_label:
		info_label.text = info_text
	if confirm_button:
		confirm_button.text = "复诵后，结束通话"

# 设置自定义内容
func show_dialog_with_details(train_number: String, record_number: String, departure_time: String) -> void:
	current_train_number = train_number
	var title_text = "B站向C站报列车出发"
	var info_text = "电话记录" + record_number + "号" + departure_time + "B站上行" + train_number + "次列车出发"
	
	if title_label:
		title_label.text = title_text
	if info_label:
		info_label.text = info_text
	if confirm_button:
		confirm_button.text = "复诵后，结束通话"
	
	visible = true
	print("显示B站向C站报列车出发弹窗，车次：" + train_number + "，记录号：" + record_number + "，时间：" + departure_time)

# 隐藏弹窗
func hide_dialog() -> void:
	visible = false
	print("隐藏B站向C站报列车出发弹窗")

# 确认按钮点击
func _on_confirm_pressed() -> void:
	print("用户点击：复诵后，结束通话")
	hide_dialog()
	closed.emit()
