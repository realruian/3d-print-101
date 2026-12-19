// 球形屏幕支架（方案 B：90° 转接头）
// 造型参考：Womp「给 Grok Bot 装了个身体」—— 哑光黑球 + 小圆底座 + 正面圆窗
// 屏幕：Waveshare ESP32-S3-Touch-AMOLED-1.75C（官方尺寸：外壳 φ55 × 15.05，玻璃 φ48.96，显示区 φ43.76）
// 坐标：X 左右，Y 前后（+Y = 屏幕朝向），Z 向上，Z=0 是桌面。单位 mm。
//
// 结构：两件
//   前盖：球的前部，带 φ50 圆窗，屏幕从后面放进前盖的槽里
//   后体：球的其余部分 + 小圆底座；下方一条直通道从球后下方通到转接头（插头从后面插进去）

/* ===== 屏幕（1.75C 官方尺寸）===== */
scr_d   = 55;      // 外壳直径
scr_t   = 15.05;   // 外壳厚度
glass_d = 48.96;   // 黑色玻璃直径

/* ===== 90° 转接头（买到后量了改这里）===== */
ad_w     = 13;     // 宽（和插头宽边同向，左右方向）
ad_t     = 9;      // 厚
ad_drop  = 8;      // 屏幕下沿 到 母口中心 的距离
ad_back  = 18;     // 母口那一段往后伸多长（从母口中心算）
ad_front = 5;      // 转接头往前凸出母口中心多少

/* ===== 插头/线（雷电 4）===== */
plug_w = 13.5; plug_t = 8.5; plug_len = 38;
clr    = 1.0;      // 通道单边间隙

/* ===== 造型 ===== */
D       = 100;     // 球直径
win_d   = 50;      // 正面圆窗直径（略大于玻璃，只露黑玻璃）
recess  = 3;       // 屏幕玻璃面比窗口平面往里缩多少（= 窗沿厚度）
tilt    = 34;      // 屏幕后仰角（按 1.8 m 坐姿、屏幕离眼 60–70 cm 推算，屏幕正对视线）
foot_d  = 56;      // 底座直径
foot_h  = 12;      // 底座高度
foot_r  = 2;       // 底座上沿圆角
gap     = 0.3;     // 屏幕槽单边间隙

show = 0;  // 0 = 组装预览；1 = 前盖（打印摆放：分界面朝下）；2 = 后体（打印摆放：底座朝下）；3 = 剖面；4 = 碰撞检查（应为空）；5 = 卡扣剖面；6/7 = 卡扣检查（应为空）

$fn = 160;
R  = D / 2;
n  = [0, cos(tilt), sin(tilt)];     // 屏幕朝向
up = [0, -sin(tilt), cos(tilt)];    // 屏幕平面内“向上”
dn = -up;
Zs = foot_h + sqrt(R * R - (foot_d / 2) * (foot_d / 2));   // 球心高度：球刚好坐进底座上沿
S  = [0, 0, Zs];
dW = sqrt(R * R - (win_d / 2) * (win_d / 2));               // 球心到窗口平面
F  = S + (dW - recess) * n;                                 // 玻璃面中心
C  = F - (scr_t / 2) * n;                                   // 屏幕中心
P0 = C - (scr_d / 2) * up;                                  // USB 口（屏幕下沿正中）
Q  = P0 + ad_drop * dn;                                     // 转接头母口中心
split = C - (scr_t / 2 + 1) * n;                            // 前盖/后体分界面（屏幕背面再往后 1 mm）

echo(str("球 φ", D, "，球心高 ", Zs, "，总高 ", Zs + R, " mm"));

// 把局部坐标（x 左右，局部 +Y = up，局部 +Z = n 朝前）放到 p 点
module frame(p) multmatrix([[1, 0, 0, p[0]], [0, up[1], n[1], p[1]], [0, up[2], n[2], p[2]], [0, 0, 0, 1]]) children();

module ball() translate(S) sphere(r = R);
module foot()
    hull() {
        cylinder(d = foot_d, h = foot_h - foot_r);
        translate([0, 0, foot_h - foot_r]) rotate_extrude() translate([foot_d / 2 - foot_r, 0]) circle(r = foot_r, $fn = 32);
    }

// 屏幕槽：从玻璃面往后，外壳直径 + 间隙；前面窗口 φwin_d 打穿，窗沿内侧做 45° 斜面（打印不用支撑）
module screen_pocket() frame(F) {
    translate([0, 0, -scr_t - 20]) cylinder(d = scr_d + 2 * gap, h = scr_t + 20);
    cylinder(d1 = scr_d + 2 * gap, d2 = win_d, h = (scr_d + 2 * gap - win_d) / 2);
    cylinder(d = win_d, h = 40);
}
// 转接头槽（会在球前下方破出一个口——转接头“头”露出来）
module adapter_pocket() frame(Q) {
    translate([-ad_w / 2 - clr, -ad_t / 2 - clr, -ad_back]) cube([ad_w + 2 * clr, ad_t + 2 * clr + ad_drop + 2, ad_back + ad_front + 30]);
}
// 插头通道：从母口沿 -n 一直通到球后下方（出线口）
module plug_tunnel() frame(Q) {
    w = plug_w + 2 * clr; t = plug_t + 2 * clr;
    translate([-w / 2, -t / 2, -150]) linear_extrude(150 - 2) offset(r = 2) offset(delta = -2) square([w, t]);
}
module solid() union() { ball(); foot(); }
module cuts() { screen_pocket(); adapter_pocket(); plug_tunnel(); }

