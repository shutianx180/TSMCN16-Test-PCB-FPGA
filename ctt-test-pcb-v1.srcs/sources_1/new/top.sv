`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/14/2026 01:32:10 PM
// Design Name: 
// Module Name: top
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


module top(
    input  logic        clk,        // Clock signal Pin E3
    output logic        adc_cs,     // Header JA, Pin C17
    output logic        adc_sclk,   // Header JA, Pin D18
    output logic        adc_din,    // Header JA, Pin E18
    input  logic        adc_dout    // Header JA, Pin G17
    );
    
    logic [11:0] data;
    logic        data_valid;
    
    spi_interface #(.CHANNEL(0)) u_adc(
        .clk(clk), .din(adc_din), .sclk(adc_sclk), .cs(adc_cs), .dout(adc_dout),
        .data(data), .data_valid(data_valid), .count()
    );
    
endmodule
