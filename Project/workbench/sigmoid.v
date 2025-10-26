`timescale 1ns / 1ps

//  lookup table (LUT)-based sigmoid activation function
module Sigmoid #(parameter inWidth=10, dataWidth=8)
(
	input	clk,
	input	[inWidth-1:0] x,
	output	[dataWidth-1:0] out
);
    
	reg [dataWidth-1:0] mem [2**inWidth-1:0];
	reg [inWidth-1:0] y;
	
	// Memory Initialization
	initial
	begin
		$readmemb("sigContent.mif",mem);
	end
    
	// Input Range Adjustment
	always @(posedge clk)
	begin
		y <= x + (1 << (inWidth - 1)); 
	end

	assign out = mem[y];
    
endmodule
