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
// Description: ADC124S101CIMM/NOPB SPI communication with Digilent Nexys A7-100T
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments: ADC datasheet: https://www.ti.com/lit/ds/symlink/adc124s101.pdf?HQS=dis-dk-null-digikeymode-dsf-pf-null-wwe&ts=1797260982244
// 
//////////////////////////////////////////////////////////////////////////////////


module spi_interface #(
    parameter int CLK_FREQ_HZ       = 100_000_000,  //board clock built-in
    parameter int SCLK_FREQ_HZ      = 12_500_000,   //ADC spec: 8-16MHz
    parameter int SAMPLE_RATE_HZ    = 500_000,      //ADC spec: 500k-1M sps
    parameter int CHANNEL           = 0             //ADC input: 0=IN1, 1=IN2, 2=IN3, 3=IN4
)(
    input logic         clk,                        //board clock
    output logic        din = 1'b0,                 //ADC's DIN pin
    output logic        sclk,                       //to ADC
    output logic        cs = 1'b1,                  //initialize CS=high
    input logic         dout,                       //ADC's DOUT pin
    output logic [11:0] data = '0,
    output logic        data_valid = 1'b0,
    output logic [3:0]  count = 4'd0                //4-bit counter to keep track of position in frame
);

    //derived values
    localparam int SCLK_HALF    = CLK_FREQ_HZ / (2 * SCLK_FREQ_HZ);     //clk cycles per sclk half
    localparam int FRAME_CLKS   = 16 * 2 * SCLK_HALF;                   //clk cycles for 16 SCLKS (1 frame)
    localparam int SAMPLE_CLKS  = CLK_FREQ_HZ / SAMPLE_RATE_HZ;         //clk cycles per sample
    localparam int GAPS_CLKS    = SAMPLE_CLKS - FRAME_CLKS;             //CS=high gaps
   
    localparam int DIV_W = $clog2(SCLK_HALF);           //numbers of bits needed
    localparam int GAP_W = $clog2(GAPS_CLKS + 1);       //numbers of bits needed fo gap counter
    
    //channel address (DIN): ADD2 ADD1 ADD0
    localparam logic [2:0] ADDR = CHANNEL;
    
    //start-up delay; wait for STARTUP_TICKS clk cycles, then pull CS low
    localparam int STARTUP_TICKS = 2;
    logic [$clog2(STARTUP_TICKS):0] startup_cnt = '0;
    
    logic [DIV_W-1:0]   div_cnt = '0;
    logic               sclk_raw = 1'b1;
    
    /*clock divider: while CS is high, hold SCLK high and counter at 0;
    otherwise, for each clk tick: if counter = SCLK_HALF-1 (3 at 12.5MHz), 
    reset to 0 and flip sclk_raw; else add 1*/
    always_ff @(posedge clk) begin
        if (cs) begin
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
    
    always_ff @(posedge clk) begin
        if(sclk_fall) begin
            case (count)
                4'd2: din <= ADDR[2];   //starts cycle 3: ADD2
                4'd3: din <= ADDR[1];   //starts cycle 4: ADD1
                4'd4: din <= ADDR[0];   //starts cycle 5: ADD0
                default: din <= 1'b0;   //don't care
            endcase
        end
    end
    
    //sclk at rising edge 0->1, most stable time to read ADC_DOUT
    logic sclk_rise;
    assign sclk_rise = (div_cnt == SCLK_HALF - 1) && !sclk_raw;
    
    //DOUT receiver: shift in one bit per sclk rising edge
    logic [15:0] rx_shift = '0;
    
    always_ff @(posedge clk) begin
        data_valid <= 1'b0;                     //default or base case: no new data this tick
        if(sclk_rise) begin
            rx_shift <= {rx_shift[14:0], dout}; //shift left
            if(count == 4'd0) begin             //rising edge of cycle 16: last bit
                data <= {rx_shift[10:0], dout}; //DB11...DB1, DB0 is still in dout
                data_valid <= 1'b1;             //new sample ready
            end
        end
    end
endmodule
