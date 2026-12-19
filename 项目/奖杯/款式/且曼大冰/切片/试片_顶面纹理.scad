// 顶面纹理试片：一小块平面 + 编号 + 一个 1ST，用来对比不同切片设置下顶面线条清不清楚。
// 每片的设置差异写在 make_顶面对比项目.py 里（J、K、L、M、N、P）。
id = "J";
FONT = "DIN Alternate:style=Bold";
W = 46; H = 26; T = 1.2; engrave = 0.6;
$fn = 32;
difference() {
    linear_extrude(T) offset(r = 3) offset(delta = -3) square([W, H]);
    translate([0, 0, T - engrave]) linear_extrude(engrave + 1) {
        translate([4, H - 4]) text(id, font = FONT, size = 4, valign = "top");
        translate([W - 5, 5]) text("1ST", font = FONT, size = 6.5, spacing = 1.08, halign = "right");
    }
}
