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
    parameter int   T_ACC        = 30,           //DOUT access time, worst case (max) at 10ns margin
    parameter int   EXP_CH       = 0             //channel the spi_interface shoudl request to check DIN
    )(
    input logic cs,
    input logic sclk,
    input logic din,
    output logic dout
);

    logic [15:0] word = {4'b0000, VALUE};       //Z3 Z2 Z1 Z0 DB11 DB10 ... DB0
    int fall_cnt = 0;                           //counts how many SCLK falling edges happened since CS=low
    int rise_cnt = 0;
    initial dout = 1'bz;                        //DOUT not driven while CS is high
    int frame = 0;
    logic [2:0] addr;                           //address bits read from DIN

    //every value sent
    logic [11:0] sent_q[$];
    
    //corner cases
    logic [11:0] fixed_vals[] = '{VALUE, 12'h000, 12'hFFF, 12'h800, 12'h001, 12'h555, 12'hAAA};
    
    function automatic void start_frame();
        logic[11:0] v;
        if(frame < fixed_vals.size()) v = fixed_vals[frame];
        else                          v = 12'($urandom);
        word = {4'b0000, v};
        sent_q.push_back(v);
        frame++;
    endfunction
    
//DOUT updates after each sclk falling edge
    always @(negedge cs) begin
        fall_cnt = 0;
        rise_cnt = 0;
        start_frame();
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
                start_frame();
            end
            #T_ACC dout = word[15 - ((fall_cnt-1) % 16)];
        end
    end
    
    //DIN check: ADC reads DIN on rising edges of each frame (ADD2, ADD1, ADD0)
    always @(posedge sclk) begin
        if(!cs) begin
            rise_cnt++;
            case((rise_cnt - 1) % 16 + 1)       //position in frame
                3: addr[2] = din;
                4: addr[1] = din;
                5: begin
                    addr[0] = din;
                    assert(addr[1:0] == EXP_CH[1:0])
                        else $error("DIN FAIL: design requested IN%0d, expected IN%0d", addr[1:0] + 1, EXP_CH + 1);
                    end
            endcase
        end
    end
        
endmodule
