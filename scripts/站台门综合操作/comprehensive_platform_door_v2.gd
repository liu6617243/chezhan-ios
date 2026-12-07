class_name PlatformDoorComprehensive
extends Control

@onready var asd_left: TextureRect = $FIX/ASD
@onready var asd_right: TextureRect = $FIX/ASD2
@onready var lcb_key: TextureRect = $LCB_pan/LCB_KEY
@onready var yellow_light: Panel = $FIX/YellowLight
@onready var t_key: TextureRect = $T_KEY_Module/T_KEY
@onready var t_key_module: Panel = $T_KEY_Module
@onready var end_training_button: Button = $EndTrainingButton

# 可选节点（使用get_node_or_null安全获取）
var ibp_psd_zoom: TextureRect = null
var psl_zoom: TextureRect = null
var ibp_key: TextureRect = null
var lcb_key_1: TextureRect = null
var lcb_key_2: TextureRect = null
var indicator_light_1: Panel = null
var indicator_light_2: Panel = null
var indicator_light_3: Panel = null
var indicator_light_4: Panel = null
var indicator_light_5: Panel = null
var indicator_light_6: Panel = null
var indicator_light_7: Panel = null
var indicator_light_8: Panel = null
var ibp_light_1: Panel = null
var ibp_light_2: Panel = null
var ibp_light_3: Panel = null
var ibp_light_4: Panel = null

var is_door_open: bool = false
var door_slide_distance: float = 120.0
var slide_duration: float = 1.0
var blink_tween: Tween = null
var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO

# ASD 关闭状态的固定位置（用于绝对位置计算）
var asd_left_closed_x: float = 0.0
var asd_right_closed_x: float = 0.0

# 操作步骤枚举（用于评分）
enum OperationStep {
    NONE = 0,
    STEP_1_INDICATOR_4 = 1,    # PSL（PSL上的IndicatorLight_4）
    STEP_2_OPEN_DOOR = 2,      # IBP（IBP上的OpenDoor）
    STEP_3_LCB_KEY = 3,        # LCB（LCB_pan上的LCB_KEY）
    STEP_4_T_KEY = 4,          # 三角钥匙（T_KEY_Module上的T_KEY）
    STEP_1_INDICATOR_7 = 1,    # PSL（关闭流程，IndicatorLight_7）
    STEP_2_LCB_KEY_CLOSE = 2   # LCB（关闭流程）
}

# 当前操作等级（0=未开始，1=第一级，2=第二级，3=第三级，4=第四级）
var current_operation_level: int = 0

# 训练状态
var door_state_changed: bool = false  # ASD状态是否已改变
var score_shown: bool = false         # 评分是否已显示
var operation_log: Array[int] = []    # 操作记录（用于评分）
var target_door_state: bool = false   # 目标状态（要改变的初始状态的反状态）

# LCB_KEY_1状态（PSL上的第一个钥匙）
enum LCBKey1State {
    PROHIBIT,   # 禁止位 (135°)
    ALLOW       # 允许位 (175°)
}
var lcb_key_1_current_state: int = LCBKey1State.PROHIBIT
var lcb_key_1_prohibit_rotation: float = 135.0 * PI / 180.0
var lcb_key_1_allow_rotation: float = 175.0 * PI / 180.0

# LCB_KEY_2状态（PSL上的第二个钥匙）
enum LCBKey2State {
    PROHIBIT,      # 禁止位 (130°)
    INTERLOCK_OFF  # 互锁解除位 (170°)
}
var lcb_key_2_current_state: int = LCBKey2State.PROHIBIT
var lcb_key_2_prohibit_rotation: float = 130.0 * PI / 180.0
var lcb_key_2_interlock_rotation: float = 170.0 * PI / 180.0

# IBP_KEY状态
enum IBPKeyState {
    PROHIBIT,   # 禁止位 (135°)
    ALLOW       # 允许位 (45°)
}
var ibp_key_current_state: int = IBPKeyState.PROHIBIT
var ibp_key_prohibit_rotation: float = 135.0 * PI / 180.0
var ibp_key_allow_rotation: float = 45.0 * PI / 180.0

# LCB_KEY状态（LCB_pan上的钥匙）
enum LCBState {
    AUTO,         # 自动位
    ISOLATION,    # 隔离位
    MANUAL_CLOSE, # 手动关位
    MANUAL_OPEN   # 手动开位
}
var lcb_current_state: int = LCBState.AUTO
var lcb_rotation_step: float = 50.0 * PI / 180.0
var lcb_base_rotation: float = -2.6179938
var lcb_clockwise: bool = true  # true=顺时针(自动→隔离→手动关→手动开)，false=逆时针(手动开→手动关→隔离→自动)

# 定时器
var score_timer: Timer = null

# 当前评分结果（用于扣分原因显示）
var current_score_result: ScoreResult = null
var score_dialog_node: Control = null

func _ready() -> void:
    print("【诊断】comprehensive_platform_door.gd 脚本开始执行")
    Global.start_event_log()
    # 开始训练录像（帧捕获）
    Global.start_video_capture()
    
    # 安全获取可选节点
    _init_optional_nodes()
    
    DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
    _init_indicator_lights()
    _init_training_task()
    
    # 记录 ASD 关闭状态的固定位置（用于绝对位置计算）
    if asd_left and asd_right:
        asd_left_closed_x = asd_left.position.x
        asd_right_closed_x = asd_right.position.x
        print("ASD关闭位置已记录：左门=" + str(asd_left_closed_x) + "，右门=" + str(asd_right_closed_x))
    
    # 设置T_KEY鼠标事件
    if t_key:
        t_key.gui_input.connect(_on_t_key_gui_input)
    
    # 创建评分定时器
    score_timer = Timer.new()
    score_timer.name = "ScoreTimer"
    score_timer.wait_time = 5.0
    score_timer.one_shot = true
    score_timer.timeout.connect(_on_score_timer_timeout)
    add_child(score_timer)
    
    print("站台门综合操作场景加载完成")
    print("【诊断】comprehensive_platform_door.gd 脚本执行完毕")

