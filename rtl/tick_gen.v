//======================================================================
// 文件名   : tick_gen.v
// 模块名   : tick_gen
// 功能     : 把板载高频时钟分频成 1kHz 的"单周期使能脉冲" tick_1k
//            全设计只用这一个时基，所有定时（消抖 20ms、等待计费 6s、
//            低速自动等待 12s、数码管扫描 1ms/位）都由它派生，
//            这样整个系统只有一个时钟域，不会出现跨时钟域问题。
// 说明     : 输出的是一个 clk 周期宽的使能脉冲（不是 1kHz 方波），
//            下游用 if (tick_1k) 的方式使用，比用方波做时钟更安全。
//            参数 CLK_HZ 必须等于你实验板的实际晶振频率！
//======================================================================
module tick_gen #(
    parameter CLK_HZ  = 50_000_000,   // 板载时钟频率（Hz），按实验板修改
    parameter TICK_HZ = 1000          // 输出使能频率（Hz），固定 1kHz
)(
    input  wire clk,
    input  wire rst_n,
    output reg  tick                  // 1kHz 单周期使能
);

    // 分频系数；注意 CLK_HZ 必须能被 TICK_HZ 整除
    localparam DIV = CLK_HZ / TICK_HZ;

    // 26 位计数器可支持到 67MHz/1kHz，足够覆盖常见实验板
    reg [25:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt  <= 26'd0;
            tick <= 1'b0;
        end
        else if (cnt == (DIV - 1)) begin
            cnt  <= 26'd0;
            tick <= 1'b1;             // 每 DIV 个时钟产生一个 tick
        end
        else begin
            cnt  <= cnt + 1'b1;
            tick <= 1'b0;
        end
    end

endmodule
