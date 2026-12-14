`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/14/2026 01:41:43 AM
// Design Name: 
// Module Name: testbench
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

`default_nettype none

module testbench;
    logic           clock   = 1'b0;
    logic           din_sig = 1'b0;
    logic           sclk_sig, dout_sig, cs_sig, data_valid_sig;
    logic [11:0]    data_sig;
    logic [3:0]     count_sig;
    
    always #5 clock = ~clock; //1MHz clock, toggle every 500ns
    
    spi_interface spi_interface_inst (
        .clk        (clock),
        .din        (din_sig),
        .sclk       (sclk_sig),
        .cs         (cs_sig),
        .dout       (dout_sig),
        .data       (data_sig),
        .data_valid (data_valid_sig),
        .count      (count_sig)
    );
    
    initial begin
        #5_000 $finish;        //5us = 5 clock cycles
    end
    

endmodule
`default_nettype wire