# 初始化训练任务
func _init_training_task() -> void:
    # 随机初始状态（50%概率打开或关闭）
    var random_state = randf() < 0.5
    is_door_open = random_state
    target_door_state = !random_state  # 目标状态是初始状态的反状态
    door_state_changed = false
    score_shown = false
    current_operation_level = 0
    operation_log.clear()
    
    # 重置所有操作状态
    lcb_current_state = LCBState.AUTO
    if lcb_key:
        lcb_key.rotation = lcb_base_rotation
    
    print("==================================================")
    print("【训练任务初始化】")
    print("初始状态：ASD " + ("打开" if is_door_open else "关闭"))
    print("目标状态：ASD " + ("关闭" if is_door_open else "打开"))
    print("==================================================")
    
    # 根据初始状态设置ASD位置和指示灯
    if is_door_open:
        # 初始为开门状态
        if asd_left and asd_right:
            asd_left.position.x = asd_left.position.x - door_slide_distance
            asd_right.position.x = asd_right.position.x + door_slide_distance
        # 开门状态：IndicatorLight_1不亮
        if indicator_light_1:
            indicator_light_1.modulate = Color(0.3, 0.3, 0.3, 1)
    else:
        # 初始为关门状态
        # 关门状态：IndicatorLight_1高亮
        if indicator_light_1:
            indicator_light_1.modulate = Color(1, 1, 1, 1)

# 初始化可选节点（安全获取）
func _init_optional_nodes() -> void:
    ibp_psd_zoom = get_node_or_null("IBP_PSD_Zoom")
    psl_zoom = get_node_or_null("PSL_Zoom")
    if ibp_psd_zoom:
        ibp_key = ibp_psd_zoom.get_node_or_null("IBP_KEY")
        ibp_light_1 = ibp_psd_zoom.get_node_or_null("IBP_Light_1")
        ibp_light_2 = ibp_psd_zoom.get_node_or_null("IBP_Light_2")
        ibp_light_3 = ibp_psd_zoom.get_node_or_null("IBP_Light_3")
        ibp_light_4 = ibp_psd_zoom.get_node_or_null("IBP_Light_4")
    if psl_zoom:
        lcb_key_1 = psl_zoom.get_node_or_null("LCB_KEY_1")
        lcb_key_2 = psl_zoom.get_node_or_null("LCB_KEY_2")
        indicator_light_1 = psl_zoom.get_node_or_null("IndicatorLight_1")
        indicator_light_2 = psl_zoom.get_node_or_null("IndicatorLight_2")
        indicator_light_3 = psl_zoom.get_node_or_null("IndicatorLight_3")
        indicator_light_4 = psl_zoom.get_node_or_null("IndicatorLight_4")
        indicator_light_5 = psl_zoom.get_node_or_null("IndicatorLight_5")
        indicator_light_6 = psl_zoom.get_node_or_null("IndicatorLight_6")
        indicator_light_7 = psl_zoom.get_node_or_null("IndicatorLight_7")
        indicator_light_8 = psl_zoom.get_node_or_null("IndicatorLight_8")

# 初始化指示灯状态
func _init_indicator_lights() -> void:
    if indicator_light_2:
        indicator_light_2.modulate = Color(0.3, 0.3, 0.3, 1)
    if indicator_light_4:
        indicator_light_4.modulate = Color(0.3, 0.3, 0.3, 1)
    if indicator_light_3:
        indicator_light_3.modulate = Color(0.3, 0.3, 0.3, 1)
    if indicator_light_5:
        indicator_light_5.modulate = Color(0.3, 0.3, 0.3, 1)
    # IndicatorLight_8：始终不亮（透明但可点击）
    if indicator_light_8:
        indicator_light_8.modulate = Color(1, 1, 1, 0)
    if indicator_light_7:
        indicator_light_7.modulate = Color(0.3, 0.3, 0.3, 1)
    if indicator_light_6:
        indicator_light_6.modulate = Color(1, 1, 1, 1)
    if ibp_light_1:
        ibp_light_1.modulate = Color(0.3, 0.3, 0.3, 1)
    if ibp_light_2:
        ibp_light_2.modulate = Color(0.3, 0.3, 0.3, 1)
    if ibp_light_3:
        ibp_light_3.modulate = Color(0.3, 0.3, 0.3, 1)
    if ibp_light_4:
        ibp_light_4.modulate = Color(1, 1, 1, 1)

# ============================================================
# 开门操作（初始状态为关闭时使用）
# 逐级：PSL（IndicatorLight_4）→ IBP（OpenDoor）→ LCB → 三角钥匙
# ============================================================

# PSL按钮按下（第一级 - 开门）
func _on_indicator_light_4_button_down() -> void:
    print("IndicatorLight_4被按住")
    Global.log_event("操作PSL（开门）")
    
    if lcb_key_1_current_state != LCBKey1State.ALLOW:
        print("IndicatorLight_4无法点击：LCB_KEY_1不在允许位")
        return
    
    # 记录操作等级
    if current_operation_level < 1:
        current_operation_level = 1
    operation_log.append(1)
    
    if indicator_light_4:
        indicator_light_4.modulate = Color(1, 1, 1, 1)
    
    # 随机判断是否成功打开（50%概率），如果已打开则不再滑动
    if not is_door_open:
        if randf() < 0.5:
            _open_doors()
            print("IndicatorLight_4操作：成功打开ASD！")
        else:
            print("IndicatorLight_4操作：未能打开ASD（随机失败）")
    else:
        print("IndicatorLight_4操作：ASD已处于打开状态，门不再滑动")

func _on_indicator_light_4_button_up() -> void:
    print("IndicatorLight_4被松开")
    if indicator_light_4:
        indicator_light_4.modulate = Color(0.3, 0.3, 0.3, 1)

