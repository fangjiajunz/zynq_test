`timescale 1ns / 1ps

// ==============================================================================
// 模块名: tb_pwm
// 描述: pwm 模块自检仿真平台，覆盖 0% / 20% / 50% / 80% / 100% 占空比及关闭状态
// ==============================================================================
module tb_pwm;

    localparam integer PERIOD_VAL = 10;

    reg         clk;
    reg         rst_n;
    reg         enable;
    reg  [31:0] period;
    reg  [31:0] duty;
    wire        pwm_out;

    integer     err_cnt;

    pwm #(
        .WIDTH(32)
    ) u_pwm (
        .clk    (clk),
        .rst_n  (rst_n),
        .enable (enable),
        .period (period),
        .duty   (duty),
        .pwm_out(pwm_out)
    );

    always #10 clk = ~clk; // 50MHz

    task automatic check_duty(input integer expected_high, input integer settle_cycles);
        integer i;
        integer high_cnt;
        begin
            repeat (settle_cycles) @(posedge clk);
            high_cnt = 0;
            for (i = 0; i < PERIOD_VAL; i = i + 1) begin
                @(posedge clk);
                #1;
                if (pwm_out === 1'b1) begin
                    high_cnt = high_cnt + 1;
                end
            end
            if (high_cnt !== expected_high) begin
                $display("[FAIL] time=%0t expected high=%0d/%0d, got=%0d",
                         $time, expected_high, PERIOD_VAL, high_cnt);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] time=%0t duty=%0d/%0d verified",
                         $time, high_cnt, PERIOD_VAL);
            end
        end
    endtask

    initial begin
        err_cnt = 0;
        clk     = 1'b0;
        rst_n   = 1'b0;
        enable  = 1'b0;
        period  = PERIOD_VAL;
        duty    = 32'd0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);
        enable = 1'b1;

        // 测试 0%, 20%, 50%, 80%, 100% 占空比 (每个切换等待 1 个完整周期让影子寄存器生效)
        duty = 32'd0;
        check_duty(0, PERIOD_VAL + 2);

        duty = 32'd2;
        check_duty(2, PERIOD_VAL + 2);

        duty = 32'd5;
        check_duty(5, PERIOD_VAL + 2);

        duty = 32'd8;
        check_duty(8, PERIOD_VAL + 2);

        duty = 32'd10;
        check_duty(10, PERIOD_VAL + 2);

        // 测试关闭使能后输出清零
        enable = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        if (pwm_out !== 1'b0) begin
            $display("[FAIL] time=%0t expected pwm_out=0 when disabled", $time);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] time=%0t disabled state verified", $time);
        end

        if (err_cnt == 0) begin
            $display("ALL PWM TESTS PASSED!");
        end else begin
            $fatal(1, "PWM simulation failed with %0d errors!", err_cnt);
        end
        $finish;
    end

endmodule
