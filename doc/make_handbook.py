# -*- coding: utf-8 -*-
"""生成《出租车计价器·零基础执行手册》DOCX"""
import os
from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

WS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(WS, "doc", "零基础执行手册.docx")

doc = Document()

# ---------------- 页面与字体 ----------------
sec = doc.sections[0]
sec.left_margin = Cm(2.2)
sec.right_margin = Cm(2.2)
sec.top_margin = Cm(2.0)
sec.bottom_margin = Cm(2.0)


def set_east_asia(style, name):
    style.font.name = name
    style.element.rPr.rFonts.set(qn("w:eastAsia"), name)


normal = doc.styles["Normal"]
normal.font.size = Pt(10.5)
set_east_asia(normal, "宋体")

for lvl, size, color in ((1, 16, "1F3864"), (2, 13, "2E5496"), (3, 11.5, "2E5496")):
    st = doc.styles["Heading %d" % lvl]
    st.font.size = Pt(size)
    st.font.bold = True
    st.font.color.rgb = RGBColor.from_string(color)
    set_east_asia(st, "微软雅黑")


NUM_IDX = [0]


def h1(t):
    NUM_IDX[0] = 0
    doc.add_heading(t, level=1)


def h2(t):
    NUM_IDX[0] = 0
    doc.add_heading(t, level=2)


def h3(t):
    NUM_IDX[0] = 0
    doc.add_heading(t, level=3)


def p(t, bold=False, size=10.5, space_after=6):
    par = doc.add_paragraph()
    run = par.add_run(t)
    run.bold = bold
    run.font.size = Pt(size)
    par.paragraph_format.space_after = Pt(space_after)
    par.paragraph_format.line_spacing = 1.25
    return par


def bullet(t, size=10.5):
    par = doc.add_paragraph(style="List Bullet")
    run = par.add_run(t)
    run.font.size = Pt(size)
    par.paragraph_format.space_after = Pt(3)
    par.paragraph_format.line_spacing = 1.2


def num(t, size=10.5):
    """手动编号：每个小节从 1 开始，避免 Word 列表编号跨章节累加"""
    NUM_IDX[0] += 1
    par = doc.add_paragraph()
    par.paragraph_format.left_indent = Cm(1.0)
    par.paragraph_format.first_line_indent = Cm(-0.6)
    par.paragraph_format.space_after = Pt(3)
    par.paragraph_format.line_spacing = 1.2
    run = par.add_run("%d. " % NUM_IDX[0])
    run.bold = True
    run.font.size = Pt(size)
    run2 = par.add_run(t)
    run2.font.size = Pt(size)


def reset_num():
    NUM_IDX[0] = 0


def code(text):
    par = doc.add_paragraph()
    par.paragraph_format.left_indent = Cm(0.6)
    par.paragraph_format.space_before = Pt(3)
    par.paragraph_format.space_after = Pt(6)
    run = par.add_run(text)
    run.font.name = "Consolas"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "宋体")
    run.font.size = Pt(9)
    par.paragraph_format.line_spacing = 1.05
    # 浅灰底纹
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:fill"), "F2F2F2")
    par._p.get_or_add_pPr().append(shd)


