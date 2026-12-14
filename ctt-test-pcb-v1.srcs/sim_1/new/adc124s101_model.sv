`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/14/2026 10:41:49 AM
// Design Name: 
// Module Name: adc124s101_model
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


module adc124s101_model #(
    parameter logic [11:0] VALUE = 12'hABC,
    parameter int   T_ACC        = 30           //DOUT access time, worst case (max) at 10ns margin
    )(
    input logic cs,
    input logic sclk,
    input logic din,
    output logic dout
);

    logic [15:0] word = {4'b0000, VALUE};       //Z3 Z2 Z1 Z0 DB11 DB10 ... DB0
    int fall_cnt = 0;                           //counts how many SCLK falling edges happened since CS=low
    initial dout = 1'bz;                        //DOUT not driven while CS is high
    int frame = 0;

//DOUT updates after each sclk falling edge
    always @(negedge cs) begin
        fall_cnt = 0;
        #T_ACC dout = word[15];                 //wait T_ACC, then set dout to bit 15 of frame (MSB first)
    end
    
    always @(posedge cs)
        dout = 1'bz;  
        //not necessary but should simulate the actual ADC behavior (running continuous mode, so CS is never high)
        
    always @(negedge sclk) begin
        if(!cs) begin
            fall_cnt = fall_cnt + 1;
            //when a multiple of 16 sclk edges passed, add 1 to each frame
            if(fall_cnt > 1 && (fall_cnt - 1) % 16 == 0) begin
                frame = frame + 1;
                word = {4'b0000, VALUE + 12'(frame)};
            end
            #T_ACC dout = word[15 - ((fall_cnt-1) % 16)];
        end
    end
        
endmodule
