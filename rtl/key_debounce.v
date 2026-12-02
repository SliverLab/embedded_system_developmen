//======================================================================
// 文件名   : key_debounce.v
// 模块名   : key_debounce
// 功能     : 按键同步 + 消抖 + 下降沿（按下）检测
//            输出两级信息：
//              key_state : 消抖后的稳定电平（按下=1）
//              key_press : 由"未按"变"按下"时产生一个 clk 宽的脉冲
// 说明     : 1) 先打两拍同步，避免异步按键引起的亚稳态；
//            2) 用 1kHz 时基数 20 个 tick = 20ms 稳定才认账；
//            3) 参数 KEY_ACTIVE_LOW 适配"按下为低"（板上带上拉的按键）。
//======================================================================
module key_debounce #(
    parameter CNT_MAX        = 20,    // 单位: ms（1kHz tick 个数）
    parameter KEY_ACTIVE_LOW = 1      // 1: 按下为低电平；0: 按下为高电平
)(
    input  wire clk,
    input  wire rst_n,
    input  wire tick_1k,
    input  wire key_in,
    output reg  key_state,            // 稳定后：按下为 1
    output reg  key_press             // 按下瞬间的单周期脉冲
);

    // ---- 两级同步，消除亚稳态 ----
    reg k_meta, k_sync;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            k_meta <= 1'b1;
            k_sync <= 1'b1;
        end
        else begin
            k_meta <= key_in;
            k_sync <= k_meta;
        end
    end

    // 归一化成"按下为 1"
    wire key_act = KEY_ACTIVE_LOW ? ~k_sync : k_sync;

    // ---- 20ms 计数消抖 ----
    reg [7:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt       <= 8'd0;
            key_state <= 1'b0;
            key_press <= 1'b0;
        end
        else begin
            key_press <= 1'b0;               // 默认无脉冲
            if (tick_1k) begin
                if (key_act == key_state) begin
                    cnt <= 8'd0;             // 电平没变，清计数
                end
                else if (cnt == (CNT_MAX - 1)) begin
                    cnt       <= 8'd0;
                    key_state <= key_act;    // 稳定了，更新状态
                    if (key_act == 1'b1)
                        key_press <= 1'b1;   // 按下沿 -> 输出一次脉冲
                end
                else begin
                    cnt <= cnt + 1'b1;
                end
            end
        end
    end

endmodule
