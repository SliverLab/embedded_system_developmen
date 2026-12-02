//======================================================================
// 文件名   : pulse_gen.v
// 模块名   : pulse_gen
// 功能     : 模拟车速 40km/h 时的"每前进 50 米一个脉冲"里程信号
// 计算依据 : 40 km/h = 40000 m / 3600 s = 11.111 m/s
//            每 50 m 一个脉冲 -> 50 / 11.111 = 4.5 s
//            所以用 1kHz 时基数 4500 个 tick 产生一个脉冲
// 用途     : 上板时不必外接信号发生器，拨码开关一拨就有里程脉冲；
//            并且脉冲宽度只有 1 个时钟，正好喂给"边沿检测"电路，
//            与真实传感器输出（上升沿有效）的时序行为一致。
//======================================================================
module pulse_gen #(
    parameter PULSE_MS = 4500         // 脉冲周期（ms），40km/h -> 4.5s
)(
    input  wire clk,
    input  wire rst_n,
    input  wire tick_1k,
    input  wire en,                   // 使能：1=自动模拟行驶
    output reg  dist_evt              // 单时钟宽里程脉冲
);

    reg [15:0] cnt;                   // 4500 需要 13 位，留 16 位冗余

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt      <= 16'd0;
            dist_evt <= 1'b0;
        end
        else begin
            dist_evt <= 1'b0;
            if (tick_1k) begin
                if (!en) begin
                    cnt <= 16'd0;             // 关闭时清零，重新打开立即从 0 计
                end
                else if (cnt == (PULSE_MS - 1)) begin
                    cnt      <= 16'd0;
                    dist_evt <= 1'b1;         // 输出一个里程脉冲
                end
                else begin
                    cnt <= cnt + 1'b1;
                end
            end
        end
    end

endmodule
