`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 24位DA 自动忽略低4位，20 位输出
// Create Date: 2025/07/31 11:46:48
// Design Name: 
// Module Name: ADDA
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module DA_VCS(
    input clk_100m,
 
     //--------------串行DA------------------------------------  
    output reg clk_master_VCS = 1'b1,
    output sclk_slave_VCS,
    output cs_VCS ,
    output sdio_VCS,
    
    output reg clk_master_TRI = 1'b1,
    output sclk_slave_TRI,
    output cs_TRI ,
    output sdio_TRI,


   output reg clk_master_FOUT = 1'b1,
   output sclk_slave_FOUT,
   output cs_FOUT,
   output sdio_FOUT
    
);

// 参数定义
  parameter CLK_100M_FREQ=100000000;
       // SPI时钟频率2MHz
  parameter CLK1M_FREQ = 1000;          // SPI时钟频率2MHz
  parameter MAX_CLK1M_CNT = 100*1000/CLK1M_FREQ; //注意，最好为整数
    

// 时钟和复位

reg clk_1m=1'b1;
reg clk1m_cnt;

reg rst_n = 1;
reg [5:0] rst_counter = 0;
reg  [7:0]signal_out_counter;
    

    initial begin
    
     
    end

// 复位逻辑

// 三角波参数

// 直流偏移参数 (0-5V范围)
reg [23:0]DC_OFFSET=0000;   // 2.5V (24位中间值)
wire [23:0]dc_offset;
wire [11:0]step_size; // 精确计算的步进值   671*250/8388607*2.5=.05  2237
reg [11:0]STEP_SIZE=0; // 精确计算的步进值   671*250/8388607*2.5=.05  2237

// 时序逻辑：时钟边沿锁存 dc_offset 到 DC_OFFSET
always @(posedge clk_100m) begin
        DC_OFFSET <= dc_offset;  // 非阻塞赋值（时序逻辑）
        STEP_SIZE <= step_size;
    end


// 三角波生成


parameter TRIANGLE_FREQ = 10;             // 10Hz三角波

parameter UPDATE_RATE = 5000;       // 每0.2ms更新一次 (5000Hz)
localparam UPDATE_INTERVAL = CLK_100M_FREQ / UPDATE_RATE;  // 0.2ms = 20,000个时钟周期
localparam HALF_CYCLE_STEPS = (CLK_100M_FREQ / TRIANGLE_FREQ) / (2 * UPDATE_INTERVAL); // 250步

// 三角波生成
reg [31:0] update_counter = 0;      // 更新间隔计数器
reg [15:0] step_counter = 0;        // 周期步数计数器
reg direction = 0;                  // 0=递增, 1=递减
reg [23:0] triangle_value = 0;      // 当前三角波值
reg [23:0] dac_value = 0;   // DAC输出值 (直流+三角波)

// 三角波生成逻辑：10Hz，幅值每0.2ms更新一次，最大幅值24'h00A7C5


always @(posedge clk_100m ) begin

        if (update_counter == UPDATE_INTERVAL - 1) begin
            update_counter <= 0;
            
            // 更新步数计数器
            step_counter <= step_counter + 1;
            
            // 每250步切换方向
            if (step_counter == HALF_CYCLE_STEPS - 1) begin
                direction <= ~direction;  // 切换方向
                step_counter <= 0;
            end
            
            // 更新三角波值
            if (direction == 0) begin // 递增
                triangle_value <= triangle_value + STEP_SIZE;
            end else begin // 递减
                triangle_value <= triangle_value - STEP_SIZE;
            end
            
              dac_value <= DC_OFFSET + triangle_value;// 计算DAC输出值...
        end else begin
            update_counter <= update_counter + 1;
        end
    end


// ==========================================================================
// DA1220 控制器实例化 - FOUT 通道
// ==========================================================================
  
    parameter CLK_MASTER_FREQ = 2500; //kHz
    parameter SCLK_FREQ = 250; //kHz，sclk的频率不能大于主频率的十分之一，通信时钟
    parameter DDS_EXCITATION_CLK_FREQ = 5; //数据速率5k
    parameter MAX_CLK_MASTER_CNT = 100*1000/CLK_MASTER_FREQ; //注意，最好为整数
    parameter MAX_SCLK_CNT = 100*1000/SCLK_FREQ; //注意，最好为整数

    wire [9:0] MAX_DDS_EXCITATION_CLK_CNT = SCLK_FREQ/DDS_EXCITATION_CLK_FREQ;
/////////////////////////////////DA输出控制///////////////////////////////////////////////////////////////////////
    reg sclk1 = 1'b1;
    reg [5:0] clk_master_cnt = 6'd0;
    reg [9:0] sclk_cnt = 10'd0;
    reg [31:0] dds_excitation_clk_cnt = 16'd0;
    reg dds_data_ready_flag = 1'b0;
//    reg dds_data_ready_flag_reg = 1'b0;
//    wire dds_data_ready_pulse; //给串口模块
    reg DAC_valid_flag;
    reg DAC_valid_flag_reg;
    wire DAC_valid_pulse; 
    wire DAC_ready_flag_VCS;//1
    wire DAC_ready_flag_TRI;//2
    wire  DAC_ready_flag_FOUT;//3
//    reg [23:0] dds_out_data_reg;
    reg [23:0] data_send_to_DAC_VCS = 24'd0;
    reg [13:0] data_send_to_DAC_TRI = 14'd0;
  
    reg [23:0] data_send_to_DAC_FOUT = 24'd0;
//    wire da_data_already_load_flag; //从串口模块出
//    reg da_data_already_load_flag_d1;
//    reg da_data_already_load_flag_d2;


  always @(posedge clk_100m) begin //生成2.5M时钟
        if (clk_master_cnt == MAX_CLK_MASTER_CNT/2-1) begin  
            clk_master_VCS <= ~clk_master_VCS;
            clk_master_TRI <= ~clk_master_TRI;
           clk_master_FOUT <= ~clk_master_FOUT;  // 翻转输出时钟
            clk_master_cnt <= 6'b0;      // 复位计数器
        end 
        else begin
            clk_master_cnt <= clk_master_cnt + 1'b1; // 计数器递增
        end
    end
     always @(posedge clk_100m ) begin //生成250k时钟
        if (sclk_cnt ==MAX_SCLK_CNT/2-1) begin  // 
            sclk1 <= ~sclk1;  // 翻转输出时钟
            sclk_cnt <= 10'b0;      // 复位计数器
        end 
        else begin
            sclk_cnt <= sclk_cnt + 1'b1; // 计数器递增
        end
    end
//    assign dds_data_ready_pulse = dds_data_ready_flag && (~dds_data_ready_flag_reg);
    assign DAC_valid_pulse = DAC_valid_flag && (~DAC_valid_flag_reg);
 
    always @(posedge sclk1) begin        //250k

        DAC_valid_flag_reg <= DAC_valid_flag;

    end 
    
    always @(posedge sclk1) begin //生成DDS采样时钟
        if (dds_excitation_clk_cnt == MAX_DDS_EXCITATION_CLK_CNT) begin  

            dds_excitation_clk_cnt <= 32'd0;
            DAC_valid_flag <= 1'b0;
        end 
        else if (dds_excitation_clk_cnt == MAX_DDS_EXCITATION_CLK_CNT/2) begin
//   
            data_send_to_DAC_FOUT <=dac_value ;
            data_send_to_DAC_VCS <=DC_OFFSET;
            data_send_to_DAC_TRI <=triangle_value;
 
          if (DAC_ready_flag_VCS&&DAC_ready_flag_TRI&&DAC_ready_flag_FOUT)
                DAC_valid_flag <= 1'b1;
//            end
            dds_excitation_clk_cnt <= dds_excitation_clk_cnt + 1'b1;
        end
        else
            dds_excitation_clk_cnt <= dds_excitation_clk_cnt + 1'b1; // 计数器递增
    end   
    
     

    DA1220_control  
        #(.CLK_MASTER_FREQ(CLK_MASTER_FREQ),
          .SCLK_FREQ(SCLK_FREQ))
        FOUT_DA1220_control(
            .clk(sclk1),                   // 使用100MHz时钟
            .sys_clk(clk_100m),                // 系统时钟
            .DAC_valid_pulse(DAC_valid_pulse), // 来自三角波生成器的有效脉冲
            .da_data(data_send_to_DAC_FOUT),               // 要发送的DAC数据
            .sclk_slave(sclk_slave_FOUT),      // SPI时钟输出
            .sdio(sdio_FOUT),                 // SPI数据线
            .DAC_ready_flag(DAC_ready_flag_FOUT), // DAC准备好标志
            .cs(cs_FOUT)                      // 片选信号
    );

    DA1220_control  
    #(.CLK_MASTER_FREQ(CLK_MASTER_FREQ),
       .SCLK_FREQ(SCLK_FREQ))
    TRI_DA1220_control(
        .clk(sclk1),
        .sys_clk(clk_100m),
        .DAC_valid_pulse(DAC_valid_pulse),
        .da_data(data_send_to_DAC_TRI),
        .sclk_slave(sclk_slave_TRI),
        .sdio(sdio_TRI),
        .DAC_ready_flag(DAC_ready_flag_TRI),
        .cs(cs_TRI)
    );

    DA1220_control  
    #(.CLK_MASTER_FREQ(CLK_MASTER_FREQ),
       .SCLK_FREQ(SCLK_FREQ))
    VCS_DA1220_control(
        .clk(sclk1),
        .sys_clk(clk_100m),
        .DAC_valid_pulse(DAC_valid_pulse),
        .da_data(data_send_to_DAC_VCS),
        .sclk_slave(sclk_slave_VCS),
        .sdio(sdio_VCS),
        .DAC_ready_flag(DAC_ready_flag_VCS),
        .cs(cs_VCS)
    );  

    
    ila_6 u_ila_da (
	.clk(clk_100m), // input wire clk
	.probe0(dac_value), // input wire [23:0]  probe0  
	.probe1(DAC_valid_pulse), // input wire [0:0]  probe1 
	.probe2(clk_ad), // input wire [0:0]  probe2
	.probe3(DC_OFFSET), // input wire [23:0]  probe3
	.probe4(triangle_value)// input wire [23:0]  probe4

    );
    vio_1 u_vio (
        .clk(clk_100m),                // input wire clk
        .probe_out0(dc_offset),  // output wire [23 : 0] probe_out0
        .probe_out1(step_size)  // output wire [11 : 0] probe_out1
    );

// 其他通道可以类似实例化
// ...
// ==========================================================================
// 原有逻辑保持不变
// ==========================================================================



endmodule
