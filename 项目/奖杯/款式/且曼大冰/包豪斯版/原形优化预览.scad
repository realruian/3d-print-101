// 包豪斯版 · 在原定稿外形上做优化（不重构）
// 底子：边缘方案.scad 的 opt = 7（4 号阶梯窗沿，正在试打的那版），外壳、窗口、QIEMAN / DABING 字都不动。
// 只改底座的名次标记和一处点色：
//   v = 1  黄键：去掉 1ST，换三颗 ET 66 式微凸圆钮，名次那颗黄色（参考博朗 ET 66 的黄色“=”键）
//   v = 2  单点黄：保留 1ST，只把它填成黄色（参考博朗 AB 1 闹钟只有秒针是黄色）
//   v = 3  三基本形：1ST 换成 ○ □ △ 三个小形，名次对应的那个上色（参考 Kandinsky 1923 色形问卷）
// 坐标沿用原模型：x 宽，y 高，z 深，正面在 z = depth（打印姿态，背面朝下）。

v = 1;
include <../竖版创意三款/A款五向优化/模型源文件/边缘方案.scad>
opt = 7;  // 在 include 后选择阶梯窗沿，保留预览的设计参数

BODY   = [0.30, 0.30, 0.32];   // 预览用深灰，实物黑色 PLA
YELLOW = [0.96, 0.75, 0.05];
RED    = [0.80, 0.13, 0.10];
BLUE   = [0.10, 0.27, 0.62];

base_br = v == 2 ? "1ST" : "";

dot_r = 3.4; dot_y = 9; dot_pitch = 9;
function dot_x(k) = width - frame - margin - dot_r - (2 - k) * dot_pitch;

module base_marks_2d() {
    if (v == 1) for (k = [0 : 2]) translate([dot_x(k), dot_y]) circle(dot_r + 0.3, $fn = 64);
    if (v == 3) {
        translate([dot_x(0), dot_y]) circle(dot_r, $fn = 64);
        translate([dot_x(1), dot_y]) square(2 * dot_r * 0.9, center = true);
        translate([dot_x(2), dot_y - dot_r * 0.35]) circle(dot_r * 1.25, $fn = 3);
    }
}

print_orientation = false;   // 原文件末尾会自动调用 trophy()，这里让它立着画

// 覆盖边缘方案.scad 里的 trophy()：内容照抄原版，只多出底座的名次标记
module trophy() {
    color(BODY) difference() {
        shell();
        for (r = rows) window_cut(r);
        translate([0, 0, depth - engrave]) linear_extrude(engrave + 1)
            base_corners_2d(base_h - seam_h);
        translate([0, 0, depth - 1.2]) linear_extrude(2) base_marks_2d();
    }
    color(BODY) translate([0, base_h, 0]) letters_soft();

    // v1：圆钮，微凸 0.4 mm
    if (v == 1) for (k = [0 : 2]) color(k == 0 ? YELLOW : BODY * 0.7)
        translate([dot_x(k), dot_y, depth - 1.2]) scale([1, 1, 1.6 / dot_r]) sphere(dot_r, $fn = 48);

    // v2：只把 1ST 填黄色，比正面低 0.2 mm
    if (v == 2) color(YELLOW) translate([0, 0, depth - engrave]) linear_extrude(engrave - 0.2)
        intersection() { base_corners_2d(base_h - seam_h); square([width, 15]); }

    // v3：只有圆填蓝色（一等奖），方、三角留空槽
    if (v == 3) color(BLUE) translate([0, 0, depth - 1.2]) linear_extrude(1.0)
        translate([dot_x(0), dot_y]) circle(dot_r, $fn = 64);
}
