extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# 强制设为竖屏 (Portrait)
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	# 丢弃未归档的训练录像（中途退出不留帧）
	Global.discard_unfinalized_video()


# 返回首页按钮点击后执行的功能
func _on_back_home_click():
	get_tree().change_scene_to_file("res://screne/Home.tscn")


# 电话闭塞按钮点击后执行的功能
func _on_dianhuabise_click():
	get_tree().change_scene_to_file("res://screne/电话闭塞/roadMap.tscn")

# 站台门故障处置按钮点击后执行的功能
func _on_zhantaimenguzhang_click():
	get_tree().change_scene_to_file("res://screne/站台门故障处置/platform_door.tscn")

# 站台门综合操作按钮点击后执行的功能
func _on_zhantaimengzonghe_click():
	Global.scene_source = "zhantaimenzonghe"
	get_tree().change_scene_to_file("res://screne/站台门综合操作/comprehensive_platform_door.tscn")

# 站台门PSL模块按钮点击后执行的功能
func _on_psl_module_click():
	Global.scene_source = "psl_module"
	get_tree().change_scene_to_file("res://screne/站台门PSL模块/psl_module.tscn")

# IBP盘站台门模块按钮点击后执行的功能
func _on_ibp_module_click():
	Global.scene_source = "ibp_module"
	get_tree().change_scene_to_file("res://screne/IBP盘站台门模块/ibp_module.tscn")

# 防火卷帘门按钮点击后执行的功能
func _on_fire_shutter_door_click():
	Global.scene_source = "fire_shutter_door"
	get_tree().change_scene_to_file("res://screne/防火卷帘门/fire_shutter_door.tscn")

# IBP盘消防泵、门禁、闸机、紧停模块按钮点击后执行的功能
func _on_ibp_pump_access_gate_estop_click():
	Global.scene_source = "ibp_pump_access_gate_estop"
	get_tree().change_scene_to_file("res://screne/IPB盘消防泵、门禁、闸机、紧停模块/ibp_pump_access_gate_estop.tscn")

# 2号线消防泵操作按钮点击后执行的功能
func _on_line2_fire_pump_click():
	Global.scene_source = "line2_fire_pump"
	get_tree().change_scene_to_file("res://screne/2号线消防泵操作/line2_fire_pump.tscn")

# IBP盘环控模块按钮点击后执行的功能
func _on_ibp_hvac_click():
	Global.scene_source = "ibp_hvac"
	get_tree().change_scene_to_file("res://screne/IBP盘环控模块/ibp_hvac.tscn")
