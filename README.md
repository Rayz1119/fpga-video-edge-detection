# 基于 FPGA 的实时视频图像边缘检测系统

> 课程项目 · AWCloud C4MB 开发板 · Intel Cyclone IV E EP4CE6F17C8

基于 FPGA 的实时视频图像边缘检测系统。系统由 OV5640 摄像头采集 1280×720 RGB565 视频，FPGA 内完成 8-bit 串并转换、灰度化、3×3 高斯滤波、阈值二值化和 Sobel 边缘检测；处理后的帧写入 SDRAM 乒乓缓存，再由 VGA 控制器输出 1280×720 的 RGB565 图像。

仓库保留 Verilog RTL、Quartus Prime 18.1 工程、必需的 IP 文件、预编译的 `.sof` 比特流以及系统结构图，可在支持 Cyclone IV E 的 Quartus 环境中打开和重新编译。

## 硬件平台

![AWCloud C4MB 开发板](docs/images/board.jpg)

*AWCloud C4MB 开发板资源图（图片来自项目报告）*

| 项目 | 配置 |
| --- | --- |
| FPGA | Intel Cyclone IV E `EP4CE6F17C8` |
| 摄像头 | OV5640，DVP 8-bit 接口，SCCB/I2C 寄存器配置，RGB565 输出 |
| 帧缓存 | 板载 256 Mb SDRAM（16-bit 数据总线） |
| 显示输出 | VGA，1280×720，RGB565 |
| 时钟 | 50 MHz 输入；`pll0` 输出 24 MHz 摄像头时钟与 75 MHz VGA 时钟；`pll1` 输出 100 MHz SDRAM 时钟（带相位调整） |
| 开发工具 | Quartus Prime 18.1.0 Build 625 Lite Edition |
| 下载接口 | USB-Blaster II / JTAG，Type-C 供电与下载 |

## 系统架构

![系统顶层架构](docs/images/system-architecture.png)

*图 1 系统顶层架构（根据当前 RTL 绘制）*

主数据通路：

```text
OV5640 摄像头 → capture → imag_process（可选）→ sdram_controller → vga_interface → VGA 显示
```

各模块职责：

- `cmos_top` / `cmos_config` / `i2c_master`：通过 I2C（SCCB 兼容）向 OV5640 写入寄存器配置；配置完成后产生 `cfg_done`，作为采集使能。
- `capture`：在 `href` 有效期间将 8-bit 摄像头数据串并转换为 16-bit RGB565 像素，同时统计行、场位置并产生 `sop`/`eop` 标志。
- `imag_process`：把 RGB565 转换为灰度图，可选高斯滤波，再经过阈值二值化和 Sobel 边缘检测；由 `ENABLE_IMAG_PROCESS` 控制是否接入数据通路。
- `sdram_controller`：内部由 `sdram_ctrl` 和 Qsys 生成的 `sdram_interface` 组成；写 FIFO `wrfifo`、读 FIFO `rdfifo` 负责跨时钟域缓冲，Bank0/Bank3 交替读写实现帧乒乓缓存，配合 512 字突发传输。
- `vga_interface`：产生 1280×720 的 VGA 行场同步时序，使用 `vga_buf` FIFO 缓冲显示数据，输出 16-bit RGB565。
- `top`：连接摄像头配置、视频采集、图像处理、SDRAM 控制器和 VGA 驱动，并例化时钟与 IO 缓冲 IP。

## 图像处理流水线

![图像处理流水线](docs/images/image-pipeline.png)

*图 2 当前 RTL 的图像处理流水线*

- **灰度化（`rgb2gray`）**：把 RGB565 的 5/6/5 位分量通过低位复制扩展为 8-bit，再按定点系数计算 `R×306 + G×601 + B×117`，取高 8 位得到灰度图。
- **高斯滤波（`gauss_filter`）**：使用 `gs_line_buf` 构造 3 行滑动窗口，采用 `[1 2 1; 2 4 2; 1 2 1] / 16` 的 3×3 核，乘法由移位和加法实现，输出 8-bit 平滑灰度图。
- **阈值二值化（`gray2bin`）**：当灰度值 `din > 100` 时输出 1，否则输出 0。
- **Sobel 边缘检测（`sobel`）**：使用 `sobel_line_buf` 构造 3×3 窗口，分别计算水平、垂直两组差分绝对值，`|Gx| + |Gy| ≥ 3` 时判定为边缘；输出扩展为 16-bit RGB565（全 1 或全 0）。
- `ENABLE_GAUSS` 宏控制是否启用高斯滤波；`ENABLE_IMAG_PROCESS` 宏控制是否启用整条图像处理链。

当前源码的处理顺序是：**灰度化 → 高斯滤波 → 阈值二值化 → Sobel**，其中 Sobel 的输入是 `gray2bin` 产生的 1-bit 二值图。

## 仓库结构

