`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/04/01 22:51:10
// Design Name: 
// Module Name: sweep_demod_ctrl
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


// module absorption_dip_tracker(
//     input  wire        clk,               // 系统时钟 (如100MHz)
//     input  wire        rst_n,             // 复位信号
    
//     // --- 同步与状态信号 ---
//     input  wire        lock_enable,       // 锁定使能信号 (0:仅监测, 1:开启PID锁定)
//     input  wire        sweep_sync,        // 扫描周期同步脉冲 (标志着7-700kHz扫描循环的开始)
    
//     // --- AD数据输入端 (连接ADS8326_ctrl) ---
//     input  wire [15:0] adc_data,          // AD采集的幅度数据
//     input  wire        adc_data_valid,    // AD数据有效标志
    
//     // --- 状态输出 (用于Debug或上位机监控) ---
//     output reg  [15:0] current_min_val,   // 当前周期找到的最低点幅值
//     output reg  [15:0] current_min_index, // 当前周期最低点对应的频率索引
//     output reg  [15:0] target_min_index,  // 锁定的目标频率基准索引
    
//     // --- DA控制输出端 (连接至 VCS DAC 控制模块) ---
//     output reg  [23:0] vcs_bias_adj,      // 输出给VCSEL偏置DAC的补偿调节量
//     output reg         vcs_bias_valid     // 调节量更新有效脉冲
// );



// endmodule
`timescale 1ns / 1ps

module dip_detector(
    input  wire        clk,            // 系统时钟 
    input  wire        rst_n,          // 复位信号 (低有效)

    // --- 扫描同步与数据输入 ---
    input  wire        sweep_start,    // 扫描周期同步脉冲：每次7-700kHz扫描开始时给一个高脉冲
    input  wire [15:0] adc_data,       // 接入 ADS8326 输出的 adc_data
    input  wire        adc_data_valid, // 接入 ADS8326 的 data_valid

    // --- 结果输出 ---
    output reg  [39:0] locked_freq_idx // 输出：本轮扫描找到的最低点对应的频率索引
);

    reg [39:0] current_idx; // 当前采样点计数（代表当前频率位置）
    reg [15:0] min_adc_val; // 临时存储当前周期的最小幅值
    reg [39:0] min_idx;     // 临时存储当前最小幅值对应的索引

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_idx     <= 40'd0;
            min_adc_val     <= 16'hFFFF;
            min_idx         <= 40'd0;
            locked_freq_idx <= 40'd0;
        end 
        else if (sweep_start) begin
            // 1. 新一轮扫描开始（上一轮结束），将上一轮找到的最低点位置输出
            locked_freq_idx <= min_idx;
            
            // 2. 复位内部寄存器，准备重新寻找
            current_idx     <= 40'd0;
            min_adc_val     <= 16'hFFFF; // 赋最大初值
        end 
        else if (adc_data_valid) begin
            // 每次有新的AD数据进来，位置计数器加1
            current_idx <= current_idx + 40'b1; 
            
            // 比较并记录最低点及其位置
            if (adc_data < min_adc_val) begin
                min_adc_val <= adc_data;
                min_idx     <= current_idx;
            end
        end
    end

endmodule