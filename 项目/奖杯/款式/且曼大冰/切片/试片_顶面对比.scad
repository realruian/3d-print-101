// 小试片：用来对比不同的顶面图案 / 熨烫设置。每片左上角刻一个编号（A、B、C…），
// 在 Bambu Studio 里给每一片单独设不同的参数，打出来按编号对照。
// 字体、字距、刻深和奖杯底座完全一样。右侧留了一块空白平面，用来看顶面纹路本身。
id = "A";

FONT    = "PingFang SC:style=Semibold";
CN      = "且曼 × 大冰小屋";
EN      = "FIRST PRIZE";
cn_sizes = [3.2, 3.6, 4.0];   // 中文字号（每行左边的小数字）
en_size  = 3.6;

W = 66; T = 1.2; engrave = 0.6;
pad = 3; gap = 2.2; label_w = 7; label_s = 2.2;
$fn = 32;

function row_y(i) = i == 0 ? pad : row_y(i - 1) + cn_sizes[i - 1] * 1.1 + gap;
y_en = row_y(len(cn_sizes));
H = y_en + en_size + pad;

module rows_2d() {
    for (i = [0 : len(cn_sizes) - 1]) {
        s = cn_sizes[i];
        translate([pad, row_y(i)]) text(str(s), font = FONT, size = label_s, valign = "baseline");
        translate([pad + label_w, row_y(i) + s * 0.12]) text(CN, font = FONT, size = s, spacing = 1.08, valign = "baseline");
    }
    translate([pad, y_en]) text(id, font = FONT, size = en_size, valign = "baseline");          // 编号
    translate([pad + label_w, y_en]) text(EN, font = FONT, size = en_size, spacing = 1.28, valign = "baseline");
}

difference() {
    linear_extrude(T) offset(r = 2) offset(delta = -2) square([W, H]);
    translate([0, 0, T - engrave]) linear_extrude(engrave + 1) rows_2d();
}
echo(size = [W, H, T]);
