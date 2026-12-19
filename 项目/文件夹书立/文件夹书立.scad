// 文件夹书立（第二稿，尺寸暂定，待按实际的书确认）
// 一对两只不一样：前片 = 文件夹的前皮（矮、圆角矩形），后片 = 文件夹的后皮（高、带标签页）
// 书夹在两片中间，从正面看就是一个装着书的 Mac 文件夹
// 造型参考 MakerWorld 832300，自己重画，不含原文件网格

part = "assembly";   // "assembly" 装配预览 | "front" 前片 | "back" 后片
show_books = true;   // 装配预览里画几本示意的书
row = 70;            // 装配预览里两片之间的距离（书的总厚度）

W        = 140;  // 片宽（顺着书的进深方向）
H_back   = 185;  // 后片标签页处的高度
tab_w    = 0.45; // 标签页占宽度的比例
tab_h    = 12;   // 标签页比后片其余部分高出
H_front  = 150;  // 前片高度
t        = 5;    // 立片厚：单片受书的侧推力，做厚防弯
R        = 7;    // 轮廓圆角

tongue_l = 120;  // 压在书底下的底板长度：越长压住的书越多，越不容易翻
tongue_t = 1.6;  // 底板厚：太厚会把书垫歪，太薄会软；不低于 0.8
fingers  = 4;    // 底板分成几条，两只交错插在一起，书少的时候两只也能靠拢
finger_gap = 0.6;// 相邻两条之间的间隙
foot_l   = 14;   // 立片外侧的小脚：把翻倒的支点往外挪
foot_t   = 4;
slot_c   = 0.4;  // 让位槽比底板条每边宽出
slot_h   = 0.5;  // 让位槽比底板条高出

$fn = 64;

module round2d(r) { offset(r = -r) offset(r = 2*r) offset(r = -r) children(); }

module back_profile() {
    union() {
        round2d(R) polygon([[0,0],[W,0],[W,H_back-tab_h],[W*tab_w+16,H_back-tab_h],[W*tab_w,H_back],[0,H_back]]);
        square([W, R*2]);
    }
}
module front_profile() {
    union() {
        round2d(R) square([W, H_front]);
        square([W, R*2]);
    }
}

// 一只书立：立片占 y∈[-t,0]，底板伸向 +y，小脚伸向 -y
// odd=0 用第 0、2 条底板，odd=1 用第 1、3 条
module bookend(odd) {
    fw = W / fingers;
    difference() {
        union() {
            // 立片
            rotate([90,0,0]) linear_extrude(t) children();
            // 外侧小脚
            hull() {
                translate([0, -t - 0.1, 0]) cube([W, 0.1, foot_t]);
                translate([0, -t - foot_l, 0]) cube([W, 0.1, 1.2]);
            }
        }
        // 让位槽：对面那只的底板条从立片和小脚底下穿过去，书少时两只才能靠拢
        for (i = [0:fingers-1]) if (i % 2 != odd)
            translate([i*fw - slot_c, -t - foot_l - 1, -0.01])
                cube([fw + 2*slot_c, t + foot_l + 1.02, tongue_t + slot_h]);
    }
    // 底板（分条，末端削薄方便书推上去）
    for (i = [0:fingers-1]) if (i % 2 == odd)
        translate([i*fw + finger_gap/2, 0, 0]) hull() {
            cube([fw - finger_gap, tongue_l - 8, tongue_t]);
            translate([0, tongue_l - 0.1, 0]) cube([fw - finger_gap, 0.1, 0.6]);
        }
}

module front_piece() { bookend(0) front_profile(); }
// 后片：绕竖轴转 180°，再镜像回来，保证标签页仍在左边
module back_piece() {
    translate([0, row, 0]) mirror([0,1,0]) bookend(1) back_profile();
}

if (part == "front") color("#5db7f0") front_piece();
else if (part == "back") color("#5db7f0") back_piece();
else {
    color("#5db7f0") front_piece();
    color("#3f9fe0") back_piece();
    if (show_books) {
        bt = [22, 14, 18, 12];           // 几本示意书的厚度
        bh = [210, 185, 200, 170];       // 高
        bw = [148, 130, 140, 125];       // 进深
        for (i = [0:3]) {
            y0 = 1 + (i == 0 ? 0 : i == 1 ? bt[0] : i == 2 ? bt[0]+bt[1] : bt[0]+bt[1]+bt[2]) + i*0.8;
            color(i % 2 ? "#e8e4da" : "#cfc8b8")
                translate([4, y0, tongue_t]) cube([bw[i], bt[i], bh[i]]);
        }
    }
}
