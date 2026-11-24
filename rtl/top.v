`timescale 1ns / 1ps

// ==============================================================================
// 模块名: top
// 描述: 板级芯片外壳顶层 (Chip / Board Shell)
//       只负责三件事：
//       1. 声明与 XDC 约束一一对应的芯片物理引脚
//       2. 时钟/复位/三态 IO 等底层硬件基础设施 (如 reset_sync / PLL / IOBUF)
//       3. 例化唯一的应用核心模块 u_app
// ==============================================================================
module top (
    input  wire       clk,     // 50 MHz 板载系统时钟 (K17)
    input  wire       rst_n,   // 异步复位按键 K2 (M19, 低电平有效)
    input  wire       button,  // 用户按键 K3 (M20, 低电平有效)
    output wire [3:0] led,     // 4 颗板载 LED (T12, U12, V12, W13)
    output wire       txd,     // EXT IO 串口发送 (U15)
    inout  wire       scl,     // 板载 EEPROM AT24C02 I2C 时钟 (G18)
    inout  wire       sda      // 板载 EEPROM AT24C02 I2C 数据 (G17)
);

    wire sys_rst_n;

    // 1. 硬件基础设施：异步复位、同步释放
    reset_sync #(
        .STAGES(2)
    ) u_reset_sync (
        .clk   (clk),
        .arst_n(rst_n),
        .srst_n(sys_rst_n)
    );

    // 2. 应用业务核心层
    app #(
        .CLK_FREQ(50_000_000)
    ) u_app (
        .clk   (clk),
        .rst_n (sys_rst_n),
        .button(button),
        .led   (led),
        .txd   (txd),
        .scl   (scl),
        .sda   (sda)
    );

endmodule
