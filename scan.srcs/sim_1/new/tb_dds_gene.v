`timescale 1ns / 1ps

module tb_dds_gene_module();
    
    reg clk ;
    reg dds_gene_en = 1'b1;
    wire [15:0] dds_data;
    
    reg [19:0] clk_cnt = 20'd0;
    reg [19:0] clk_cnt_limit = 20'd15_6000;
    reg [5:0] dds_data_rom_address = 8'd0;
    
    initial begin 
        clk = 1'b1;
        forever begin
            #1.25; clk = ~clk;
        end
    end
   
    always @(posedge clk) begin
        if (dds_gene_en) begin
            if  (clk_cnt == clk_cnt_limit-1) begin
                clk_cnt <= 20'd0;
                if (clk_cnt_limit != 20'd21_0000)
                    clk_cnt_limit <= clk_cnt_limit+1'b1;
                else
                    clk_cnt_limit <= 20'd0;
                dds_data_rom_address <= dds_data_rom_address+1'b1;
            end
            else
                clk_cnt <= clk_cnt+1'b1;
        end
        else begin
            dds_data_rom_address <= 8'd0;
            clk_cnt <= 20'd0;
            clk_cnt_limit <= 20'd15_6000;
        end
    end

    dds_data_rom u_dds_data_rom (
      .clka(clk),    // input wire clka
      .addra(dds_data_rom_address),  // input wire [7 : 0] addra
      .douta(dds_data)  // output wire [15 : 0] douta
    );
    
endmodule
