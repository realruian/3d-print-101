// 且曼 × 大冰 包豪斯版：方案对比用的简模（只看比例和构成，不是打印文件）
// 外形沿用现在的 60 × 40 × 132 mm，底座 32 mm，方便沿用打印流程。
//   opt = 1  基本形：大圆窗 + 小写几何字（参考 Kandinsky 色形问卷、Brandt 茶壶、Bayer Universal）
//   opt = 2  博朗面板：横向格栅 + 小字铭牌 + 三颗圆钮标名次（参考 SK 4、ET66、AB 1）
// 预览：openscad -D opt=1 --camera=... -o x.png 包豪斯方案预览.scad

opt = 1;
$fn = 96;

W = 60; D = 40; H = 132; BASE = 32;
BLACK  = [0.30, 0.30, 0.32];   // 预览用深灰，实物是黑色 PLA，方便看出起伏
BLUE   = [0.10, 0.27, 0.62];
RED    = [0.80, 0.13, 0.10];
YELLOW = [0.96, 0.75, 0.05];

module rbox(w, d, h, r) {
    hull() for (x = [r, w - r], y = [r, d - r]) translate([x, y, 0]) cylinder(r = r, h = h);
}

// 坐标：x 宽，y 深（y=0 是正面），z 高
module front_cut(depth) translate([0, -1, 0]) rotate([-90, 0, 0]) mirror([0, 1, 0])
    linear_extrude(depth + 1) children();

module seam() translate([-1, -1, BASE - 0.6]) cube([W + 2, 1.6, 1.2]);   // 底座分缝

// ---------------- 方案 1：基本形 ----------------
module opt1() {
    cx = W / 2; cz = 98; R = 22;
    color(BLACK) difference() {
        rbox(W, D, H, 2.5);
        front_cut(6) translate([cx, cz]) circle(R);                   // 圆窗
        seam();
        front_cut(0.8) translate([cx, BASE / 2 + 2]) text("1st", size = 9, font = "Futura:style=Medium", halign = "center", valign = "center");
    }
    // 圆窗里嵌蓝色圆片，比正面低 1.5 mm
    color(BLUE) translate([cx, 1.5, cz]) rotate([-90, 0, 0]) cylinder(r = R - 0.3, h = 4.6);
    // 两行小写字，凸起 0.8 mm
    color(BLACK) for (l = [["qieman", 62], ["dabing", 46]])
        translate([cx, 0.01, l[1]]) rotate([90, 0, 0]) linear_extrude(0.8)
            text(l[0], size = 9.5, font = "Futura:style=Medium", halign = "center", valign = "center");
    // 底座左下一个红方块（Kandinsky：方 = 红）
    color(RED) translate([7, -0.3, 7]) cube([6, 1, 6]);
}

// ---------------- 方案 2：博朗面板 ----------------
module opt2() {
    n = 15; pitch = 4.2; sw = 1.6; gx = 8;
    color(BLACK) difference() {
        rbox(W, D, H, 6);
        // 横向格栅
        for (i = [0 : n - 1]) front_cut(2.5)
            translate([gx, 64 + i * pitch]) hull() for (x = [sw / 2, W - 2 * gx - sw / 2]) translate([x, sw / 2]) circle(d = sw);
        seam();
        // 铭牌小字
        front_cut(0.6) translate([gx, 52]) text("QIEMAN × DABING", size = 3.6, font = "DIN Alternate:style=Bold");
        front_cut(0.6) translate([gx, 45]) text("QM × DB HOUSE  2026", size = 2.6, font = "DIN Alternate:style=Bold");
        // 三颗圆钮的坑
        for (k = [0 : 2]) front_cut(1.5) translate([gx + 5 + k * 10, 15]) circle(3.8);
        front_cut(0.6) translate([W - gx, 15]) text("1ST", size = 5, font = "DIN Alternate:style=Bold", halign = "right", valign = "center");
    }
    // 圆钮：微凸的圆顶，一等奖那颗是黄色
    for (k = [0 : 2]) color(k == 0 ? YELLOW : BLACK * 0.6)
        translate([gx + 5 + k * 10, 1.5, 15]) rotate([90, 0, 0])
            scale([1, 1, 0.35]) sphere(r = 3.5);
}

if (opt == 1) opt1(); else opt2();
