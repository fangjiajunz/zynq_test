module at24 (
    input wire clk,
    input wire rst_n,
    inout wire scl,
    inout wire sda,
    input wire flag
);
    localparam [6:0] ADDR = 7'h50;
    reg start;
    wire [6:0] slave_addr = ADDR;
    reg rw;
    reg reg_addr_en;
    reg [7:0] reg_addr;
    reg [7:0] wr_data;
    wire busy;
    wire done;
    wire nack;
    wire [7:0] rd_data;
    i2cMaster #(
        .CLK_FREQ(50_000_000),
        // 系统时钟频率，单位 Hz
        // SCL 目标频率，单位 Hz
        .I2C_FREQ(100_000)
    ) u_i2cMaster (
        .clk        (clk),
        .rst_n      (rst_n),
        .scl        (scl),
        .sda        (sda),
        .start      (start),        // busy 为低时拉高一个 clk，锁存本次请求
        .slave_addr (slave_addr),   // 7 位从机地址，不含读写位
        .rw         (rw),           // 0 写，1 读
        .reg_addr_en(reg_addr_en),  // 置 1 时先写入一个字节的寄存器地址
        .reg_addr   (reg_addr),
        .wr_data    (wr_data),
        .busy       (busy),
        .done       (done),         // STOP 完成后拉高一个 clk
        .nack       (nack),         // 从机未应答，保持到下一次请求
        .rd_data    (rd_data)       // 最近一次成功读取的数据
    );

    localparam [2:0] S_IDLE = 3'd0,  // 空闲，等待启动或检查 !busy
    S_WR_REQ = 3'd1,  // 配置写参数，拉高 start 1 拍
    S_WR_WAIT = 3'd2,  // 等待 done == 1（检查 nack）
    S_WR_DELAY = 3'd3,  // 延时 5ms（等待 AT24C02 内部烧录完成）
    S_RD_REQ = 3'd4,  // 配置读参数，拉高 start 1 拍
    S_RD_WAIT = 3'd5,  // 等待 done == 1，锁存 rd_data
    S_DONE = 3'd6;  // 流程结束    
    reg [3:0] state, next_state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
        end else begin
            state <= next_state;
        end
    end
    reg flag_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) flag_d <= 1'b0;
        else flag_d <= flag;
    end

    wire flag_pos = flag && !flag_d;

    // 50MHz 下 5ms 需要计数 250_000 次
    localparam integer DELAY_MAX = 250_000 - 1;
    reg  [17:0] delay_cnt;
    wire        delay_done = (delay_cnt == DELAY_MAX);

    always @* begin
        next_state = state;
        case (state)
            S_IDLE: begin
                // 确保收到触发标志且底层 I2C 空闲
                if (flag_pos && !busy) begin
                    next_state = S_WR_REQ;
                end
            end
            S_WR_REQ: begin
                // 该状态只停留 1 拍，在第三段拉高 start 并发出参数
                next_state = S_WR_WAIT;
            end
            S_WR_WAIT: begin
                // 等待底层 I2C 发送完 STOP 并拉高 done
                if (done) begin
                    // 如果从机 NACK，直接回 IDLE（或重试）；正常 ACK 则进 5ms 延时
                    next_state = nack ? S_IDLE : S_WR_DELAY;
                end
            end
            S_WR_DELAY: begin
                // 等待 5ms 计数器计满（delay_done 在第三段产生）
                if (delay_done) begin
                    next_state = S_IDLE;  // 若后面还要读，这里改为 S_RD_REQ
                end
            end
            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

    reg [7:0] g_wr_data;
    reg [7:0] g_reg_addr;

    // 第三段：时序逻辑 —— 输出赋值与 5ms 延时计数
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            start       <= 1'b0;
            rw          <= 1'b0;
            reg_addr_en <= 1'b0;
            reg_addr    <= 8'h00;
            wr_data     <= 8'h00;
            delay_cnt   <= 18'd0;
        end else begin
            // 默认拉低 start，保证它只持续 1 个时钟周期
            start <= 1'b0;

            case (next_state)
                S_WR_REQ: begin
                    // 在这一拍把参数和 start 同时送给 u_i2cMaster
                    rw          <= 1'b0;  // 0 表示写
                    reg_addr_en <= 1'b1;  // 使能字地址
                    reg_addr    <= 8'h10;  // 要写的 EEPROM 地址（示例）
                    wr_data     <= 8'hA5;  // 要写入的数据（示例）
                    start       <= 1'b1;  // 拉高 1 拍触发传输
                end

                S_WR_DELAY: begin
                    if (delay_done) delay_cnt <= 18'd0;
                    else delay_cnt <= delay_cnt + 1'b1;
                end

                default: begin
                    delay_cnt <= 18'd0;
                end
            endcase
        end
    end

endmodule