```text
.
├── src/                              # Verilog RTL（14 个 .v 文件）
│   ├── top.v                         # 顶层
│   ├── capture.v / cmos_top.v / cmos_config.v / i2c_master.v
│   ├── rgb2gray.v / gauss_filter.v / gray2bin.v / sobel.v
│   ├── imag_process.v                # 图像处理链
│   ├── sdram_controller.v / sdram_ctrl.v
│   ├── vga_interface.v
│   └── param.v                       # 时序、SDRAM、宏定义
├── ip/                               # Quartus 生成的 IP 核与配置文件
│   ├── pll0/ pll1/ iobuf/ wrfifo/ rdfifo/ vga_buf/
│   ├── gs_line_buf/ sobel_line_buf/
│   └── sdram_interface/              # Qsys SDRAM 控制器与综合文件
├── prj/
│   ├── C4MB_test.qpf                 # Quartus 工程文件
│   ├── C4MB_test.qsf                 # 器件、源文件与管脚约束
│   └── output_files/C4MB_test.sof    # 已编译比特流
├── docs/images/
│   ├── board.jpg
│   ├── system-architecture.png
│   └── image-pipeline.png
├── .gitattributes
├── .gitignore
└── README.md
```

> 工程文件中的 IP 与源码均使用相对路径（`../ip`、`../src`），请保持 `prj/`、`ip/`、`src/` 三个目录的相对位置不变。

## 快速开始

### 环境要求

- Quartus Prime Lite 18.1（或兼容的 Cyclone IV E 工具链）
- AWCloud C4MB 开发板、OV5640 摄像头模块、VGA 显示器
- USB-Blaster II 或兼容 JTAG 下载器
- 5V 供电与 Type-C 数据线

### 编译工程

在 Quartus 中打开 `prj/C4MB_test.qpf`，选择 Compile Design 进行全编译。也可以在命令行中执行：

```bash
cd prj
quartus_sh --flow compile C4MB_test
```

编译完成后，比特流生成在 `prj/output_files/` 目录。

### 下载到开发板

1. 通过 USB-Blaster II 连接开发板与电脑。
2. 打开 Quartus Programmer，选择检测到的下载器。
3. 添加 `prj/output_files/C4MB_test.sof`，点击 Start 下载。
4. 连接 OV5640 摄像头和 VGA 显示器，复位后 FPGA 从摄像头采集视频并输出边缘检测图像。

如果只想验证硬件，可以直接下载仓库中已经编译好的 `C4MB_test.sof`；修改 RTL 后需要重新编译。

## 关键参数

| 参数 / 模块 | 取值 / 说明 |
| --- | --- |
| `top` | 顶层模块，器件 `EP4CE6F17C8` |
| `ENABLE_IMAG_PROCESS` | 定义时启用图像处理链；未定义时摄像头像素直通 SDRAM |
| `ENABLE_GAUSS` | 定义时启用高斯滤波 |
| VGA 有效分辨率 | `H_AP=1280`、`V_AP=720` |
| VGA 行/场总计 | `H_TP=1650`、`V_TP=750` |
| VGA 同步/消隐 | `H_SW=40`、`H_BP=220`、`H_FP=110`；`V_SW=5`、`V_BP=20`、`V_FP=5` |
| 灰度二值化阈值 | `gray2bin` 中 `din > 100` |
| Sobel 边缘阈值 | `|Gx| + |Gy| ≥ 3` |
| SDRAM 突发长度 | `USER_BL=512` |
| SDRAM FIFO 水位 | `RD_UT=1500`、`RD_LT=600` |

完整管脚分配见 `prj/C4MB_test.qsf`。

## 当前实现范围与已知限制

- 本仓库的 RTL 是 **基础版**：只实现摄像头采集、图像处理、SDRAM 帧缓存和 VGA 显示。目录中的 Word 报告描述了带按键交互、屏幕 HUD/OSD、8×8 RGB 点阵的扩展版本，这些模块和相应端口并不在当前 `src/` 中，因此未纳入本仓库。
- 当前 `imag_process.v` 的顺序是“阈值二值化 → Sobel”，与 Word 报告中提到的“先 Sobel 后阈值”的改进顺序不同；README 和结构图均按当前 RTL 描述。
- `src/cmos_config.v` 的寄存器 LUT 目前只列出索引 `0`、`1`、`253` 三个配置值，文件注释也说明省略了大量寄存器配置（`REG_NUM=252`）。在实际板卡上运行前，需要根据原实验资料补全完整的 OV5640 初始化寄存器表。
- `src/param.v.bak` 为备份文件，未上传。
- Word 报告、Quartus 的 `db/`、`incremental_db/`、`simulation/` 及各种编译报告未上传；它们可由 Quartus 重新生成，或包含姓名等个人信息。
- `ip/` 下的内容为 Quartus 生成的 Intel/Altera IP 文件，保留其原始版权声明并遵循相应许可；`prj/` 中 Quartus 文件头的版权声明也一并保留。