def table(headers, rows, widths=None, font=9):
    t = doc.add_table(rows=1, cols=len(headers))
    t.style = "Table Grid"
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    hdr = t.rows[0].cells
    for i, htext in enumerate(headers):
        hdr[i].text = ""
        par = hdr[i].paragraphs[0]
        run = par.add_run(htext)
        run.bold = True
        run.font.size = Pt(font)
        par.alignment = WD_ALIGN_PARAGRAPH.CENTER
        shd = OxmlElement("w:shd")
        shd.set(qn("w:val"), "clear")
        shd.set(qn("w:fill"), "D9E2F3")
        hdr[i]._tc.get_or_add_tcPr().append(shd)
    for row in rows:
        cells = t.add_row().cells
        for i, val in enumerate(row):
            cells[i].text = ""
            par = cells[i].paragraphs[0]
            run = par.add_run(str(val))
            run.font.size = Pt(font)
            par.paragraph_format.space_after = Pt(2)
    if widths:
        for r in t.rows:
            for i, w in enumerate(widths):
                r.cells[i].width = Cm(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return t


def note(t):
    par = doc.add_paragraph()
    run = par.add_run(t)
    run.font.size = Pt(9.5)
    run.italic = True
    run.font.color.rgb = RGBColor.from_string("7F3300")
    par.paragraph_format.left_indent = Cm(0.4)
    par.paragraph_format.space_after = Pt(8)
    return par


# ============================ 封面 ============================
title = doc.add_paragraph()
title.alignment = WD_ALIGN_PARAGRAPH.CENTER
r = title.add_run("出租车计价器 · 零基础执行手册")
r.font.size = Pt(24)
r.bold = True
r.font.name = "微软雅黑"
r._element.rPr.rFonts.set(qn("w:eastAsia"), "微软雅黑")
r.font.color.rgb = RGBColor.from_string("1F3864")

sub = doc.add_paragraph()
sub.alignment = WD_ALIGN_PARAGRAPH.CENTER
r = sub.add_run("数字逻辑考查作业 · 题目九 ★★   |   两人组 · Verilog 零基础 · 目标优档")
r.font.size = Pt(11)
r.font.color.rgb = RGBColor.from_string("595959")

sub2 = doc.add_paragraph()
sub2.alignment = WD_ALIGN_PARAGRAPH.CENTER
r = sub2.add_run("实验板：EDA-I（FLEX 10K，EPF10K20TC144-3，6MHz）   |   工具：Quartus II 9.0")
r.font.size = Pt(10)
r.font.color.rgb = RGBColor.from_string("595959")

doc.add_paragraph()
note("这份手册是给“完全没写过 Verilog”的两个人用的。它不要求你先学会 Verilog，"
     "只要求你照着每天的卡片点鼠标、看现象、打勾。遇到看不懂的词，翻第 7 章词典。")

# ============================ 0 ============================
h1("第 0 章  怎么用这本手册")
p("整本手册只有三件事要记住：")
num("每天只做一张“任务卡”（第 5 章），做完在里面打勾，不要跳着做。")
num("每张卡都写了“验收”——也就是你在板子上应该看到什么现象。看不到这个现象，就等于这张卡没做完。")
num("卡住的时候，先翻“第 6 章 故障对照表”，90% 的问题那里面已经写了原因和解决办法；表里没有的再来问。")
p("两个人怎么配合：手册里每张卡都分成【A 做】和【B 做】两栏。A 是你（主力，管代码和仿真），"
  "B 是你搭档（管引脚、下载、上板测试、拍视频）。两栏是并行的，不用等对方做完。", bold=False)

# ============================ 1 ============================
h1("第 1 章  你们到底在做一个什么东西")
h2("1.1  一句话说清楚")
p("做一个“出租车计价器”：你按按键假装车子在往前开，板子上的数码管就显示“现在多少钱、跑了多少公里”；"
  "再按一个键假装停车等红灯，等待时间也会算钱。")
p("作业要求的就是这个，只不过它把规则写得很细。我们把规则翻译成人话就是下面三条：")
table(["题目原文", "翻译成人话", "我们的实现"],
      [["起步 8 元/3 公里", "上车先收 8 块，跑满 3 公里以内都只收 8 块",
        "按“开始”键立即显示 8.0 元；前 60 个里程脉冲都不加价"],
       ["此后 2 元/公里", "超过 3 公里以后，每多跑 50 米加 1 毛钱",
        "第 61 个脉冲开始，每来一个脉冲金额 +0.1 元"],
       ["里程精确到 0.1 公里", "公里数显示成 12.3 这种，一位小数",
        "每 2 个脉冲（=100 米）里程加 0.1"],
       ["等候费 1 元/分钟（选做）", "停着不动也在计费，1 分钟 1 块钱",
        "每 6 秒金额 +0.1 元，同时等待时间 +0.1 分钟"]],
      widths=[4.2, 6.4, 6.4])
note("小知识：题目里的“每 50 米一个脉冲”就是模拟车的轮子传感器——车每走 50 米吐一个电脉冲出来。"
     "我们板子上没有真轮子，所以用两种办法造这个脉冲：按 K3 键手动造一个，或者用拨码开关让板子自己每 4.5 秒造一个（模拟 40km/h）。")

h2("1.2  板子上有 8 个数码管，怎么摆")
p("8 个数码管分成左右两组，各 4 位，小数点固定在每组最后一位前面：")
code("A 页： [ 金额 XXX.X 元 ]  [ 里程 XXX.X km ]\n"
     "B 页： [ 金额 XXX.X 元 ]  [ 等待 XX.X 分钟 ]\n\n"
     "举例：刚上车            ->    8.0        0.0\n"
     "      跑了 12.3 公里     ->  123.4       12.3\n"
     "      停车等了 1.5 分钟  ->  124.9        1.5   （按 K4 切到 B 页看等待时间）")
p("为什么要有两页？因为数码管只有 8 位，而要显示的东西有“金额、里程、等待时间”三样，"
  "放不下，所以让右边 4 位轮流显示里程或等待时间，用 K4 键切换。")

h2("1.3  五个按键分别干什么")
table(["按键", "作用", "什么时候用"],
      [["K0", "开始行程", "上车按一下，金额立刻变 8.0 元，开始计费"],
       ["K1", "结束行程", "下车按一下，金额冻结不动"],
       ["K2", "停车等待 / 恢复行驶", "停车按一下开始计等候费，再按一下恢复行驶"],
       ["K3", "单步走 50 米", "现场演示用：按一次 = 车往前走 50 米（+0.1 元，超过 3 公里后）"],
       ["K4", "显示翻页", "在 A 页（看里程）和 B 页（看等待时间）之间切换"]],
      widths=[2.2, 4.6, 9.6])

h2("1.4  三个关键零件（用生活比喻，一定要看懂）")
p("① 时钟 = 心跳。板上有个 6MHz 的晶振，意思是它每秒“跳”600 万次。我们所有的计时都是从它数出来的：", bold=True)
bullet("数 6000 次 = 1 毫秒（用来做数码管扫描、按键消抖）")
bullet("数 6,000,000 次 = 1 秒")
bullet("数 36,000,000 次 = 6 秒（等待费 +0.1 元）")
p("② 状态机 = 红绿灯。计价器永远只处在四个状态中的一个，而且只能按规则切换：", bold=True)
code("待机(IDLE) --按K0--> 行驶(RUN) --按K2--> 等待(WAIT)\n"
     "                     |                |\n"
     "                  按K1             按K1\n"
     "                     v                v\n"
     "                   结束(END) <--------+\n\n"
     "结束(END) --按K0--> 行驶(RUN)   （开始新一趟，全部清零）")
p("③ 消抖 = 按键的“弹簧”。机械按键按下去的瞬间会抖动几十次（像弹簧），"
  "如果直接用电平，按一次会被当成按了好几次。所以我们要等它稳定 20 毫秒才认账——这就是“消抖”。", bold=True)

# ============================ 2 ============================
h1("第 2 章  文件清单：每个文件是干什么的")
p("工程里会有这些文件。你不需要全部改，只要知道谁管谁：")
table(["文件", "用一句话说它是干什么的", "谁负责", "要改吗"],
      [["taxi_meter.qpf / .qsf", "Quartus 工程的“门牌号”，双击 .qpf 就打开整个工程", "两人", "不改"],
       ["rtl/tick_gen.v", "把 6MHz 变成 1kHz 的“秒表滴答”，全系统的时间基准", "A", "不改"],
       ["rtl/key_debounce.v", "按键消抖：把机械抖动变成干干净净的一次按下", "A", "不改"],
       ["rtl/pulse_gen.v", "自动造“每 50 米一个”的里程脉冲（模拟 40km/h）", "A", "不改"],
       ["rtl/fare_engine.v", "核心大脑：算钱、算里程、算等待时间（4 状态机）", "A", "不改"],
       ["rtl/seg7_scan.v", "数码管驱动：8 个位轮流点亮，看起来像同时亮", "B", "可能要调参数"],
       ["rtl/taxi_meter_top.v", "顶层：把上面这些零件接起来，接到板子的引脚上", "A", "不改"],
       ["tb/tb_taxi_meter.v", "自动测试脚本：一跑就知道 11 条规则有没有错", "A", "不改"],
       ["quartus/pin_assign.tcl", "引脚分配：告诉芯片“哪根脚接数码管、哪根接按键”", "B", "**要填**"],
       ["lab/blink_top.v", "第 4 章的练习：让 LED 以 1Hz 闪，验证时钟", "两人", "不改"],
       ["doc/执行计划与分工.md", "日期表、里程碑、红线", "两人", "不改"]],
      widths=[5.0, 7.2, 1.6, 2.6], font=8.5)

# ============================ 3 ============================
h1("第 3 章  Quartus 五步走（照着点鼠标就行）")
p("整个开发流程永远是这五步，后面的每一天都在重复这五步。先把它练熟，你就已经会做这个作业的一半了。")

h2("第 1 步  打开工程")
num("在文件夹里双击 taxi_meter.qpf（不是 .qsf）。")
num("Quartus II 9.0 打开后，左边 Project Navigator 里会出现 Files 列表，能看到 6 个 .v 文件。")
p("成功的标志：窗口标题栏显示 taxi_meter，左侧文件列表非空。", bold=True)

h2("第 2 步  确认器件型号（这一步千万别错）")
num("菜单 Assignments → Device。")
num("弹出的窗口里，Family 应该是 FLEX 10K，下面列表里选中的应该是 EPF10K20TC144-3。")
p("为什么强调：我们这块板子的芯片是老型号 FLEX 10K。如果你换了新版本的 Quartus（9.1 以后），"
  "器件列表里根本找不到这块芯片，工程直接打不开。所以实验室装 9.0 是必须的，绝对不要升级。", bold=True)
note("如果器件不是 EPF10K20TC144-3：在 Device 窗口里手动选成 FLEX 10K → EPF10K20 → TC144 → 速度等级 3，确定后重新编译。")

h2("第 3 步  编译（把 Verilog 代码变成芯片能懂的东西）")
num("菜单 Processing → Start Compilation（或者工具栏上那个紫色的 ▶ 三角）。")
num("等它跑完，弹出窗口会写 “Full Compilation was successful”。")
num("看窗口最下方，应该写着 0 errors。")
table(["你看到的", "说明", "怎么办"],
      [["0 errors, 几条 warnings", "正常。warning 基本是“没用到的引脚”之类，不影响", "不用管，继续"],
       ["Error: Can't find design entity", "有模块没加进工程", "Project → Add/Remove Files，把 rtl 里的 .v 全加进来"],
       ["Error: Part name ... is illegal", "器件型号不对", "回到第 2 步重新选器件"],
       ["Warning: Output pins are stuck at VCC or GND", "有输出脚固定接死（比如 led[5] 恒为 0）", "正常，只是提醒，不影响功能"],
       ["Error: Can't fit ... device", "逻辑太多，芯片装不下", "看第 6 章最后一条"]],
      widths=[6.2, 6.0, 4.2], font=9)

h2("第 4 步  分配引脚（告诉芯片哪根脚接什么）")
p("芯片有 144 根脚，但哪根接数码管、哪根接按键，是我们“指定”的。这一步最容易出错，也最容易解决——因为板子上已经把引脚号印好了。")
p("方法一（推荐，快）：")
num("打开 quartus/pin_assign.tcl，把里面所有【待确认】的地方照板子丝印填上。")
num("Quartus 菜单 Tools → Tcl Scripts，选中 pin_assign.tcl，点 Run。")
p("方法二（直观，但慢）：")
reset_num()
num("菜单 Assignments → Pins，会出来一张大表格。")
num("在 Location 那一列，填引脚号（比如 an[7] 填 PIN_135），或者双击弹出 Pin Planner 的图形界面点选。")
note("两条铁律：① 同一个引脚号只能分配给一个信号，否则会报 Error: duplicate pin assignment；"
     "② 改完引脚必须重新编译一次，否则下载的还是旧的引脚。")

h2("第 5 步  下载到板子（让板子真的跑起来）")
num("板子插上 USB 线和电源，确认板上电源灯亮。")
num("菜单 Tools → Programmer。")
num("点左上角 Hardware Setup，选 USB-Blaster（如果没有，说明驱动没装好，去设备管理器看有没有黄色感叹号）。")
num("Mode 选 JTAG。点 Start。")
p("成功的标志：进度条走到 100%，窗口提示 Successful，板子上的现象当场变化。", bold=True)
table(["现象", "原因", "怎么解决"],
      [["Hardware Setup 里没有 USB-Blaster", "驱动没装", "装驱动：设备管理器 → 更新驱动 → 指向 Quartus 安装目录下的 drivers 文件夹"],
       ["Auto Detect 报错 No device found", "线没插好 / 板子没上电 / JTAG 排线反了", "换根线、检查电源、排线红边对准 1 脚"],
       ["Progress 卡在 0%", "板子没上电或锁死", "重新上电，Programmer 里先 Auto Detect 一次"]],
      widths=[6.4, 5.4, 4.6], font=9)

# ============================ 4 ============================
h1("第 4 章  第一个看得见的成果：让一只 LED 闪（12/03 任务）")
h2("4.1  为什么先做这个")
p("因为整个设计的所有时间都是从 6MHz 时钟数出来的。如果板上实际给的不是 6MHz（比如开关拨到了别的档位），"
  "那么 6 秒会变成 60 秒，等待费就会算错——而这种错极难查，因为代码看起来完全没问题。")
p("所以先花半天，用最简单的一个实验把“时钟”这件事钉死。")
h2("4.2  具体怎么做（照着做 20 分钟）")
num("新建工程：File → New Project Wizard → 目录随便建一个 lab1 → 器件选 EPF10K20TC144-3。")
num("加文件：Project → Add/Remove Files，选 taxi_meter/lab/blink_top.v。")
num("编译：Processing → Start Compilation，确认 0 errors。")
num("分配引脚：只分配两个信号就够了——clk 接时钟脚（先试 PIN_55），rst_n 接一个拨码开关（比如 A7 = PIN_83），"
    "led 接一个 LED（比如 X7 = PIN_118）。")
num("下载：Tools → Programmer → Start。")
num("用手机秒表：数 LED 完成 10 次“亮-灭”。")
h2("4.3  怎么判断结果")
table(["你数到的", "说明", "下一步"],
      [["10 次正好 10 秒", "时钟就是 6MHz，这一档开关是对的", "记下来：以后就用这个档位"],
       ["10 次用了 60 秒（慢了 6 倍）", "板上这一档其实是 1MHz", "换 CLK2/CLK3/CLK4 另一个档再试"],
       ["闪得飞快（几乎连成一片）", "这一档频率比 6MHz 高", "换档"],
       ["完全不亮", "引脚错 / LED 是低电平点亮 / 复位没松开", "先查复位，再把 led 取反试试"]],
      widths=[6.0, 6.4, 4.4], font=9)
p("把结果写进 doc/硬件配置记录.md：器件型号、时钟引脚号、开关档位、LED 是高点平还是低电平点亮。", bold=True)

# ============================ 5 ============================
h1("第 5 章  每日任务卡（12/02 → 12/18）")
p("每天只做一张卡。卡片里【A 做】【B 做】是并行的，不用互相等；最后一起对照“今天算完成”那一栏。")

cards = [
    ("12/02（周三）选题落地 + 工程跑通",
     ["找学习委员把“出租车计价器”报上名（同题最多 2 组，先到先得）",
      "建共享文件夹：rtl / tb / doc / fig / video",
      "通读第 1 章，能用自己的话讲清三条计费规则"],
     ["双击 taxi_meter.qpf 打开工程，确认器件是 EPF10K20TC144-3",
      "编译一次，看到 0 errors，截图存 fig/",
      "照板子丝印把 pin_assign.tcl 里的【待确认】填掉"],
     "Quartus 里 0 errors 的截图 + 引脚表填完"),

    ("12/03（周四）时钟定位（用第 4 章的方法）",
     ["做 blink_top.v 实验，读代码并给 B 解释“为什么数 3,000,000 次是半秒”",
      "记录：时钟引脚号、开关档位、LED 极性"],
     ["拨 CLK1~CLK4 四个三档开关，配合秒表找出让 LED 正好 1Hz 的那一档",
      "写 doc/硬件配置记录.md（型号/频率/档位/引脚表）"],
     "秒表 10 次 = 10 秒，配置记录写完"),

    ("12/04（周五）数码管点亮",
     ["用 seg7_scan 显示固定串 12345678；根据现象调三个参数：SEG_ACTIVE_LOW / AN_ACTIVE_LOW / AN_REVERSE",
      "给 B 解释“动态扫描”为什么看起来像同时亮（视觉暂留）"],
     ["下载后描述现象：全不亮 / 全亮 / 缺段 / 左右相反，逐条回报",
      "对照第 6 章第 1 组故障表定位"],
     "8 位都显示 12345678，不闪，小数点对"),

    ("12/05（周六）按键消抖",
     ["把 5 个按键经 key_debounce 接到 5 个 LED",
      "解释“为什么要打两拍 + 等 20ms”"],
     ["每个键按 20 次，统计“没反应”和“跳两下”的次数（都应该是 0）"],
     "按一次亮一次，松手灭，20 次不出错"),

    ("12/06（周日）显示通路（先用假数据）",
     ["顶层显示装配：金额 4 位 + 右组 4 位、小数点位置、前导零消隐、K4 翻页"],
     ["用假数据核对 3 组：8.0/0.0、123.4/12.3、0.5/1.5，各拍一张照片"],
     "3 组显示和期望完全一致"),

    ("12/07（周一）计费核心（上）",
     ["读懂 fare_engine 四个状态各在等什么；跑测试用例 T1–T6",
      "把 [OK]/[FAIL] 结果截图"],
     ["拿边界用例表，在板上按前 6 条，逐行填“实际显示”",
      "任何一行不符，写 bug 卡：操作 / 现象 / 怀疑哪个模块 / 怎么复现"],
     "用例 T1–T6 全过（含 3 公里边界、第 61 脉冲跳价）"),

    ("12/08（周二）计费核心（下）",
     ["跑用例 T7–T11（等待计费、冻结、清零、自动等待、自动里程）"],
     ["板测对应 5 条"],
     "11 条用例全部 [OK]"),

    ("12/09（周三）必做联调（里程碑 M2）",
     ["顶层集成，查跨模块问题（按键脉宽、显示与计费互相干扰）"],
     ["对照题目原文，完整走一遍必做 4 条，并录第一版视频"],
     "必做 4 条在板子上逐条演示通过"),

    ("12/10（周四）选做项：等候费",
     ["等待计时：每 6 秒 +0.1 元、等待时间 +0.1 分钟；恢复行驶"],
     ["用秒表核对：6 秒后金额跳 0.1；满 1 分钟正好 +1.0 元"],
     "等 1 分钟金额 +1.0 元"),

    ("12/11（周五）两个加分项（里程碑 M3）",
     ["低速自动等待：12 秒没有里程脉冲就自动进等待计费，来脉冲自动恢复"],
     ["里程双模式：SW0 拨上去自动模拟 40km/h（4.5 秒一个脉冲）；K3 单步 +50 米"],
     "两个加分项各自独立演示一次，各录 20 秒视频"),

    ("12/12（周六）仿真波形（报告硬性要求）",
     ["出 4 张波形：顶层状态转换 / 计费跳变 / 按键消抖 / 数码管扫描",
      "每张图配 3 行文字解读（写清“谁在什么时候变成什么”）"],
     ["整理 fig/ 目录，统一命名 fig01_xxx.png；检查图片清晰度"],
     "4 张波形 + 4 段解读文字"),

    ("12/13（周日）视频与照片",
     ["写视频脚本：先演示必做（2 分钟），再演示加分（1 分钟）"],
     ["按脚本拍摄：光要足、手要稳、数码管数字要能看清、旁白说清在验证什么"],
     "2 段视频能播放、数字清晰可读"),

    ("12/14（周一）报告 1–4 章",
     ["① 题目功能分析（用第 1 章的规则表扩写）② 总体模块划分（框图 + 接口表）"
      "③ 代码实现（每个模块 10 行关键代码 + 说明）④ 仿真及硬件测试结果（波形解读 + 用例表）"],
     ["第 5 章设计心得（写“我们踩过的坑”，比如引脚填反、共阳共阴搞错）",
      "图表编号、目录"],
     "第 1–4 章完稿"),

    ("12/15（周二）报告定稿（里程碑 M4）",
     ["通读全文，核对：单位有没有写错、小数点位置、引脚号、器件型号"],
     ["排版（页眉页脚、图表居中）、参考文献、错别字校对"],
     "老师 5 项要求逐条对照打勾"),

    ("12/16–12/17（周三、四）内部验收 + 缓冲",
     ["给 B 讲每个模块“干什么、为什么这么写”，B 负责挑刺"],
     ["反向给 A 挑刺；对照第 0 章的验收清单挨条检查"],
     "两个人都能脱稿讲清设计（老师会问）"),

    ("12/18（周五）提交 + 还板",
     ["打包 班级+组别.rar（含 rtl、tb、报告、fig、video），交学习委员"],
     ["归还实验板并登记"],
     "提交回执 + 还板签字"),
]

for i, (title_txt, a_list, b_list, done) in enumerate(cards, 1):
    h3("任务卡 %02d  %s" % (i, title_txt))
    t = doc.add_table(rows=2, cols=3)
    t.style = "Table Grid"
    hdr = t.rows[0].cells
    for j, txt in enumerate(["", "【A 做】你（主力）", "【B 做】搭档"]):
        hdr[j].text = ""
        run = hdr[j].paragraphs[0].add_run(txt)
        run.bold = True
        run.font.size = Pt(9)
        hdr[j].paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
        shd = OxmlElement("w:shd")
        shd.set(qn("w:val"), "clear")
        shd.set(qn("w:fill"), "D9E2F3")
        hdr[j]._tc.get_or_add_tcPr().append(shd)
    cells = t.rows[1].cells
    for j, items in enumerate([[None], a_list, b_list]):
        pass
    # A 列
    cells[1].text = ""
    for k, item in enumerate(a_list):
        par = cells[1].paragraphs[0] if k == 0 else cells[1].add_paragraph()
        run = par.add_run("%d. %s" % (k + 1, item))
        run.font.size = Pt(9)
        par.paragraph_format.space_after = Pt(3)
    # B 列
    cells[2].text = ""
    for k, item in enumerate(b_list):
        par = cells[2].paragraphs[0] if k == 0 else cells[2].add_paragraph()
        run = par.add_run("%d. %s" % (k + 1, item))
        run.font.size = Pt(9)
        par.paragraph_format.space_after = Pt(3)
    # 第一列：今日算完成 + 打勾框
    cells[0].text = ""
    par = cells[0].paragraphs[0]
    run = par.add_run("今天算完成：")
    run.bold = True
    run.font.size = Pt(9)
    par2 = cells[0].add_paragraph()
    run2 = par2.add_run(done)
    run2.font.size = Pt(9)
    par3 = cells[0].add_paragraph()
    run3 = par3.add_run("□ 已完成")
    run3.font.size = Pt(9)
    for row in t.rows:
        row.cells[0].width = Cm(4.6)
        row.cells[1].width = Cm(6.4)
        row.cells[2].width = Cm(6.0)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)

