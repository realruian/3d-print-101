// A 款边缘方案对比（只用于在 Blender 里比较造型，不是打印文件）
// 底子：一整块外壳、一整格窗口（不要横档和窗台）、字母平顶高低交替。
//
// 2026-11-27 精选后按一套结构规则统一（见下面“结构规则”）：
//   opt = 0  参照：原来的方正结构（轮廓小角、窗口直角、外沿和窗沿 0.8 倒角，字不做圆角）
//   opt = 1  大倒角：外沿 2.0、窗沿 1.2（窗沿比外沿小一档）
//   opt = 2  小倒角：外沿、窗沿都是 0.4，锐利
//   opt = 7  阶梯窗沿：外沿 0.8，窗沿先退一级 2 mm 宽、2.5 mm 深的台阶，再进窗口
//   opt = 9  深漏斗窗沿：外沿 0.8，窗沿 2.5 大倒角（原“字浮出框”，字不再高出边框）
//   以下是早先删掉的方案，保留代码备查：3 小圆角、4 大圆角、5 外圆内锐、6 凹弧窗沿、8 影子缝
//
// 结构规则：
//   1. 前后层次：边框正面 > 侧面轮廓的最高点（正面减去外沿倒角）> 字的高面 > 字的低面 > 窗底。
//      字的高面比侧面轮廓再低 0.4 mm，从侧面看字永远藏在边框后面，不会探出来。
//   2. 间距一致：字到窗口四边、两行字之间都是 2 mm。
//   3. 边的层级：外沿 ≥ 窗沿 > 字边（9 号的大窗沿是刻意的漏斗，例外）。
//   4. 圆角同心：窗口内角 = 外轮廓角 − 边框宽。
//   5. 字跟着外框软化：笔画外角 R0.8，字面一圈 0.3 小倒角（参照不做）。
//
// 导出：openscad -D opt=7 -o E_7.stl 边缘方案.scad（打印姿态，背面朝下）

opt = 1;

// 这两行要写在 include 前面：下面覆盖的 face_z 会在原定义处取值，那时它们必须已经有了
E_O = opt == 1 ? 2.0 : opt == 2 ? 0.4 : opt == 3 ? 0.8 : (opt == 4 || opt == 5) ? 3.0 : 0.8;  // 外沿让出的量
GAP = 0.4;   // 字的高面比侧面轮廓再低多少

variant = "A";
include <../../外壳优化/直切边版/模型源文件/直切边.scad>

face_z    = depth - E_O - GAP;   // 规则 1

// 底座英文字体：Allo Bold（用户电脑里装的，2026-11-27 指定）
// 请先在本机安装 Allo Bold，OpenSCAD 按下方字体名称查找。
CORNER_FONT = "Allo:style=Bold";
row_space = margin;              // 规则 2：两行之间 = 字到边框

H       = base_h + top_h;
RC      = opt == 0 ? 0.8 : 6.0;     // 轮廓四角（参照保持原来的方正）
RW      = max(0, RC - frame);      // 窗口内角 = 外角 − 边框宽，同心（R6 − 4 = R2）
rail_t  = 1.6;
step_d  = 0.8;

// ---------- 截面：[离正面的深度 d, 往外 / 往内让出的量 g] ----------
function prof_cham(c) = [[0, c], [c, 0]];
function prof_round(r) = [for (t = [90 : -10 : 0]) [r * (1 - sin(t)), r * (1 - cos(t))]];
function prof_cove(r)  = [for (t = [0 : 10 : 90]) [r * sin(t), r * cos(t)]];
function prof_step(s, c, L) = [[0, s + c], [c, s], [L, s], [L + 0.001, c], [L + c, 0]];

outer_prof =
    opt == 3 || opt == 4 || opt == 5 ? prof_round(E_O) :
    prof_cham(E_O);

win_prof =
    opt == 0 ? prof_cham(0.8) :
    opt == 1 ? prof_cham(1.2) :
    opt == 2 ? prof_cham(0.4) :
    opt == 3 ? prof_round(0.8) :
    opt == 4 ? prof_round(2.0) :
    opt == 5 ? prof_cham(0.4) :
    opt == 6 ? prof_cove(2.5) :
    opt == 7 ? prof_step(2.0, 0.4, 2.5) :
    opt == 8 ? prof_cham(0.4) :
    prof_cham(2.5);

// ---------- 外壳：圆角矩形按截面一层层内缩，hull 成一个凸块 ----------
module rr(w, h, r) {
    if (r > 0) offset(r = r) offset(delta = -r) square([w, h]);
    else square([w, h]);
}

module shell() {
    hull() {
        linear_extrude(eps) offset(delta = -c_back) rr(width, H, RC);
        translate([0, 0, c_back]) linear_extrude(eps) rr(width, H, RC);
        for (p = outer_prof)
            translate([0, 0, depth - p[0] - eps]) linear_extrude(eps)
                offset(delta = -p[1]) rr(width, H, RC);
    }
}

