//======================================================================
// 文件名   : taxi_meter_12m.v
// 用途     : 时钟频率验证用的"套壳"顶层
//            —— 和 taxi_meter_top 端口完全一样，只把 CLK_HZ 改成 12MHz。
//            烧这个版本如果 12 秒/6 秒变得正确，说明板上实际是 12MHz；
//            如果反而变成 24 秒/12 秒，说明板上就是 6MHz，请烧回原版。
// 说明     : 正式版（taxi_meter.qsf）里 CLK_HZ = 6_000_000；
//            本文件只用于频率排查，确认后正式版按实测值改。
//======================================================================
module taxi_meter_12m (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [4:0] key,
    input  wire [3:0] sw,
    output wire [7:0] an,
    output wire [6:0] seg,
    output wire       dp,
    output wire [7:0] led
);

    taxi_meter_top #(
        .CLK_HZ (12_000_000)      // 假设板上是 12MHz
    ) u_top (
        .clk   (clk),
        .rst_n (rst_n),
        .key   (key),
        .sw    (sw),
        .an    (an),
        .seg   (seg),
        .dp    (dp),
        .led   (led)
    );

endmodule
