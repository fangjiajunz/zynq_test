`timescale 1ns / 1ps

// ==============================================================================
// 模块名: reset_sync
// 描述: 异步复位、同步释放桥接器 (Reset Bridge)
//       1. 复位有效时异步拉低 (不依赖时钟)
//       2. 复位撤离时经 STAGES 级触发器同步释放，消除亚稳态风险
// ==============================================================================
module reset_sync #(
    parameter integer STAGES = 2
) (
    input  wire clk,       // 目标时钟域时钟
    input  wire arst_n,    // 外部异步复位输入 (低电平有效)
    output wire srst_n     // 同步释放后的复位输出 (低电平有效)
);

    generate
        if (STAGES <= 1) begin : gen_single_stage
            (* ASYNC_REG = "TRUE" *) reg sync_reg;

            always @(posedge clk or negedge arst_n) begin
                if (!arst_n) begin
                    sync_reg <= 1'b0;
                end else begin
                    sync_reg <= 1'b1;
                end
            end

            assign srst_n = sync_reg;
        end else begin : gen_multi_stage
            (* ASYNC_REG = "TRUE" *) reg [STAGES-1:0] sync_ff;

            always @(posedge clk or negedge arst_n) begin
                if (!arst_n) begin
                    sync_ff <= {STAGES{1'b0}};
                end else begin
                    sync_ff <= {sync_ff[STAGES-2:0], 1'b1};
                end
            end

            assign srst_n = sync_ff[STAGES-1];
        end
    endgenerate

endmodule