# IBP按钮点击（第二级 - 开门）
func _on_open_door_button_pressed() -> void:
    print("OpenDoorButton被点击")
    Global.log_event("操作IBP开门")
    
    if ibp_key_current_state != IBPKeyState.ALLOW:
        print("OpenDoorButton无法点击：IBP_KEY未处于允许位")
        return
    
    # 记录操作等级
    if current_operation_level < 2:
        current_operation_level = 2
    operation_log.append(2)
    
    # 随机判断是否成功打开（50%概率），如果已打开则不再滑动
    if not is_door_open:
        if randf() < 0.5:
            _open_doors()
            print("OpenDoorButton操作：成功打开ASD！")
        else:
            print("OpenDoorButton操作：未能打开ASD（随机失败）")
    else:
        print("OpenDoorButton操作：ASD已处于打开状态，门不再滑动")

# LCB按钮点击（逐级旋转 - 每次只转一个档位，可循环）
func _on_lcb_key_pressed() -> void:
    print("LCB_KEY_Button被点击")
    
    # 根据当前状态和方向决定下一步操作
    # 顺时针：自动位 → 隔离位 → 手动关位 → 手动开位
    # 逆时针：手动开位 → 手动关位 → 隔离位 → 自动位
    if lcb_clockwise:
        # 顺时针方向
        match lcb_current_state:
            LCBState.AUTO:
                _rotate_lcb_key_to_isolation()
            LCBState.ISOLATION:
                _rotate_lcb_key_to_manual_close()
            LCBState.MANUAL_CLOSE:
                _rotate_lcb_key_to_manual_open()
            LCBState.MANUAL_OPEN:
                # 到达最大位置，改为逆时针
                lcb_clockwise = false
                print("到达手动开位，改为逆时针转动")
                _rotate_lcb_key_to_manual_close()
    else:
        # 逆时针方向
        match lcb_current_state:
            LCBState.MANUAL_OPEN:
                _rotate_lcb_key_to_manual_close()
            LCBState.MANUAL_CLOSE:
                _rotate_lcb_key_back_to_isolation()
            LCBState.ISOLATION:
                _rotate_lcb_key_to_auto()
            LCBState.AUTO:
                # 到达最小位置，改为顺时针
                lcb_clockwise = true
                print("到达自动位，改为顺时针转动")
                _rotate_lcb_key_to_isolation()

# 自动位 → 隔离位（第一步）
func _rotate_lcb_key_to_isolation() -> void:
    print("LCB_KEY：自动位 → 隔离位")
    Global.log_event("操作LCB_KEY：自动位 → 隔离位")
    lcb_current_state = LCBState.ISOLATION
    var tween = create_tween()
    tween.tween_property(lcb_key, "rotation", lcb_base_rotation + 1 * lcb_rotation_step, 0.3)
    tween.finished.connect(func():
        print("LCB_KEY已到达隔离位")
    )

# 隔离位 → 手动关位（第二步）
func _rotate_lcb_key_to_manual_close() -> void:
    print("LCB_KEY：隔离位 → 手动关位")
    Global.log_event("操作LCB_KEY：隔离位 → 手动关位")
    
    # 记录操作等级（关闭流程的第二级）
    if current_operation_level < 2:
        current_operation_level = 2
    operation_log.append(2)
    
    lcb_current_state = LCBState.MANUAL_CLOSE
    var tween = create_tween()
    tween.tween_property(lcb_key, "rotation", lcb_base_rotation + 2 * lcb_rotation_step, 0.3)
    tween.finished.connect(func():
        print("LCB_KEY已到达手动关位")
        # 当前是关门操作，尝试关闭ASD（如果已关闭则不再滑动）
        if is_door_open:
            if randf() < 0.5:
                _close_doors()
                print("LCB_KEY操作：成功关闭ASD！")
            else:
                print("LCB_KEY操作：未能关闭ASD（随机失败）")
        else:
            print("LCB_KEY操作：ASD已处于关闭状态，门不再滑动")
    )

# 手动关位 → 手动开位（第三步 - 开门）
func _rotate_lcb_key_to_manual_open() -> void:
    print("LCB_KEY：手动关位 → 手动开位")
    Global.log_event("操作LCB_KEY：手动关位 → 手动开位")
    
    # 记录操作等级（开门流程的第三级）
    if current_operation_level < 3:
        current_operation_level = 3
    operation_log.append(3)
    
    lcb_current_state = LCBState.MANUAL_OPEN
    var tween = create_tween()
    tween.tween_property(lcb_key, "rotation", lcb_base_rotation + 3 * lcb_rotation_step, 0.3)
    tween.finished.connect(func():
        print("LCB_KEY已到达手动开位")
        # 当前是开门操作，尝试打开ASD（如果已打开则不再滑动）
        if not is_door_open:
            if randf() < 0.5:
                _open_doors()
                print("LCB_KEY操作：成功打开ASD！")
            else:
                print("LCB_KEY操作：未能打开ASD（随机失败）")
        else:
            print("LCB_KEY操作：ASD已处于打开状态，门不再滑动")
    )

# 手动关位 → 隔离位（逆时针第二步）
func _rotate_lcb_key_back_to_isolation() -> void:
    print("LCB_KEY：手动关位 → 隔离位")
    Global.log_event("操作LCB_KEY：手动关位 → 隔离位")
    lcb_current_state = LCBState.ISOLATION
    var tween = create_tween()
    tween.tween_property(lcb_key, "rotation", lcb_base_rotation + 1 * lcb_rotation_step, 0.3)
    tween.finished.connect(func():
        print("LCB_KEY已到达隔离位")
    )


