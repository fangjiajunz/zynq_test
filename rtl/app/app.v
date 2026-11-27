`timescale 1ns / 1ps

// ==============================================================================
// 模块名: app
// 描述: 应用业务顶层模块 (Application Core)
//       1. 接收 top.v 提供的干净同步时钟 clk 与同步释放复位 rst_n
//       2. 统一例化与编排所有业务组件与外设 (呼吸灯、按键消抖、UART、AT24C02 等)
//       3. 按键 K3 消抖后既点亮 led[3] 指示，也作为 flag 上升沿触发 AT24C02 读写，
//          校验通过后通过 iic_led_flag 点亮 led[2]
// ==============================================================================
module app #(
    parameter integer CLK_FREQ = 50_000_000
) (
    input wire clk,
    input wire rst_n,

    // 用户交互与指示接口
    input  wire       button,
    output wire [3:0] led,

    // 串口接口
    output wire txd,

    // EEPROM (AT24C02) I2C 接口
    inout  wire scl,
    inout  wire sda
);

    wire [3:0] breath_led_out;
    wire       btn_debounced;
    wire       iic_led_flag;

    // 1. 呼吸灯组件 (输出取低 3 位驱动 led[2:0])
    breath_led #(
        .CLK_FREQ        (CLK_FREQ),
        .PWM_FREQ        (1_000),
        .BREATH_MS       (2000),
        .TOTAL_STEPS     (250),
        .LED_ACTIVE_LEVEL(1'b1)
    ) u_breath_led (
        .clk  (clk),
        .rst_n(rst_n),
        .led  (breath_led_out)
    );

    // 2. 按键消抖组件 (板载 K3 按下为低电平 0，消抖后高电平有效输出)
    debounce_v1 #(
        .SAMPLING_FACTOR(19)
    ) u_debounce_v1 (
        .clk      (clk),
        .rst_n    (rst_n),
        .in       (button),
        .in_active(1'b0),
        .out      (btn_debounced)
    );

    // 3. 串口测试组件
    uart_test u_uart_test (
        .sys_clk  (clk),
        .sys_rst_n(rst_n),
        .uart_tx  (txd)
    );

    // 4. AT24C02 EEPROM 读写控制组件 (由消抖后的按键信号触发)
    at24 u_at24 (
        .clk     (clk),
        .rst_n   (rst_n),
        .scl     (scl),
        .sda     (sda),
        .flag    (btn_debounced),
        .flag_led(iic_led_flag)
    );

    // 5. 顶层业务输出映射：led[3] 指示按键，led[2] 指示 AT24 校验，led[1:0] 为呼吸灯
    assign led = {btn_debounced, iic_led_flag, breath_led_out[1:0]};

endmodule
