`timescale 1ns / 1ps

// ==============================================================================
// 模块名: pwm
// 描述: 通用参数化连续 PWM 发生器
//       1. 复用 counter_mod_n 产生周期锯齿波基准
//       2. 内置影子寄存器 duty_reg，在每个 PWM 周期末尾无缝加载新占空比，
//          避免动态调光/调速时在周期中途产生毛刺
//       3. 同步寄存输出 pwm_out，并完整覆盖 0% 全灭与 100% 全亮边界
// ==============================================================================
module pwm #(
    parameter integer WIDTH = 32
) (
    input  wire             clk,      // 系统时钟
    input  wire             rst_n,    // 复位信号 (低电平有效)
    input  wire             enable,   // 模块使能 (1: 正常输出, 0: 关闭并清零)
    input  wire [WIDTH-1:0] period,   // PWM 周期计数 (时钟周期数)
    input  wire [WIDTH-1:0] duty,     // 高电平计数值 (0 ~ period)
    output reg              pwm_out   // PWM 输出信号
);

    wire [WIDTH-1:0] count;
    wire             period_tick;
    reg  [WIDTH-1:0] duty_reg;

    // 1. 周期分频计数器
    counter_mod_n #(
        .WIDTH(WIDTH)
    ) u_period_counter (
        .clk   (clk),
        .rst_n (rst_n),
        .clear (!enable),
        .enable(enable),
        .limit (period),
        .count (count),
        .tick  (period_tick)
    );

    // 2. 影子寄存器：仅在未使能或周期末 (period_tick) 更新 duty
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            duty_reg <= {WIDTH{1'b0}};
        end else if (!enable) begin
            duty_reg <= duty;
        end else if (period_tick) begin
            duty_reg <= duty;
        end
    end

    // 3. PWM 比较输出逻辑 (打拍寄存输出，消除组合逻辑毛刺)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pwm_out <= 1'b0;
        end else if (!enable || period == {WIDTH{1'b0}}) begin
            pwm_out <= 1'b0;
        end else if (duty_reg == {WIDTH{1'b0}}) begin
            pwm_out <= 1'b0;       // 0% 占空比，恒定输出低
        end else if (duty_reg >= period) begin
            pwm_out <= 1'b1;       // 100% 占空比，恒定输出高
        end else begin
            pwm_out <= (count < duty_reg);
        end
    end

endmodule