# 隔离位 → 自动位（逆时针第三步）
func _rotate_lcb_key_to_auto() -> void:
    print("LCB_KEY：隔离位 → 自动位")
    Global.log_event("操作LCB_KEY：隔离位 → 自动位")
    lcb_current_state = LCBState.AUTO
    var tween = create_tween()
    tween.tween_property(lcb_key, "rotation", lcb_base_rotation + 0 * lcb_rotation_step, 0.3)
    tween.finished.connect(func():
        print("LCB_KEY已到达自动位")
    )


# 手动开位 → 手动关位（逆时针第一步 / 关门操作）
func _rotate_lcb_key_from_manual_open_to_close() -> void:
    print("LCB_KEY：手动开位 → 手动关位")
    Global.log_event("操作LCB_KEY：手动开位 → 手动关位")
    
    # 记录操作等级（关闭流程的第二级）
    if current_operation_level < 2:
        current_operation_level = 2
    operation_log.append(2)
    
    lcb_current_state = LCBState.MANUAL_CLOSE
    var tween = create_tween()
    tween.tween_property(lcb_key, "rotation", lcb_base_rotation + 2 * lcb_rotation_step, 0.3)
    tween.finished.connect(func():
        print("LCB_KEY已到达手动关位")
        # 当前是关门操作，尝试关闭ASD（如果已关闭则不再滑动）
        if is_door_open:
            if randf() < 0.5:
                _close_doors()
                print("LCB_KEY操作：成功关闭ASD！")
            else:
                print("LCB_KEY操作：未能关闭ASD（随机失败）")
        else:
            print("LCB_KEY操作：ASD已处于关闭状态，门不再滑动")
    )

# ============================================================
# 关门操作（初始状态为打开时使用）
# 逐级：PSL（IndicatorLight_7）→ LCB → 三角钥匙
# ============================================================

# PSL按钮按下（第一级 - 关门）
func _on_indicator_light_7_button_down() -> void:
    print("IndicatorLight_7被按住")
    Global.log_event("操作PSL（关门）")
    if lcb_key_1_current_state != LCBKey1State.ALLOW:
        print("IndicatorLight_7无法点击：LCB_KEY_1不在允许位")
        return
    
    # 记录操作等级
    if current_operation_level < 1:
        current_operation_level = 1
    operation_log.append(1)
    
    if indicator_light_7:
        indicator_light_7.modulate = Color(1, 1, 1, 1)
    
    # 随机判断是否成功关闭（50%概率），如果已关闭则不再滑动
    if is_door_open:
        if randf() < 0.5:
            _close_doors()
            print("IndicatorLight_7操作：成功关闭ASD！")
        else:
            print("IndicatorLight_7操作：未能关闭ASD（随机失败）")
    else:
        print("IndicatorLight_7操作：ASD已处于关闭状态，门不再滑动")

func _on_indicator_light_7_button_up() -> void:
    print("IndicatorLight_7被松开")
    if indicator_light_7:
        indicator_light_7.modulate = Color(0.3, 0.3, 0.3, 1)

# ============================================================
# 三角钥匙操作（保底 - 必定成功）
# ============================================================

func _on_t_key_gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                is_dragging = true
                drag_offset = t_key.get_local_mouse_position()
                print("T_KEY开始拖动")
            else:
                is_dragging = false
                _check_t_key_in_asd_range()

func _check_t_key_in_asd_range() -> void:
    if not t_key or not asd_left or not asd_right:
        return
    
    var t_key_global_pos = t_key.global_position
    var t_key_rect = Rect2(t_key_global_pos, t_key.size)
    var asd_left_rect = Rect2(asd_left.global_position, asd_left.size)
    var asd_right_rect = Rect2(asd_right.global_position, asd_right.size)
    
    if t_key_rect.intersects(asd_left_rect) or t_key_rect.intersects(asd_right_rect):
        _handle_t_key_operation()
        _reset_t_key_position()
    else:
        _reset_t_key_position()

func _handle_t_key_operation() -> void:
    # 记录操作等级（第四级/第三级 - 保底）
    if not is_door_open:
        # 开门流程的第四级
        if current_operation_level < 4:
            current_operation_level = 4
        operation_log.append(4)
        _open_doors()
        print("T_KEY操作：成功打开ASD！（保底成功）")
        Global.log_event("使用三角钥匙打开ASD")
    else:
        # 关门流程的第三级
        if current_operation_level < 3:
            current_operation_level = 3
        operation_log.append(3)
        _close_doors()
        print("T_KEY操作：成功关闭ASD！（保底成功）")
        Global.log_event("使用三角钥匙关闭ASD")

func _reset_t_key_position() -> void:
    if t_key:
        var tween = create_tween()
        tween.tween_property(t_key, "position", Vector2(60, 60), 0.3)

func _process(_delta: float) -> void:
    if is_dragging and t_key:
        var mouse_pos = get_global_mouse_position()
        t_key.global_position = mouse_pos - drag_offset

# ============================================================
# 门开关动画
# ============================================================

func _open_doors() -> void:
    if is_door_open:
        return
    
    is_door_open = true
    door_state_changed = true
    
    # 更新指示灯
    if indicator_light_3:
        indicator_light_3.modulate = Color(1, 1, 1, 1)
    if indicator_light_6:
        indicator_light_6.modulate = Color(0.3, 0.3, 0.3, 1)
    if indicator_light_1:
        indicator_light_1.modulate = Color(0.3, 0.3, 0.3, 1)
    if ibp_light_1:
        ibp_light_1.modulate = Color(1, 1, 1, 1)
    if ibp_light_4:
        ibp_light_4.modulate = Color(0.3, 0.3, 0.3, 1)
    
    _start_yellow_light_blink()
    
    var tween = create_tween()
    tween.set_parallel(true)
    
    # 使用绝对位置计算目标位置（基于固定的关闭位置）
    var left_open_x = asd_left_closed_x - door_slide_distance
    var right_open_x = asd_right_closed_x + door_slide_distance
    
    tween.tween_property(asd_left, "position:x", left_open_x, slide_duration)
    tween.tween_property(asd_right, "position:x", right_open_x, slide_duration)
    tween.finished.connect(_on_door_animation_finished)

