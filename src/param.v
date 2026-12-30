`define ENABLE_IMAG_PROCESS //定义是否使能图像处理的功能
`define ENABLE_GAUSS

//sdram 参数定义
`define USER_BL 512
`define RD_UT 1500
`define RD_LT 600
`define BURST_MAX (`H_AP * `V_AP) // 修复了讲义中缺失的乘号和宏调用

//摄像头参数

//i2c时钟参数
`define SCL_PERIOD 250   // 修复了下划线缺失
`define SCL_HALF 125
`define LOW_HLAF 65
`define HIGH_HALF 190

//i2c命令参数
`define CMD_START 4'b0001
`define CMD_WRITE 4'b0010
`define CMD_READ 4'b0100
`define CMD_STOP 4'b1000

//从机 ID 定义
`define WR_ID 8'h78
`define RD_ID 8'h79      // 修复了下划线缺失

//配置寄存器个数
// `define REG_NUM 254
`define REG_NUM 252

//vga 时序参数
`define H_SW 40          //行同步脉冲
`define H_BP 220         //行后沿
`define H_AP 1280        //行有效显示区域
`define H_FP 110         //行前沿
`define H_START (`H_SW + `H_BP) // 修复了宏调用
`define H_END   (`H_TP - `H_FP) // 修复了宏调用
`define H_TP 1650

`define V_SW 5           //场同步脉冲 (修复了下划线缺失)
`define V_BP 20          //场后沿 (修复了下划线缺失)
`define V_AP 720         //场有效显示区域 (修复了下划线缺失)
`define V_FP 5           //场前沿
`define V_START (`V_SW + `V_BP) // 修复了宏调用
`define V_END   (`V_TP - `V_FP) // 修复了 V_EI 拼写错误和宏调用
`define V_TP 750