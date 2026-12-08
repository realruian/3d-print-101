// 桌下抽屉：原版宽和长，抽屉中间加一截来加深，加自制挡块
// 原模型：MakerWorld 208980（DodoDrone，CC BY-NC-SA），网格取自其 3mf
// 加高方式：在抽屉直壁段 y = cut_y 处切开，中间插入 add_h 高的直段。
//           圆角、口沿、滑轨筋、外壳都保持原版尺寸，不做缩放。
// 坐标：x 宽，y 高（朝上是桌板），z 深（-z 是抽屉正面）
// ---------------- 参数 ----------------
add_h     = 9.5;    // 加深多少。原版横梁下净高约 22.9，+9.5 = 32.4
cut_y     = -3;     // 切开的高度（前面板和侧壁在这里都是直的）
part      = "assembly"; // assembly / drawer / case / stopper / none
travel    = 0;      // 抽屉拉出距离（装配视图用）
clr       = 0.15;   // 挡块夹口每侧余量
t_clamp   = 1.6;    // 夹子壁厚
t_leaf    = 1.2;    // 弹片厚（0.4 喷嘴三道线）
w_stop    = 20;     // 挡块宽
kink_z    = 52.0;   // 弹片开始上翘的位置（关上时在后横梁前 1 mm）
tooth_z   = 43.5;   // 挡齿前端位置，决定能拉出多少
// ---------------- 从原模型量出的尺寸 ----------------
D         = 5.8;    // 抽屉挂在滑轨上时，抽屉 y - 外壳 y
off0      = 2.55;   // 关上时，抽屉 z - 外壳 z
rim       = 8.99;   // 抽屉口沿高
bar_bot0  = 6.326;  // 外壳横梁下表面（外壳坐标）
bar_top0  = 8.757;  // 外壳顶面 = 桌板
// ---------------- 推导（抽屉坐标） ----------------
bar  = bar_bot0 + D;      // 横梁下表面
desk = bar_top0 + D;      // 桌板
function zin(y) = 56.271 + y;       // 斜后墙内表面（45°）
ux = sqrt(0.5); uy = sqrt(0.5);     // 沿斜墙向上 (z,y)
nx = -uy; ny = ux;                  // 垂直斜墙、朝抽屉内
wall_t = 3.0;                       // 斜墙垂直厚度
$fn = 32;

module drawer_orig() import("模型/原版_抽屉.stl", convexity=8);
module up()   rotate([90,0,0]) children();    // 模型 y -> scad z
module down() rotate([-90,0,0]) children();
// 上半（口沿、滑轨筋、斜墙顶）不动；下半整体下移 add_h；
// 后墙保持连续 45° 斜面（原版竖着打印，斜面不用支撑；竖直段会变成悬空平顶），
// 所以后半截底板同时前移 add_h，平底长度比原版短 add_h。
split_z = 10;   // 下半在这里分成前后两段（这一带截面沿深度方向不变）
module sec2d() projection(cut=true) translate([0,0,-cut_y]) up() drawer_orig();   // cut_y 处的截面，(x, -z)
module drawer() down() {
    intersection() { up() drawer_orig(); translate([-100,-100,cut_y]) cube([200,200,60]); }
    // 下半前段：只下移
    translate([0,0,-add_h]) intersection() { up() drawer_orig(); translate([-100,-split_z,cut_y-60]) cube([200,200,60]); }
    // 下半后段：下移并前移
    translate([0,add_h,-add_h]) intersection() { up() drawer_orig(); translate([-100,-200-split_z,cut_y-60]) cube([200,200,60]); }
    // 插入段 1：侧壁和前面板竖直延伸，斜墙外表面以外的部分切掉
    intersection() {
        translate([0,0,cut_y-add_h-0.001]) linear_extrude(height=add_h+0.002, convexity=8) sec2d();
        rotate([90,0,90]) linear_extrude(height=300, center=true)
            polygon([[-60.514-(cut_y+1), cut_y+1], [200, cut_y+1], [200, cut_y-add_h-1], [-60.514-(cut_y-add_h-1), cut_y-add_h-1]]);
    }
    // 插入段 2：后墙沿 45° 斜着延伸
    translate([0,0,cut_y-add_h-0.001]) multmatrix([[1,0,0,0],[0,1,-1,add_h],[0,0,1,0],[0,0,0,1]])
        linear_extrude(height=add_h+0.002, convexity=8) intersection() { sec2d(); translate([-100,-240]) square([200,200]); }
}
module case() difference() {
    import("模型/原版_外壳.stl", convexity=6);
    // 去掉前横梁中间的小凸块：它挡东西，也挡挡块
    translate([-8,-1,-63.5]) cube([16, bar_bot0+1-0.001, 10]);
}
module desk() translate([-80, desk - D, -110]) cube([160, 12, 260]);   // 外壳坐标

