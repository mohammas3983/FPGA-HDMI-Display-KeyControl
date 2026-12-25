`timescale 1ns/1ps
module tb_keys;
    reg clk=0, locked=0;
    reg [3:0] keys_n=4'b1111;
    reg pixels[0:307199];
    reg pixel_data=0;
    wire [18:0] addr;
    wire video_on,hsync,vsync;
    wire [23:0] rgb;
    VGA_Image_640x480 #(.DEBOUNCE_N(4),.CLICK_N(40)) dut
        (.clk(clk),.LOCKED(locked),.keys_n(keys_n),.pixel_data(pixel_data),
         .pixel_addr(addr),.video_on(video_on),.hsync(hsync),.vsync(vsync),.RGB(rgb));
    always #5 clk=~clk;
    always @(posedge clk) pixel_data<=pixels[addr];
    task cycles(input integer n);
        repeat(n) @(negedge clk);
    endtask
    task click(input integer k);
        keys_n[k]=0; cycles(10); keys_n[k]=1; cycles(10);
    endtask
    task check_view(input integer z,x,y);
        if(dut.zoom!==z || dut.offset_x!==x || dut.offset_y!==y)
            $fatal(1,"view mismatch: actual %0d %0d %0d expected %0d %0d %0d",dut.zoom,dut.offset_x,dut.offset_y,z,x,y);
    endtask
    integer i,x,y,idx,edge_count=0;
    reg expected;
    initial begin
        $readmemb("../HDMI_BW_640x480_Vivado2020/image_bw_640x480.mem",pixels);
        cycles(10); locked=1;
        wait(dut.ready); @(negedge clk);
        for(i=0;i<307200;i=i+1) begin
            x=i%640;y=i/640;
            expected=0;
            if(x!=0) expected=expected | (pixels[i]^pixels[i-1]);
            if(y!=0) expected=expected | (pixels[i]^pixels[i-640]);
            if(dut.edge_mem[i]!==expected) $fatal(1,"edge mismatch at %0d",i);
            edge_count=edge_count+expected;
        end
        $display("EDGE_ALL_PASS pixels=%0d",edge_count);
        // A short bounce must not count.
        keys_n[2]=0;cycles(2);keys_n[2]=1;cycles(12);check_view(0,0,0);
        // Held key produces one event, not continuous zoom.
        keys_n[2]=0;cycles(100);check_view(1,160,120);
        keys_n[2]=1;cycles(10);
        click(0);cycles(50);check_view(1,192,120);
        click(0);click(0);cycles(50);check_view(1,192,88);
        click(1);cycles(50);check_view(1,160,88);
        click(1);click(1);cycles(50);check_view(1,160,120);
        click(2);cycles(10);check_view(2,240,180);
        click(2);cycles(10);check_view(2,240,180);
        click(3);cycles(10);check_view(1,160,120);
        click(3);cycles(10);check_view(0,0,0);
        click(0);cycles(50);check_view(0,0,0);
        click(2);cycles(10);check_view(1,160,120);
        // Wait for next frame, verify rendered zoom settings.
        wait(dut.render_zoom==1); @(negedge clk);
        if(dut.render_x!=160 || dut.render_y!=120) $fatal(1,"render snapshot mismatch");
        for(i=0;i<4000;i=i+1) begin
            x=dut.h_count;y=dut.v_count;
            idx=(y/2+120)*640+(x/2+160);
            expected=0;
            if(x<640 && y<480) expected=dut.edge_mem[idx];
            cycles(1);
            if(video_on!==(x<640 && y<480)) $fatal(1,"video enable mismatch");
            if(rgb!==(expected?24'hFFFFFF:24'h000000)) $fatal(1,"zoom pixel mismatch");
        end
        $display("KEYS_AND_ZOOM_PASS");
        $finish;
    end
    initial begin #20000000; $fatal(1,"timeout"); end
endmodule
