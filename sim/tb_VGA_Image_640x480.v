`timescale 1ns / 1ps
module tb_VGA_Image_640x480;
    reg clk = 0;
    reg LOCKED = 0;
    wire [18:0] pixel_addr;
    reg pixel_data = 0;
    wire video_on, hsync, vsync;
    wire [23:0] RGB;
    reg rom [0:307199];

    VGA_Image_640x480 dut (
        .clk(clk), .LOCKED(LOCKED), .pixel_data(pixel_data),
        .pixel_addr(pixel_addr), .video_on(video_on),
        .hsync(hsync), .vsync(vsync), .RGB(RGB)
    );
    // 25 MHz pixel clock (40ns), sufficient for logic simulation.
    always #20 clk = ~clk;
    initial $readmemb("image_bw_640x480.mem", rom);
    // Models one-cycle synchronous ROM output.
    always @(posedge clk)
        pixel_data <= rom[pixel_addr];

    initial begin
        #115 LOCKED = 1;
        // One complete frame plus a small margin.
        #16900000;
        $finish;
    end
endmodule
