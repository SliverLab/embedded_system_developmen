//======================================================================
// 文件名   : taxi_meter_top.v
// 模块名   : taxi_meter_top        （出租车计价器顶层）
//----------------------------------------------------------------------
// 功能对应作业要求：
//   1) 起步 8 元/3 公里，此后 2 元/公里            -> fare_engine
//   2) 里程 50 米一个脉冲，显示精确到 0.1 公里      -> pulse_gen + fare_engine
//   3) 开始行程前显示价钱，精确到 0.1 元            -> 开 START 即显示 8.0
//   4) 两个按键分别"开始行程""结束行程"             -> key[0] / key[1]
//   选做) 停车等待/恢复按键 + 等待时间 0.1 分钟显示  -> key[2] + 显示 B 页
//         + 等候费 1 元/分钟                        -> fare_engine
//   自创加分)                                        -> 见 doc/设计方案.md
//     a. 里程脉冲双模式：拨码开关自动模拟 40km/h，或按键单步（便于现场演示）
//     b. 低速自动等待：12 秒无里程脉冲自动进入等待计费，有脉冲自动恢复
//     c. 显示双页轮换：A 页 金额+里程，B 页 金额+等待时间（8 位数码管不够用的解决方案）
//     d. 前导零消隐：8.0 元显示 "8.0" 而不是 "008.0"
//     e. 数码管全亮自检模式（拨码 SW3），上板排线故障一目了然
//     f. 状态指示：行驶/等待闪烁/结束/已超起步里程 4 个 LED
//----------------------------------------------------------------------
// 按键分配（脉冲按键，低有效，按下为 0）：
//   key[0] K0 开始行程      key[1] K1 结束行程
//   key[2] K2 停车等待/恢复  key[3] K3 单步里程脉冲（+50 米）
//   key[4] K4 显示翻页（A 页 / B 页）
// 拨码开关：
//   sw[0]=1 自动模拟里程脉冲（约 4.5 秒一个，模拟 40km/h）
//   sw[1]=1 允许低速自动进入等待计费
//   sw[2]=1 显示自动轮播（每 3 秒换页）
//   sw[3]=1 数码管全亮自检（显示 88.8888.88 形状）
// 参数 CLK_HZ = 实验板晶振频率
//   ★ 本实验板（EDA-I，FLEX 10K EPF10K20TC144-3）板载晶振丝印 6.000 -> 6MHz
//     因此默认值已设为 6_000_000；若换板请务必改成实际频率
//======================================================================
module taxi_meter_top #(
    // —— 时钟频率：6MHz ——
    //   依据：① 板面丝印 "CLK1 6000000Hz"；② 作业文档写明"系统板输入时钟为 6MHz"
    //   若将来换板或改接时钟源，只需改这一个参数，全部计时会自动跟着变。
    //   （调参技巧：改完后 1Hz 闪灯应恰好"亮 0.5 秒 + 灭 0.5 秒"，用它做基准最可靠）
    parameter CLK_HZ         = 6_000_000,
    parameter KEY_ACTIVE_LOW = 1,
    // —— 数码管极性：2026-12-02 用"诊断模式"在板子上实测确认 ——
    //   段选高电平点亮（共阴），位选低电平有效，不需要镜像
    //   实测方法：给一组 12345678 静态显示，用拨码切换 段/位 极性与镜像，
    //             唯一能正确显示的组合即为真值（见 doc/硬件配置记录.md 第 3 节）
    parameter SEG_ACTIVE_LOW = 0,     // 0 = 段高电平点亮（共阴）
    parameter AN_ACTIVE_LOW  = 1,     // 1 = 位选低电平有效
    parameter DP_ACTIVE_LOW  = 0,     // 0 = 小数点高电平点亮（与段同极性）
    parameter AN_REVERSE     = 0      // 0 = 位序正常，不镜像
)(
    input  wire       clk,
    input  wire       rst_n,          // 板载复位键（低有效）
    input  wire [4:0] key,            // 5 个脉冲按键
    input  wire [3:0] sw,             // 4 个拨码开关
    output wire [7:0] an,             // 数码管位选
    output wire [6:0] seg,            // 数码管段选 a..g
    output wire       dp,             // 小数点
    output wire [7:0] led             // 状态灯（led[3:0] 状态，自检模式下回显按键）
);

    //============================================================
    // 内部信号
    //============================================================
    wire tick_1k;

    wire k0_press, k1_press, k2_press, k3_press, k4_press;
    wire k0_state, k1_state, k2_state, k3_state, k4_state;

    wire auto_dist;                   // 自动模拟产生的里程脉冲
    wire step_dist;                   // 按键单步产生的里程脉冲
    wire dist_evt;                    // 送给计费引擎的里程事件

    wire [1:0]  st;                   // 状态机当前状态
    wire [15:0] fare_bcd;             // 金额 BCD（0.1 元）
    wire [15:0] km_bcd;               // 里程 BCD（0.1 公里）
    wire [15:0] wait_bcd;             // 等待 BCD（0.1 分钟）
    wire [15:0] pulse_cnt;
    wire        over3km;
    wire        waiting;

    //============================================================
    // 1) 时基：1kHz 使能脉冲
    //============================================================
    tick_gen #(
        .CLK_HZ  (CLK_HZ),
        .TICK_HZ (1000)
    ) u_tick (
        .clk    (clk),
        .rst_n  (rst_n),
        .tick   (tick_1k)
    );

    //============================================================
    // 2) 五个按键：消抖 + 按下沿检测
    //============================================================
    key_debounce #(
        .CNT_MAX        (20),
        .KEY_ACTIVE_LOW (KEY_ACTIVE_LOW)
    ) u_key0 (
        .clk (clk), .rst_n (rst_n), .tick_1k (tick_1k),
        .key_in (key[0]), .key_state (k0_state), .key_press (k0_press)
    );

    key_debounce #(
        .CNT_MAX        (20),
        .KEY_ACTIVE_LOW (KEY_ACTIVE_LOW)
    ) u_key1 (
        .clk (clk), .rst_n (rst_n), .tick_1k (tick_1k),
        .key_in (key[1]), .key_state (k1_state), .key_press (k1_press)
    );

    key_debounce #(
        .CNT_MAX        (20),
        .KEY_ACTIVE_LOW (KEY_ACTIVE_LOW)
    ) u_key2 (
        .clk (clk), .rst_n (rst_n), .tick_1k (tick_1k),
        .key_in (key[2]), .key_state (k2_state), .key_press (k2_press)
    );

    key_debounce #(
        .CNT_MAX        (20),
        .KEY_ACTIVE_LOW (KEY_ACTIVE_LOW)
    ) u_key3 (
        .clk (clk), .rst_n (rst_n), .tick_1k (tick_1k),
        .key_in (key[3]), .key_state (k3_state), .key_press (k3_press)
    );

    key_debounce #(
        .CNT_MAX        (20),
        .KEY_ACTIVE_LOW (KEY_ACTIVE_LOW)
    ) u_key4 (
        .clk (clk), .rst_n (rst_n), .tick_1k (tick_1k),
        .key_in (key[4]), .key_state (k4_state), .key_press (k4_press)
    );

    //============================================================
    // 3) 里程脉冲：自动模拟（40km/h）与按键单步，二者相或
    //============================================================
    pulse_gen #(
        .PULSE_MS (4500)
    ) u_pulse (
        .clk     (clk),
        .rst_n   (rst_n),
        .tick_1k (tick_1k),
        .en      (sw[0]),
        .dist_evt(auto_dist)
    );

    assign step_dist = k3_press;
    assign dist_evt  = auto_dist | step_dist;

    //============================================================
    // 4) 计价引擎（核心状态机）
    //============================================================
    fare_engine u_fare (
        .clk          (clk),
        .rst_n        (rst_n),
        .tick_1k      (tick_1k),
        .start_evt    (k0_press),
        .stop_evt     (k1_press),
        .wait_evt     (k2_press),
        .dist_evt     (dist_evt),
        .auto_wait_en (sw[1]),
        .state        (st),
        .fare_bcd     (fare_bcd),
        .km_bcd       (km_bcd),
        .wait_bcd     (wait_bcd),
        .pulse_cnt    (pulse_cnt),
        .over3km      (over3km),
        .waiting      (waiting)
    );

    //============================================================
    // 5) 显示：8 位数码管，分左右两组，每组 4 位，小数点在第 4 位前
    //    左组 = 金额 XXX.X 元（固定显示）
    //    右组 = 里程 XXX.X km（A 页） / 等待 XXX.X 分钟（B 页）
    //============================================================
    reg page;                         // 0 = A 页（里程），1 = B 页（等待）
    reg [11:0] page_tmr;              // 3 秒自动轮播计时（1kHz）

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            page     <= 1'b0;
            page_tmr <= 12'd0;
        end
        else if (k4_press) begin
            page     <= ~page;        // 手动翻页
            page_tmr <= 12'd0;
        end
        else if (sw[2] && tick_1k) begin
            if (page_tmr == 12'd2999) begin
                page_tmr <= 12'd0;
                page     <= ~page;    // 3 秒自动换页
            end
            else begin
                page_tmr <= page_tmr + 1'b1;
            end
        end
    end

    // ---- 左组：金额（4 位 BCD，单位 0.1 元）----
    wire [3:0] f3 = fare_bcd[15:12];
    wire [3:0] f2 = fare_bcd[11:8];
    wire [3:0] f1 = fare_bcd[7:4];
    wire [3:0] f0 = fare_bcd[3:0];

    // ---- 右组：里程或等待（二选一，BCD 位宽相同）----
    wire [15:0] right_bcd = page ? wait_bcd : km_bcd;
    wire [3:0]  r3 = right_bcd[15:12];
    wire [3:0]  r2 = right_bcd[11:8];
    wire [3:0]  r1 = right_bcd[7:4];
    wire [3:0]  r0 = right_bcd[3:0];

    // ---- 前导零消隐：比它高的位全为 0 时熄灭；个位（小数点前那位）永远保留 ----
    //      例：8.0 元 -> "  8.0"，12.3 公里 -> " 12.3"，0.5 分钟 -> "  0.5"
    wire blank_f3 = (f3 == 4'd0);
    wire blank_f2 = (f3 == 4'd0) && (f2 == 4'd0);
    wire blank_r3 = (r3 == 4'd0);
    wire blank_r2 = (r3 == 4'd0) && (r2 == 4'd0);

    wire [3:0] dg7 = blank_f3 ? 4'hF : f3;
    wire [3:0] dg6 = blank_f2 ? 4'hF : f2;
    wire [3:0] dg5 = f1;              // 金额的"元"个位（小数点在这里）
    wire [3:0] dg4 = f0;              // 金额的"角"
    wire [3:0] dg3 = blank_r3 ? 4'hF : r3;
    wire [3:0] dg2 = blank_r2 ? 4'hF : r2;
    wire [3:0] dg1 = r1;              // 里程/等待的个位（小数点在这里）
    wire [3:0] dg0 = r0;              // 0.1 位

    // ---- 数码管自检模式（SW3=1）：左起显示 1 2 3 4 5 6 7 8 ----
    //   为什么不用"全显示 8"：8 个位都显示同样字符时，位选顺序反了也看不出来。
    //   显示 12345678 可以同时验证三件事：
    //     ① 段选映射对不对（数字 1~8 用到的段各不相同）
    //     ② 位选顺序对不对（1 必须出现在最左边、8 在最右边）
    //     ③ 小数点能不能单独点亮（自检时不点亮，恢复正常模式再看）
    wire [31:0] char_flat = sw[3] ?
                            {4'd1, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8} :
                            {dg7, dg6, dg5, dg4, dg3, dg2, dg1, dg0};

    // 小数点：正常模式时第 5 位（金额元个位）和第 1 位（右组个位）点亮
    wire [7:0] dp_en = sw[3] ? 8'b00000000 : 8'b00100010;

    seg7_scan #(
        .SEG_ACTIVE_LOW (SEG_ACTIVE_LOW),
        .AN_ACTIVE_LOW  (AN_ACTIVE_LOW),
        .DP_ACTIVE_LOW  (DP_ACTIVE_LOW),
        .AN_REVERSE     (AN_REVERSE)
    ) u_seg (
        .clk       (clk),
        .rst_n     (rst_n),
        .tick_1k   (tick_1k),
        .char_flat (char_flat),
        .dp_en     (dp_en),
        .seg       (seg),
        .dp        (dp),
        .an        (an)
    );

    // 注：调试期间这里曾挂过一个"运行时极性切换"的诊断逻辑，
    //     用 SW1/SW0 现场试 4 种极性组合、SW2 试镜像，一次下载即定位到
    //     "段高有效 + 位低有效"。极性确认后已固化进参数，不再占用拨码开关。

    //============================================================
    // 6) 状态指示灯
    //    led[0] 行驶中常亮   led[1] 等待中 1Hz 闪烁
    //    led[2] 行程结束常亮 led[3] 已超过 3 公里（起步价里程）
    //============================================================
    reg [9:0]  flash_cnt;
    reg        flash;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            flash_cnt <= 10'd0;
            flash     <= 1'b0;
        end
        else if (tick_1k) begin
            if (flash_cnt == 10'd499) begin
                flash_cnt <= 10'd0;
                flash     <= ~flash;      // 500ms 翻转 -> 1Hz 闪烁
            end
            else begin
                flash_cnt <= flash_cnt + 1'b1;
            end
        end
    end

    assign led[0] = sw[3] ? ~k0_state : (st == 2'd1);      // RUN
    assign led[1] = sw[3] ? ~k1_state : (waiting & flash); // WAIT 闪烁
    assign led[2] = sw[3] ? ~k2_state : (st == 2'd3);      // END
    assign led[3] = sw[3] ? ~k3_state : over3km;           // 已超 3 公里
    assign led[4] = sw[3] ? ~k4_state : 1'b0;              // 自检：K4 按下指示
    assign led[5] = 1'b0;
    assign led[6] = 1'b0;
    assign led[7] = 1'b0;

endmodule
