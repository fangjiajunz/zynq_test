`timescale 1ns / 1ps

// ==============================================================================
// 模块名: tb_breath_led
// 描述: breath_led 加速参数自检仿真，验证完整“渐亮 -> 渐暗”呼吸周期
// ==============================================================================
module tb_breath_led;

    // 缩小时钟与周期参数以加速仿真：
    // PWM_PERIOD  = 100_000 / 1_000 = 100 拍
    // STEP_DUTY   = 100 / 10 = 10
    // STEP_CYCLES = (100_000 / 1000) * (40 / 2) / 10 = 200 拍 (每阶 2 个 PWM 周期)
    // 完整呼吸周期 = 20 阶 * 200 拍 = 4000 拍
    localparam integer SIM_CLK_FREQ    = 100_000;
    localparam integer SIM_PWM_FREQ    = 1_000;
    localparam integer SIM_BREATH_MS   = 40;
    localparam integer SIM_TOTAL_STEPS = 10;

    reg        clk;
    reg        rst_n;
    wire [3:0] led;

    integer    saw_all_off;
    integer    saw_all_on;
    integer    saw_dir_rise;
    integer    saw_dir_fall;
    integer    cyc;

    breath_led #(
        .CLK_FREQ        (SIM_CLK_FREQ),
        .PWM_FREQ        (SIM_PWM_FREQ),
        .BREATH_MS       (SIM_BREATH_MS),
        .TOTAL_STEPS     (SIM_TOTAL_STEPS),
        .LED_ACTIVE_LEVEL(1'b1)
    ) u_breath_led (
        .clk   (clk),
        .rst_n (rst_n),
        .led   (led)
    );

    always #10 clk = ~clk; // 50MHz 仿真时钟节拍，仅用于快速推动计数

    initial begin
        clk          = 1'b0;
        rst_n        = 1'b0;
        saw_all_off  = 0;
        saw_all_on   = 0;
        saw_dir_rise = 0;
        saw_dir_fall = 0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // 运行约 1.2 个完整呼吸周期 (4800 拍)
        for (cyc = 0; cyc < 4800; cyc = cyc + 1) begin
            @(posedge clk);
            #1;
            if (led === 4'b0000) saw_all_off = 1;
            if (led === 4'b1111) saw_all_on  = 1;
            if (u_breath_led.dir === 1'b0) saw_dir_rise = 1;
            if (u_breath_led.dir === 1'b1) saw_dir_fall = 1;
        end

        if (saw_all_off && saw_all_on && saw_dir_rise && saw_dir_fall) begin
            $display("ALL BREATH_LED TESTS PASSED!");
        end else begin
            $fatal(1, "BREATH_LED test failed: off=%0d on=%0d rise=%0d fall=%0d",
                   saw_all_off, saw_all_on, saw_dir_rise, saw_dir_fall);
        end
        $finish;
    end

endmodule