# ============================ 6 ============================
h1("第 6 章  故障对照表（出问题先查这里）")
p("这张表是整本手册最省时间的部分。按“现象”找到最可能的原因，从最简单的开始试。")

h2("6.1  数码管的问题")
table(["现象", "最可能的原因", "怎么试"],
      [["8 位全不亮", "① 位选引脚没分配 ② 共阳/共阴搞反（我们把亮的写成了灭）③ 段选引脚全错了",
        "先把 seg 全部输出 0（或全 1）看有没有反应；再统一取反试一次"],
       ["8 位全亮", "共阴/共阳反了", "把 SEG_ACTIVE_LOW 参数从 1 改成 0（或反之）"],
       ["亮但形状错（缺一段 / 多一段）", "段选 a~g 引脚和板子顺序不一致", "让数码管只点亮一段（比如只亮 a），看是哪个位置亮，逐个对应"],
       ["左右反了（数字镜像）", "位选顺序反了", "把 AN_REVERSE 参数改成 1"],
       ["数字闪烁、抖动", "扫描太慢或太快", "确认 tick_gen 是 1kHz；8 位 × 1ms = 125Hz，正常不该闪"],
       ["某一两位不亮", "那个位的引脚没分配或分错", "用自检模式（SW3）全显示 8，看不亮的是哪一位"],
       ["显示的是乱码，数字像缺笔画又重影", "位选和段选接反了", "对照 pin_assign.tcl 逐条核对"]],
      widths=[5.2, 6.4, 5.6], font=9)

