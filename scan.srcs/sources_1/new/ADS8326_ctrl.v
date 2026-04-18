`timescale 1ns / 1ps

module ADS8326_ctrl #(
    parameter CLK_DIV = 10   // adc_dclk = clk/(2*CLK_DIV) DA时钟5M
)(
    input  wire        clk,         // 系统时钟100M
    input  wire        start,       // 200k脉冲，发出时开始采样
    input  wire        adc_dout,    // AD输出

    output reg         adc_cs_n    = 1'b1,   // CS信号，地位有效
    output reg         adc_dclk    = 1'b0,   // ADS8326 DCLOCK
    output reg [15:0]  adc_data    = 16'd0,  // 采样数字量结果
    output reg         data_valid  = 1'b0,   // 
    output reg         busy        = 1'b0   // 正在采样指示器
);

    localparam IDLE    = 2'd0;
    localparam CONVERT = 2'd1;
    localparam DONE    = 2'd2;

    reg [1:0]  state         = IDLE;
    reg [15:0] clk_div_cnt   = 16'd0;
    reg        dclk_en       = 1'b0;

    reg [5:0]  dclk_fall_cnt = 6'd0;   // 统计DCLOCK下降沿个数
    reg [4:0]  bit_cnt       = 5'd0;   // 接收16位数据计数
    reg [15:0] shift_reg     = 16'd0;

    reg adc_dclk_d1 = 1'b0;
    wire dclk_rise;
    wire dclk_fall;
    wire dclk_fall_d1;
    wire dclk_fall_d2;
    assign dclk_rise = ( adc_dclk && !adc_dclk_d1);
    assign dclk_fall = (!adc_dclk &&  adc_dclk_d1);

    // 保存上一拍adc_dclk，用于边沿检测
    always @(posedge clk) begin
        adc_dclk_d1 <= adc_dclk;
    end

    // 产生 adc_dclk
    always @(posedge clk) begin
        if (dclk_en) begin
            if (clk_div_cnt == CLK_DIV - 1) begin
                clk_div_cnt <= 16'd0;
                adc_dclk    <= ~adc_dclk;
            end
            else begin
                clk_div_cnt <= clk_div_cnt + 1'b1;
            end
        end
        else begin
            clk_div_cnt <= 16'd0;
            adc_dclk    <= 1'b0;
        end
    end

    // 主状态机
    always @(posedge clk) begin
        data_valid <= 1'b0;  

        case (state)
            IDLE: begin
                adc_cs_n      <= 1'b1;
                dclk_en       <= 1'b0;
                busy          <= 1'b0;
                dclk_fall_cnt <= 6'd0;
                bit_cnt       <= 5'd0;
                shift_reg     <= 16'd0;

                if (start) begin
                    adc_cs_n <= 1'b0;   
                    dclk_en  <= 1'b1;
                    busy     <= 1'b1;
                    state    <= CONVERT;
                end
            end

            CONVERT: begin
                if (dclk_fall) begin
                    dclk_fall_cnt <= dclk_fall_cnt + 1'b1;
                end

                if (dclk_rise) begin
                    if ((dclk_fall_cnt >= 6) && (dclk_fall_cnt <= 21)) begin
                        shift_reg <= {shift_reg[14:0], adc_dout};
                        bit_cnt   <= bit_cnt + 1'b1;
                    end
                end

                // 22个时钟结束一次完整转换
                if (dclk_fall_cnt == 6'd22) begin
                    adc_cs_n   <= 1'b1;
                    dclk_en    <= 1'b0;
                    busy       <= 1'b0;
                    adc_data   <= shift_reg;
                    data_valid <= 1'b1;
                    state      <= DONE;
                end
            end

            DONE: begin
                state <= IDLE;
            end

            default: begin
                state <= IDLE;
            end
        endcase
    end
    // ila_5  u_ila_5 (
    //     .clk(clk), // input wire clk
    
    
    //     .probe0(start), // input wire [0:0]  probe0  
    //     .probe1(adc_dout), // input wire [0:0]  probe1 
    //     .probe2(adc_dclk), // input wire [0:0]  probe2 
    //     .probe3(data_valid), // input wire [0:0]  probe3 
    //     .probe4(adc_data), // input wire [15:0]  probe4 
    //     .probe5(state), // input wire [1:0]  probe5 
    //     .probe6(adc_cs_n), // input wire [0:0]  probe5 
    //     .probe7(shift_reg) // input wire [0:0]  probe5 
    // );
endmodule