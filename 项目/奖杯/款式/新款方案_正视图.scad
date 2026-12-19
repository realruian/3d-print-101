// 新款式的正视图方案对比（只用于出图挑选，不是打印文件）
// 外轮廓、窗口、底座排版都直接取自主模型，和打印的那版一致；这里只换正面的字。
// 出图：openscad -D 'which="qm"' -o 图.png --imgsize=2600,2400 --projection=ortho --camera=147,125,0,0,0,0,900 --colorscheme=Tomorrow 新款方案_正视图.scad
use <../innate_trophy.scad>
use <../innate_glyphs.scad>

which = "qm";   // qm = 且曼学院，db = 大冰小屋，mix = 上行且曼 + 下行大冰（只有 tune 模式）
rank  = "一等奖"; // 底座上的名次：一等奖 / 二等奖 / 三等奖（或 第一名 …）
mode  = "all";  // all = 七个方案总览，tune = 全拼两行的三档空隙对比，height = 全拼两行、INNATE 的字重和空隙、三档高度，base = 底座小字（居中）的三档大小

CN    = which == "qm" ? "且曼学院" : "大冰小屋";
PY1   = which == "db" ? "DABING"   : "QIEMAN";     // 上行
PY2   = which == "qm" ? "XUEYUAN"  : which == "db" ? "XIAOWU" : "DABING";   // 下行
AB    = which == "qm" ? "QMXY"     : "DBXW";       // 首字母缩写

W = 60; TH = 88; BH = 32; SEAM = 1.2; F = 4; M = 2;
RD_OUT = 8; RD_SEAM = 2;
BW = W - 2 * F - 2 * M;      // 字的可用宽度 48
BHH = TH - 2 * F - 2 * M;    // 字的可用高度 76
CNFONT = "PingFang SC:style=Semibold";

$fn = 48;
INK = "#1c1c1c"; PLATE = "#cfcfcf"; PAPER = "#f8f8f8";

// 拉丁字母：和主模型一样，笔画外角倒圆
module latin(t, w, h, s, g = undef) {
    re = min(1.0, s * 0.38);
    offset(r = re) offset(delta = -re) line_innate(t, w, h, s, g);
}

// 一个汉字放进 w x h 的格子。fit = true 拉伸到刚好填满；false 保持原比例、居中
module hanzi(c, w, h, fit = false, font = CNFONT) {
    tm = textmetrics(c, size = 10, font = font);
    sx = w / tm.size[0]; sy = h / tm.size[1];
    k = min(sx, sy);
    if (fit) scale([sx, sy]) translate(-tm.position) text(c, size = 10, font = font);
    else translate([(w - tm.size[0] * k) / 2, (h - tm.size[1] * k) / 2])
        scale(k) translate(-tm.position) text(c, size = 10, font = font);
}

// 外壳 + 底座文字；children 是正面的字，原点在字区左下角
module trophy_front(title, line, th = TH) {
    bh = BH - SEAM;
    color(PLATE) translate([0, BH, -0.5]) linear_extrude(0.2) outline(W, th, RD_SEAM, RD_OUT);
    color(INK) linear_extrude(1) {
        difference() {
            outline(W, bh, RD_OUT, RD_SEAM);
            base_layout_2d(bh, title, line);
        }
        translate([0, BH]) difference() {
            outline(W, th, RD_SEAM, RD_OUT);
            offset(r = -F) outline(W, th, RD_OUT, RD_OUT);
        }
        translate([F + M, BH + F + M]) children();
    }
    color(PAPER) translate([0, 0, 0.5]) linear_extrude(0.2) base_layout_2d(bh, title, line);
}

module label(n, t) {
    color(INK) {
        translate([W / 2, -11]) text(n, font = "PingFang SC:style=Semibold", size = 6, halign = "center");
        translate([W / 2, -19]) text(t, font = "PingFang SC:style=Regular", size = 3.6, halign = "center");
    }
}

T_PY = str(PY1, " · 2026");