h2("6.2  按键的问题")
table(["现象", "最可能的原因", "怎么试"],
      [["按了没反应", "① 引脚错 ② 极性反（板子是按下为低，我们按高电平处理）", "把 KEY_ACTIVE_LOW 参数 1↔0 试；或用 LED 直接回显按键电平"],
       ["按一次跳好几个数", "消抖没生效 / 消抖时间太短", "确认 CNT_MAX=20（20ms）；确认用的是 key_press 单脉冲而不是 key_state 电平"],
       ["一直触发（不按也在动）", "引脚悬空没上拉，或者接到了时钟脚", "检查是否接到了 clk 那根脚；换一个引脚"],
       ["按住不放会连续触发", "用了电平而不是脉冲", "只能用 key_press（按下的瞬间出一个脉冲），不能用 key_state"]],
      widths=[5.2, 6.6, 5.4], font=9)

h2("6.3  计费不对的问题")
table(["现象", "最可能的原因", "怎么试"],
      [["金额一直是 8.0 不跳", "① 里程脉冲没进来 ② 还没超过 60 个脉冲", "先按 K3 数到 61 下；用 LED 显示 pulse_cnt 看有没有在数"],
       ["不到 3 公里就加价了", "边界条件写成 >=60 而不是 >60", "看 fare_engine 里那句 (pulse_cnt + 1) > PULSE_3KM"],
       ["金额跳得比里程快", "这是正常的！计价每 50 米一跳，里程每 100 米一跳", "不用改，报告里解释一下就行（这是加分点）"],
       ["等 6 秒金额不动", "① tick_1k 不是 1kHz（时钟频率填错）② 不在 WAIT 状态", "先按 K2 确认进了等待状态（led[1] 会闪）"],
       ["6 秒太慢/太快", "CLK_HZ 参数和实际晶振不一致", "回到第 4 章重新确认时钟"],
       ["结束行程后金额还在变", "stop 没冻结，或者还在 RUN 状态", "看 state 是否变成 3（END）"]],
      widths=[5.2, 6.6, 5.4], font=9)

