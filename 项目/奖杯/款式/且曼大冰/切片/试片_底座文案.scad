// 底座文案试片：和奖杯底座正面一样大（60×32），只有 1.2 mm 厚，用来看刻字打出来清不清楚。
// layout = 1：一行（1ST PRIZE）；layout = 2：大小两行（1ST / PRIZE）。rank = 1、2、3。
layout = 1;
rank   = 1;

FONT = "DIN Alternate:style=Bold";
W = 60; H = 32; T = 1.2; engrave = 0.6;
MAXW = 50;            // 文字最宽不超过这个数，两边各留 5 mm
$fn = 32;

ORD = ["1ST", "2ND", "3RD"];
function tw(s, size, sp) = textmetrics(text = s, font = FONT, size = size, spacing = sp).size.x;
// 三个名次用同一个字号：按最宽的那个来定
function fit(suffix, s0, sp) = min([for (o = ORD) min(s0, s0 * MAXW / tw(str(o, suffix), s0, sp))]);
module t(s, size, sp) { text(s, font = FONT, size = size, spacing = sp, halign = "center", valign = "center"); }

s_one = fit(" PRIZE", 6.5, 1.1);   // 一行版的字号
s_big = fit("", 9.5, 1.08);        // 两行版大字的字号
s_sub = 4;                          // 两行版小字的字号

module copy_2d() {
    if (layout == 1) t(str(ORD[rank - 1], " PRIZE"), s_one, 1.1);
    else { translate([0, 3.2]) t(ORD[rank - 1], s_big, 1.08); translate([0, -6.6]) t("PRIZE", s_sub, 1.35); }
}

difference() {
    linear_extrude(T) offset(r = 3) offset(delta = -3) square([W, H]);
    translate([W / 2, H / 2, T - engrave]) linear_extrude(engrave + 1) copy_2d();
}
echo(s_one = s_one, s_big = s_big, s_sub = s_sub);