func _close_doors() -> void:
    if not is_door_open:
        return
    
    is_door_open = false
    door_state_changed = true
    
    # 更新指示灯
    if indicator_light_3:
        indicator_light_3.modulate = Color(0.3, 0.3, 0.3, 1)
    if indicator_light_6:
        indicator_light_6.modulate = Color(1, 1, 1, 1)
    if indicator_light_1:
        indicator_light_1.modulate = Color(1, 1, 1, 1)
    if ibp_light_1:
        ibp_light_1.modulate = Color(0.3, 0.3, 0.3, 1)
    if ibp_light_4:
        ibp_light_4.modulate = Color(1, 1, 1, 1)
    
    _start_yellow_light_blink()
    
    var tween = create_tween()
    tween.set_parallel(true)
    
    # 使用绝对位置：直接回到记录的关闭位置
    tween.tween_property(asd_left, "position:x", asd_left_closed_x, slide_duration)
    tween.tween_property(asd_right, "position:x", asd_right_closed_x, slide_duration)
    tween.finished.connect(_on_door_animation_finished)

func _on_door_animation_finished() -> void:
    _stop_yellow_light_blink()
    # 启动5秒评分定时器
    if not score_shown:
        score_timer.start()
        print("ASD状态已改变，5秒后将自动评分...")

func _start_yellow_light_blink() -> void:
    if yellow_light:
        if blink_tween:
            blink_tween.kill()
        blink_tween = create_tween()
        blink_tween.set_loops()
        blink_tween.tween_property(yellow_light, "modulate:a", 0.0, 0.10)
        blink_tween.tween_property(yellow_light, "modulate:a", 1.0, 0.10)

func _stop_yellow_light_blink() -> void:
    if blink_tween:
        blink_tween.kill()
        blink_tween = null
    if yellow_light:
        yellow_light.modulate.a = 1.0

# ============================================================
# 5秒后自动评分
# ============================================================

func _on_score_timer_timeout() -> void:
    if not score_shown and door_state_changed:
        current_score_result = _calculate_score()
        _show_score_dialog(current_score_result)
        score_shown = true

# ============================================================
# 评分系统
# 逐级操作得满分100分，每跳一级扣20分
# ============================================================

class ScoreResult:
    var total_score: int = 0
    var max_score: int = 100
    var deductions: Array[Dictionary] = []

func _calculate_score() -> ScoreResult:
    var result = ScoreResult.new()
    result.max_score = 100
    result.total_score = 100
    
    print("==================================================")
    print("【评分开始】")
    # target_door_state 是目标状态，初始状态是其反状态
    var initial_state: bool = !target_door_state
    print("初始状态：" + ("打开" if initial_state else "关闭"))
    print("最终状态：" + ("打开" if is_door_open else "关闭"))
    print("操作记录：" + str(operation_log))
    print("最高操作等级：" + str(current_operation_level))
    
    # 根据初始状态判断是开门流程还是关门流程
    # target_door_state 是目标状态，初始状态的反状态
    # 如果初始是关闭，目标是打开，走开门流程
    # 如果初始是打开，目标是关闭，走关门流程
    if target_door_state:
        # 初始状态是关闭，目标是打开，走开门流程（4级）
        print("\n【开门流程评分】")
        print("标准流程：PSL → IBP → LCB → 三角钥匙（逐级操作）")
        
        if current_operation_level == 1:
            # 直接跳到T_KEY或跳级使用第一级成功
            if 4 in operation_log:
                result.total_score -= 60  # 跳了3级
                result.deductions.append({"item": "跳级操作(未逐级使用PSL-IBP-LCB)", "points": 60})
                print("- 跳级操作（直接使用三角钥匙）：-60分")
        elif current_operation_level == 2:
            # 检查是否跳级（缺少等级1）
            if not (1 in operation_log):
                result.total_score -= 40  # 跳了2级
                result.deductions.append({"item": "跳级操作(未使用PSL和LCB)", "points": 40})
                print("- 跳级操作：-40分")
            else:
                print("- 逐级操作：满分")
        elif current_operation_level == 3:
            # 检查是否跳级（缺少等级1或2）
            if not (1 in operation_log and 2 in operation_log):
                result.total_score -= 40  # 跳了2级
                result.deductions.append({"item": "跳级操作(未使用PSL-IBP)", "points": 40})
                print("- 跳级操作（直接使用LCB）：-40分")
            else:
                print("- 逐级操作：满分")
        elif current_operation_level == 4:
            # 检查是否逐级操作（使用了1、2、3、4）
            if 1 in operation_log and 2 in operation_log and 3 in operation_log and 4 in operation_log:
                print("- 逐级操作：满分")
            else:
                # 缺少前面的步骤，判定为跳级操作
                result.total_score -= 60
                result.deductions.append({"item": "跳级操作(未逐级使用PSL-IBP-LCB)", "points": 60})
                print("- 跳级操作（直接使用三角钥匙）：-60分")
    else:
        # 初始状态是打开，目标是关闭，走关门流程（3级）
        print("\n【关门流程评分】")
        print("标准流程：PSL → LCB → 三角钥匙（逐级操作）")
        
        if current_operation_level == 1:
            if 3 in operation_log:
                result.total_score -= 40  # 跳了2级
                result.deductions.append({"item": "跳级操作(未逐级使用PSL-LCB)", "points": 40})
                print("- 跳级操作（直接使用三角钥匙）：-40分")
        elif current_operation_level == 2:
            # 检查是否跳级（缺少等级1）
            if not (1 in operation_log):
                result.total_score -= 20  # 跳了1级
                result.deductions.append({"item": "跳级操作(未使用PSL)", "points": 20})
                print("- 跳级操作（直接使用LCB）：-20分")
            else:
                print("- 逐级操作：满分")
        elif current_operation_level >= 3:
            # 检查是否逐级操作
            if 1 in operation_log and 2 in operation_log and 3 in operation_log:
                print("- 逐级操作：满分")
            else:
                result.total_score -= 40
                result.deductions.append({"item": "跳级操作(未逐级使用PSL-LCB)", "points": 40})
                print("- 跳级操作（直接使用三角钥匙）：-40分")
    
    result.total_score = max(result.total_score, 0)
    
    print("\n【评分结果】")
    print("得分：" + str(result.total_score) + " / " + str(result.max_score))
    print("==================================================")
    
    return result

