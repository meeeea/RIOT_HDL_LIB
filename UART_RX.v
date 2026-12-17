`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Riot Operations
// Engineer: Justin Hutchens
// 
// Create Date: 11/28/2026 11:23:07 PM
// Design Name: Parameterized UART_RX
// Module Name: UART_RX
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.02 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

// clk_frequency should be at least 50x that of the baud rate in order to ensure good accurecy.

module UART_RX #(
    parameter clk_frequency_MHz = 100,
    parameter baud = 115_200
    )(
    input clk,
    
    input RX,
    
    output reg [7:0] rData,    
    output reg rValid,
    input rReady
    );
    
    localparam integer baud_count = (clk_frequency_MHz * 1_000_000) / baud;
    
    localparam integer Sample_Point1 = baud_count / 4;
    localparam integer Sample_Point2 = baud_count / 2;
    localparam integer Sample_Point3 = (3 * baud_count) / 4;

    initial rData = 8'hFF;
    initial rValid = 0;
    
    reg [1:0] Data_point;
    
    reg [9:0] data;
    
    reg [3:0] cycle;
    
    reg [15:0] bauder; // slow down clock to 3X baud rate to read.
    reg [1:0] state = 0; 
            // states: 
            // 0b00 await ready (when waiting for parrent to confirm data is recieved)
            // 0b01 wait for negedge of RX
            // 0b10 recive data
            // 0b11 load new data into rdata and move
    reg [1:0] next_state = 0;
    
    reg RX_sync_buf, RX_sync;
    reg Data_majority; // most agreed upon value for RX in that cylce.
    
    always @(posedge clk) begin
        // bauder
        if (bauder > baud_count) begin
            bauder <= 0;
        end else bauder <= bauder + 1;
        
        // update some values
        RX_sync_buf <= RX;
        RX_sync <= RX_sync_buf;
        state <= next_state;
        
        // next_state (self_updates).
        next_state <= (state == 2'b11) ? 2'b00 :
                      ((rReady & rValid) ? 2'b01 
                      : next_state);
        
        // values that don't need to be in a state-matchine
        rValid <= (state == 2'b00);                         
        rData <= (state == 2'b11) ? data[8:1] : rData;
        Data_majority <= (Data_point[0] & Data_point[1]) |
                         (Data_point[0] & RX_sync)       |
                         (Data_point[1] & RX_sync)       ;
                         
        // State actions:
        if (state == 2'b10) begin     // Data_Read State
            if (bauder == Sample_Point1) Data_point[0] <= RX_sync;
            if (bauder == Sample_Point2) Data_point[1] <= RX_sync;
            if (bauder == Sample_Point3) data[cycle] <= Data_majority;
            if (bauder == baud_count) begin
                if (cycle == 9) 
                    next_state <= 2'b11;
                cycle <= cycle + 1;
            end
        end
        
        if (state == 2'b01) begin
            if (~RX_sync) begin
                bauder <= 0;
                next_state <= 2'b10;
                cycle <=0;
            end    
        end
    end
endmodule
