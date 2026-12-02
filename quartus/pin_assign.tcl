#==========================================================================
# 出租车计价器 · 引脚分配（Quartus II 9.0 / EDA-I 板 / EPF10K20TC144-3）
#--------------------------------------------------------------------------
# 用法（二选一）：
#   1) Quartus II 打开 taxi_meter.qpf 后：Tools -> Tcl Scripts -> 选本文件 -> Run
#   2) 命令行：在 D:\taxi_meter 目录下执行
#      d:\quartus\bin\quartus_sh.exe -t quartus\pin_assign.tcl
#
# 状态说明：
#   ✅ 已确认 = 逐个核对过板面丝印照片，可直接用
#   ⬜ 待确认 = 需要补（已无：35 个引脚全部确认）
#
# 板面丝印读法：字母那一行下面的数字就是引脚号。
#   例："A 136 / B 137 / ..." -> 段选 a=136、b=137
#       "SEL0 119 / SEL1 120 / ..." -> 位选 an[0]=119 ...
#==========================================================================

# ---- 如果脚本被单独运行（命令行方式），先自己打开工程 ----
set opened_by_me 0
if {![catch {project_open taxi_meter}]} {
    set opened_by_me 1
}

# ---------------- 时钟（6MHz，闪灯实验已验证）----------------
# CLK1 三档开关保持默认（下方）位置
set_location_assignment PIN_55 -to clk

# ---------------- 复位 ----------------
# K7 作复位；低电平有效
set_location_assignment PIN_43 -to rst_n

# ---------------- 拨码开关（A 组高 4 位，ON = 逻辑 1）----------------
set_location_assignment PIN_83 -to sw[3]        ;# A7：数码管自检（显示 12345678）
set_location_assignment PIN_82 -to sw[2]        ;# A6：显示自动轮播（3 秒换页）
set_location_assignment PIN_81 -to sw[1]        ;# A5：低速自动等待使能
set_location_assignment PIN_80 -to sw[0]        ;# A4：自动模拟 40km/h 里程脉冲

# ---------------- 数码管位选 SEL0~SEL7（✅ 已确认）----------------
set_location_assignment PIN_119 -to an[0]       ;# SEL0 最右位（个位）
set_location_assignment PIN_120 -to an[1]       ;# SEL1
set_location_assignment PIN_121 -to an[2]       ;# SEL2
set_location_assignment PIN_130 -to an[3]       ;# SEL3
set_location_assignment PIN_131 -to an[4]       ;# SEL4
set_location_assignment PIN_132 -to an[5]       ;# SEL5
set_location_assignment PIN_133 -to an[6]       ;# SEL6
set_location_assignment PIN_135 -to an[7]       ;# SEL7 最左位

# ---------------- 数码管段选 a~g + 小数点（✅ 已确认）----------------
set_location_assignment PIN_136 -to seg[0]      ;# A -> a
set_location_assignment PIN_137 -to seg[1]      ;# B -> b
set_location_assignment PIN_138 -to seg[2]      ;# C -> c
set_location_assignment PIN_140 -to seg[3]      ;# D -> d
set_location_assignment PIN_141 -to seg[4]      ;# E -> e
set_location_assignment PIN_142 -to seg[5]      ;# F -> f
set_location_assignment PIN_143 -to seg[6]      ;# G -> g
set_location_assignment PIN_144 -to dp          ;# H -> 小数点

# ---------------- LED（X 组 8 个，✅ 已确认）----------------
set_location_assignment PIN_118 -to led[0]      ;# X7 行驶中
set_location_assignment PIN_117 -to led[1]      ;# X6 等待中（1Hz 闪烁）
set_location_assignment PIN_116 -to led[2]      ;# X5 行程结束
set_location_assignment PIN_114 -to led[3]      ;# X4 已超 3 公里
set_location_assignment PIN_113 -to led[4]      ;# X3 自检模式回显 K4
set_location_assignment PIN_112 -to led[5]      ;# X2
set_location_assignment PIN_111 -to led[6]      ;# X1
set_location_assignment PIN_110 -to led[7]      ;# X0

# ---------------- 按键（✅ 已确认，K7=43 已作复位）----------------
# 板面丝印：K7 K6 K5 K4 K3 K2 K1 K0 -> 43 42 41 39 38 37 36 33
set_location_assignment PIN_33 -to key[0]       ;# K0 开始行程
set_location_assignment PIN_36 -to key[1]       ;# K1 结束行程
set_location_assignment PIN_37 -to key[2]       ;# K2 停车等待/恢复
set_location_assignment PIN_38 -to key[3]       ;# K3 单步走 50 米
set_location_assignment PIN_39 -to key[4]       ;# K4 显示翻页

# ---------------- 全局设置 ----------------
set_global_assignment -name RESERVE_ALL_UNUSED_PINS "AS INPUT TRI-STATED"

# ---- 若是本脚本自己打开的工程，关闭时保存到 qsf ----
if {$opened_by_me} {
    project_close
}

puts "pin_assign.tcl: 引脚分配完成（35 个引脚：clk、rst_n、sw[3:0]、an[7:0]、seg[6:0]+dp、led[7:0]、key[4:0]）。"