func _show_score_dialog(result: ScoreResult) -> void:
    # 保存训练记录（非100分才会保存）
    Global.log_event("训练完成，评分：" + str(result.total_score) + " 分")
    Global.save_training_record("站台门综合操作", result.total_score, result.deductions)
    # 参考电话闭塞任务的评分界面
    var dialog = Control.new()
    dialog.name = "ScoreDialog"
    dialog.layout_mode = 3
    dialog.anchors_preset = 15
    
    # 遮罩层
    var overlay = ColorRect.new()
    overlay.name = "Overlay"
    overlay.layout_mode = 1
    overlay.anchors_preset = 15
    overlay.color = Color(0, 0, 0, 0.5)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    dialog.add_child(overlay)
    
    # 面板 - 与电话闭塞任务一致的大小
    var panel = Panel.new()
    panel.name = "Panel"
    panel.custom_minimum_size = Vector2(500, 400)
    panel.layout_mode = 1
    panel.anchors_preset = 8
    panel.offset_left = -250.0
    panel.offset_top = -200.0
    panel.offset_right = 250.0
    panel.offset_bottom = 200.0
    panel.grow_horizontal = 2
    panel.grow_vertical = 2
    
    var panel_style = StyleBoxFlat.new()
    panel_style.bg_color = Color(0.95, 0.95, 0.95, 1)
    panel_style.corner_radius_top_left = 10
    panel_style.corner_radius_top_right = 10
    panel_style.corner_radius_bottom_right = 10
    panel_style.corner_radius_bottom_left = 10
    panel.add_theme_stylebox_override("panel", panel_style)
    dialog.add_child(panel)
    
    # 标题 - "成绩"
    var title_label = Label.new()
    title_label.name = "Title"
    title_label.layout_mode = 1
    title_label.anchors_preset = 10
    title_label.anchor_right = 1.0
    title_label.offset_top = 40.0
    title_label.offset_bottom = 90.0
    title_label.grow_horizontal = 2
    title_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
    title_label.add_theme_font_size_override("font_size", 40)
    title_label.text = "成绩"
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    panel.add_child(title_label)
    
    # 得分显示
    var score_label = Label.new()
    score_label.name = "ScoreLabel"
    score_label.layout_mode = 1
    score_label.anchors_preset = 10
    score_label.anchor_right = 1.0
    score_label.offset_top = 110.0
    score_label.offset_bottom = 170.0
    score_label.grow_horizontal = 2
    score_label.add_theme_color_override("font_color", Color(0.2, 0.6, 0.2, 1))
    score_label.add_theme_font_size_override("font_size", 48)
    score_label.text = "得分：" + str(result.total_score) + "分"
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    panel.add_child(score_label)
    
    # 扣分点按钮 - 参考电话闭塞任务（暂时隐藏）
    var deduction_button = Button.new()
    deduction_button.name = "DeductionButton"
    deduction_button.layout_mode = 1
    deduction_button.anchors_preset = 10
    deduction_button.anchor_right = 1.0
    deduction_button.offset_left = 100.0
    deduction_button.offset_top = 200.0
    deduction_button.offset_right = -100.0
    deduction_button.offset_bottom = 260.0
    deduction_button.grow_horizontal = 2
    deduction_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
    deduction_button.add_theme_font_size_override("font_size", 28)
    
    var deduction_button_style = StyleBoxFlat.new()
    deduction_button_style.bg_color = Color(0.9, 0.3, 0.3, 1)  # 红色
    deduction_button_style.corner_radius_top_left = 8
    deduction_button_style.corner_radius_top_right = 8
    deduction_button_style.corner_radius_bottom_right = 8
    deduction_button_style.corner_radius_bottom_left = 8
    deduction_button.add_theme_stylebox_override("normal", deduction_button_style)
    deduction_button.text = "扣分点"
    deduction_button.pressed.connect(_on_show_deduction_reasons)
    # 根据是否有扣分原因显示/隐藏扣分按钮
    deduction_button.visible = result.deductions.size() > 0
    panel.add_child(deduction_button)
    
    # 确认按钮 - 与电话闭塞任务一致
    var confirm_button = Button.new()
    confirm_button.name = "ConfirmButton"
    confirm_button.layout_mode = 1
    confirm_button.anchors_preset = 10
    confirm_button.anchor_right = 1.0
    confirm_button.offset_left = 100.0
    confirm_button.offset_top = 290.0
    confirm_button.offset_right = -100.0
    confirm_button.offset_bottom = 350.0
    confirm_button.grow_horizontal = 2
    confirm_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
    confirm_button.add_theme_font_size_override("font_size", 28)
    
    var button_style = StyleBoxFlat.new()
    button_style.bg_color = Color(0.2, 0.4, 0.9, 1)
    button_style.corner_radius_top_left = 8
    button_style.corner_radius_top_right = 8
    button_style.corner_radius_bottom_right = 8
    button_style.corner_radius_bottom_left = 8
    confirm_button.add_theme_stylebox_override("normal", button_style)
    confirm_button.text = "确认"
    confirm_button.pressed.connect(_on_score_confirm_pressed.bind(dialog))
    panel.add_child(confirm_button)
    
    score_dialog_node = dialog
    add_child(dialog)
    print("评分弹窗已显示，得分：" + str(result.total_score))

