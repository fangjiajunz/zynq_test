`timescale 1ns / 1ps

// 单主机 I2C，支持标准模式下的单字节读写。SCL 和 SDA 由外部电阻上拉。
module i2cMaster #(
    parameter integer CLK_FREQ = 50_000_000,  // 系统时钟频率，单位 Hz
    parameter integer I2C_FREQ = 100_000  // SCL 目标频率，单位 Hz
) (
    input wire clk,
    input wire rst_n,
    inout wire scl,
    inout wire sda,

    input wire       start,        // busy 为低时拉高一个 clk，锁存本次请求
    input wire [6:0] slave_addr,   // 7 位从机地址，不含读写位
    input wire       rw,           // 0 写，1 读
    input wire       reg_addr_en,  // 置 1 时先写入一个字节的寄存器地址
    input wire [7:0] reg_addr,
    input wire [7:0] wr_data,

    output reg       busy,
    output reg       done,    // STOP 完成后拉高一个 clk
    output reg       nack,    // 从机未应答，保持到下一次请求
    output reg [7:0] rd_data  // 最近一次成功读取的数据
);

    // 向上取整，保证分频后的 SCL 不超过目标频率。
    localparam integer HALF_CYCLES = (CLK_FREQ - 1) / (2 * I2C_FREQ) + 1;
    localparam integer HALF_LAST = HALF_CYCLES - 1;
    localparam integer PERIOD_LAST = 2 * HALF_CYCLES - 1;
    // SCL 拉低后保持 SDA 至少 500 ns，再设置下一位。
    localparam integer HOLD_LAST = (CLK_FREQ - 1) / 2_000_000;
    localparam integer PHASE_WIDTH = $clog2(2 * HALF_CYCLES);

    localparam [3:0] S_IDLE         = 4'd0,
                     S_BUS_FREE     = 4'd1,
                     S_START        = 4'd2,
                     S_ADDR         = 4'd3,
                     S_REG_ADDR     = 4'd4,
                     S_RESTART      = 4'd5,
                     S_RESTART_HOLD = 4'd6,
                     S_READ_ADDR    = 4'd7,
                     S_WRITE        = 4'd8,
                     S_READ         = 4'd9,
                     S_STOP         = 4'd10,
                     S_STOP_WAIT    = 4'd11;

    reg [3:0] state, next_state;
    reg [PHASE_WIDTH-1:0] phase_count;
    reg [3:0] bit_count;
    reg [6:0] slave_addr_q;
    reg rw_q, reg_addr_en_q;
    reg [7:0] reg_addr_q, wr_data_q, rx_shift;
    reg scl_low, sda_low;

    (* ASYNC_REG = "TRUE" *)reg [1:0] scl_sync;
    (* ASYNC_REG = "TRUE" *)reg [1:0] sda_sync;

    assign scl = scl_low ? 1'b0 : 1'bz;
    assign sda = sda_low ? 1'b0 : 1'bz;

    wire bus_high = scl_sync[1] && sda_sync[1];
    wire start_hold = (state == S_START) || (state == S_RESTART_HOLD);
    wire sending_byte = (state == S_ADDR) || (state == S_REG_ADDR) || (state == S_READ_ADDR) || (state == S_WRITE);
    wire byte_active = sending_byte || (state == S_READ);
    wire scl_active = byte_active || (state == S_RESTART) || (state == S_STOP);
    wire timer_active = scl_active || start_hold || (state == S_BUS_FREE);

    // 释放 SCL 后等待实际高电平，允许从机延长低电平。
    wire scl_released = scl_active && (phase_count > HALF_LAST[PHASE_WIDTH-1:0]);
    wire timer_ready  = (state == S_BUS_FREE) ? bus_high :
                        (!scl_released || ((state == S_RESTART) ? bus_high : scl_sync[1]));
    wire half_done = timer_ready && (phase_count == HALF_LAST[PHASE_WIDTH-1:0]);
    wire period_done = timer_ready && (phase_count == PERIOD_LAST[PHASE_WIDTH-1:0]);
    wire ack_bit = (bit_count == 4'd8);
    wire byte_done = period_done && ack_bit;

    wire [7:0] tx_data = (state == S_REG_ADDR) ? reg_addr_q :
                         (state == S_WRITE) ? wr_data_q :
                         {slave_addr_q, (state == S_READ_ADDR) || (rw_q && !reg_addr_en_q)};

    // 第一段：时序逻辑，更新状态寄存器。
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
        end else begin
            state <= next_state;
        end
    end

    // 第二段：组合逻辑，根据当前状态和总线反馈决定下一状态。
    always @* begin
        next_state = state;
        case (state)
            S_IDLE: begin
                if (start) begin
                    next_state = S_BUS_FREE;
                end
            end
            S_BUS_FREE: begin
                if (half_done) begin
                    next_state = S_START;
                end
            end
            S_START: begin
                if (half_done) begin
                    next_state = S_ADDR;
                end
            end
            S_ADDR: begin
                if (byte_done) begin
                    if (sda_sync[1]) begin
                        next_state = S_STOP;
                    end else if (reg_addr_en_q) begin
                        next_state = S_REG_ADDR;
                    end else begin
                        next_state = rw_q ? S_READ : S_WRITE;
                    end
                end
            end
            S_REG_ADDR: begin
                if (byte_done) begin
                    if (sda_sync[1]) begin
                        next_state = S_STOP;
                    end else begin
                        next_state = rw_q ? S_RESTART : S_WRITE;
                    end
                end
            end
            S_RESTART: begin
                if (period_done) begin
                    next_state = S_RESTART_HOLD;
                end
            end
            S_RESTART_HOLD: begin
                if (half_done) begin
                    next_state = S_READ_ADDR;
                end
            end
            S_READ_ADDR: begin
                if (byte_done) begin
                    next_state = sda_sync[1] ? S_STOP : S_READ;
                end
            end
            S_WRITE, S_READ: begin
                if (byte_done) begin
                    next_state = S_STOP;
                end
            end
            S_STOP: begin
                if (period_done) begin
                    next_state = S_STOP_WAIT;
                end
            end
            S_STOP_WAIT: begin
                if (bus_high) begin
                    next_state = S_IDLE;
                end
            end
            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

    // 第三段：时序逻辑，锁存请求、收发数据并更新输出。
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            scl_sync      <= 2'b00;
            sda_sync      <= 2'b00;
            phase_count   <= 0;
            bit_count     <= 0;
            slave_addr_q  <= 0;
            rw_q          <= 1'b0;
            reg_addr_en_q <= 1'b0;
            reg_addr_q    <= 0;
            wr_data_q     <= 0;
            rx_shift      <= 0;
            scl_low       <= 1'b0;
            sda_low       <= 1'b0;
            busy          <= 1'b0;
            done          <= 1'b0;
            nack          <= 1'b0;
            rd_data       <= 0;
        end else begin
            scl_sync <= {scl_sync[0], scl};
            sda_sync <= {sda_sync[0], sda};
            busy     <= (next_state != S_IDLE);
            done     <= (state == S_STOP_WAIT) && bus_high;

            if ((state == S_IDLE) && start) begin
                slave_addr_q  <= slave_addr;
                rw_q          <= rw;
                reg_addr_en_q <= reg_addr_en;
                reg_addr_q    <= reg_addr;
                wr_data_q     <= wr_data;
                nack          <= 1'b0;
            end

            if (!timer_active || (state != next_state) || period_done || ((state == S_BUS_FREE) && !timer_ready)) begin
                phase_count <= 0;
            end else if (timer_ready) begin
                phase_count <= phase_count + 1'b1;
            end

            if (byte_active && period_done) begin
                bit_count <= ack_bit ? 4'd0 : bit_count + 1'b1;
                if (sending_byte && ack_bit) begin
                    nack <= sda_sync[1];
                end
                if ((state == S_READ) && !ack_bit) begin
                    rx_shift <= {rx_shift[6:0], sda_sync[1]};
                end
            end

            if ((state == S_STOP_WAIT) && bus_high && rw_q && !nack) begin
                rd_data <= rx_shift;
            end

            if ((start_hold && half_done) || (byte_active && period_done)) begin
                scl_low <= 1'b1;
            end else if (scl_active && half_done) begin
                scl_low <= 1'b0;
            end

            if ((state != next_state) && ((next_state == S_START) || (next_state == S_RESTART_HOLD))) begin
                sda_low <= 1'b1;
            end else if ((state == S_STOP) && period_done) begin
                sda_low <= 1'b0;
            end else if (scl_active && (phase_count == HOLD_LAST[PHASE_WIDTH-1:0])) begin
                // 发完八位后释放 SDA，供从机应答。读完一字节也释放 SDA，发出 NACK。
                sda_low <= (state == S_STOP) || (sending_byte && !ack_bit && !tx_data[3'd7-bit_count[2:0]]);
            end
        end
    end

    // synthesis translate_off
    initial begin
        if ((CLK_FREQ < 1_000_000) || (I2C_FREQ < 1) || (I2C_FREQ > 100_000)) begin
            $display("i2cMaster need CLK_FREQ >= 1 MHz，and I2C_FREQ at 1 to 100000 Hz  ");
            $stop;
        end
    end
    // synthesis translate_on
endmodule
