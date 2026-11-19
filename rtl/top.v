`timescale 1ns / 1ps

// ==============================================================================
// 模块名: top
// 描述: 顶层模块，只负责板级引脚接口与各层组件例化
// 器件: xc7z010clg400-1 (50 MHz PL 时钟)
// ==============================================================================
module top (
    input  wire       clk,    // 50 MHz 板载系统时钟 (K17)
    input  wire       rst_n,  // 异步复位按键 (M19, 低电平有效)
    output wire [3:0] led,    // 4 颗板载 LED (T12, U12, V12, W13)
    output wire       txd
);

    wire sys_rst_n;

    // 1. 公共基础组件：复位同步释放
    reset_sync #(
        .STAGES(2)
    ) u_reset_sync (
        .clk   (clk),
        .arst_n(rst_n),
        .srst_n(sys_rst_n)
    );

    // 2. 应用业务组件：呼吸灯控制
    breath_led #(
        .CLK_FREQ        (50_000_000),  // 50MHz
        .PWM_FREQ        (1_000),       // 1kHz PWM 载波频率
        .BREATH_MS       (2000),        // 2秒完整呼吸周期 (1s变亮，1s变暗)
        .TOTAL_STEPS     (250),         // 250 阶渐变
        .LED_ACTIVE_LEVEL(1'b1)         // 高电平点亮 (若板载为低电平点亮请改为 1'b0)
    ) u_breath_led (
        .clk  (clk),
        .rst_n(sys_rst_n),
        .led  (led)
    );
    uart_test u_uart_test (
        .sys_clk  (clk),
        .sys_rst_n(rst_n),
        .uart_tx  (txd)
    );
endmodule
