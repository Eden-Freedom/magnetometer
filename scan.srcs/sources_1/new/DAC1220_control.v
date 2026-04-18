`timescale 1ns / 1ps

module DAC1220_control #
(parameter CLK_MASTER_FREQ = 2500, parameter SCLK_FREQ = 250)
    (
    output reg sdio,
    
    input clk, //250k
    input sys_clk,
//    input DAC_valid_pulse,
    
    output reg cs = 1'b0,
    output sclk_slave
    );

//    assign sdio = (!rd_en)? sdio_out:1'bz;
    wire [23:0]da_data_vio;
    
    wire [23:0] dds_data;
    
    assign dds_data = 24'hFFFFF;

    //设置参数
    localparam INITIALIZE_LAST_TIME = 100; //ms，手册上说晶振启动需要25ms，外部激励启动不需要，保险起见，统一延时100ms
    localparam SELF_CALIBRATION_LAST_TIME = 600; //ms，每次启动后进行自校准，手册上最多要500ms，保险起见，延时600ms
    localparam MAX_INITIALIZE_LAST_CNT = INITIALIZE_LAST_TIME*SCLK_FREQ;
    localparam MAX_SELF_CALIBRATION_LAST_CNT = SELF_CALIBRATION_LAST_TIME*SCLK_FREQ;
    
     //总体状态机参数
    localparam IDLE = 3'd0; //空闲状态，无意义，立即转走，留用代码拓展
    localparam INITIALIZE = 3'd1; //第一步，等待DA工作状态
    localparam SELF_CALIBRATION = 3'd2; //第二步，自校准
    localparam WRITE_DATA = 3'd3; //第三步，写数据
    
    //写字节状态机参数
    localparam WRITE_IDLE = 4'd10; //调度
    localparam WRITE_INSR = 4'd11;
    localparam WAIT_4_0 = 4'd12;
    localparam WRITE_BYTE = 4'd13;
    localparam WAIT_8 = 4'd14;
    localparam WRITE_SUSPEND = 4'd15;

     
    reg sclk_slave_en = 1'b0;
    reg initialize_done_flag = 1'b0;
    reg self_calibration_done_flag = 1'b0;
    reg [15:0] initialize_last_cnt = 16'd0;
    reg [31:0] self_calibration_last_cnt = 32'd0;
    reg [7:0] INSR_byte = 8'h00;
    reg [2:0] INSR_bit_index = 3'd0;
    reg [15:0] CMR_byte = 16'h0000;
    reg [15:0] CMR_byte_BEREAD = 16'h0000;
    reg [3:0] CMR_bit_index = 4'd0;
    reg [23:0] DIR_byte = 24'd0;
//    reg [23:0] DIR_byte1 = 24'd0;
//    reg [23:0] DIR_byte2 = 24'd0;
    reg [23:0] DIR_byte_BEREAD = 24'd0;
    reg [4:0] DIR_bit_index = 5'd0;
    reg [3:0] wait_cnt = 4'd0;
    
    reg [2:0] general_st_cur = 3'd0;
    reg [2:0] general_st_next = 3'd0;
    reg [3:0] write_st_cur = 4'd10;
    reg [3:0] write_st_next = 4'd10;
   
    assign sclk_slave = (sclk_slave_en == 1'b1)?clk:1'b0;
//    assign sclk_slave1 = (sclk_slave_en == 1'b1)?clk:1'b0;
//    assign sclk_slave2 = (sclk_slave_en == 1'b1)?clk:1'b0;
    always @(*) begin
        general_st_cur <= general_st_next;
        write_st_cur <= write_st_next;
    end
    
    always @(posedge clk) begin
        case (general_st_cur)
            IDLE: //总状态1
                general_st_next <= INITIALIZE;
            INITIALIZE: begin
                if  (~initialize_done_flag) begin
                    if (initialize_last_cnt == MAX_INITIALIZE_LAST_CNT) begin
                        initialize_done_flag <= 1'b1;
                        initialize_last_cnt <= 16'd0;
                    end
                    else begin
                        initialize_done_flag <= initialize_done_flag;
                        initialize_last_cnt <= initialize_last_cnt+1'b1;
                    end
                end
                else
                    general_st_next <= SELF_CALIBRATION;
            end            
            SELF_CALIBRATION: begin //自校准
                if (~self_calibration_done_flag) begin
                    if (self_calibration_last_cnt == MAX_SELF_CALIBRATION_LAST_CNT) begin
                        self_calibration_done_flag <= 1'b1;
                        self_calibration_last_cnt <= 32'd0;
                    end
                    else begin
                        self_calibration_done_flag <= self_calibration_done_flag;
                        self_calibration_last_cnt <= self_calibration_last_cnt+1'b1;
                    end
                end
                case (write_st_cur)
                    WRITE_IDLE: begin
                        INSR_byte <= 8'h24;
                        CMR_byte <= 16'hc0a0;
                        write_st_next <= WRITE_INSR;
                    end
                    WRITE_INSR: begin
                        sdio <= INSR_byte[3'd7-INSR_bit_index];
                        if (INSR_bit_index == 3'd7) begin
                            write_st_next <= WAIT_4_0;
                            INSR_bit_index <= 3'd0;
                        end
                        else begin
                            sclk_slave_en <= 1'b1;
                            INSR_bit_index <= INSR_bit_index+1'b1;
                        end
                    end
                    WAIT_4_0: begin //延迟4个周期
                        sclk_slave_en <= 1'b0;
                        if (wait_cnt != 4'd3) 
                            wait_cnt <= wait_cnt+1'b1;
                        else begin
                            wait_cnt <= 4'd0;
                            write_st_next <= WRITE_BYTE;
                        end
                    end
                    WRITE_BYTE: begin
                        sdio <= CMR_byte[4'd15-CMR_bit_index];
                        if (CMR_bit_index == 4'd15) begin
                            write_st_next <= WRITE_SUSPEND;
                            CMR_bit_index <= 4'd0;
                        end
                        else begin
                            sclk_slave_en <= 1'b1;
                            CMR_bit_index <= CMR_bit_index+1'b1;
                        end                            
                    end                    
                    WRITE_SUSPEND: begin
                        sclk_slave_en <= 1'b0;
                        sdio <= 1'b0;
                        if (self_calibration_done_flag) begin
                            general_st_next <= WRITE_DATA;
                            write_st_next <= WRITE_BYTE;
                        end
                    end
                endcase
            end             
            WRITE_DATA: begin //写数据，最大速率<5k,，以250kHz的sclk计算
                case (write_st_cur)
                    WRITE_IDLE: begin //最少一个周期
                        DIR_byte <= da_data_vio;//da_data;
//                        DIR_byte1 <= 24'b0;
//                        DIR_byte2 <= 24'b0;
                        write_st_next <= WRITE_INSR;
                        INSR_byte <= 8'h40;
                    end
                    WRITE_INSR: begin //8个周期
                        sdio <= INSR_byte[3'd7-INSR_bit_index];
                        if (INSR_bit_index == 3'd7) begin
                            write_st_next <= WAIT_4_0;
                            INSR_bit_index <= 3'd0;
                        end
                        else begin
                            sclk_slave_en <= 1'b1;
                            INSR_bit_index <= INSR_bit_index+1'b1;
                        end
                    end
                    WAIT_4_0: begin //4个周期
                        sclk_slave_en <= 1'b0;
                        sdio <= 1'b0;
                        if (wait_cnt != 4'd3) begin
                            wait_cnt <= wait_cnt+1'b1;
                        end
                        else begin
                            wait_cnt <= 4'd0;
                            write_st_next <= WRITE_BYTE;
                        end
                    end                  
                    WRITE_BYTE: begin //24个周期   
                        sdio <= DIR_byte[5'd23-DIR_bit_index];
                        if (DIR_bit_index == 5'd23) begin
                            write_st_next <= WAIT_8;
                            DIR_bit_index <= 5'd0;
                        end
                        else begin
                            sclk_slave_en <= 1'b1;
                            DIR_bit_index <= DIR_bit_index+1'b1;
                        end
                    end                    
                    WAIT_8: begin //8个周期
                        sclk_slave_en <= 1'b0;
                        sdio <= 1'b0;
                        if (wait_cnt != 4'd7)
                            wait_cnt <= wait_cnt+1'b1;
                        else begin
                            wait_cnt <= 4'd0;
                            write_st_next <= WRITE_IDLE;
                        end
                    end                   
                endcase
            end    
        endcase
    end
    
    ila_4 u_ila_4 (
	   .clk(sys_clk), // input wire clk

	   .probe0(rd_en), 
	   .probe1(initialize_done_flag),  
	   .probe2(self_calibration_done_flag), 
	   .probe3(initialize_last_cnt), 
	   .probe4(self_calibration_last_cnt), 
	   .probe5(INSR_byte), 
	   .probe6(INSR_bit_index), 
	   .probe7(CMR_byte), 
	   .probe8(CMR_bit_index), 
	   .probe9(DIR_byte),
	   .probe10(DIR_bit_index), 
	   .probe11(wait_cnt), 
	   .probe12(DAC_ready_flag), 
	   .probe13(general_st_cur),
	   .probe14(general_st_next), 
	   .probe15(write_st_cur),
	   .probe16(sdio),
	   .probe17(DAC_valid_pulse),
	   .probe18(sdio_wire),
	   .probe19(sclk_slave),
	   .probe20(cs),
	   .probe21(DIR_byte_BEREAD)
    );
    
vio_0 your_instance_name (
  .clk(sys_clk),                // input wire clk
  .probe_out0(da_data_vio)  // output wire [23 : 0] probe_out0
);
endmodule
