// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2024.2 (win64) Build 5239630 Fri Nov 08 22:35:27 MST 2024
// Date        : Mon Mar 30 17:10:51 2026
// Host        : Eden running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               d:/Study/magnetometer/scan/scan.gen/sources_1/ip/general_clock_gene_module/general_clock_gene_module_stub.v
// Design      : general_clock_gene_module
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7k410tffg900-2
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* CORE_GENERATION_INFO = "general_clock_gene_module,clk_wiz_v6_0_15_0_0,{component_name=general_clock_gene_module,use_phase_alignment=true,use_min_o_jitter=false,use_max_i_jitter=false,use_dyn_phase_shift=false,use_inclk_switchover=false,use_dyn_reconfig=false,enable_axi=0,feedback_source=FDBK_AUTO,PRIMITIVE=MMCM,num_out_clk=3,clkin1_period=10.000,clkin2_period=10.000,use_power_down=false,use_reset=false,use_locked=false,use_inclk_stopped=false,feedback_type=SINGLE,CLOCK_MGR_TYPE=NA,manual_override=false}" *) 
module general_clock_gene_module(clk_400m, da_clk, sclk, clk_100m)
/* synthesis syn_black_box black_box_pad_pin="clk_100m" */
/* synthesis syn_force_seq_prim="clk_400m" */
/* synthesis syn_force_seq_prim="da_clk" */
/* synthesis syn_force_seq_prim="sclk" */;
  output clk_400m /* synthesis syn_isclock = 1 */;
  output da_clk /* synthesis syn_isclock = 1 */;
  output sclk /* synthesis syn_isclock = 1 */;
  input clk_100m;
endmodule
