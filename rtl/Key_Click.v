`timescale 1ns / 1ps
module Key_Click #(parameter N=7553571)(
    input wire clk, rst, press,
    output reg single_click, double_click
);
    reg waiting;
    reg [(N>1?$clog2(N):1)-1:0] counter;
    always @(posedge clk) begin
        if (rst) begin
            waiting<=0; counter<=0; single_click<=0; double_click<=0;
        end else begin
            single_click<=0; double_click<=0;
            if (!waiting) begin
                if (press) begin
                 waiting<=1; counter<=0;
                  end
            end 
            else if (press) begin
                double_click<=1;
                 waiting<=0;
            end 
            else if (counter==N-1)
             begin
                single_click<=1; waiting<=0;
            end 
            else
             counter<=counter+1'b1;
        end
    end
endmodule
