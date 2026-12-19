// INNATE 奖杯（方案 A）—— 参数化模型（单位：毫米）
// 上半部分镂空：边框和字母是整深度的筋条，后面只留一块背板。
// 字形来自 innate_glyphs.scad（自绘：等粗笔画、圆拱）。
//
// 两种风格，改 style 切换：
//   "round"  圆润版：轮廓四角用曲率连续的圆角（苹果那种，不是普通圆弧），各条边是圆角
//   "square" 直角版：沿用最早一版（v1）的形体——轮廓四角是直角，正面两条竖边 R4、
//            分缝是一道方槽、窗口和字母是方的；只把原来的锐边都破成 45° 小倒角
//
// 建模直接用打印姿态的坐标：背面贴打印板（z = 0），正面朝上（z = depth），
// x 向右是宽，y 向上是奖杯的高。每条边打印时朝哪个方向：
//   - 轮廓的角（平行于 z 的边）：打印时是竖直的，每层都能精确走出来，形状随便做
//   - 正面一圈边（z = depth）：打印时在最上面，往里收，不会悬空
//   - 背面一圈边（z = 0）：贴打印板，只能做 45° 小倒角，做圆角底下会悬空

use <innate_glyphs.scad>
use </System/Library/Fonts/Supplemental/DIN Condensed Bold.ttf>

/* [风格] */
style = "round";   // [round, square]

/* [文字] */
word      = "INNATE";
word2     = "";        // 第二行（留空 = 只有一行，和最早的 INNATE 版一样）
// 底座文字：两行小字，居中。上面一行是英文小标题，下面一行是一句话
// 都留空时，退回成居中的一行 base_text
base_title = "INNATE · 2026";        // 小标题（英文大写，字距拉开）
base_line  = "年度作品";             // 一句话（中文 10 字以内）
base_text  = "2026";                // 旧版：居中一行

/* [整体尺寸] */
width   = 60;
depth   = 40;
base_h  = 32;   // 底座高（含分缝）
top_h   = 88;   // 上半部分高
print_orientation = false;  // true = 按打印姿态输出（背面朝下躺平）
// 排布：stack = 上下（字在上、底座在下，竖版）；side = 左右（字在左、底座在右，横版，只支持直角版）
layout  = "stack";
base_w  = 32;   // 左右排布时底座的宽度（含分缝）；这时整体宽 = width + base_w，高 = top_h

/* [上半部分] */
frame      = 4;     // 外边框宽度
stroke     = 2.6;   // 字母笔画粗细
margin     = 2.0;   // 字母与边框的间隙
gap_letter = 1.7;   // 字母之间的间隙
counter    = 2.18;  // 字母内部两根竖之间的空隙（只在两行排法里用；一行时由宽度自动算出）
back_t     = 2.4;   // 背板厚度

/* [底座] */
base_size  = 7;     // 旧版居中一行的字号
engrave    = 0.6;   // 刻入深度（3 层）
// 字号下限：刻进去的笔画至少要 0.4 mm（喷嘴宽），苹方中粗体换算下来
//   英文 size ≥ 2.5（大写字母高 2.5 mm），中文 size ≥ 2.7（字高约 3 mm）
title_size = 2.5;   // 小标题字号
line_size  = 2.7;   // 一句话字号
line_gap   = 3.2;   // 两行之间的空隙
// 另一种排版：两个角。左上角一行小字、右下角一个大字（比如 "QM × DB HOUSE" 和 "1ST"）。
// 两个都留空就不用这种排版；只要有一个不为空，就不再刻上面的 base_title / base_line。
base_tl    = "";       // 左上角小字
base_br    = "";       // 右下角大字
tl_size    = 4;        // 左上角字号
br_size    = 9.5;      // 右下角字号
corner_pad = 5;        // 文字离底座边缘的距离
CORNER_FONT = "DIN Alternate:style=Bold";
seam_h     = 1.2;   // 分缝高度

