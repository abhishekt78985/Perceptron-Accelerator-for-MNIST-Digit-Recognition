`timescale 1ns / 1ps


//Rectified Linear Unit (ReLU) activation function

module ReLU  #(parameter dataWidth=16,weightIntWidth=4) 
(
    input           clk,
    input   [2*dataWidth-1:0]   x,
    output  reg [dataWidth-1:0]  out
);

	always @(posedge clk)
	begin
	    if($signed(x) >= 0)
	    begin
		if(|x[2*dataWidth-1-:weightIntWidth+1])  // Check OverFlow
		    out <= {1'b0,{(dataWidth-1){1'b1}}}; // Positive Saturation (Highest +ve value)
		else
		    out <= x[2*dataWidth-1-weightIntWidth-:dataWidth];
	    end
	    else
		out <= 0; // For -ve value input
	end

endmodule
