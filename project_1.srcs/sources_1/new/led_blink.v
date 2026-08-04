`timescale 1ns / 1ps

module led_blink (
    input  wire       clk,    // 系统时钟输入 (50MHz)
    input  wire       rst_n,  // 异步复位输入 (低电平有效)
    output wire [3:0] led     // 对应 4 个 LED
);
    // 50MHz 时钟下，1秒计数值为 50_000_000 次 (0 ~ 49_999_999)
    parameter CNT_MAX = 28'd49_999_999;

    reg [27:0] cnt;
    reg        flag;  // 控制亮灭只需要 1 位即可

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt  <= 28'd0;
            flag <= 1'b0;
        end else if (cnt == CNT_MAX) begin
            flag <= ~flag;
            cnt  <= 28'd0;
        end else begin
            cnt <= cnt + 1'b1;
        end
    end


    assign led = {4{~flag}};

endmodule
