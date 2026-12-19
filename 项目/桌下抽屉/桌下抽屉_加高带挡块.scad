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
clr       = 0.10;   // 挡块夹口每侧余量
t_clamp   = 1.6;    // 夹子壁厚
t_leaf    = 0.8;    // 撑片厚（0.4 喷嘴两道线；要弯得过去，不能再厚）
w_stop    = 24;     // 挡块宽
tip_z     = 43.4;   // 撑片顶端圆头中心位置，决定能拉出多少（拉出量 ≈ tip_z + 49.65）
engage    = 1.9;    // 圆头顶比前横梁下表面高多少（横梁后缘斜面高 1.6）
r_tip     = 0.8;    // 圆头半径
leaf_a    = 60;     // 撑片与水平面夹角。必须明显大于 45°（横梁后缘斜面的法线方向），见下面 v3 说明
stay_gap  = 0.4;    // 横撑端头与撑片背面的间隙（打印时不粘连）
leaf_flex = 0;      // 撑片朝前下方弯的角度（模拟装入用）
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
// 挡块 v3 截面，(z,y) 抽屉坐标。
// v1（近水平弹片 + 前端挡齿）打出来挡不住：前横梁后缘是 45° 斜面（外壳坐标 (-53.7,6.33)→(-52.1,7.93)），
// 斜面把挡齿往下后方推，弹片正好朝这个方向软，齿从横梁底下滑过去。
// v2（45° 斜撑片，正好垂直于那个斜面）也挡不住：撑片绕根部转时，圆头走的弧线和斜面相切，
//     圆头沿斜面往下滑、抽屉一点不用后退，斜面的推力正好过根部，没有任何东西拦它；夹子稍一松就滑过去。
// v3：撑片立到 60°，圆头顶离桌板只留约 0.5（和 v1 的挡齿一样高，比 v2 高 0.7）。斜面的推力（朝后下方 45°）落在根部后面，把撑片往后压到横撑上，横撑顶死；
//     要让圆头滑下去，撑片得朝前转，而推力是把它往后推的，拉得越用力压得越紧。
//     只有从后面推（装入时横梁推撑片背面）或用手指往前按圆头，撑片才朝前下方弯。
function inner_cl(y) = zin(y) - (clr + t_clamp/2)*sqrt(2);     // 内夹片中心线 z(y)
function leaf_B() = [tip_z, bar + engage - r_tip];              // 撑片顶端圆头中心
function leaf_t() = (inner_cl(leaf_B()[1]) - tip_z) / (cos(leaf_a) + sin(leaf_a));
function leaf_R() = leaf_B() + leaf_t()*[cos(leaf_a), -sin(leaf_a)];   // 撑片根部（在内夹片上）
module stopper2d() {
    yt  = rim + clr + t_clamp/2;                     // 顶梁中心高
    do_ = -(wall_t + clr + t_clamp/2);               // 外夹片
    ci = [inner_cl(yt), yt];
    zb = 66.6 + clr + t_clamp/2;                     // 墙顶后缘是竖直切平的，夹子贴着它拐下去
    cb = [zb, yt];
    co = [zb, zb - zin(0) + do_*sqrt(2)];            // 竖段与外夹片中心线的交点
    B = leaf_B();  R = leaf_R();
    echo(leaf_B=B, leaf_R=R, leaf_len=norm(B-R));
    leg_i = (yt - R[1])/uy + 1.5;
    strip(ci, ci - leg_i*[ux,uy], t_clamp);          // 内夹片：一直到撑片根部以下
    strip(co, co - 8*[ux,uy], t_clamp);              // 外夹片
    strip(cb, co, t_clamp);                          // 后竖段
    strip(ci, cb, t_clamp);                          // 顶梁，压在墙顶上
    // 横撑：从顶梁向前，离撑片背面留 stay_gap
    zl = B[0] + (B[1] - yt)/tan(leaf_a);             // 撑片中心线在 yt 高度的 z
    strip(ci, [zl + (t_leaf/2)/sin(leaf_a) + stay_gap + t_clamp/2, yt], t_clamp);
    // 斜撑片 + 顶端圆头（leaf_flex > 0：朝前下方弯，模拟装入）
    translate(R) rotate(leaf_flex) translate(-R) {
        strip(R, B, t_leaf);
        translate(B) circle(r=r_tip);
    }
}
module stopper() multmatrix([[0,0,1,0],[0,1,0,0],[1,0,0,0],[0,0,0,1]])
    linear_extrude(height=w_stop, center=true) stopper2d();

module moving(tr) translate([0, -D, -(off0 + tr)]) children();   // 抽屉坐标 -> 外壳坐标
module view() rotate([90,0,0]) children();                        // 竖起来看：z 朝上是桌板

if (part == "section") multmatrix([[0,0,1,0],[0,1,0,0],[1,0,0,0],[0,0,0,1]]) intersection() {   // 俯视相机看：横轴 = 深度 z，纵轴 = 高度 y   // x=0 处 1 mm 厚的剖面
    union() { color([0.25,0.5,0.8]) case(); color([0.55,0.4,0.25]) desk();
              color([0.78,0.78,0.78]) moving(travel) drawer(); color([0.9,0.3,0.15]) moving(travel) stopper(); }
    translate([-0.5,-100,-200]) cube([1,200,400]);
}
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
bed_dy = 0;   // 整盘前后平移（-12：给后面腾出 120×40 的位置放文件夹架）
if (part == "bed_drawer")  translate([128, 190+bed_dy, 66.6]) drawer();
if (part == "bed_case")    translate([128, 95+bed_dy, bar_top0]) rotate([0,0,90]) rotate([-90,0,0]) case();
if (part == "bed_stopper") translate([215, 185+bed_dy, w_stop/2]) rotate([0,0,90]) rotate([0,90,0]) translate([0,-8,-58]) stopper();
