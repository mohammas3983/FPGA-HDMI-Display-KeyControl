`timescale 1ns / 1ps
module View_Control #(
    parameter DEBOUNCE_N=503571, CLICK_N=7553571
)(
    input wire clk, rst,
    input wire [3:0] keys_n,
    output reg [1:0] zoom,
    output reg [9:0] offset_x, offset_y
);
    wire [3:0] press;
    genvar i;
    generate for(i=0;i<4;i=i+1) begin: keys
        Key_Debounce #(.N(DEBOUNCE_N)) db
            (.clk(clk),.rst(rst),.key_in(keys_n[i]),.press(press[i]));
    end endgenerate
    wire right_evt, up_evt, left_evt, down_evt;
    Key_Click #(.N(CLICK_N)) k1
        (.clk(clk),.rst(rst),.press(press[0]),.single_click(right_evt),.double_click(up_evt));
    Key_Click #(.N(CLICK_N)) k2
        (.clk(clk),.rst(rst),.press(press[1]),.single_click(left_evt),.double_click(down_evt));

    reg [1:0] next_zoom;
    integer nx, ny, old_w, old_h, new_w, new_h;
    always @* begin
        next_zoom=zoom;
        nx=offset_x; ny=offset_y;
        old_w=640>>zoom; old_h=480>>zoom;
        if (press[2] && !press[3] && zoom<2) next_zoom=zoom+1'b1;
        else if (press[3] && !press[2] && zoom>0) next_zoom=zoom-1'b1;
        new_w=640>>next_zoom; new_h=480>>next_zoom;
        if (next_zoom!=zoom) begin
            // Keep the viewport center fixed while zooming.
            nx=nx+(old_w-new_w)/2;
            ny=ny+(old_h-new_h)/2;
        end else begin
            if (right_evt && !left_evt) nx=nx+32;
            if (left_evt && !right_evt) nx=nx-32;
            if (up_evt && !down_evt) ny=ny-32;
            if (down_evt && !up_evt) ny=ny+32;
        end
        if(nx<0) nx=0;
        else if(nx>640-new_w) nx=640-new_w;
        if(ny<0) ny=0;
        else if(ny>480-new_h) ny=480-new_h;
    end
    always @(posedge clk) begin
        if(rst) begin zoom<=0; offset_x<=0; offset_y<=0; end
        else begin zoom<=next_zoom; offset_x<=nx; offset_y<=ny; end
    end
endmodule
