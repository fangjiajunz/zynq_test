`timescale 1ns / 1ps

// ==============================================================================
// 模块名: breath_led
// 描述: 呼吸灯业务逻辑模块
//       1. 产生三角波渐变占空比 (渐亮 -> 渐暗)
//       2. 参数化配置时钟频率、PWM 频率、呼吸周期、渐变步数与 LED 极性
//       3. 例化底层 pwm 发生器驱动 4 颗 LED
// ==============================================================================
module breath_led #(
    parameter integer CLK_FREQ         = 50_000_000,  // 主时钟频率 (默认 50MHz)
    parameter integer PWM_FREQ         = 1_000,       // PWM 载波频率 (默认 1kHz，无频闪)
    parameter integer BREATH_MS        = 2000,        // 完整呼吸周期 (默认 2000ms: 1s变亮, 1s变暗)
    parameter integer TOTAL_STEPS      = 250,         // 单程渐变阶数
    parameter         LED_ACTIVE_LEVEL = 1'b1         // LED 有效电平 (1: 高电平亮, 0: 低电平亮)
) (
    input  wire       clk,
    input  wire       rst_n,
    output wire [3:0] led
);

    // PWM 周期计数值 (50MHz / 1kHz = 50,000)
    localparam integer PWM_PERIOD = CLK_FREQ / PWM_FREQ;
    // 每一步 duty 变化量 (保底 >= 1，兼容极小参数快速仿真)
    localparam integer RAW_STEP_DUTY = PWM_PERIOD / TOTAL_STEPS;
    localparam integer STEP_DUTY = (RAW_STEP_DUTY < 1) ? 1 : RAW_STEP_DUTY;
    // 每一步持续时钟周期数 (50MHz * 1000ms / 250 = 200,000，即 4ms)
    localparam integer RAW_STEP_CYCLES = (CLK_FREQ / 1000) * (BREATH_MS / 2) / TOTAL_STEPS;
    localparam integer STEP_CYCLES = (RAW_STEP_CYCLES < 1) ? 1 : RAW_STEP_CYCLES;
    // 根据实际计数上限自动推导最小位宽，避免无谓消耗 32 位寄存器与比较器
    localparam integer TIMER_WIDTH = (STEP_CYCLES <= 1) ? 1 : $clog2(STEP_CYCLES);
    localparam integer PWM_WIDTH = (PWM_PERIOD <= 1) ? 2 : $clog2(PWM_PERIOD + 1);

    reg  [TIMER_WIDTH-1:0] step_timer;
    reg  [  PWM_WIDTH-1:0] duty_val;
    reg                    dir;  // 0: 逐渐变亮, 1: 逐渐变暗
    wire                   pwm_sig;

    localparam [TIMER_WIDTH-1:0] STEP_LIMIT = STEP_CYCLES - 1;
    localparam [PWM_WIDTH-1:0] PERIOD_VAL = PWM_PERIOD;
    localparam [PWM_WIDTH-1:0] STEP_VAL = STEP_DUTY;

    // 步进控制：每隔 STEP_CYCLES 调整一次占空比
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            step_timer <= {TIMER_WIDTH{1'b0}};
            duty_val   <= {PWM_WIDTH{1'b0}};
            dir        <= 1'b0;
        end else begin
            if (step_timer >= STEP_LIMIT) begin
                step_timer <= {TIMER_WIDTH{1'b0}};
                if (!dir) begin
                    // 递增（变亮）
                    if (duty_val >= PERIOD_VAL - STEP_VAL) begin
                        duty_val <= PERIOD_VAL;
                        dir      <= 1'b1;
                    end else begin
                        duty_val <= duty_val + STEP_VAL;
                    end
                end else begin
                    // 递减（变暗）
                    if (duty_val <= STEP_VAL) begin
                        duty_val <= {PWM_WIDTH{1'b0}};
                        dir      <= 1'b0;
                    end else begin
                        duty_val <= duty_val - STEP_VAL;
                    end
                end
            end else begin
                step_timer <= step_timer + 1'b1;
            end
        end
    end

    // 例化通用 PWM 模块
    pwm #(
        .WIDTH(PWM_WIDTH)
    ) u_pwm (
        .clk    (clk),
        .rst_n  (rst_n),
        .enable (1'b1),
        .period (PERIOD_VAL),
        .duty   (duty_val),
        .pwm_out(pwm_sig)
    );

    wire led_drive = (LED_ACTIVE_LEVEL == 1'b1) ? pwm_sig : ~pwm_sig;

    // 4 颗 LED 同步呼吸
    assign led = {4{led_drive}};

endmodule