// 1 全拼一行：和 INNATE 那版同一种排法
module p1() { trophy_front("2026", CN) latin(PY1, BW, BHH, 2.4, 1.7); }
// 2 缩写一行：四个字母，更宽更粗
module p2() { trophy_front(T_PY, CN) latin(AB, BW, BHH, 3.2, 2.4); }
// 3 全拼两行
module p3() {
    s = 2.0; g = 1.5; gap = 3; lh = (BHH - gap) / 2;
    trophy_front("2026", CN) {
        translate([0, lh + gap]) latin(PY1, BW, lh, s, g);
        latin(PY2, BW, lh, s, g);
    }
}
// 4 缩写两行：每行两个大字母
module p4() {
    s = 4.0; g = 3.2; gap = 3.6; lh = (BHH - gap) / 2;
    trophy_front(T_PY, CN) {
        translate([0, lh + gap]) latin(str(AB[0], AB[1]), BW, lh, s, g);
        latin(str(AB[2], AB[3]), BW, lh, s, g);
    }
}
// 5 中文田字格，拉长填满窗口
module p5() {
    g = 2.6; cw = (BW - g) / 2; ch = (BHH - g) / 2;
    trophy_front(T_PY, "年度作品") for (i = [0 : 3])
        translate([(i % 2) * (cw + g), (1 - floor(i / 2)) * (ch + g)]) hanzi(CN[i], cw, ch, true, "PingFang SC:style=Medium");
}
// 6 中文田字格（原比例）+ 下面一行全拼
module p6() {
    g = 2.4; cw = (BW - g) / 2; top = 2 * cw + g; gap = 3.4; lh = BHH - top - gap;
    trophy_front("2026", "年度作品") {
        for (i = [0 : 3])
            translate([(i % 2) * (cw + g), lh + gap + (1 - floor(i / 2)) * (cw + g)]) hanzi(CN[i], cw, cw);
        latin(PY1, BW, lh, 2.0, 1.6);
    }
}
// 7 中文竖排四个字
module p7() {
    g = 2.0; ch = (BHH - 3 * g) / 4;
    trophy_front(T_PY, "年度作品") for (i = [0 : 3])
        translate([(BW - ch) / 2, (3 - i) * (ch + g)]) hanzi(CN[i], ch, ch);
}

DX = 78; DY = 150;
if (mode == "all") {
translate([0, DY])      { p1(); label("1", str("全拼一行  ", PY1)); }
translate([DX, DY])     { p2(); label("2", str("缩写一行  ", AB)); }
translate([2 * DX, DY]) { p3(); label("3", str("全拼两行  ", PY1, " / ", PY2)); }
translate([3 * DX, DY]) { p4(); label("4", str("缩写两行  ", AB[0], AB[1], " / ", AB[2], AB[3])); }
translate([0.5 * DX, 0]) { p5(); label("5", "中文田字格 · 拉长填满"); }
translate([1.5 * DX, 0]) { p6(); label("6", "中文田字格 + 全拼"); }
translate([2.5 * DX, 0]) { p7(); label("7", "中文竖排"); }
}

// ---------- 方案 3 微调：空隙三档 ----------
// 所有空隙用同一个宽度 g：字到边框、上下两行之间、竖条和竖条之间。
// 窗口宽度固定，所以空隙定了以后，每一行的笔画粗细是反算出来的（字母多的那行略细）。
// 字的外缘再按窗口的圆角裁一下，四个角上的字不会碰到边框。
module p3t(g, th = TH) {
    bw = W - 2 * F - 2 * g; bh = th - 2 * F - 2 * g; lh = (bh - g) / 2;
    s1 = line_stroke(PY1, bw, g); s2 = line_stroke(PY2, bw, g);
    trophy_front("2026", which == "mix" ? rank : str(CN, " · ", rank), th)
        translate([-F - M, -F - M]) intersection() {
            offset(r = -F - g) outline(W, th, RD_OUT, RD_OUT);
            translate([F + g, F + g]) {
                translate([0, lh + g]) latin(PY1, bw, lh, s1);
                latin(PY2, bw, lh, s2);
            }
        }
}
function r2(x) = round(x * 100) / 100;
module tune(n, g) {
    bw = W - 2 * F - 2 * g;
    p3t(g);
    label(n, str("空隙 ", g, " mm"));
    color(INK) translate([W / 2, -25])
        text(str("笔画  上行 ", r2(line_stroke(PY1, bw, g)), "  下行 ", r2(line_stroke(PY2, bw, g)), " mm"),
             font = "PingFang SC:style=Regular", size = 3.0, halign = "center");
}
GAPS = [1.2, 1.0, 0.8];
if (mode == "tune")
    for (i = [0 : 2]) translate([i * DX, 0]) tune(["A", "B", "C"][i], GAPS[i]);

