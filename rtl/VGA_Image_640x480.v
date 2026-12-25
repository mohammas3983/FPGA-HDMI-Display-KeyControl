`timescale 1ns / 1ps
module VGA_Image_640x480 #(
    parameter DEBOUNCE_N=503571, CLICK_N=7553571
)(
    input wire clk, LOCKED, pixel_data,
    input wire [3:0] keys_n,
    output wire [18:0] pixel_addr,
    output reg video_on, hsync, vsync,
    output wire [23:0] RGB
);
    // Scan original ROM once, in raster order. ROM latency = one clock.
    reg [18:0] scan_addr, addr_d;
    reg [9:0] scan_x, scan_y, x_d, y_d;
    reg issued_all, valid_d, ready;
    assign pixel_addr=issued_all ? 19'd0 : scan_addr;
    reg line_buffer [0:639];
    reg left_pixel;
    wire edge_pixel=((x_d!=0) && (pixel_data ^ left_pixel)) |
                    ((y_d!=0) && (pixel_data ^ line_buffer[x_d]));
    always @(posedge clk) begin
        if(!LOCKED) begin
            scan_addr<=0; scan_x<=0; scan_y<=0;
            addr_d<=0; x_d<=0; y_d<=0;
            issued_all<=0; valid_d<=0; ready<=0; left_pixel<=0;
        end else begin
            valid_d<=!issued_all;
            if(!issued_all) begin
                addr_d<=scan_addr; x_d<=scan_x; y_d<=scan_y;
                if(scan_addr==307199) issued_all<=1;
                else begin
                    scan_addr<=scan_addr+1'b1;
                    if(scan_x==639) begin scan_x<=0; scan_y<=scan_y+1'b1; end
                    else scan_x<=scan_x+1'b1;
                end
            end
            if(valid_d) begin
                left_pixel<=pixel_data;
                line_buffer[x_d]<=pixel_data;
                if(addr_d==307199) ready<=1;
            end
        end
    end

    // Independent viewport control; render settings update at frame boundary.
    wire [1:0] zoom;
    wire [9:0] offset_x, offset_y;
    View_Control #(.DEBOUNCE_N(DEBOUNCE_N),.CLICK_N(CLICK_N)) ctrl
        (.clk(clk),.rst(!LOCKED),.keys_n(keys_n),.zoom(zoom),
         .offset_x(offset_x),.offset_y(offset_y));
    reg [1:0] render_zoom;
    reg [9:0] render_x, render_y;
    reg [9:0] h_count, v_count;
    wire in_active=(h_count<640)&&(v_count<480);
    wire [9:0] img_x=(h_count>>render_zoom)+render_x;
    wire [9:0] img_y=(v_count>>render_zoom)+render_y;
    wire [18:0] x19={9'b0,img_x}, y19={9'b0,img_y};
    wire [18:0] display_addr=in_active ? ((y19<<9)+(y19<<7)+x19) : 19'd0;

    // A single-port 307200-bit block RAM stores the calculated edges.
    // During startup it is written; afterward it is read synchronously.
    (* ram_style="block" *) reg edge_mem [0:307199];
    reg output_pixel;
    always @(posedge clk) begin
        if(LOCKED && valid_d)
            edge_mem[addr_d]<=edge_pixel;
        else if(LOCKED && ready)
            output_pixel<=edge_mem[display_addr];
    end
    always @(posedge clk) begin
        if(!LOCKED || !ready) begin
            h_count<=0; v_count<=0;
            render_zoom<=0; render_x<=0; render_y<=0;
            video_on<=0; hsync<=1; vsync<=1;
        end else begin
            // Same VGA timing as the known-working design.
            video_on<=in_active;
            hsync<=~((h_count>=656)&&(h_count<752));
            vsync<=~((v_count>=490)&&(v_count<492));
            if(h_count==799) begin
                h_count<=0;
                if(v_count==524) begin
                    v_count<=0;
                    render_zoom<=zoom; render_x<=offset_x; render_y<=offset_y;
                end else v_count<=v_count+1'b1;
            end else h_count<=h_count+1'b1;
        end
    end
    assign RGB=(video_on && output_pixel) ? 24'hFFFFFF : 24'h000000;
endmodule
