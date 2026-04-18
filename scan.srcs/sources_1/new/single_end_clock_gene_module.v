`timescale 1ns / 1ps


module single_end_clock_gene_module(
    input clk_p,
    input clk_n,
    
    output clk
    );
    
    wire clk_to_gbuf;
    
    IBUFDS diff_inst ( 
        .O(clk_to_gbuf),    
        .I(clk_p),  
        .IB(clk_n)   
    );
    
    BUFG BUFG_inst ( 
        .O(clk),  
        .I(clk_to_gbuf)  
    ); 
    
//    ila_3 u_ila4(
//	    .clk(clk_p), // input wire 

//	    .probe0(clk_p), // input wire [0:0]  probe0  
//	    .probe1(clk_n), // input wire [0:0]  probe1 
//	    .probe2(clk) // input wire [0:0]  probe2
//);
    
endmodule