// ---------- 窗口：上下两格，各自按截面开口 ----------
ry = frame + margin + row_height() + row_space;     // 上一行字的底（上半部坐标）
rail = false;   // 两行字之间的横档：用户定了不要（2026-11-27），窗口只留一整格
rows = rail ? [
    [frame, base_h + frame + margin, width - 2 * frame, ry - rail_t - frame - margin],
    [frame, base_h + ry,             width - 2 * frame, top_h - frame - ry]
] : [
    [frame, base_h + frame, width - 2 * frame, top_h - 2 * frame]   // 一整格，不要窗台：字四周都留 2 mm
];

module win_2d(r, g) {
    // 先做圆角矩形，再按同心圆往外扩 g：拐角处的倒角面也是圆的
    if (g > 0) offset(r = g) translate([r[0], r[1]]) rr(r[2], r[3], RW);
    else translate([r[0], r[1]]) rr(r[2], r[3], RW);
}

module slab(r, z, g) {
    translate([0, 0, z]) linear_extrude(eps) win_2d(r, g);
}

module window_cut(r) {
    pts = concat([[-1, win_prof[0][1]]], win_prof, [[depth - back_t, 0]]);
    for (i = [0 : len(pts) - 2])
        hull() {
            slab(r, depth - pts[i][0], pts[i][1]);
            slab(r, depth - pts[i + 1][0], pts[i + 1][1]);
        }
}

module shadow_gap() {
    // 绕整个窗口一圈：窗口外 1.4 mm 起，宽 0.8 mm，深 3 mm
    x0 = frame; y0 = base_h + frame;
    w = width - 2 * frame; h = top_h - 2 * frame;
    translate([0, 0, depth - 3]) linear_extrude(4)
        difference() {
            offset(r = 2.2) translate([x0, y0]) rr(w, h, RW);
            offset(r = 1.4) translate([x0, y0]) rr(w, h, RW);
        }
}

// ---------- 字：每个字母一个平顶，相邻字母高低交替 ----------
module step_plane(t, row_y, phase) {
    bw = text_width();
    k = row_scale(t, bw);
    st = stroke * k;
    gs = gap_letter * k;
    cw = line_counter(t, bw, st, gs);
    function gw(i) = g_stems(t[i]) * st + (g_stems(t[i]) - 1) * cw;
    function gx(i) = i == 0 ? 0 : gx(i - 1) + gw(i - 1) + gs;
    lo = face_z - step_d;
    pts = [for (i = [0 : len(t) - 1])
        let(h = (i + phase) % 2 == 0 ? face_z : lo)
        each [[gx(i), h], [gx(i) + gw(i), h]]];
    translate([frame + margin, row_y + row_height() + eps, 0]) rotate([90, 0, 0])
        linear_extrude(row_height() + 2 * eps)
            polygon(concat([[-1, 0], [-1, pts[0][1]]], pts,
                           [[bw + 1, pts[len(pts) - 1][1]], [bw + 1, 0]]));
}

module letters_flat() {
    intersection() {
        linear_extrude(face_z + eps) letters_2d();
        union() {
            step_plane(word, frame + margin + row_height() + row_space, 0);
            step_plane(word2, frame + margin, 1);
        }
    }
}

// 规则 5：外框改成圆角之后，字也跟着软化（参照 0 号不做）——
//   笔画的外角做 R0.8 圆角（端头接近半圆，和窗口 R2 内角呼应），
//   每个字母的正面一圈 0.3 mm 小倒角（和窗沿的倒角是同一套语言）。
SOFT     = opt != 0;
let_r    = 0.8;
let_cham = 0.3;

module soft_row(t, row_y, phase) {
    bw = text_width();
    k = row_scale(t, bw);
    st = stroke * k;
    gs = gap_letter * k;
    cw = line_counter(t, bw, st, gs);
    function gw(i) = g_stems(t[i]) * st + (g_stems(t[i]) - 1) * cw;
    function gx(i) = i == 0 ? 0 : gx(i - 1) + gw(i - 1) + gs;
    for (i = [0 : len(t) - 1]) {
        h = (i + phase) % 2 == 0 ? face_z : face_z - step_d;
        edged_extrude(h, let_cham) intersection() {
            offset(r = let_r) offset(delta = -let_r) letters_2d();
            translate([frame + margin + gx(i) - gs / 2, row_y - 1])
                square([gw(i) + gs, row_height() + 2]);
        }
    }
}

module letters_soft() {
    soft_row(word, frame + margin + row_height() + row_space, 0);
    soft_row(word2, frame + margin, 1);
}

module trophy() {
    difference() {
        shell();
        for (r = rows) window_cut(r);
        if (opt == 8) shadow_gap();
        translate([0, 0, depth - engrave]) linear_extrude(engrave + 1)
            base_corners_2d(base_h - seam_h);
    }
    translate([0, base_h, 0])
        if (SOFT) letters_soft(); else letters_flat();
}
