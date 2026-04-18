`timescale 1ns / 1ps

module top_module (
    input sys_clk_p,
    input sys_clk_n,

    //-----------------------------------------    
    output reg        da_reset = 1'b0,
    output            cs,
    output            sclk_slave,
    output            sdio,
    output            da_clk_p,
    output            da_clk_n,
    output     [15:0] dds_data,
    output reg        da_data_clk = 1'b0,
    output reg        da_iqsel = 1'b0,
    output reg        da_oneportclock = 1'b0,
    output reg [13:0] p2_port_data = 14'd0,
    //--------------------------------------------------

    output reg clk_master = 1'b1,
    output     sclk_slave1,
    output     cs1,
    output     sdio1,
    //-------------------����������DA-----------------


    output clk_master_TRI,
    output sclk_slave_TRI,
    output cs_TRI,
    output sdio_TRI,


    output     clk_master_FOUT,
    output     sclk_slave_FOUT,
    output     cs_FOUT,
    output     sdio_FOUT,
    //--------------����AD------------------------------------   
    output     adc_dclk,
    output     adc_cs_n,
    //input adc_dout,    
    output reg RXD = 1'b1
);
  wire        clk_100m;
  wire        sclk;  //10M
  wire        da_clk;  //100M
  wire        da_clk_slave;
  wire        clk_400m;  //400M
  wire        dds_gene_en;
  wire        dds_data_transfer_flag;

  wire [39:0] scan_delta_phi;  //DDS扫频输出的频率
  wire [39:0] locked_delta_phi;  //找到的最低点对应的频率

  assign da_clk_p = da_clk_slave;
  assign da_clk_n = ~da_clk_slave;

  parameter CLK_MASTER_FREQ = 2500;  //kHz
  parameter SCLK_FREQ = 250; //kHz��sclk��Ƶ�ʲ��ܴ�����Ƶ�ʵ�ʮ��֮һ
  parameter DDS_EXCITATION_CLK_FREQ = 1;  //DDS�Ĳ���ʱ��,����10
  parameter MAX_CLK_MASTER_CNT = 100 * 1000 / CLK_MASTER_FREQ;  //ע�⣬���Ϊ����
  parameter MAX_SCLK_CNT = 100 * 1000 / SCLK_FREQ;  //ע�⣬���Ϊ����
  wire [ 9:0] MAX_DDS_EXCITATION_CLK_CNT = 2 * SCLK_FREQ / DDS_EXCITATION_CLK_FREQ;

  reg         sclk1 = 1'b1;
  reg  [ 5:0] clk_master_cnt = 6'd0;
  reg  [ 9:0] sclk_cnt = 10'd0;
  reg  [31:0] dds_excitation_clk_cnt = 16'd0;

  always @(posedge clk_100m) begin  //����2.5Mʱ��
    if (clk_master_cnt == MAX_CLK_MASTER_CNT / 2 - 1) begin
      clk_master     <= ~clk_master;  // ��ת���ʱ��
      clk_master_cnt <= 6'b0;  // ��λ������
    end
    else begin
      clk_master_cnt <= clk_master_cnt + 1'b1;  // ����������
    end
  end

  always @(posedge clk_100m) begin  //����200kʱ��
    if (sclk_cnt == MAX_SCLK_CNT / 2 - 1) begin  // ÿ124�����ڷ�תһ��
      sclk1    <= ~sclk1;  // ��ת���ʱ��
      sclk_cnt <= 10'b0;  // ��λ������
    end
    else begin
      sclk_cnt <= sclk_cnt + 1'b1;  // ����������
    end
  end
  //------------------------------AD����-------------------------------------
  reg  [ 9:0] start_cnt = 10'd0;
  reg         start = 1'b0;
  wire [15:0] adc_data;
  wire        data_valid;

  always @(posedge clk_100m) begin
    if (start_cnt == 10'd499) begin
      start_cnt <= 10'd0;
      start     <= 1'b1;  // ���1������
    end
    else begin
      start_cnt <= start_cnt + 1'b1;
      start     <= 1'b0;
    end
  end
  //-----------------------------------------------------------------    
  DAC1220_control #(
      .CLK_MASTER_FREQ(CLK_MASTER_FREQ),
      .SCLK_FREQ(SCLK_FREQ)
  ) u_DAC1220_control (
      .clk(sclk1),
      .sys_clk(clk_100m),
      .sclk_slave(sclk_slave1),
      .sdio(sdio1),
      .cs(cs1)
  );

  DA_waveform_gene_module u_DA_waveform_gene_module (
      .clk(clk_100m),
      .sclk(sclk),
      .da_clk(da_clk),
      .dds_data_come_flag(dds_data_transfer_flag),

      .sclk_slave(sclk_slave),
      .da_clk_slave(da_clk_slave),
      .sdio(sdio),
      .cs(cs),
      .dds_gene_en(dds_gene_en)
  );

  DDS_gene_module u_DDS_gene_module (
      .clk(clk_400m),
      .dds_gene_en(dds_gene_en),
      .sys_clk(clk_100m),

      .dds_data(dds_data),
      .dds_data_out_flag(dds_data_transfer_flag)
      //.scan_delta_phi(scan_delta_phi)
  );

  //    diff_clock_gene_module u_diff_clock_gene_module(
  //        .clk(da_clk_slave),

  //        .clk_p(da_clk_p),
  //        .clk_n(da_clk_n)
  //    );

  single_end_clock_gene_module u_single_end_clock_gene_module (
      .clk_p(sys_clk_p),
      .clk_n(sys_clk_n),

      .clk(clk_100m)
  );

  general_clock_gene_module u_general_clock_gene_module (
      .clk_400m(clk_400m),
      .da_clk(da_clk),
      .sclk(sclk),

      .clk_100m(clk_100m)
  );

  ADS8326_ctrl #(
      .CLK_DIV(10)
  ) u_ADS8326_ctrl (
      .clk       (clk_100m),
      .start     (start),
      .adc_dout  (adc_dout),
      .adc_cs_n  (adc_cs_n),
      .adc_dclk  (adc_dclk),
      .adc_data  (adc_data),
      .data_valid(data_valid),
      .busy      ()
  );
  DA_VCS u_DA_VCS (
      .clk_100m(clk_100m),

      //--------------����DA------------------------------------  
      .clk_master_VCS(clk_master_VCS),
      .sclk_slave_VCS(sclk_slave_VCS),
      .cs_VCS(cs_VCS),
      .sdio_VCS(sdio_VCS),

      .clk_master_TRI(clk_master_TRI),
      .sclk_slave_TRI(sclk_slave_TRI),
      .cs_TRI(cs_TRI),
      .sdio_TRI(sdio_TRI),

      .clk_master_FOUT(clk_master_FOUT),
      .sclk_slave_FOUT(sclk_slave_FOUT),
      .cs_FOUT(cs_FOUT),
      .sdio_FOUT(sdio_FOUT)
  );

endmodule
