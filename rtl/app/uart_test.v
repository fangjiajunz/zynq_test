module uart_test (
    input  wire sys_clk,
    input  wire sys_rst_n,
    output wire uart_tx
);
    wire i_tready;
    reg i_tvalid;
    reg [7:0] i_tdata;

    uart_tx #(
        .CLK_FREQ                 (50_000_000),
        .BAUD_RATE                (115200),
        .PARITY                   ("NONE"),
        .STOP_BITS                (2),
        .BYTE_WIDTH               (1),
        .FIFO_EA                  (0),
        .EXTRA_BYTE_AFTER_TRANSFER("\015"),      // ← 0x0D (CR)，八进制写法最兼容
        .EXTRA_BYTE_AFTER_PACKET  ("")
    ) u_uart_tx (
        .rstn     (sys_rst_n),
        .clk      (sys_clk),
        .i_tready (i_tready),
        .i_tvalid (i_tvalid),
        .i_tdata  (i_tdata),
        .i_tkeep  (1'b1),
        .i_tlast  (1'b1),
        .o_uart_tx(uart_tx)
    );

    always @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            i_tvalid <= 1'b0;
            i_tdata  <= 8'd0;
        end else if (i_tvalid && i_tready) begin
            i_tvalid <= 1'b0;
        end else if (!i_tvalid) begin
            i_tdata  <= 8'h55;
            i_tvalid <= 1'b1;
        end
    end
endmodule
