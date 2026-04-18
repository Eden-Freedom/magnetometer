`timescale 1ns / 1ps

module DA_waveform_gene_module(
    input clk,
    input sclk,
    input da_clk,
    input dds_data_come_flag,
    
    output sclk_slave,
    output da_clk_slave,
    output reg sdio = 0,
    output reg cs = 1'b1,
    output reg dds_gene_en = 1'b0
    
);

    parameter WAIT_BEFORE_SET = 3'd0;
    parameter WRITE_COMMS_REG = 3'd1;
    parameter WRITE_FILTER_REG= 3'd2;
    parameter WRITE_DATA_REG = 3'd3;
    parameter WAIT_32_CLK = 3'd4;
    parameter SETTING_DONE = 3'd5;

    reg [2:0] st_before = 3'd0;
    reg [2:0] st_cur = 3'd0;
    reg [2:0] st_next = 3'd0;
    reg [4:0] wait_32_clk_cnt = 5'd0;
    reg [31:0] wait_before_set_cnt = 32'd0; 
    reg [3:0] setting_reg_index = 16'd0;
    
    reg sclk_slave_en=  1'b0;
    assign sclk_slave = (sclk_slave_en == 1'b1)?sclk:1'b1;
    reg dds_data_come_flag_d1 = 1'b0;
    reg dds_data_come_flag_d2 = 1'b0;
    reg da_clk_slave_en = 1'b1;
    reg [4:0] da_clk_slave_en_cnt = 5'd0;
    assign da_clk_slave = (da_clk_slave_en == 1'b1)?da_clk:1'b0;
    
    reg [15:0] COMMS_reg = 16'h00_80;
    reg [15:0] FILTER_reg = 16'h01_00;
    reg [15:0] DATA_reg = 16'h02_80;
    
    always @(negedge sclk) begin
        st_cur <= st_next;
    end

    always @(negedge sclk) begin
        case (st_cur)
            WAIT_BEFORE_SET: begin
                if (wait_before_set_cnt == 32'd65535) begin
                    wait_before_set_cnt <= 32'd0;
                    st_next <= WAIT_32_CLK;
                    st_before <= st_cur;
                end
                else begin
                    wait_before_set_cnt <= wait_before_set_cnt+1'b1;
                    st_next <= st_next;
                    st_before <= st_before;
                end
            end
            WRITE_COMMS_REG, WRITE_FILTER_REG, WRITE_DATA_REG: begin
                case (st_before)
                    WAIT_BEFORE_SET: 
                        sdio <= COMMS_reg[4'd15-setting_reg_index];
                    WRITE_COMMS_REG: 
                        sdio <= FILTER_reg[4'd15-setting_reg_index];   
                    WRITE_FILTER_REG: 
                        sdio <= DATA_reg[4'd15-setting_reg_index];        
                endcase
                 if (setting_reg_index == 4'd15) begin
                     st_next <= WAIT_32_CLK;
                     sclk_slave_en <= sclk_slave_en;
                     setting_reg_index <= 4'd0;
                 end
                 else begin
                     st_next <= st_next;
                     sclk_slave_en <= 1'b1;
                     setting_reg_index <= setting_reg_index+1'b1;
                 end
                 st_before <= st_cur;
            end
            WAIT_32_CLK: begin
                sclk_slave_en <= 1'b0;
                if (wait_32_clk_cnt == 5'd31) begin
                    wait_32_clk_cnt <= 5'd0;
                    cs <= cs;
                    case (st_cur)
                        WAIT_BEFORE_SET:
                            st_next <= WRITE_COMMS_REG;
                        WRITE_COMMS_REG: 
                            st_next <= WRITE_FILTER_REG;
                        WRITE_FILTER_REG: 
                            st_next <= WRITE_DATA_REG;
                        WRITE_DATA_REG: 
                            st_next <= SETTING_DONE;
                    endcase
                end
                else begin
                    wait_32_clk_cnt <= wait_32_clk_cnt+1'b1;
                    if (wait_32_clk_cnt <= 5'd16)
                        cs <= 1'b1;
                    else
                        cs <= 1'b0;
                end
            end
            SETTING_DONE: begin
                dds_gene_en <= 1'b1;
            end
        endcase
    end
    
    always @(posedge da_clk) begin
        dds_data_come_flag_d1 <= dds_data_come_flag;
        dds_data_come_flag_d2 <= dds_data_come_flag_d1;
    end
    
    always @(posedge da_clk) begin
        if (!dds_gene_en)
            da_clk_slave_en <= 1'b1;
        else begin
           if (dds_data_come_flag_d2) 
               da_clk_slave_en <= 1'b1;
           else
               da_clk_slave_en <= 1'd0;        
        end
    end
    
//    ila_0 u_ila0 (
//	   .clk(clk), // input wire clk

//	   .probe0(sclk), // input wire [0:0]  probe0  
//	   .probe1(dds_data_come_flag), // input wire [0:0]  probe2 
//	   .probe2(sclk_slave), // input wire [0:0]  probe3 
//	   .probe3(sdio), // input wire [0:0]  probe5 
//	   .probe4(cs ), // input wire [0:0]  probe6 
//	   .probe5(dds_gene_en), // input wire [0:0]  probe7 
//	   .probe6(st_before), // input wire [2:0]  probe8 
//	   .probe7(st_cur), // input wire [2:0]  probe9 
//	   .probe8(st_next), // input wire [2:0]  probe10 
//	   .probe9(wait_32_clk_cnt), // input wire [4:0]  probe11 
//	   .probe10(setting_reg_index), // input wire [3:0]  probe12 
//	   .probe11(sclk_slave_en), // input wire [0:0]  probe13 
//	   .probe12(dds_data_come_flag_d2), // input wire [0:0]  probe14 
//	   .probe13(da_clk_slave_en), // input wire [0:0]  probe15 
//	   .probe14(da_clk_slave_en_cnt), // input wire [4:0]  probe16 
//	   .probe15(COMMS_reg), // input wire [15:0]  probe17 
//	   .probe16(FILTER_reg), // input wire [15:0]  probe18 
//	   .probe17(DATA_reg) // input wire [15:0]  probe19
//    );

endmodule