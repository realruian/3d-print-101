// 包豪斯版 · 原形精修：在 4 号阶梯窗沿定稿（边缘方案.scad opt = 7）上只调方法层面的参数。
// 五个开关可以任意组合（0 = 原版，1 = 精修）：
//   b  底座比例：底座 32 → 44，上半 100 → 88，总高 132 不变（底座实心段约占 1/3）
//   r  圆角加大：轮廓 R6 → R8，窗口内角跟着同心 R2 → R4（窗口角 = 轮廓角 − 边框宽）
//   t  文字网格：1ST 字号 9.5 → 6.5，底座上下边距和左右一样都是 6（= 边框 4 + 间隙 2），两组字对齐同一条内沿
//   f  字面齐平：去掉字母的高低交替，全部在同一个平面（做减法）
//   e  边的层级拉开：外沿倒角 0.8 → 1.2，窗沿台阶 0.4 不变，字边倒角 0.3 → 0.15
// 导出：openscad -D b=1 -D r=0 ... -o x.stl 原形精修.scad（立姿，正面朝 −y，底面在 z = 0）

b = 0; r = 0; t = 0; f = 0; e = 0; p = 0;
po = false;   // true = 打印姿态（背面朝下、底座朝 +y），切片用
// 下面两个要写在 include 前面：被覆盖的变量在原定义处取值，那时它们必须已经有了
step_s   = p ? 1.14 : 2.0;
tl_space = p ? 1.0 : 1.08;
include <../竖版创意三款/A款五向优化/模型源文件/边缘方案.scad>

opt = 7;   // 要写在 include 后面，才能盖过源文件里的 opt = 1
print_orientation = po;

base_h  = b ? 44 : 32;
top_h   = b ? 88 : 100;
RC      = r ? 8 : 6;
br_size = t ? 6.5 : 9.5;
corner_pad = t ? frame + margin : 5;
step_d  = f ? 0 : 0.8;
E_O     = e ? 1.2 : 0.8;
let_cham = e ? 0.15 : 0.3;

// ---------- 打印修正（p = 1），针对 4 号试打时记下的两个问题 ----------
// 问题 5：窗沿台阶外缘离外轮廓太近，两组墙在窗口靠底座的两个角重叠，堆出小凸起。
//   正面平边宽 = 边框 4 − 台阶外扩 (s + 0.4) − 外沿倒角 E_O。原版 4 − 2.4 − 0.8 = 0.8；e = 1 时只剩 0.4。
//   修正：台阶宽 s 从 2.0 收到 1.14，平边 = 4 − 1.54 − 1.2 = 1.26 mm，正好 3 道 0.42 的线
//   （薄壁宽度取线宽整数倍，避免墙重叠；出处见 方案说明.md）。
// 问题 6：QM × DB HOUSE 的小孔被填。可用宽度只有 60 − 2×6 = 48 mm，
//   修正：字号 4 → 4.4，字距 1.08 → 1.0，宽 47.4 mm，刚好放下；刻深 0.6 → 1.0，让刻槽里放得下墙。
win_prof = prof_step(step_s, 0.4, 2.5);
tl_size  = p ? 4.4 : 4;
engrave  = p ? 1.0 : 0.6;

module base_corners_2d(bh, w = width) {
    label_lines = is_list(base_tl) ? base_tl : [base_tl];
    for (i = [0 : len(label_lines) - 1])
        translate([frame + margin, bh - corner_pad - i * tl_size * 1.5])
            text(label_lines[i], font = CORNER_FONT, size = tl_size, spacing = tl_space,
                 halign = "left", valign = "top");
    translate([w - frame - margin, corner_pad])
        text(base_br, font = CORNER_FONT, size = br_size, spacing = 1.08,
             halign = "right", valign = "baseline");
}