module front_half() frame(split) translate([-200, -200, 0]) cube(400);

/* ===== 卡扣：后体上 3 个弹性卡舌，插进前盖的卡槽 =====
   卡舌长 clip_L、厚 clip_t，钩子朝里 clip_hook；插入时卡舌往外弯，到位后钩子卡住槽里的台阶。
   钩子背面 45°，用力往外拔可以拆开。弯曲应变 ≈ 1.5·t·δ/L² ≈ 1%，PLA 可以反复拆装。 */
clip_r    = 30.6;   // 卡舌内表面所在半径（屏幕槽半径 27.8，留 2.8 mm 壁）
clip_t    = 1.4;
clip_w    = 8;
clip_L    = 10;     // 伸进前盖的长度
clip_hook = 0.8;    // 钩子高度
clip_room = 0.8;    // 卡舌外侧让位（插入时往外弯）
clip_gap  = 0.3;
clip_ang  = [90, 210, 330];   // 上、左下、右下；正下方留给转接头

module clip_tab()
    for (a = clip_ang) frame(split) rotate([0, 0, a]) {
        translate([clip_r, -clip_w / 2, -3]) cube([clip_t, clip_w, clip_L + 3]);
        // 钩子：背面 45°（卡住/可拔），前端 45° 导向斜面
        rotate([90, 0, 0]) linear_extrude(height = clip_w, center = true)
            polygon([[clip_r + 0.01, clip_L - 2.6], [clip_r - clip_hook, clip_L - 1.8],
                     [clip_r - clip_hook, clip_L - 1.0], [clip_r + 0.01, clip_L - 0.2]]);
    }
module clip_slot()
    for (a = clip_ang) frame(split) rotate([0, 0, a]) {
        w = clip_w + 2 * clip_gap;
        // 卡舌通道（外侧留弯曲空间）
        translate([clip_r - clip_gap, -w / 2, -1]) cube([clip_t + clip_gap + clip_room, w, clip_L + 0.6 + 1]);
        // 钩子落位区：台阶在 z = clip_L - 2.7
        translate([clip_r - clip_hook - clip_gap, -w / 2, clip_L - 2.7]) cube([clip_hook + clip_gap + 0.01, w, 3.3]);
    }

module front_cap() difference() { intersection() { solid(); front_half(); } cuts(); clip_slot(); }
module rear_body() union() { difference() { solid(); front_half(); cuts(); } clip_tab(); }

// 打印摆放：前盖把分界面朝下贴平台
module front_cap_print()
    multmatrix([[1, 0, 0, 0], [0, up[1], up[2], 0], [0, n[1], n[2], 0], [0, 0, 0, 1]])
        translate(-split) front_cap();

// 示意件
module screen_dummy() frame(C) {
    color("#c9ccd1") translate([0, 0, -scr_t / 2]) cylinder(d = scr_d, h = scr_t);
    color("#111") translate([0, 0, scr_t / 2 - 0.2]) cylinder(d = glass_d, h = 0.4);
}
module adapter_dummy() color("#8a8f96") frame(Q) translate([-ad_w / 2, -ad_t / 2, -ad_back]) cube([ad_w, ad_t + ad_drop, ad_back + ad_front]);
module plug_dummy() color("#3a7bd5") frame(Q) {
    translate([-plug_w / 2, -plug_t / 2, -ad_back - plug_len]) cube([plug_w, plug_t, plug_len]);
    translate([0, 0, -ad_back - plug_len - 60]) cylinder(d = 6, h = 60, $fn = 24);
}

if (show == 0) {
    color("#2b2b2b") front_cap();
    color("#2b2b2b") rear_body();
    screen_dummy(); adapter_dummy(); plug_dummy();
}
else if (show == 1) front_cap_print();
else if (show == 2) rear_body();
else if (show == 4) intersection() { union() { front_cap(); rear_body(); } union() { screen_dummy(); adapter_dummy(); plug_dummy(); } }
else if (show == 6) intersection() { front_cap(); rear_body(); }   // 两件重叠（应为空）
else if (show == 7) difference() { clip_slot(); ball(); }            // 卡槽穿出球面的部分（应为空）
else if (show == 8) front_cap();   // 前盖（组装位置）
else if (show == 5) difference() {   // 过顶部卡扣的中线剖面
    union() { color("#555") front_cap(); color("#2b2b2b") rear_body(); }
    translate([0, -200, -1]) cube(400);
}
else difference() {
    union() { color("#2b2b2b") { front_cap(); rear_body(); } screen_dummy(); adapter_dummy(); plug_dummy(); }
    translate([0, -200, -1]) cube(400);
}
