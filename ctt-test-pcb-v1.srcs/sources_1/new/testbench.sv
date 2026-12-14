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
    int checked     = 0;
    int errors      = 0;
    logic [11:0] expected;

    localparam int TEST_CH = 2;     //passed to adc_model to check DIN

    logic           clock   = 1'b0;
    logic           dout_sig;
    logic           sclk_sig, din_sig, cs_sig, data_valid_sig;
    logic [11:0]    data_sig;
    logic [3:0]     count_sig;
    
    always #5 clock = ~clock; //100MHz clock, toggle every 5ns
    
    spi_interface #(.CHANNEL(TEST_CH)) spi_interface_inst (
        .clk        (clock),
        .din        (din_sig),
        .sclk       (sclk_sig),
        .cs         (cs_sig),
        .dout       (dout_sig),
        .data       (data_sig),
        .data_valid (data_valid_sig),
        .count      (count_sig)
    );
   
    
    adc124s101_model #(.VALUE(12'hABC), .T_ACC(30), .EXP_CH(TEST_CH)) adc_model(
        .cs     (cs_sig),
        .sclk   (sclk_sig),
        .din    (din_sig),
        .dout   (dout_sig)
    );
    
    always @(posedge clock) begin
        if(data_valid_sig) begin
            expected = adc_model.sent_q.pop_front();
            assert(data_sig == expected)
                $display("PASS frame %0d: data = %h", checked, data_sig);
            else begin
                $error("FAIL frame %0d: got %h, expected %h", checked, data_sig, expected);
                errors++;
            end
            checked++;
        end
                
    end
    
    initial begin
        #20_000 
        if (errors == 0) 
            $display("All %0d frames passed", checked);
        else
            $display("%0d of %0d frames failed", errors, checked);
        $finish;        
    end

endmodule
`default_nettype wire