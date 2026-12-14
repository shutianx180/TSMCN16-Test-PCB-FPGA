`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/14/2026 01:27:42 AM
// Design Name: 
// Module Name: spi_interface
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


module spi_interface #(
    parameter int CLK_FREQ_HZ       = 100_000_000,  //board clock built-in
    parameter int SCLK_FREQ_HZ      = 12_500_000,   //ADC spec: 8-16MHz
    parameter int SAMPLE_RATE_HZ    = 500_000       //ADC spec: 500k-1M sps
)(
    input logic         clk,                        //board clock
    input logic         din,                        //ADC's DOUT pin
    output logic        sclk,                       //to ADC
    output logic        cs = 1'b1,                  //initialize CS=high
    output logic        dout,                       //ADC's DIN pin
    output logic [11:0] data,
    output logic        data_valid,
    output logic [3:0]  count = 4'd0                //4-bit counter to keep track of position in frame
);

    //derived values
    localparam int SCLK_HALF    = CLK_FREQ_HZ / (2 * SCLK_FREQ_HZ);     //clk cycles per sclk half
    localparam int FRAME_CLKS   = 16 * 2 * SCLK_HALF;                   //clk cycles for 16 SCLKS (1 frame)
    localparam int SAMPLE_CLKS  = CLK_FREQ_HZ / SAMPLE_RATE_HZ;         //clk cycles per sample
    localparam int GAPS_CLKS    = SAMPLE_CLKS - FRAME_CLKS;             //CS=high gaps
   
    localparam int DIV_W = $clog2(SCLK_HALF);           //numbers of bits needed
    localparam int GAP_W = $clog2(GAPS_CLKS + 1);       //numbers of bits needed fo gap counter
    
    localparam int STARTUP_TICKS = 2;
    logic [$clog2(STARTUP_TICKS):0] startup_cnt = '0;
    
    logic [DIV_W-1:0]   div_cnt = '0;
    logic               sclk_raw = 1'b1;
    
    /*clock divider: for every FPGA (fast) clock tick, if the counter is at 3,
    reset the counter to 0 and flip the slow clock; otherwise add 1 to counter*/
    always_ff @(posedge clk) begin
        if (cs) begin           //If CS is high, don't start SCLK yet
            div_cnt <= '0;
            sclk_raw <= 1'b1;
        end else if(div_cnt == SCLK_HALF - 1) begin
            div_cnt <= '0;
            sclk_raw <= ~sclk_raw;
        end else begin
            div_cnt <= div_cnt + 1;
        end
    end
    
    //high for 1 clk when sclk_raw is about to flip (1->0)
    logic sclk_fall;
    assign sclk_fall = (div_cnt == SCLK_HALF - 1) && sclk_raw;
    
    //SCLK pin: high while CS is high, follows sclk_raw while CS is low
    assign sclk = cs ? 1'b1 : sclk_raw;
    
    //pull CS low after STARTUP_TICKS time
    always_ff @(posedge clk) begin
        if(startup_cnt < STARTUP_TICKS) begin
            startup_cnt <= startup_cnt + 1;
        end else begin
            cs <= 1'b0;
        end
    end
    
    //count SCLK cycles, advance once per SCLK on falling edge, wraps around at 15
    always_ff @(posedge clk) begin
        if(sclk_fall)
            count <= count + 4'd1;
    end
    
    
endmodule
