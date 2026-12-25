`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/07/2026 11:50:02 AM
// Design Name: 
// Module Name: VGA_Sync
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

`timescale 1ns / 1ps

module VGA_Sync(
    input wire clk,
    input wire LOCKED,
    output wire video_on,
    output wire hsync,
    output wire vsync,
    output reg [23:0] RGB
);

    // Horizontal timing
    localparam H_DISPLAY = 640;
    localparam H_FP      = 16;
    localparam H_SYNC    = 96;
    localparam H_BP      = 48;
    localparam H_TOTAL   = H_DISPLAY + H_FP +
                           H_SYNC + H_BP;

    // Vertical timing - standard 640x480 @ 60Hz
    localparam V_DISPLAY = 480;
    localparam V_FP      = 10;
    localparam V_SYNC    = 2;
    localparam V_BP      = 33;
    localparam V_TOTAL   = V_DISPLAY + V_FP +
                           V_SYNC + V_BP;

    // 0 = Solid red
    // 1 = Color bars
    localparam SHOW_BARS = 1'b0;

    reg [9:0] h_count = 10'd0;
    reg [9:0] v_count = 10'd0;

    // Counters
    always @(posedge clk) begin
        if (!LOCKED) begin
            h_count <= 10'd0;
            v_count <= 10'd0;
        end
        else if (h_count == H_TOTAL - 1) begin
            h_count <= 10'd0;

            if (v_count == V_TOTAL - 1)
                v_count <= 10'd0;
            else
                v_count <= v_count + 10'd1;
        end
        else begin
            h_count <= h_count + 10'd1;
        end
    end

    // Sync signals
    assign hsync = ~(
        (h_count >= H_DISPLAY + H_FP) &&
        (h_count < H_DISPLAY + H_FP + H_SYNC)
    );

    assign vsync = ~(
        (v_count >= V_DISPLAY + V_FP) &&
        (v_count < V_DISPLAY + V_FP + V_SYNC)
    );

    assign video_on =
        (h_count < H_DISPLAY) &&
        (v_count < V_DISPLAY);

    // RGB output
    // Digilent RGB2DVI expects RBG byte order
    always @(*) begin
        RGB = 24'h000000;

        if (video_on) begin

            if (!SHOW_BARS) begin
                RGB = 24'hFF0000; // Solid red
            end
            else begin
                if (h_count < 91)
                    RGB = 24'hFF00FF; // Yellow
                else if (h_count < 182)
                    RGB = 24'h00FFFF; // Cyan
                else if (h_count < 273)
                    RGB = 24'h0000FF; // Green
                else if (h_count < 364)
                    RGB = 24'hFFFF00; // Magenta
                else if (h_count < 455)
                    RGB = 24'hFF0000; // Red
                else if (h_count < 546)
                    RGB = 24'h00FF00; // Blue
                else
                    RGB = 24'h000000; // Black
            end
        end
    end

endmodule