h2("6.4  编译与下载的问题")
table(["现象", "最可能的原因", "怎么试"],
      [["Error: Can't find design entity \"xxx\"", "模块文件名和模块名不一致，或者没加进工程", "Project → Add/Remove Files 全加进来；检查 module 名"],
       ["Error: duplicate pin assignment", "同一个引脚分配给两个信号", "在 Pins 表里搜那个引脚号，删掉重复的"],
       ["Error: Can't fit design in device", "逻辑用量超过芯片容量（EPF10K20 只有 1152 个逻辑单元）", "看编译报告里的 Logic Elements 占用；砍掉装饰性加分项"],
       ["下载成功但板子没反应", "① 引脚没重新编译 ② 下载的是旧文件", "改完引脚一定要重新 Start Compilation 再下载"],
       ["Cannot access JTAG", "USB-Blaster 驱动 / 排线 / 电源", "设备管理器看驱动；换线；重新上电"]],
      widths=[5.6, 6.2, 5.4], font=9)

# ============================ 7 ============================
h1("第 7 章  术语小词典")
table(["词", "一句话解释", "在本设计里对应什么"],
      [["时钟 / 晶振", "板子上产生固定频率方波的元件，相当于心脏跳动", "6MHz，全系统时间都从它数出来"],
       ["分频", "把快的心跳数慢，变成我们需要的时间单位", "6MHz → 1kHz 的 tick_1k"],
       ["计数器", "每来一个时钟加 1 的寄存器，加满就清零", "数秒、数里程、数 6 秒"],
       ["状态机", "用几个“状态”描述系统当前处境，并按规则切换", "待机/行驶/等待/结束 4 个状态"],
       ["消抖", "消除机械按键的抖动，让一次按下只算一次", "key_debounce.v"],
       ["上升沿 / 边沿检测", "电平从 0 变 1 的那一瞬间", "按键按下、里程脉冲到来"],
       ["BCD 码", "用 4 位二进制表示一个十进制数字（0~9）", "金额、里程都是 BCD，方便直接显示"],
       ["前导零消隐", "把没意义的高位 0 熄灭", "8.0 显示成 8.0 而不是 008.0"],
       ["动态扫描", "8 位数码管轮流点亮，靠视觉暂留看起来同时亮", "seg7_scan.v"],
       ["综合 / 编译", "把 Verilog 代码翻译成芯片内部的连线表", "Start Compilation"],
       ["引脚分配", "指定芯片的哪根脚接哪个信号", "pin_assign.tcl"],
       ["下载 / 烧录", "把编译结果写进板子的芯片里", "Programmer → Start"],
       ["仿真 / 波形", "在电脑上先跑一遍看时序对不对，不用上板", "Simulator Tool + VWF"],
       ["Testbench", "用代码写的“自动测试员”，一跑就知道对不对", "tb/tb_taxi_meter.v"]],
      widths=[3.6, 8.4, 5.0], font=9)

