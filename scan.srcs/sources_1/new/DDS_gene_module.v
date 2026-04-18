`timescale 1ns / 1ps

module DDS_gene_module(
    
    input clk,
    input sys_clk,
    input dds_gene_en,
    
    output [15:0] dds_data,
    output  dds_data_out_flag
    //output [39:0] scan_delta_phi //当前扫频频率字
    
    );
    
    parameter start_delta_phi = 40'h49667B6;//  2^40*7k/100M=76965814  扫频起始dds步长
    parameter end_delta_phi = 40'h1CAC08312;   // 2^40*700k/100M=7696581394  扫频结束dds步长
   
    reg [39:0] delta_phi_reg = 40'h49667B6;
    reg vio_sweep_start_d1 = 1'b0;
    reg vio_sweep_start_d2 = 1'b0;
    reg sweep_busy = 1'b0;
    reg clk_1m = 1'b0;
    reg clk_1m_cnt = 6'b0;
    
    wire [15:0] dds_data_pre;
    wire [39:0] delta_phi; 
    wire vio_sweep_start;
    wire [31:0] modulate_phase;//调制相位，频率1k
    wire [15:0] modulate_phase_sin; //调制信正弦
    wire [15:0] modulate_phase_cos; //调制信余弦
    
    assign modulate_phase_cos = modulate_phase[15:0];
    assign modulate_phase_sin = modulate_phase[31:16];  
    
    always @(posedge sys_clk) begin//1m 时钟，给调制dds
        if (clk_1m_cnt == 6'd49) begin
            clk_1m_cnt <= 6'd0;
            clk_1m <= ~clk_1m;
        end
        else begin
            clk_1m_cnt <= clk_1m_cnt + 1'b1;
        end
    end  

    always @(posedge sys_clk) begin
        vio_sweep_start_d1 <= vio_sweep_start;
        vio_sweep_start_d2 <= vio_sweep_start_d1;
    end
//    reg [15:0] test_data;
//    always @(posedge sys_clk) begin
//        test_data <= test_data - 16'd256;
//    end
    wire vio_sweep_start_rise;
    assign vio_sweep_start_rise = vio_sweep_start_d1 & (~vio_sweep_start_d2);    
    assign dds_data = dds_data_pre ;
    assign delta_phi = delta_phi_reg + modulate_phase_sin;
    //assign scan_delta_phi = delta_phi_reg;
    always @(posedge sys_clk) begin
        if (vio_sweep_start_rise && !sweep_busy) begin
                sweep_busy <= 1'b1;
                delta_phi_reg <= start_delta_phi;
        end
        else if (sweep_busy) begin
            if (delta_phi_reg >= end_delta_phi - 40'd10) begin
                delta_phi_reg <= start_delta_phi;
                sweep_busy <= 1'b0;
            end
            else begin
                delta_phi_reg <= delta_phi_reg + 40'd10;
                sweep_busy <= 1'b1;
            end
        end
        else begin
                delta_phi_reg <= start_delta_phi;
                sweep_busy <= 1'b0;
        end
    end

//    dds_data_rom u_dds_data_rom (
//      .clka(clk),    // input wire clka
//      .addra(dds_data_rom_address),  // input wire [7 : 0] addra
//      .douta(dds_data_pre)  // output wire [15 : 0] douta
//    );
    dds_compiler_0 scan_magnetic_wave (
        .aclk(sys_clk),                                  // input wire aclk
        .s_axis_config_tvalid(1'b1),  // input wire s_axis_config_tvalid
        .s_axis_config_tdata(delta_phi),    // input wire [39 : 0] s_axis_config_tdata
        .m_axis_data_tvalid(dds_data_out_flag),      // output wire m_axis_data_tvalid
        .m_axis_data_tdata(dds_data_pre),        // output wire [15 : 0] m_axis_data_tdata
        .m_axis_phase_tvalid(m_axis_phase_tvalid),    // output wire m_axis_phase_tvalid
        .m_axis_phase_tdata(m_axis_phase_tdata)      // output wire [39 : 0] m_axis_phase_tdata
    );
    
    // ila_1 u_ila1 (
	//    .clk(sys_clk), // input wire clk
	   
	//    .probe0(dds_gene_en), // input wire [0:0]  probe1 
	//    .probe1(dds_data), // input wire [15:0]  probe2 
	//    .probe2(dds_data_out_flag), // input wire [0:0]  probe3 
	//    .probe3(clk_cnt), // input wire [19:0]  probe4 
	//    .probe4(clk_cnt_limit), // input wire [19:0]  probe5 
	//    .probe5(dds_data_rom_address) // input wire [4:0]  probe6
    // );
    scan_switch your_instance_name (
        .clk(sys_clk),                // input wire clk
  .     probe_out0(vio_sweep_start)  // output wire [0 : 0] probe_out0
    );
    dds_compiler_1 u_dds_compiler_1 (
        .aclk(clk_1m),                                // input wire aclk
        .m_axis_data_tvalid(m_axis_data_tvalid),    // output wire m_axis_data_tvalid
        .m_axis_data_tdata(modulate_phase),      // output wire [31 : 0] m_axis_data_tdata
        .m_axis_phase_tvalid(m_axis_phase_tvalid_module),  // output wire m_axis_phase_tvalid
        .m_axis_phase_tdata(m_axis_phase_tdata1_module)    // output wire [31 : 0] m_axis_phase_tdata
    );
    
endmodule
