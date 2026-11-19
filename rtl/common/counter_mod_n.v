`timescale 1ns / 1ps

// ==============================================================================
// 模块名: counter_mod_n
// 描述: 通用参数化模 N 计数器
//       1. limit = N 时，计数范围为 0 ~ N-1
//       2. tick 为组合逻辑周期末脉冲，用于通知外设在周期结束瞬间同步更新
// ==============================================================================
module counter_mod_n #(
    parameter integer WIDTH = 16
) (
    input  wire             clk,
    input  wire             rst_n,

    // 控制接口
    input  wire             clear,
    input  wire             enable,

    // 计数配置
    input  wire [WIDTH-1:0] limit,

    // 计数输出
    output reg  [WIDTH-1:0] count,
    output wire             tick
);

    assign tick = enable && !clear && (limit != {WIDTH{1'b0}}) && (count == (limit - 1'b1));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= {WIDTH{1'b0}};
        end else if (clear) begin
            count <= {WIDTH{1'b0}};
        end else if (limit == {WIDTH{1'b0}}) begin
            count <= {WIDTH{1'b0}};
        end else if (enable) begin
            if (tick) begin
                count <= {WIDTH{1'b0}};
            end else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule
