`timescale 1ns / 1ps

module diff_clock_gene_module(
    input clk,
    
    output clk_p,
    output clk_n
);

    wire clk_to_obuf;
    
    ODDR #(
        .DDR_CLK_EDGE("OPPOSITE_EDGE"),
        .INIT(1'b0),
        .SRTYPE("SYNC")
    ) ODDR_inst (
        .Q(clk_to_obuf),
        .C(clk),
        .CE(1'b1),
        .D1(1'b1),
        .D2(1'b0),
        .R(1'b0),
        .S(1'b0)
    );
    
    OBUFDS obufds_inst (
        .I(clk_to_obuf),
        .O(clk_p),
        .OB(clk_n)
    );
    
//    ila_2 u_ila2 (
//	   .clk(clk), // input wire clk

//	   .probe0(clk), // input wire [0:0]  probe0  
//	   .probe1(clk_p), // input wire [0:0]  probe1 
//	   .probe2(clk_n) // input wire [0:0]  probe2
//    );

endmodule