// ---------- INNATE 的比例 + 高度三档 ----------
// 字重和空隙照搬打印的那版 INNATE：笔画 2.6、字母内部空隙 2.18、字母间隙 1.7、字到边框 2 mm。
// 一行的竖数比 INNATE 多时（比如 QIEMAN 里的 M 多一根竖），这一行的笔画和空隙按同一个比例一起缩小，黑白比例不变。
S0 = 2.6; C0 = 2.18; G0 = 1.7;
function n_stems(t) = g_sum([for (i = [0 : len(t) - 1]) g_stems(t[i])]);
function row_k(t, bw) = min(1, bw / (n_stems(t) * S0 + (n_stems(t) - len(t)) * C0 + (len(t) - 1) * G0));
module row_ref(t, bw, lh) { k = row_k(t, bw); latin(t, bw, lh, S0 * k, G0 * k); }
module p3r(th = TH) {
    bw = W - 2 * F - 2 * M; lh = (th - 2 * F - 3 * M) / 2;
    trophy_front("2026", which == "mix" ? rank : str(CN, " · ", rank), th) {
        translate([0, lh + M]) row_ref(PY1, bw, lh);
        row_ref(PY2, bw, lh);
    }
}
HEIGHTS = [88, 100, 112];   // 上半部分的高度（底座 32 不变）
if (mode == "height")
    for (i = [0 : 2]) translate([i * DX, 0]) {
        p3r(HEIGHTS[i]);
        label(["A", "B", "C"][i], str("总高 ", BH + HEIGHTS[i], " mm"));
        color(INK) translate([W / 2, -25])
            text(str("笔画  上行 ", r2(S0 * row_k(PY1, BW)), "  下行 ", r2(S0 * row_k(PY2, BW)), " mm"),
                 font = "PingFang SC:style=Regular", size = 3.0, halign = "center");
    }

// ---------- 底座小字方案（且曼 + 大冰，总高 132） ----------
// front2：children(0) 是正面的字（原点在字区左下角），children(1) 是底座上刻的图形（原点在底座左下角）
module front2(th) {
    bh = BH - SEAM;
    color(PLATE) translate([0, BH, -0.5]) linear_extrude(0.2) outline(W, th, RD_SEAM, RD_OUT);
    color(INK) linear_extrude(1) {
        difference() { outline(W, bh, RD_OUT, RD_SEAM); children(1); }
        translate([0, BH]) difference() {
            outline(W, th, RD_SEAM, RD_OUT);
            offset(r = -F) outline(W, th, RD_OUT, RD_OUT);
        }
        translate([F + M, BH + F + M]) children(0);
    }
    color(PAPER) translate([0, 0, 0.5]) linear_extrude(0.2) children(1);
}
module rows(th) {
    bw = W - 2 * F - 2 * M; lh = (th - 2 * F - 3 * M) / 2;
    translate([0, lh + M]) row_ref("QIEMAN", bw, lh);
    row_ref("DABING", bw, lh);
}
// 底座排版规则（四个方案共用）：
//   - 英文一行为主（苹方中粗体大写，字距拉开），下面一行中文小字带时间
//   - 左右边界对齐正面字母的左右边（离奖杯边 6 mm，宽 48 mm）
//   - 两行作为一个整体，在底座正面垂直居中；两行之间的距离固定
EN   = "FIRST PRIZE";
CNA  = "且曼 × 大冰小屋";
DATE = "";             // 时间不要了；填上就会接在中文后面
CNL  = DATE == "" ? CNA : str(CNA, " · ", DATE);
FE   = "PingFang SC:style=Semibold";   // 英文也用苹方
FC   = "PingFang SC:style=Semibold";
BHF  = BH - SEAM;      // 底座正面高度 30.8
X0   = F + M;          // 左边界 6
TW   = W - 2 * X0;     // 版心宽度 48
CN_S = 2.7;            // 中文字号（刻字的下限）
CN_SP = 1.0;           // 中文字距（不额外拉开，整行约 44 mm）
LGAP = 2.2;            // 两行之间的距离

