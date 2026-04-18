module dip_detector(
    input  wire        clk,               // 系统时钟 100M
    input  wire        rst_n,             // 低有效复位

    input  wire        sweep_start,       // 本轮扫频开始（与第一点start同拍）
    input  wire        sweep_end,         // 本轮扫频结束（与最后一点start同拍）
    input  wire        start,             // 每个采样点触发
    input  wire [15:0] adc_data,          // ADC输出数据
    input  wire        adc_data_valid,    // ADC数据有效
    input  wire [39:0] current_delta_phi, // 当前采样点对应的delta_phi

    output reg  [39:0] locked_delta_phi,  // 最低点对应的delta_phi
    output reg  [15:0] min_adc_out,       // 最低点幅值
    output reg         lock_valid         // 结果有效脉冲
);

    reg [39:0] delta_phi_latched;   // 锁存当前采样点对应的delta_phi
    reg        sweep_end_latched;   // 锁存当前采样点是否为最后一点

    reg [15:0] min_adc_val;         // 当前轮最小幅值
    reg [39:0] min_delta_phi;       // 当前轮最小幅值对应delta_phi
    reg        searching;           // 正在搜索最低点
    reg        has_sample;          // 本轮是否已经有有效采样

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            delta_phi_latched <= 40'd0;
            sweep_end_latched <= 1'b0;

            min_adc_val       <= 16'hFFFF;
            min_delta_phi     <= 40'd0;
            searching         <= 1'b0;
            has_sample        <= 1'b0;

            locked_delta_phi  <= 40'd0;
            min_adc_out       <= 16'hFFFF;
            lock_valid        <= 1'b0;
        end
        else begin
            lock_valid <= 1'b0;  // 默认拉低，只在出结果那一拍拉高

            // 新一轮扫频开始：清空最小值记录
            if (sweep_start) begin
                searching         <= 1'b1;
                has_sample        <= 1'b0;
                min_adc_val       <= 16'hFFFF;
                min_delta_phi     <= 40'd0;
                sweep_end_latched <= 1'b0;
            end

            // 在start时锁存本次采样对应的delta_phi
            // 加上(sweep_start)是为了兼容“第一点start与sweep_start同拍”
            if (start && (searching || sweep_start)) begin
                delta_phi_latched <= current_delta_phi;
                sweep_end_latched <= sweep_end;
            end

            // ADC结果回来后，拿锁存的delta_phi来比较
            if (searching && adc_data_valid) begin
                // 第一笔样本，或者发现更小值
                if (!has_sample || (adc_data < min_adc_val)) begin
                    has_sample    <= 1'b1;
                    min_adc_val   <= adc_data;
                    min_delta_phi <= delta_phi_latched;
                end

                // 如果这一点是最后一点，则输出结果
                if (sweep_end_latched) begin
                    searching  <= 1'b0;
                    lock_valid <= 1'b1;

                    // 最后一点本身就是最小值
                    if (!has_sample || (adc_data < min_adc_val)) begin
                        locked_delta_phi <= delta_phi_latched;
                        min_adc_out      <= adc_data;
                    end
                    else begin
                        locked_delta_phi <= min_delta_phi;
                        min_adc_out      <= min_adc_val;
                    end
                end
            end
        end
    end

endmodule