# ============================ 8 ============================
h1("第 8 章  报告怎么写（老师 5 条要求逐条对应）")
table(["老师的要求", "写什么", "写多少"],
      [["1. 题目功能分析", "把题目原文抄一遍，然后用表格拆成“规则 / 数值 / 边界”。再写一句“我们额外增加了什么功能”", "1～2 页"],
       ["2. 总体模块划分", "贴模块框图（6 个模块怎么连），再贴一张端口表（每个信号的方向、位宽、含义）", "2～3 页"],
       ["3. 代码实现", "每个模块写：这个模块解决什么问题 + 10 行关键代码 + 逐句解释。不要贴全部代码", "5～8 页"],
       ["4. 仿真及硬件测试结果", "4 张波形图，每张贴上后写 3 行解读；再贴边界用例表（10 条，实际结果列）；再贴板上照片", "4～6 页"],
       ["5. 设计心得", "写你们真实踩的坑：引脚填反、共阳共阴搞错、时钟档位不对…… 每个坑写“现象→原因→怎么解决”", "1～2 页"]],
      widths=[4.4, 9.6, 3.0], font=9)
p("加分的写法：在第 1 章后面加一节《本设计相对题目的改进》，列出你们多做的功能（等候费、低速自动等待、双模式激励、双页显示、前导零消隐）。"
  "老师原话是“改进优良者额外加分”，这一节就是给老师看的目录。", bold=True)

# ============================ 9 ============================
h1("第 9 章  分工速查与红线")
table(["事情", "找谁", "为什么"],
      [["代码逻辑、状态机、计时不对", "A", "逻辑层都在 ta 手里"],
       ["显示乱、按键没反应、下载失败", "B", "硬件与引脚层"],
       ["报告排版、图表、视频", "B", "A 要留时间写正文"],
       ["决定砍不砍功能", "两人一起", "涉及进度，不能一个人拍板"]],
      widths=[7.0, 3.4, 6.6], font=9)
p("三条红线（写在纸上，贴在桌子边）：", bold=True)
num("必做 4 条没跑通之前，一个加分项都不许加。")
num("12/13 还没出波形，先停写报告去补波形——报告没有波形直接掉档。")
num("绝对不要升级 Quartus、不要用新版本打开这个工程，FLEX 10K 会消失，工程报废。")
note("最后一句：两个人的项目，最怕的是“等对方”。每张任务卡的 A 栏和 B 栏都是并行的，"
     "你做 A 的时候，搭档不闲着；搭档做 B 的时候，你也别盯着他。")

doc.save(OUT)
print("saved", OUT, os.path.getsize(OUT))
