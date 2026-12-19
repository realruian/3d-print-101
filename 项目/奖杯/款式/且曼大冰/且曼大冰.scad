// 款式：且曼 + 大冰（两行全拼），总高 132 mm
// 字重和空隙沿用 INNATE 那版：下行 DABING 笔画 2.6；上行 QIEMAN 多一根竖，整行缩到约 91%（笔画 2.36）。
// 这里只写这个款式自己的参数，外形和字形都来自上两级目录的主模型。
//
// 一共 2 种风格 × 3 个名次，改下面两个参数就能切换：
prize = 1;         // 1 = 一等奖（1ST），2 = 二等奖（2ND），3 = 三等奖（3RD）；要写在 include 前面，底座文字才取得到它
include <../../innate_trophy.scad>
style = "square";  // 定稿用直角版（square）；round = 圆润版，保留备用

word  = "QIEMAN";  // 上行
word2 = "DABING";  // 下行
top_h = 100;       // 上半部分加高 12 mm（INNATE 是 88），底座 32 不变，总高 132
sq_side = 2.5;     // 四条竖边做小圆角（俯视看是四个角 R2.5），其余的边还是 0.5 mm 倒角
sq_back = 2.5;     // 背面两条竖边同样 R2.5

// 底座：左上角一行小字（主办方缩写），右下角一个大字（名次）。字体 DIN Alternate 粗体。
// 中文小字在 0.4 喷嘴下打不清，所以底座只用英文；这两个字号都打过试片，是清楚的。
base_tl = "QM × DB HOUSE";
base_br = ["1ST", "2ND", "3RD"][prize - 1];
tl_size = 4;       // 左上角字号
br_size = 9.5;     // 右下角字号

print_orientation = true;  // true = 按打印姿态导出（背面朝下躺平）；false = 立着，用于渲染
