module at24 (
    input wire clk,
    input wire rst_n,
    inout wire scl,
    inout wire sda,
    input wire flag,

    output reg flag_led
);
    // ================= 参数配置 =================
    localparam [6:0] ADDR = 7'h50;  // AT24C02 7位从机地址 (A2=A1=A0=0)
    localparam [7:0] TEST_ADDR = 8'h11;  // 测试写入的 EEPROM 字地址
    localparam [7:0] TEST_DATA = 8'hA5;  // 测试写入的数据
    localparam integer DELAY_MAX = 50_000_000 - 1;  // 50MHz 下延时 1s

    // ================= I2C 主机信号 =================
    reg        start;
    wire [6:0] slave_addr = ADDR;
    reg        rw;
    reg        reg_addr_en;
    reg  [7:0] reg_addr;
    reg  [7:0] wr_data;
    wire       busy;
    wire       done;
    wire       nack;
    wire [7:0] rd_data;

    i2cMaster #(
        .CLK_FREQ(50_000_000),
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

    // ================= 触发信号上升沿检测 =================
    reg flag_d;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) flag_d <= 1'b0;
        else flag_d <= flag;
    end
    wire flag_pos = flag && !flag_d;

    // ================= 状态机定义 =================
    localparam [2:0] S_IDLE = 3'd0,  // 空闲，等待启动
    S_WR_REQ = 3'd1,  // 发起写请求（拉高 start 1 拍）
    S_WR_WAIT = 3'd2,  // 等待写完成（done == 1）
    S_WR_DELAY = 3'd3,  // 延时 5ms（等待 EEPROM 内部烧录）
    S_RD_REQ = 3'd4,  // 发起读请求（拉高 start 1 拍）
    S_RD_WAIT = 3'd5,  // 等待读完成（done == 1）
    S_DONE = 3'd6;  // 比对回读数据，控制 LED

    reg [2:0] state, next_state;
    localparam integer DELAY_W = $clog2(DELAY_MAX + 1);
    reg  [DELAY_W-1:0] delay_cnt;
    wire               delay_done = (delay_cnt == DELAY_MAX);

    // 第一段：状态寄存器
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) state <= S_IDLE;
        else state <= next_state;
    end

    // 第二段：次态组合逻辑
    always @* begin
        next_state = state;
        case (state)
            S_IDLE: begin
                if (flag_pos && !busy) begin
                    next_state = S_WR_REQ;
                end
            end
            S_WR_REQ: begin
                next_state = S_WR_WAIT;
            end
            S_WR_WAIT: begin
                if (done) begin
                    next_state = nack ? S_IDLE : S_WR_DELAY;
                end
            end
            S_WR_DELAY: begin
                if (delay_done && !busy) begin
                    next_state = S_RD_REQ;
                end
            end
            S_RD_REQ: begin
                next_state = S_RD_WAIT;
            end
            S_RD_WAIT: begin
                if (done) begin
                    next_state = nack ? S_IDLE : S_DONE;
                end
            end
            S_DONE: begin
                next_state = S_IDLE;
            end
            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

    // 第三段：时序输出与计数逻辑
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            start       <= 1'b0;
            rw          <= 1'b0;
            reg_addr_en <= 1'b0;
            reg_addr    <= TEST_ADDR;
            wr_data     <= TEST_DATA;
            delay_cnt   <= {DELAY_W{1'b0}};
            flag_led    <= 1'b0;
        end else begin
            // 默认拉低 start，确保每次请求只持续 1 个时钟周期
            start <= 1'b0;

            case (next_state)
                S_WR_REQ: begin
                    flag_led    <= 1'b0;  // 开始新一轮测试，先熄灭指示灯
                    rw          <= 1'b0;  // 写模式
                    reg_addr_en <= 1'b1;  // 发送字地址
                    reg_addr    <= reg_addr + 8'h01;
                    wr_data     <= wr_data + 8'h01;
                    start       <= 1'b1;
                    delay_cnt   <= {DELAY_W{1'b0}};
                end

                S_WR_DELAY: begin
                    if (delay_done) delay_cnt <= {DELAY_W{1'b0}};
                    else delay_cnt <= delay_cnt + {{(DELAY_W - 1) {1'b0}}, 1'b1};
                end

                S_RD_REQ: begin
                    rw          <= 1'b1;  // 读模式（随机读）
                    reg_addr_en <= 1'b1;  // 保持使用本轮累加后的字地址
                    start       <= 1'b1;
                    delay_cnt   <= {DELAY_W{1'b0}};
                end

                S_DONE: begin
                    // 校验回读数据是否与写入数据一致
                    if (rd_data == wr_data) begin
                        flag_led <= 1'b1;  // 校验通过，点亮 LED
                    end else begin
                        flag_led <= 1'b0;  // 校验失败，保持熄灭
                    end
                    delay_cnt <= {DELAY_W{1'b0}};
                end

                default: begin
                    delay_cnt <= {DELAY_W{1'b0}};
                end
            endcase
        end
    end

    // ================= ILA 在线调试探针 =================
    ila_0 u_ila_0 (
        .clk   (clk),
        .probe0(flag_pos),
        .probe1(state[1:0]),
        .probe2(done),
        .probe3(nack),
        .probe4(rd_data),
        .probe5(flag_led),
        .probe6({u_i2cMaster.scl_sync[1], u_i2cMaster.sda_sync[1]})
    );

endmodule
