`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Riot Opeerations
// Engineer: Justin Hutchens
// 
// Create Date: 11/28/2026 11:20:05 PM
// Design Name: 
// Module Name: UART_TX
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


module UART_TX # (
    parameter clk_freq_MHz = 100,
    parameter baud = 115200
    )(
        //clk
        input clk,
        
        //UART_I/O
        output reg TX,
                
        // TX inputs
        input [7:0] wData,
        input wValid,
        output reg wReady
    );
    
    localparam baud_count = clk_freq_MHz * 1_000_000 / baud;
    
    reg [9:0] data;
    
    reg [3:0] sender; // how many bits we've sent
    
    reg [16:0] bauder; 
    reg state = 0; // 0 = waiting for data; 1 = data is sending
    reg next_state = 0;
    
    always @(posedge clk)
 begin
        if (bauder > baud_count) begin
             bauder <= 0;
             
             if (state) begin
                TX <= data[0];
                data <= {1'b1, data[9:1]};
                
                sender <= sender + 1;            
                if (sender == 4'd10) // if we are done sending, end send state
                begin
                    sender <= 4'h0;
                    next_state <= 0;
                    wReady <= 1;
                end
            end
            else begin
                TX <= 1;
                if (wValid) begin
                   next_state <= 1;
                   wReady <= 0;
                   data <= {1'b1, wData, 1'b0};
    
                end
            end
        end else bauder <= bauder + 1;
        
        state <= next_state;
    end
endmodule
