\## ADC124S101 Driver

Continuous mode: CS goes low after set number of CLK cycles after startup and stays low, including in between all later frames



* Startup: CS held high for STARTUP\_TICKS clk cycles, then pulled low
* Clock divider: 100MHz internal clock, divided to adjustable SCLK (temporarily set to 12.5MHz). Hold sclk high while CS is high, sclk becomes low a half period after CS pulls low (meets t\_CSU)
* sclk\_fall and sclk\_rise: 1-clk pulses marking sclk edges, used as enables for posedge
* count: advances on each sclk falling edge, tracks the position in a frame (wraps 15->0, cycle 16 reads 0)
* DIN of ADC: channel address sent on sclk cycles 3-5 (ADD2, ADD1, ADD0), changed on sclk falling edge and read by ADC on rising edge
* DOUT of ADC: FPGA reads sequentially DOUT value on each sclk rising edge into a 16-bit shift register. At the end of the frame, data=DB11-DB0 and data\_valid set to high for 1 clk