func _on_score_confirm_pressed(dialog: Control) -> void:
    print("确定按钮点击，返回主菜单")
    dialog.queue_free()
    score_dialog_node = null
    get_tree().change_scene_to_file("res://screne/Main.tscn")

# 显示扣分明细弹窗
func _on_show_deduction_reasons() -> void:
    print("显示扣分明细")
    if current_score_result == null:
        print("错误：没有评分结果")
        return
    
    # 创建扣分明细弹窗
    var deduction_dialog = Control.new()
    deduction_dialog.name = "DeductionReasonsDialog"
    deduction_dialog.layout_mode = 3
    deduction_dialog.anchors_preset = 15
    
    # 遮罩层
    var overlay = ColorRect.new()
    overlay.name = "Overlay"
    overlay.layout_mode = 1
    overlay.anchors_preset = 15
    overlay.color = Color(0, 0, 0, 0.5)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    deduction_dialog.add_child(overlay)
    
    # 面板
    var panel = Panel.new()
    panel.name = "Panel"
    panel.custom_minimum_size = Vector2(600, 500)
    panel.layout_mode = 1
    panel.anchors_preset = 8
    panel.offset_left = -300.0
    panel.offset_top = -250.0
    panel.offset_right = 300.0
    panel.offset_bottom = 250.0
    panel.grow_horizontal = 2
    panel.grow_vertical = 2
    
    var panel_style = StyleBoxFlat.new()
    panel_style.bg_color = Color(0.95, 0.95, 0.95, 1)
    panel_style.corner_radius_top_left = 10
    panel_style.corner_radius_top_right = 10
    panel_style.corner_radius_bottom_right = 10
    panel_style.corner_radius_bottom_left = 10
    panel.add_theme_stylebox_override("panel", panel_style)
    deduction_dialog.add_child(panel)
    
    # 标题
    var title_label = Label.new()
    title_label.name = "Title"
    title_label.layout_mode = 1
    title_label.anchors_preset = 10
    title_label.anchor_right = 1.0
    title_label.offset_top = 30.0
    title_label.offset_bottom = 80.0
    title_label.grow_horizontal = 2
    title_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
    title_label.add_theme_font_size_override("font_size", 40)
    title_label.text = "扣分点"
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    panel.add_child(title_label)
    
    # 滚动容器
    var scroll_container = ScrollContainer.new()
    scroll_container.name = "ScrollContainer"
    scroll_container.layout_mode = 1
    scroll_container.anchors_preset = 15
    scroll_container.anchor_right = 1.0
    scroll_container.anchor_bottom = 1.0
    scroll_container.offset_left = 30.0
    scroll_container.offset_top = 100.0
    scroll_container.offset_right = -30.0
    scroll_container.offset_bottom = -100.0
    scroll_container.grow_horizontal = 2
    scroll_container.grow_vertical = 2
    panel.add_child(scroll_container)
    
    # 内容容器
    var vbox = VBoxContainer.new()
    vbox.name = "VBoxContainer"
    vbox.layout_mode = 2
    vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll_container.add_child(vbox)
    
    # 添加扣分原因
    if current_score_result.deductions.size() == 0:
        var label = Label.new()
        label.text = "无扣分记录"
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
        label.add_theme_font_size_override("font_size", 24)
        vbox.add_child(label)
    else:
        for i in range(current_score_result.deductions.size()):
            var deduction = current_score_result.deductions[i]
            var label = Label.new()
            label.text = str(i + 1) + ". " + deduction.item + " (-" + str(deduction.points) + "分)"
            label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
            label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            label.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2, 1))
            label.add_theme_font_size_override("font_size", 24)
            label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            label.custom_minimum_size = Vector2(500, 40)
            vbox.add_child(label)
    
    # 关闭按钮
    var close_button = Button.new()
    close_button.name = "CloseButton"
    close_button.layout_mode = 1
    close_button.anchors_preset = 10
    close_button.anchor_right = 1.0
    close_button.offset_left = 200.0
    close_button.offset_top = 420.0
    close_button.offset_right = -200.0
    close_button.offset_bottom = 470.0
    close_button.grow_horizontal = 2
    close_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
    close_button.add_theme_font_size_override("font_size", 28)
    
    var close_button_style = StyleBoxFlat.new()
    close_button_style.bg_color = Color(0.2, 0.4, 0.9, 1)
    close_button_style.corner_radius_top_left = 8
    close_button_style.corner_radius_top_right = 8
    close_button_style.corner_radius_bottom_right = 8
    close_button_style.corner_radius_bottom_left = 8
    close_button.add_theme_stylebox_override("normal", close_button_style)
    close_button.text = "关闭"
    close_button.pressed.connect(func():
        deduction_dialog.queue_free()
    )
    panel.add_child(close_button)
    
    add_child(deduction_dialog)
    print("扣分明细弹窗已显示，共" + str(current_score_result.deductions.size()) + "条记录")

# ============================================================
# 其他按钮处理
# ============================================================

func _on_ibp_pressed() -> void:
    print("IBP按钮被点击")
    if ibp_psd_zoom:
        ibp_psd_zoom.visible = true

func _on_ibp_close_pressed() -> void:
    print("IBP关闭按钮被点击")
    if ibp_psd_zoom:
        ibp_psd_zoom.visible = false

func _on_ibp_key_pressed() -> void:
    print("IBP_KEY被点击")
    if ibp_key_current_state == IBPKeyState.PROHIBIT:
        ibp_key_current_state = IBPKeyState.ALLOW
        var tween = create_tween()
        tween.tween_property(ibp_key, "rotation", ibp_key_allow_rotation, 0.3)
        if ibp_light_3:
            ibp_light_3.modulate = Color(1, 1, 1, 1)
        print("IBP_KEY: 禁止位 -> 允许位")
    else:
        ibp_key_current_state = IBPKeyState.PROHIBIT
        var tween = create_tween()
        tween.tween_property(ibp_key, "rotation", ibp_key_prohibit_rotation, 0.3)
        if ibp_light_3:
            ibp_light_3.modulate = Color(0.3, 0.3, 0.3, 1)
        print("IBP_KEY: 允许位 -> 禁止位")

