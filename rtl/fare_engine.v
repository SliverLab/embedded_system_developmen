//======================================================================
// 文件名   : fare_engine.v
// 模块名   : fare_engine        （计价器核心：计费状态机 + BCD 计数）
//----------------------------------------------------------------------
// 一、题目要求（必做）
//   1) 起步 8 元/3 公里，此后 2 元/公里
//   2) 里程脉冲：每前进 50 米一个高电平脉冲，上升沿有效；显示公里数精确到 0.1km
//   3) 开始行程前显示价钱，精确到 0.1 元
//   4) 两个按键分别表示"开始行程"和"结束行程"
//   二、选做：停车等待/恢复按钮 + 等待时间精确到 0.1 分钟 + 等候费 1 元/分钟
//----------------------------------------------------------------------
// 二、单位与精度对齐（本设计的核心思想，报告里要重点写）
//   全设计只用两种最小单位，彻底避免浮点和除法：
//     计价单位 = 1 角（0.1 元）      display: 4 位 BCD，小数点在最右位前
//     里程单位 = 50 米（0.05 公里）  display: 4 位 BCD（0.1km 单位）
//   换算关系：
//     2 元/公里 = 0.1 元/50 米  ->  每来一个里程脉冲加 1 角（超过 3km 后）
//     3 公里     = 60 个里程脉冲 ->  pulse_cnt <= 60 时不加价（含起步价）
//     里程显示 精确到 0.1km = 2 个脉冲 -> 每 2 个脉冲里程加 0.1
//       注意：计价步进（每 50m）与里程显示步进（每 100m）不同步，
//       这是题目精度要求导致的，硬件上表现为"金额比里程先跳"。
//     等候费 1 元/分钟 = 1 角/6 秒  ->  每 6s 加 1 角，同时等待时间加 0.1 分钟
//   因为"角"与"0.1 元"是同一个数，BCD 码的小数点位置天然对齐：
//     角值 1234 -> 显示 123.4 元，只需把小数点放在最低位前面。
//----------------------------------------------------------------------
// 三、状态机（4 态）
//     IDLE --start--> RUN <--wait_evt--> WAIT
//      ^                |                 |
//      |              stop_evt          stop_evt
//      +----start----- END <-------------+
//     RUN : 计里程、计费；12 秒无里程脉冲且允许自动等待 -> 自动进 WAIT
//     WAIT: 里程冻结，每 6s 计 1 角等候费；来里程脉冲 -> 自动回 RUN
//     END : 全部冻结，显示最终金额；再按 start 开始新一趟（清零）
//======================================================================
module fare_engine (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tick_1k,        // 1kHz 使能
    input  wire        start_evt,      // 开始行程（按键脉冲）
    input  wire        stop_evt,       // 结束行程（按键脉冲）
    input  wire        wait_evt,       // 停车等待/恢复（按键脉冲）
    input  wire        dist_evt,       // 里程脉冲（50 米一个，上升沿已转成单周期）
    input  wire        auto_wait_en,   // 1=允许"低速自动转入等待"加分功能
    output reg  [1:0]  state,          // 00 IDLE / 01 RUN / 10 WAIT / 11 END
    output reg  [15:0] fare_bcd,       // 金额：4 位 BCD，单位 0.1 元
    output reg  [15:0] km_bcd,         // 里程：4 位 BCD，单位 0.1 公里
    output reg  [15:0] wait_bcd,       // 等待：4 位 BCD，单位 0.1 分钟
    output wire [15:0] pulse_cnt,      // 里程脉冲累计个数（调试/指示用）
    output wire        over3km,        // 已超过 3 公里（起步价里程）标志
    output wire        waiting         // 1 = 正在等待计费
);

    // ---------------- 状态编码 ----------------
    localparam S_IDLE = 2'd0;
    localparam S_RUN  = 2'd1;
    localparam S_WAIT = 2'd2;
    localparam S_END  = 2'd3;

    // ---------------- 关键常量 ----------------
    localparam [15:0] FARE_BASE   = 16'h0080;  // 8.0 元 = 80 角，BCD 码 0-0-8-0
    localparam [15:0] PULSE_3KM   = 16'd60;    // 3km = 60 个 50m 脉冲
    localparam [15:0] T_6S        = 16'd5999;  // 6 秒 - 1（1kHz 计数）
    localparam [15:0] T_12S       = 16'd12000; // 12 秒（低速自动等待判据）

    // ---------------- BCD 加 1（4 位十进制 +1，自动进位）----------------
    // 纯组合逻辑，综合器会展开成一行行比较器，资源很小；
    // 之所以不用 "value/10、value%10"，是因为综合器对常量除法虽能优化，
    // 但可读性和时序都不如显式 BCD 进位。
    function [15:0] bcd4_inc;
        input [15:0] v;
        reg c1, c2, c3;
        begin
            bcd4_inc[3:0]   = v[3:0] + 4'd1;
            bcd4_inc[7:4]   = v[7:4];
            bcd4_inc[11:8]  = v[11:8];
            bcd4_inc[15:12] = v[15:12];

            c1 = (v[3:0] == 4'd9);                 // 个位满 10 进位
            if (c1) begin
                bcd4_inc[3:0] = 4'd0;
                bcd4_inc[7:4] = v[7:4] + 4'd1;
            end

            c2 = c1 && (v[7:4] == 4'd9);           // 十位满 10 进位
            if (c2) begin
                bcd4_inc[7:4]  = 4'd0;
                bcd4_inc[11:8] = v[11:8] + 4'd1;
            end

            c3 = c2 && (v[11:8] == 4'd9);          // 百位满 10 进位
            if (c3) begin
                bcd4_inc[11:8]  = 4'd0;
                bcd4_inc[15:12] = v[15:12] + 4'd1;
            end
        end
    endfunction

    // ---------------- 内部寄存器 ----------------
    reg [15:0] pulse_cnt_r;      // 已走过的 50m 脉冲数（二进制，最大 65535）
    reg        km_phase;         // 里程显示 0.1km 步进的相位：每 2 个脉冲进位一次
    reg [15:0] idle_cnt;         // RUN 状态下"无脉冲"计时（1kHz，饱和到 12s）
    reg [15:0] sec6_cnt;         // WAIT 状态下 6s 计时（1kHz）
    reg        auto_wait;        // 1 = 当前这次等待是"低速自动进入"的（关掉开关要能自动退出）

    assign pulse_cnt = pulse_cnt_r;
    assign over3km   = (pulse_cnt_r > PULSE_3KM);
    assign waiting   = (state == S_WAIT);

    // ---------------- 主状态机 + 计数器（单一时钟域，单一 always 块）----------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_IDLE;
            fare_bcd    <= 16'h0000;
            km_bcd      <= 16'h0000;
            wait_bcd    <= 16'h0000;
            pulse_cnt_r <= 16'd0;
            km_phase    <= 1'b0;
            idle_cnt    <= 16'd0;
            sec6_cnt    <= 16'd0;
            auto_wait   <= 1'b0;
        end
        else begin
            //========== 按键事件（优先级最高）==========
            if (start_evt) begin
                // 开始一趟新行程：全部清零，并预置起步价 8.0 元
                state       <= S_RUN;
                fare_bcd    <= FARE_BASE;
                km_bcd      <= 16'h0000;
                wait_bcd    <= 16'h0000;
                pulse_cnt_r <= 16'd0;
                km_phase    <= 1'b0;
                idle_cnt    <= 16'd0;
                sec6_cnt    <= 16'd0;
                auto_wait   <= 1'b0;
            end
            else if (stop_evt) begin
                // 结束行程：冻结一切，显示最终金额（IDLE 下按结束无意义）
                if (state == S_RUN || state == S_WAIT)
                    state <= S_END;
            end
            else if (wait_evt) begin
                // 手动切换 停车等待 / 恢复行驶
                if (state == S_RUN) begin
                    state     <= S_WAIT;
                    sec6_cnt  <= 16'd0;
                    auto_wait <= 1'b0;      // 手动进入，不算"自动等待"
                end
                else if (state == S_WAIT) begin
                    state     <= S_RUN;
                    sec6_cnt  <= 16'd0;
                    idle_cnt  <= 16'd0;
                    auto_wait <= 1'b0;
                end
            end
            //========== 正常运行时序 ==========
            else begin
                case (state)

                // ---------------- 待机 ----------------
                S_IDLE: begin
                    idle_cnt <= 16'd0;
                    sec6_cnt <= 16'd0;
                end

                // ---------------- 行驶中：计里程 + 计费 ----------------
                S_RUN: begin
                    if (dist_evt) begin
                        pulse_cnt_r <= pulse_cnt_r + 1'b1;
                        km_phase    <= ~km_phase;
                        idle_cnt    <= 16'd0;         // 有脉冲就清"低速"计时
                        sec6_cnt    <= 16'd0;

                        // 里程显示：每 2 个脉冲（100m）加 0.1km
                        if (km_phase && (km_bcd != 16'h9999))
                            km_bcd <= bcd4_inc(km_bcd);

                        // 计价：第 61 个脉冲起（即超过 3km），每个脉冲 0.1 元
                        if ((pulse_cnt_r + 1'b1) > PULSE_3KM) begin
                            if (fare_bcd != 16'h9999)
                                fare_bcd <= bcd4_inc(fare_bcd);
                        end
                    end
                    else if (tick_1k) begin
                        if (!auto_wait_en) begin
                            // 开关关闭：计时清零（这样"拨上开关"后是从 0 开始整整计 12 秒，
                            // 演示时不必解释"为什么只等了 5 秒"）
                            idle_cnt <= 16'd0;
                        end
                        else if (idle_cnt < T_12S) begin
                            idle_cnt <= idle_cnt + 1'b1;
                        end
                        else begin
                            // 加分功能：连续 12 秒没有里程脉冲 -> 自动进入等待计费
                            state     <= S_WAIT;
                            sec6_cnt  <= 16'd0;
                            auto_wait <= 1'b1;      // 标记为"自动进入"
                        end
                    end
                end

                // ---------------- 停车等待：计等候费 ----------------
                S_WAIT: begin
                    if (dist_evt) begin
                        // 加分功能：等待中一旦有里程脉冲，自动恢复行驶
                        state       <= S_RUN;
                        sec6_cnt    <= 16'd0;
                        idle_cnt    <= 16'd0;
                        auto_wait   <= 1'b0;
                        pulse_cnt_r <= pulse_cnt_r + 1'b1;
                        km_phase    <= ~km_phase;

                        if (km_phase && (km_bcd != 16'h9999))
                            km_bcd <= bcd4_inc(km_bcd);

                        if ((pulse_cnt_r + 1'b1) > PULSE_3KM) begin
                            if (fare_bcd != 16'h9999)
                                fare_bcd <= bcd4_inc(fare_bcd);
                        end
                    end
                    // 加分功能：如果是"低速自动"进来的，把 SW1 拨回 OFF 就自动恢复行驶
                    else if (auto_wait && !auto_wait_en) begin
                        state     <= S_RUN;
                        auto_wait <= 1'b0;
                        idle_cnt  <= 16'd0;
                        sec6_cnt  <= 16'd0;
                    end
                    else if (tick_1k) begin
                        if (sec6_cnt == T_6S) begin
                            sec6_cnt <= 16'd0;
                            // 每 6 秒：等待时间 +0.1 分钟，车费 +0.1 元（1 元/分钟）
                            if (wait_bcd != 16'h0999)
                                wait_bcd <= bcd4_inc(wait_bcd);
                            if (fare_bcd != 16'h9999)
                                fare_bcd <= bcd4_inc(fare_bcd);
                        end
                        else begin
                            sec6_cnt <= sec6_cnt + 1'b1;
                        end
                    end
                end

                // ---------------- 结束：全部冻结 ----------------
                S_END: begin
                    idle_cnt <= 16'd0;
                    sec6_cnt <= 16'd0;
                end

                default: state <= S_IDLE;
                endcase
            end
        end
    end

endmodule