/* [背面] */
c_back = 0.4;       // 背面一圈 45° 倒角（两版相同，防象脚）

// ---------- 圆润版尺寸 ----------
// 大（轮廓四角）、中（正面一圈边、分缝角）、小（窗口沿、字母）三档。
// 窗口由外轮廓往里偏移一个边框宽度得到（同心），边框拐角处宽度不变。
se_n      = 3;     // 圆角的“方”度：2 = 普通圆弧，越大越方；3 时直边到圆角曲率连续
rd_out    = 8;     // 轮廓四角：圆角占用的长度（看起来约 R5.6）
rd_seam   = 2;     // 分缝处四个角
rd_front  = 1.2;   // 正面一圈边的圆角半径
rd_window = 0.8;   // 窗口内沿的圆角半径
rd_letter = 0.5;   // 字母顶边的圆角半径
rd_end    = 1.0;   // 字母笔画外角的圆角（端头接近半圆）
rd_seam_in = 0.3;  // 分缝比两侧圆角起点再往里缩多少

// ---------- 直角版尺寸（v1 形体 + 破边） ----------
sq_side   = 4;     // 正面两条竖边的圆角（v1 原样）；设成 0 = 不做圆角，和其他边一样只做 sq_edge 小倒角
sq_back   = 0;     // 背面两条竖边的圆角；0 = 不做圆角，只做 c_back 倒角（v1 原样）
sq_print_back = false;  // 竖版背缘优化：贴板圆角以 45° 起步，底座横槽背面连续
sq_edge   = 0.5;   // 其余锐边的 45° 倒角：轮廓四角、正面上下边、分缝边
sq_window = 0.4;   // 窗口内沿倒角
sq_letter = 0.3;   // 字母顶边倒角
sq_seam_d = 1.0;   // 分缝方槽深度（v1 原样）

R = style == "round";

$fn   = 64;
steps = 16;     // 外壳正面圆角分几段（hull 出来是连续的面，分得越多越圆）
eps   = 0.01;

// ================= 通用工具 =================

// 往内缩 / 往外扩 d：圆润版用圆形偏移；直角版用平移偏移，保持直角和 45° 斜面
module inset(d) {
    if (d <= 0) children();
    else if (R) offset(r = -d) children();
    else offset(delta = -d) children();
}
module grow(d) {
    if (d <= 0) children();
    else if (R) offset(r = d) children();
    else offset(delta = d) children();
}

// 边的截面：第 i 层（0..steps）离顶面的下沉量和往内缩的量
function edge_profile(e, i) =
    let(a = 90 * i / steps)
    R ? [e - e * sin(a), e * (1 - cos(a))]   // 圆角
      : [e - e * i / steps, e * i / steps];  // 45° 倒角

// 边缘工具：圆润版是上半个球（圆角），直角版是 45° 圆锥（倒角）。底面是平的，不会伸到 z < 0。
module edge_tool(e) {
    if (R) intersection() { sphere(e, $fn = 24); translate([-e, -e, 0]) cube(2 * e); }
    else cylinder(h = e, r1 = e, r2 = 0, $fn = 24);
}

// 2D 图形拉伸到 h，顶边做一圈连续的圆角 / 倒角：
// 先往里缩 e、拉伸到 h - e，再用边缘工具“滚”一圈（minkowski），侧面回到原位，顶边变成圆角 / 斜面。
// 再并上一份原样拉伸到 h - e 的实体，保证竖直的棱角保持原样（直角版的方角不会被滚圆）。
module edged_extrude(h, e) {
    linear_extrude(h - e) children();
    minkowski() {
        linear_extrude(h - e) offset(delta = -e) children();
        edge_tool(e);
    }
}

// ================= 圆润版的外形 =================

