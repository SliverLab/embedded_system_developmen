//======================================================================
// 文件名   : seg7_scan.v
// 模块名   : seg7_scan            （8 位数码管动态扫描驱动）
// 功能     : 把 8 个"字符编码"轮流送到 7 段总线上，靠人眼视觉暂留形成
//            8 位同时显示的效果。每 1ms 换一位，8ms 扫完一轮（125Hz），
//            不会看到闪烁。
// 字符编码 : 0-9 = 数字； 4'hA='A' 4'hB='b' 4'hC='d' 4'hD='E'
//            4'hE='-'  4'hF=灭（不显示，用于前导零消隐）
// 段码定义 : seg[0]=a, seg[1]=b, ... seg[6]=g  （dp 单独一位）
// 位序     : an[0] 对应最右边（个位）那一只数码管
//            若你的实验板方向相反（显示左右镜像），把参数 AN_REVERSE 置 1
// 极性参数 : SEG_ACTIVE_LOW / AN_ACTIVE_LOW / DP_ACTIVE_LOW
//            常见实验板是"共阳" = 段/位/小数点全部低电平有效 -> 默认 1
//            若你的板子是共阴（高电平点亮），把这几个参数改成 0 即可
//======================================================================
module seg7_scan #(
    parameter SEG_ACTIVE_LOW = 1,
    parameter AN_ACTIVE_LOW  = 1,
    parameter DP_ACTIVE_LOW  = 1,
    parameter AN_REVERSE     = 0
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tick_1k,        // 1kHz 扫描时基
    input  wire [31:0] char_flat,      // 8 个 4bit 字符，char_flat[3:0] 为最右位
    input  wire [7:0]  dp_en,          // 每位的小数点使能（1=点亮）
    output reg  [6:0]  seg,            // 段码 a..g
    output reg         dp,             // 小数点
    output reg  [7:0]  an              // 位选（数码管公共端）
);

    // ---------------- 扫描位计数器 ----------------
    reg [2:0] idx;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            idx <= 3'd0;
        else if (tick_1k)
            idx <= idx + 1'b1;
    end

    // ---------------- 取当前位要显示的字符 ----------------
    reg [3:0] ch;

    always @(*) begin
        case (idx)
            3'd0: ch = char_flat[3:0];
            3'd1: ch = char_flat[7:4];
            3'd2: ch = char_flat[11:8];
            3'd3: ch = char_flat[15:12];
            3'd4: ch = char_flat[19:16];
            3'd5: ch = char_flat[23:20];
            3'd6: ch = char_flat[27:24];
            3'd7: ch = char_flat[31:28];
            default: ch = 4'hF;
        endcase
    end

    // ---------------- 7 段译码表 ----------------
    function [6:0] seg_of;
        input [3:0] c;
        begin
            case (c)
                4'h0: seg_of = 7'b0111111;   // 0 : abcdef
                4'h1: seg_of = 7'b0000110;   // 1 : bc
                4'h2: seg_of = 7'b1011011;   // 2 : abdeg
                4'h3: seg_of = 7'b1001111;   // 3 : abcdg
                4'h4: seg_of = 7'b1100110;   // 4 : bcfg
                4'h5: seg_of = 7'b1101101;   // 5 : acdfg
                4'h6: seg_of = 7'b1111101;   // 6 : acdefg
                4'h7: seg_of = 7'b0000111;   // 7 : abc
                4'h8: seg_of = 7'b1111111;   // 8 : abcdefg
                4'h9: seg_of = 7'b1101111;   // 9 : abcdfg
                4'hA: seg_of = 7'b1110111;   // A
                4'hB: seg_of = 7'b1111100;   // b
                4'hC: seg_of = 7'b1011110;   // d
                4'hD: seg_of = 7'b1111001;   // E
                4'hE: seg_of = 7'b1000000;   // - （只有 g 段）
                4'hF: seg_of = 7'b0000000;   // 全灭
                default: seg_of = 7'b0000000;
            endcase
        end
    endfunction

    // ---------------- 输出寄存器（段码/位选/小数点）----------------
    // 位序可选反相，方便适配不同实验板的数码管排列方向
    wire [2:0] an_idx = AN_REVERSE ? (~idx) : idx;
    wire [7:0] an_hot = (8'd1 << an_idx);          // 高电平有效的位选
    wire [7:0] an_val = AN_ACTIVE_LOW ? ~an_hot : an_hot;

    wire [6:0] seg_val = SEG_ACTIVE_LOW ? ~seg_of(ch) : seg_of(ch);
    wire       dp_hot  = dp_en[an_idx];
    wire       dp_val  = DP_ACTIVE_LOW ? ~dp_hot : dp_hot;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            seg <= 7'b1111111;
            dp  <= 1'b1;
            an  <= 8'b11111111;
        end
        else begin
            seg <= seg_val;
            dp  <= dp_val;
            an  <= an_val;
        end
    end

endmodule