module strip(a, b, t) hull() { translate(a) circle(d=t); translate(b) circle(d=t); }
// 挡块截面，(z,y) 抽屉坐标
module stopper2d() {
    yt  = rim + clr + t_clamp/2;                     // 顶梁中心高
    di  = clr + t_clamp/2;                           // 内夹片中心到内表面距离
    do_ = -(wall_t + clr + t_clamp/2);               // 外夹片
    function onl(d, y) = [zin(y) + d*nx - (d*ny)*ux/uy, y];
    ci = onl(di, yt);
    zb = 66.6 + clr + t_clamp/2;                     // 墙顶后缘是竖直切平的，夹子贴着它拐下去
    cb = [zb, yt];
    co = [zb, zb - zin(0) + do_*sqrt(2)];            // 竖段与外夹片中心线的交点
    strip(ci, ci - 11*[ux,uy], t_clamp);             // 内夹片
    strip(co, co - 8*[ux,uy], t_clamp);              // 外夹片
    strip(cb, co, t_clamp);                          // 后竖段
    strip(ci, cb, t_clamp);                          // 顶梁，压在墙顶上
    yl = yt + t_clamp/2 - t_leaf/2;                  // 弹片平段中心高（上表面与顶梁齐平）
    strip([ci[0], yl], [kink_z, yl], t_leaf);        // 平段：关上时躲在后横梁下
    tooth_top = desk - 0.4;  tooth_bot = bar - 0.3;
    strip([kink_z, yl], [tooth_z + 1.2, tooth_top - t_leaf/2], t_leaf);   // 斜段
    hull() {                                         // 挡齿：前面竖直，顶住前横梁后缘
        translate([tooth_z + 0.4, tooth_top - 0.4]) circle(r=0.4);
        translate([tooth_z + 0.4, tooth_bot + 0.4]) circle(r=0.4);
        translate([tooth_z + 2.0, tooth_top - 0.4]) circle(r=0.4);
        translate([tooth_z + 2.0, tooth_top - t_leaf + 0.4]) circle(r=0.4);
    }
}
module stopper() multmatrix([[0,0,1,0],[0,1,0,0],[1,0,0,0],[0,0,0,1]])
    linear_extrude(height=w_stop, center=true) stopper2d();

module moving(tr) translate([0, -D, -(off0 + tr)]) children();   // 抽屉坐标 -> 外壳坐标
module view() rotate([90,0,0]) children();                        // 竖起来看：z 朝上是桌板

if (part == "drawer")  drawer();
if (part == "case")    case();
if (part == "stopper") stopper();
if (part == "assembly") view() {
    color([0.25,0.5,0.8]) case();
    color([0.75,0.75,0.75]) moving(travel) drawer();
    color([0.9,0.35,0.2]) moving(travel) stopper();
}

// ---------------- 打印摆放（X2D 热床 256×256，--arrange 0） ----------------
// 抽屉：前面板朝下竖着打（同原版）；外壳：贴桌板的面朝下；挡块：截面平躺
if (part == "bed_drawer")  translate([128, 190, 66.6]) drawer();
if (part == "bed_case")    translate([128, 95, bar_top0]) rotate([0,0,90]) rotate([-90,0,0]) case();
if (part == "bed_stopper") translate([215, 185, w_stop/2]) rotate([0,0,90]) rotate([0,90,0]) translate([0,-8,-58]) stopper();