// 一个角的点：角点在 (px, py)，sx/sy 指向矩形内部，L 为圆角占用的长度
function corner_pts(px, py, sx, sy, L, rev) =
    let(ts = [for (i = [0 : 16]) 90 * i / 16],
        t2 = rev ? [for (i = [len(ts) - 1 : -1 : 0]) ts[i]] : ts)
    [for (t = t2)
        let(a = pow(cos(t), 2 / se_n), b = pow(sin(t), 2 / se_n))
        [px + sx * (L - L * a), py + sy * (L - L * b)]];

// 轮廓：w x h，下面两个角 cb，上面两个角 ct
module outline(w, h, cb, ct) {
    polygon(concat(
        corner_pts(0, 0,  1,  1, cb, false),
        corner_pts(w, 0, -1,  1, cb, true),
        corner_pts(w, h, -1, -1, ct, false),
        corner_pts(0, h,  1, -1, ct, true)));
}

// 软边块：正面一圈圆角，背面一圈倒角。轮廓是凸的，直接 hull。
module round_block(w, h, cb, ct) {
    hull() {
        linear_extrude(eps) offset(r = -c_back) outline(w, h, cb, ct);
        translate([0, 0, c_back]) linear_extrude(eps) outline(w, h, cb, ct);
        for (i = [0 : steps]) {
            p = edge_profile(rd_front, i);
            translate([0, 0, depth - p[0] - eps]) linear_extrude(eps)
                offset(r = -p[1]) outline(w, h, cb, ct);
        }
    }
}

// ================= 直角版的外形 =================
// 三个方向的截面各拉伸一次再求交，每条边各管各的：
//   正面看（XY）：直角矩形，四角 sq_edge 倒角
//   俯视（XZ）  ：正面两角圆角 sq_side（v1 是 R4），背面两角 c_back 倒角或圆角 sq_back
//   侧视（YZ）  ：正面上下两角 sq_edge 倒角，背面两角 c_back 倒角

module chamfer_rect(w, h, c) {
    polygon([[c, 0], [w - c, 0], [w, c], [w, h - c], [w - c, h], [c, h], [0, h - c], [0, c]]);
}

// 俯视截面（x, z）
// $sq_l / $sq_r：左、右两侧的竖边做不做圆角（左右排布时，挨着分缝的那一侧不做，只做小倒角）
$sq_l = true;
$sq_r = true;
module sq_plan_2d(w, section_depth = depth, front_radius = sq_side) {
    hull() for (side = [0, 1]) {
        on = side == 0 ? $sq_l : $sq_r;
        rb = on ? sq_back : 0;        // 背面这个角的圆角半径，0 = 只做 c_back 倒角
        rf = on ? front_radius : 0;
        translate([side * w, 0]) mirror([side, 0]) {
            if (rb > 0) {
                translate([rb, rb]) circle(rb);
                // 45° 切线与底面相交于 x = (2 - √2)R，再由 hull 接回圆弧。
                if (sq_print_back)
                    translate([rb * (2 - sqrt(2)), 0]) square([eps, eps]);
            }
            else polygon([[c_back, 0], [w / 2, 0], [w / 2, c_back], [0, c_back]]);
            if (rf > 0) translate([rf, section_depth - rf]) circle(rf);
            else polygon([[0, section_depth - sq_edge], [sq_edge, section_depth], [w / 2, section_depth], [w / 2, section_depth - sq_edge]]);
        }
    }
}

// 侧视截面（y, z）
module sq_side_2d(h, flat_low = false, flat_high = false) {
    cf = sq_edge; cb = c_back;
    polygon(concat(
        [flat_low ? [0, 0] : [cb, 0]],
        flat_high ? [[h, 0]] : [[h - cb, 0], [h, cb]],
        [[h, depth - cf], [h - cf, depth], [cf, depth], [0, depth - cf]],
        flat_low ? [] : [[0, cb]]
    ));
}