function tm(txt, size, font, sp) = textmetrics(txt, size = size, font = font, spacing = sp);
// 让一行字的墨迹宽度正好等于 w，需要多大的字距
function fit_sp(txt, size, font, w) =
    let(w1 = tm(txt, size, font, 1).size[0], w2 = tm(txt, size, font, 2).size[0]) 1 + (w - w1) / (w2 - w1);
// 按墨迹定位的一行字：ha = left / center / right，x 是左边、中线或右边；y 是墨迹底边
// vref：用另一段文字来定上下位置（同一行里的几段字共用一条基线）
module tline(txt, size, font, sp, x, y, ha, vref = undef) {
    m = tm(txt, size, font, sp);
    mv = vref == undef ? m : tm(vref, size, font, sp);
    dx = ha == "left" ? x - m.position[0] : ha == "right" ? x - m.position[0] - m.size[0] : x - m.position[0] - m.size[0] / 2;
    translate([dx, y - mv.position[1]]) text(txt, size = size, font = font, spacing = sp);
}
// 两行一组：英文在上、中文在下，整体垂直居中。
// ha = left / center：两行都按它对齐；ha = "justify"：英文拉开字距撑满版心，中文靠左、时间靠右。
// rule > 0 时两行之间加一条细线
module base_pair(en_size, ha, rule = 0, cn_size = CN_S, cn_sp = cn_sp) {
    en_sp = ha == "justify" ? fit_sp(EN, en_size, FE, TW) : 1.3;
    he = tm(EN, en_size, FE, en_sp).size[1];
    hc = tm(CNL, cn_size, FC, cn_sp).size[1];
    gap = rule > 0 ? LGAP * 2 + rule : LGAP;
    y0 = (BHF - (he + gap + hc)) / 2;
    if (ha == "justify") {
        tline(CNA, cn_size, FC, cn_sp, X0, y0, "left", CNL);
        tline(DATE, cn_size, FC, cn_sp, X0 + TW, y0, "right", CNL);
        tline(EN, en_size, FE, en_sp, X0, y0 + hc + gap, "left");
    } else {
        x = ha == "left" ? X0 : W / 2;
        tline(CNL, cn_size, FC, cn_sp, x, y0, ha);
        tline(EN, en_size, FE, en_sp, x, y0 + hc + gap, ha);
    }
    if (rule > 0) translate([X0, y0 + hc + LGAP]) square([TW, rule]);
}
EN_SIZES = [4.2, 3.6, 3.6];   // 英文字号
// 中文字距：前两档不拉开；第三档拉开到和英文一样宽
CN_SPS   = [CN_SP, CN_SP, fit_sp(CNL, CN_S, FC, tm(EN, 3.6, FE, 1.3).size[0])];
BNOTES   = ["英文 4.2 / 中文 2.7 mm", "英文 3.6 / 中文 2.7 mm", "英文 3.6 / 中文 2.7，两行等宽"];
if (mode == "base") {
    echo(cn_w = tm(CNL, CN_S, FC, CN_SP).size[0], en_w = [for (z = EN_SIZES) tm(EN, z, FE, 1.3).size[0]], cn_sps = CN_SPS);
    for (i = [0 : 2]) translate([i * DX, 0]) {
        front2(100) {
            rows(100);
            base_pair(EN_SIZES[i], "center", 0, CN_S, CN_SPS[i]);
        }
        label(["A", "B", "C"][i], BNOTES[i]);

    }
}
