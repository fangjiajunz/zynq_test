module debounce_v1 #(
    parameter SAMPLING_FACTOR = 19
) (
    input  wire clk,
    input  wire rst_n,
    input  wire in,
    input  wire in_active,
    output reg  out
);
    (* ASYNC_REG = "TRUE" *) reg in_reg1, in_reg2;
    wire sample_tick;
    wire input_differs;

    assign input_differs = (in_reg2 != out);

    // 消费计时脉冲时清零，使下一次变化重新计时。
    tick_gen #(
        .SAMPLING_FACTOR(SAMPLING_FACTOR)
    ) u_tick_gen (
        .clk         (clk),
        .nrst        (rst_n),
        .start_single(input_differs && !sample_tick),
        .sample_tick (sample_tick)
    );

    always @(posedge clk) begin
        if (!rst_n) begin
            in_reg1 <= 1'b0;
            in_reg2 <= 1'b0;
            out     <= 1'b0;
        end else begin
            // 将按下统一编码为 1，再经两级寄存器同步。
            in_reg1 <= (in == in_active);
            in_reg2 <= in_reg1;

            if (input_differs && sample_tick) begin
                out <= in_reg2;
            end
        end
    end
endmodule