module square_block(w, h, flat_low = false, flat_high = false) {
    intersection() {
        linear_extrude(depth) chamfer_rect(w, h, sq_edge);
        translate([0, h, 0]) rotate([90, 0, 0]) linear_extrude(h) sq_plan_2d(w);
        rotate([90, 0, 90]) linear_extrude(w) sq_side_2d(h, flat_low, flat_high);
    }
}

// ================= 上半部分 =================

module window_2d() {
    if (R) offset(r = -frame) outline(width, top_h, rd_out, rd_out);   // 与外轮廓同心
    else translate([frame, frame]) square([width - 2 * frame, top_h - 2 * frame]);
}

// 两行排法里的一行：笔画、内部空隙、字母间隙都取上面的参数；
// 这一行的竖比较多、排不下时，三者按同一个比例一起缩小，黑白比例不变。
function row_scale(t, w) =
    let(n = len(t), k = g_sum([for (i = [0 : n - 1]) g_stems(t[i])]))
    min(1, w / (k * stroke + (k - n) * counter + (n - 1) * gap_letter));

module letters_2d() {
    iw = width - 2 * frame;
    ih = top_h - 2 * frame;
    bw = iw - 2 * margin;
    bh = ih - 2 * margin;
    re = R ? rd_end : 0;
    translate([frame + margin, frame + margin])
        offset(r = re) offset(delta = -re)
            if (word2 == "") line_innate(word, bw, bh, stroke, gap_letter);
            else {
                lh = (bh - margin) / 2;      // 两行之间的距离 = 字到边框的距离
                k1 = row_scale(word, bw);
                k2 = row_scale(word2, bw);
                translate([0, lh + margin]) line_innate(word, bw, lh, stroke * k1, gap_letter * k1);
                line_innate(word2, bw, lh, stroke * k2, gap_letter * k2);
            }
}

// 边框：窗口往外扩 e；外缘画大，外形交给外壳决定
module frame_2d(e = 0) {
    difference() {
        translate([-10, -10]) square([width + 20, top_h + 20]);
        grow(e) window_2d();
    }
}

module top_block() {
    e_win = R ? rd_window : sq_window;
    e_let = R ? rd_letter : sq_letter;
    intersection() {
        if (R) round_block(width, top_h, rd_seam, rd_out);
        else square_block(width, top_h, flat_low = sq_print_back && layout == "stack");
        union() {
            cube([width, top_h, back_t]);
            edged_extrude(depth, e_win) frame_2d();
            edged_extrude(depth, e_let) letters_2d();
        }
    }
}

// ================= 底座 =================

LATIN = "DIN Condensed:style=Bold";            // 旧版居中年份用
FONT  = "PingFang SC:style=Semibold";          // 底座文字：苹方中粗体（中英文都用它）

// 底座正面的排版（2D），两行居中；原点在底座左下角
module base_layout_2d(bh, t = base_title, l = base_line, w = width) {
    cap_t = title_size * 0.99;           // 英文大写字母实际高度
    cap_l = line_size * 1.1;             // 中文字实际高度
    total = (t != "" ? cap_t : 0) + (l != "" ? cap_l : 0) + (t != "" && l != "" ? line_gap : 0);
    y_bot = bh / 2 - total / 2;          // 整块文字在底座正面垂直居中
    if (l != "")
        translate([w / 2, y_bot + cap_l * 0.12])
            text(l, font = FONT, size = line_size, spacing = 1.08, halign = "center", valign = "baseline");
    if (t != "")
        translate([w / 2, y_bot + (l != "" ? cap_l + line_gap : 0)])
            text(t, font = FONT, size = title_size, spacing = 1.28, halign = "center", valign = "baseline");
}

