module tick_gen #(
    parameter SAMPLING_FACTOR = 19
) (
    input  wire clk,
    input  wire nrst,
    input  wire start_single,
    output reg  sample_tick
);

    localparam CNT_WIDTH = SAMPLING_FACTOR + 1;

    reg [CNT_WIDTH-1:0] cnt;

    always @(posedge clk) begin
        if (!nrst) begin
            cnt         <= {CNT_WIDTH{1'b0}};
            sample_tick <= 1'b0;
        end else begin
            if (start_single) begin
                cnt         <= cnt + 1'b1;
                sample_tick <= (&cnt);
            end else begin
                cnt         <= {CNT_WIDTH{1'b0}};
                sample_tick <= 1'b0;
            end
        end
    end

endmodule
