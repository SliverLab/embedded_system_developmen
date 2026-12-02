//======================================================================
// 文件名   : tb_taxi_meter.v
// 模块名   : tb_taxi_meter          自检式测试平台（Testbench）
//----------------------------------------------------------------------
// 用法：
//   有 ModelSim / Icarus 时直接仿真即可，全部用例会打印 [ OK ]/[FAIL]，
//   最后一行打印 "TEST RESULT: ALL PASS" 或错误个数。
//
// 关键技巧：
//   把顶层参数 CLK_HZ 设成 1000，此时 tick_gen 的分频系数 = 1，
//   1 个时钟周期就等于设计里的 1ms，于是：
//     "6 秒等待" = 6000 个时钟，仿真几秒钟就能跑完全部用例。
//   （上板时 CLK_HZ 必须改回实验板真实晶振频率）
//
// 用例覆盖：
//   T1 复位后显示 0.0 / 0.0
//   T2 按下"开始"立即显示起步价 8.0
//   T3 前 60 个里程脉冲（3.0km）不加价 --> 边界：3 公里内只收起步价
//   T4 第 61 个脉冲开始加价（3.05km -> 8.1 元）
//   T5 里程显示比计价慢一步（0.1km = 2 个脉冲）
//   T6 等待计费：6 秒 -> 等待 0.1 分钟 + 车费 0.1 元
//   T7 B 页显示等待时间（翻页键）
//   T8 结束行程冻结数据
//   T9 再次"开始"清零并重新计费
//   T10 低速自动等待（12 秒无脉冲自动进 WAIT）
//   T11 自动模拟里程脉冲（sw[0]，4.5 秒一个）+ 自动退出等待
//======================================================================
`timescale 1ns / 1ps

module tb_taxi_meter;

    // ---------------- 激励信号 ----------------
    reg        clk;
    reg        rst_n;
    reg  [4:0] key;          // 低有效：1=松开、0=按下
    reg  [3:0] sw;

    wire [7:0] an;
    wire [6:0] seg;
    wire       dp;
    wire [7:0] led;

    integer errors;

    // ---------------- 待测设计 ----------------
    taxi_meter_top #(
        .CLK_HZ         (1000),      // 仿真加速：1 个时钟 = 1ms
        .KEY_ACTIVE_LOW (1),
        .SEG_ACTIVE_LOW (1),
        .AN_ACTIVE_LOW  (1),
        .AN_REVERSE     (0)
    ) dut (
        .clk   (clk),
        .rst_n (rst_n),
        .key   (key),
        .sw    (sw),
        .an    (an),
        .seg   (seg),
        .dp    (dp),
        .led   (led)
    );

    // ---------------- 时钟：20ns 一个周期 ----------------
    initial clk = 1'b0;
    always #10 clk = ~clk;

    // ---------------- 辅助任务 ----------------
    // 等待 n 个"设计毫秒"（= n 个时钟）
    task wait_ms;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) @(posedge clk);
        end
    endtask

    // 按下第 k 个按键并保持 30ms（>20ms 消抖时间）
    task press;
        input integer k;
        begin
            key[k] = 1'b0;
            wait_ms(30);
        end
    endtask

    // 松开第 k 个按键并保持 30ms
    task release;
        input integer k;
        begin
            key[k] = 1'b1;
            wait_ms(30);
        end
    endtask

    // 完整敲击一次（按下 + 松开）
    task hit;
        input integer k;
        begin
            press(k);
            release(k);
        end
    endtask

    // 断言检查
    task chk;
        input [8*14-1:0] nm;
        input [31:0]     got;
        input [31:0]     exp;
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("  [FAIL] %0s  got=%h  exp=%h   (t=%0t)", nm, got, exp, $time);
            end
            else begin
                $display("  [ OK ] %0s = %h", nm, got);
            end
        end
    endtask

    // ---------------- 主激励 ----------------
    initial begin
        errors = 0;
        rst_n  = 1'b0;
        key    = 5'b11111;
        sw     = 4'b0000;

        $display("=====================================================");
        $display(" 出租车计价器 自检测试开始");
        $display("=====================================================");

        wait_ms(50);
        rst_n = 1'b1;
        wait_ms(50);

        //---------- T1 复位状态 ----------
        $display("[T1] 复位后应显示 0.0 / 0.0");
        chk("state",      dut.u_fare.state,      32'd0);
        chk("fare_bcd",   dut.u_fare.fare_bcd,   32'h0000);
        chk("km_bcd",     dut.u_fare.km_bcd,     32'h0000);
        chk("char_flat",  dut.char_flat,         32'hFF00_FF00);

        //---------- T2 开始行程：预置起步价 ----------
        $display("[T2] 按 K0 开始行程，应立即显示起步价 8.0 元");
        hit(0);
        chk("state",      dut.u_fare.state,      32'd1);
        chk("fare_bcd",   dut.u_fare.fare_bcd,   32'h0080);
        chk("char_flat",  dut.char_flat,         32'hFF80_FF00);

        //---------- T3 前 60 个脉冲不加价 ----------
        $display("[T3] 走 60 个 50m 脉冲（3.0km），应收起步价 8.0 元不变");
        begin : t3
            integer i;
            for (i = 0; i < 60; i = i + 1) begin
                hit(3);
            end
        end
        chk("pulse_cnt",  dut.u_fare.pulse_cnt_r, 32'd60);
        chk("fare_bcd",   dut.u_fare.fare_bcd,    32'h0080);
        chk("km_bcd",     dut.u_fare.km_bcd,      32'h0030);   // 3.0 km
        chk("char_flat",  dut.char_flat,          32'hFF80_FF30);

        //---------- T4 第 61 个脉冲开始加价 ----------
        $display("[T4] 第 61 个脉冲（3.05km）应加价 0.1 元 -> 8.1 元");
        hit(3);
        chk("pulse_cnt",  dut.u_fare.pulse_cnt_r, 32'd61);
        chk("fare_bcd",   dut.u_fare.fare_bcd,    32'h0081);

        //---------- T5 里程显示步进 ----------
        $display("[T5] 第 62 个脉冲（3.10km）：里程 3.1km、车费 8.2 元");
        hit(3);
        chk("pulse_cnt",  dut.u_fare.pulse_cnt_r, 32'd62);
        chk("fare_bcd",   dut.u_fare.fare_bcd,    32'h0082);
        chk("km_bcd",     dut.u_fare.km_bcd,      32'h0031);
        chk("char_flat",  dut.char_flat,          32'hFF82_FF31);

        //---------- T6 等待计费 ----------
        $display("[T6] 按 K2 停车等待，6 秒后等待 0.1 分钟、车费 +0.1 元");
        hit(2);
        chk("state",      dut.u_fare.state,       32'd2);
        wait_ms(6000);
        wait_ms(5);
        chk("wait_bcd",   dut.u_fare.wait_bcd,    32'h0001);
        chk("fare_bcd",   dut.u_fare.fare_bcd,    32'h0083);

        //---------- T7 翻页显示等待时间 ----------
        $display("[T7] 按 K4 翻到 B 页，右组应显示等待 0.1 分钟");
        hit(4);
        chk("page",       dut.page,               32'd1);
        chk("char_flat",  dut.char_flat,          32'hFF83_FF01);
        hit(4);                                   // 翻回 A 页
        chk("page",       dut.page,               32'd0);

        //---------- T8 恢复行驶 + 结束冻结 ----------
        $display("[T8] K2 恢复行驶，K1 结束行程后数据应冻结");
        hit(2);
        chk("state",      dut.u_fare.state,       32'd1);
        hit(1);
        chk("state",      dut.u_fare.state,       32'd3);
        wait_ms(300);
        chk("fare_bcd",   dut.u_fare.fare_bcd,    32'h0083);   // 冻结不变

        //---------- T9 新一趟清零 ----------
        $display("[T9] 再次按 K0 开始新行程：金额/里程/等待全部清零");
        hit(0);
        chk("state",      dut.u_fare.state,       32'd1);
        chk("fare_bcd",   dut.u_fare.fare_bcd,    32'h0080);
        chk("km_bcd",     dut.u_fare.km_bcd,      32'h0000);
        chk("wait_bcd",   dut.u_fare.wait_bcd,    32'h0000);
        chk("pulse_cnt",  dut.u_fare.pulse_cnt_r, 32'd0);

        //---------- T10 低速自动等待 ----------
        $display("[T10] 打开 SW1，12 秒无里程脉冲应自动进入等待");
        sw[1] = 1'b1;
        wait_ms(12100);
        chk("state",      dut.u_fare.state,       32'd2);
        sw[1] = 1'b0;

        //---------- T11 自动模拟里程脉冲 ----------
        $display("[T11] 打开 SW0，自动模拟 40km/h（4.5 秒一个脉冲）并自动恢复行驶");
        sw[0] = 1'b1;
        wait_ms(4600);
        chk("pulse_cnt",  dut.u_fare.pulse_cnt_r, 32'd1);
        chk("state",      dut.u_fare.state,       32'd1);      // 有脉冲自动回 RUN
        sw[0] = 1'b0;

        //---------- 汇总 ----------
        wait_ms(20);
        $display("=====================================================");
        if (errors == 0)
            $display(" TEST RESULT: ALL PASS");
        else
            $display(" TEST RESULT: %0d ERROR(S)", errors);
        $display("=====================================================");
        $finish;
    end

endmodule