// 两角排版（2D）；原点在底座左下角。base_tl 可以是一行字，也可以是几行（写成 ["第一行", "第二行"]）
module base_corners_2d(bh, w = width) {
    lines = is_list(base_tl) ? base_tl : (base_tl == "" ? [] : [base_tl]);
    for (i = [0 : 1 : len(lines) - 1])
        translate([corner_pad, bh - corner_pad - i * tl_size * 1.5])
            text(lines[i], font = CORNER_FONT, size = tl_size, spacing = 1.08, halign = "left", valign = "top");
    if (base_br != "")
        translate([w - corner_pad, corner_pad])
            text(base_br, font = CORNER_FONT, size = br_size, spacing = 1.08, halign = "right", valign = "baseline");
}

module base_block(w = width, bh = base_h - seam_h) {
    difference() {
        if (R) round_block(w, bh, rd_out, rd_seam);
        else square_block(w, bh, flat_high = sq_print_back && layout == "stack");
        translate([0, 0, depth - engrave]) linear_extrude(engrave + 1)
            if (base_tl != "" || base_br != "") base_corners_2d(bh, w);
            else if (base_title != "" || base_line != "") base_layout_2d(bh, w = w);
            else if (base_text != "")
                translate([w / 2, bh * 0.5])
                    text(base_text, font = LATIN, size = base_size,
                         spacing = 1.5, halign = "center", valign = "center");
    }
}

// 分缝：上下两段之间的“脖子”，背面贴打印板不缩（避免在底面悬空）。
//   圆润版：两侧缩到圆角起点再往里一点，正面缩到圆角以下再往里一点
//   直角版：v1 的方槽，两侧和正面都往里缩 sq_seam_d，正面两角跟着 R4 走
module seam_neck() {
    y0 = base_h - seam_h - eps;
    hh = seam_h + 2 * eps;
    if (R) {
        sx = rd_seam + rd_seam_in;
        translate([sx, y0, 0]) cube([width - 2 * sx, hh, depth - rd_front - rd_seam_in]);
    } else if (sq_print_back) {
        // 槽底沿用外壳背缘的 45° 起步和圆弧，左右各退一个槽深。
        translate([sq_seam_d, y0 + hh, 0]) rotate([90, 0, 0]) linear_extrude(hh)
            sq_plan_2d(width - 2 * sq_seam_d, depth - sq_seam_d,
                       max(0, sq_side - sq_seam_d));
    } else {
        translate([0, y0 + hh, 0]) rotate([90, 0, 0]) linear_extrude(hh)
            intersection() {
                translate([sq_seam_d, 0]) square([width - 2 * sq_seam_d, depth]);
                if (sq_side > sq_seam_d) hull() {
                    translate([sq_seam_d, 0]) square([width - 2 * sq_seam_d, eps]);
                    for (x = [sq_side, width - sq_side])
                        translate([x, depth - sq_side]) circle(sq_side - sq_seam_d);
                }
                else square([width, depth - sq_seam_d]);   // 没有竖边圆角时，分缝就是一道平直的方槽
            }
    }
}

module trophy() {
    if (layout == "side") {
        // 左右排布：字在左，底座在右，中间一道竖着的分缝；挨着分缝的两侧不做竖边圆角
        top_block($sq_r = false);
        translate([width - eps, sq_seam_d, 0])
            cube([seam_h + 2 * eps, top_h - 2 * sq_seam_d, depth - sq_seam_d]);
        translate([width + seam_h, 0, 0]) base_block(base_w - seam_h, top_h, $sq_l = false);
    } else {
        base_block();
        seam_neck();
        translate([0, base_h, 0]) top_block();
    }
}

total_w = layout == "side" ? width + base_w : width;
total_h = layout == "side" ? top_h : base_h + top_h;

// 打印姿态：背面贴板、正面朝上；再转 180°，让底座朝打印机后方（+y）。
// 切片时接缝位置设“后方”，每层的接头就都落在奖杯的底面上，立起来时看不到。
if (print_orientation)
    translate([total_w, total_h, 0]) rotate([0, 0, 180]) trophy();
else
    rotate([90, 0, 0]) trophy();   // 立起来：正面朝 -y，高度朝 +z
