`timescale 1ns / 1ps
module Key_Debounce #(parameter N=503571)(
    input wire clk, rst, key_in,
    output reg press
);
    (* ASYNC_REG = "TRUE" *) reg key_ff1, key_ff2;
    reg key_stable;
    reg [(N>1?$clog2(N):1)-1:0] counter;
    always @(posedge clk) begin
        if (rst) begin
            key_ff1<=1; key_ff2<=1; key_stable<=1;
            counter<=0; press<=0;
        end else begin
            key_ff1<=key_in; key_ff2<=key_ff1;
            press<=0;
            if (key_ff2==key_stable) counter<=0;
            else if (counter==N-1) begin
                key_stable<=key_ff2; counter<=0;
                if (!key_ff2) press<=1;
            end else counter<=counter+1'b1;
        end
    end
endmodule