func _on_psl_pressed() -> void:
    print("PSL按钮被点击")
    if psl_zoom:
        psl_zoom.visible = true

func _on_psl_close_pressed() -> void:
    print("PSL关闭按钮被点击")
    if psl_zoom:
        psl_zoom.visible = false

func _on_lcb_key_1_pressed() -> void:
    print("LCB_KEY_1被点击")
    if lcb_key_1_current_state == LCBKey1State.PROHIBIT:
        lcb_key_1_current_state = LCBKey1State.ALLOW
        var tween = create_tween()
        tween.tween_property(lcb_key_1, "rotation", lcb_key_1_allow_rotation, 0.3)
        if indicator_light_2:
            indicator_light_2.modulate = Color(1, 1, 1, 1)
        print("LCB_KEY_1: 禁止位 -> 允许位")
    else:
        lcb_key_1_current_state = LCBKey1State.PROHIBIT
        var tween = create_tween()
        tween.tween_property(lcb_key_1, "rotation", lcb_key_1_prohibit_rotation, 0.3)
        if indicator_light_2:
            indicator_light_2.modulate = Color(0.3, 0.3, 0.3, 1)
        print("LCB_KEY_1: 允许位 -> 禁止位")

func _on_lcb_key_2_pressed() -> void:
    print("LCB_KEY_2被点击")
    if lcb_key_2_current_state == LCBKey2State.PROHIBIT:
        lcb_key_2_current_state = LCBKey2State.INTERLOCK_OFF
        var tween = create_tween()
        tween.tween_property(lcb_key_2, "rotation", lcb_key_2_interlock_rotation, 0.3)
        if indicator_light_5:
            indicator_light_5.modulate = Color(1, 1, 1, 1)
        print("LCB_KEY_2: 禁止位 -> 互锁解除位")
    else:
        lcb_key_2_current_state = LCBKey2State.PROHIBIT
        var tween = create_tween()
        tween.tween_property(lcb_key_2, "rotation", lcb_key_2_prohibit_rotation, 0.3)
        if indicator_light_5:
            indicator_light_5.modulate = Color(0.3, 0.3, 0.3, 1)
        print("LCB_KEY_2: 互锁解除位 -> 禁止位")

func _on_indicator_light_8_button_down() -> void:
    print("IndicatorLight_8被按住 - 所有指示灯高亮")
    _set_all_indicators_bright(true)

func _on_indicator_light_8_button_up() -> void:
    print("IndicatorLight_8被松开 - 恢复指示灯状态")
    _update_indicators_by_state()

func _set_all_indicators_bright(bright: bool) -> void:
    var color = Color(1, 1, 1, 1) if bright else Color(0.3, 0.3, 0.3, 1)
    # 所有指示灯都设置（IndicatorLight_8始终不亮）
    if indicator_light_1:
        indicator_light_1.modulate = color
    if indicator_light_2:
        indicator_light_2.modulate = color
    if indicator_light_3:
        indicator_light_3.modulate = color
    if indicator_light_4:
        indicator_light_4.modulate = color
    if indicator_light_5:
        indicator_light_5.modulate = color
    if indicator_light_6:
        indicator_light_6.modulate = color
    if indicator_light_7:
        indicator_light_7.modulate = color
    # IndicatorLight_8始终不亮（保持透明）
    if indicator_light_8:
        indicator_light_8.modulate = Color(1, 1, 1, 0)

func _update_indicators_by_state() -> void:
    # 恢复所有指示灯到正确状态
    # IndicatorLight_1：根据ASD状态（关闭高亮，打开不亮）
    if indicator_light_1:
        if is_door_open:
            indicator_light_1.modulate = Color(0.3, 0.3, 0.3, 1)
        else:
            indicator_light_1.modulate = Color(1, 1, 1, 1)
    # IndicatorLight_2：根据LCB_KEY_1状态
    if indicator_light_2:
        if lcb_key_1_current_state == LCBKey1State.ALLOW:
            indicator_light_2.modulate = Color(1, 1, 1, 1)
        else:
            indicator_light_2.modulate = Color(0.3, 0.3, 0.3, 1)
    # IndicatorLight_3：ASD打开时高亮
    if indicator_light_3:
        if is_door_open:
            indicator_light_3.modulate = Color(1, 1, 1, 1)
        else:
            indicator_light_3.modulate = Color(0.3, 0.3, 0.3, 1)
    # IndicatorLight_4：默认不亮（只在按下时高亮）
    if indicator_light_4:
        indicator_light_4.modulate = Color(0.3, 0.3, 0.3, 1)
    # IndicatorLight_5：根据LCB_KEY_2状态
    if indicator_light_5:
        if lcb_key_2_current_state == LCBKey2State.INTERLOCK_OFF:
            indicator_light_5.modulate = Color(1, 1, 1, 1)
        else:
            indicator_light_5.modulate = Color(0.3, 0.3, 0.3, 1)
    # IndicatorLight_6：ASD关闭时高亮
    if indicator_light_6:
        if is_door_open:
            indicator_light_6.modulate = Color(0.3, 0.3, 0.3, 1)
        else:
            indicator_light_6.modulate = Color(1, 1, 1, 1)
    # IndicatorLight_7：默认不亮（只在按下时高亮）
    if indicator_light_7:
        indicator_light_7.modulate = Color(0.3, 0.3, 0.3, 1)
    # IndicatorLight_8：始终不亮（透明但可点击）
    if indicator_light_8:
        indicator_light_8.modulate = Color(1, 1, 1, 0)

func _on_back_pressed() -> void:
    print("返回按钮点击，返回主菜单")
    get_tree().change_scene_to_file("res://screne/Main.tscn")
