// Perceptron Test Bench

`timescale 1ns / 1ps
`include "include.v"
`define MaxTestSamples 100 

module perceptron_tb();
integer cycle_count;
reg reset;
reg clock;
reg [`dataWidth-1:0] in;
reg in_valid;
reg [`dataWidth-1:0] in_mem [784:0];
reg [7:0] fileName[23:0];
reg s_axi_awvalid;
reg [31:0] s_axi_awaddr;
wire s_axi_awready;
reg [31:0] s_axi_wdata;
reg s_axi_wvalid;
wire s_axi_wready;
wire s_axi_bvalid;
reg s_axi_bready;
wire intr;
reg [31:0] axiRdData;
reg [31:0] s_axi_araddr;
wire [31:0] s_axi_rdata;
reg s_axi_arvalid;
wire s_axi_arready;
wire s_axi_rvalid;
reg s_axi_rready;
reg [`dataWidth-1:0] expected;

wire [31:0] numNeurons[31:1];
wire [31:0] numWeights[31:1];

assign numNeurons[1] = 30;
assign numNeurons[2] = 30;
assign numNeurons[3] = 10;
assign numNeurons[4] = 10;

assign numWeights[1] = 784;
assign numWeights[2] = 30;
assign numWeights[3] = 30;
assign numWeights[4] = 10;

integer right = 0;
integer wrong = 0;

// DUT instantiation
perceptron 
dut(
	.s_axi_aclk(clock),
	.s_axi_aresetn(~reset),
	.s_axi_awaddr(s_axi_awaddr),
	.s_axi_awprot(0),
	.s_axi_awvalid(s_axi_awvalid),
	.s_axi_awready(s_axi_awready),
	.s_axi_wdata(s_axi_wdata),
	.s_axi_wstrb(4'hF),
	.s_axi_wvalid(s_axi_wvalid),
	.s_axi_wready(s_axi_wready),
	.s_axi_bresp(),
	.s_axi_bvalid(s_axi_bvalid),
	.s_axi_bready(s_axi_bready),
	.s_axi_araddr(s_axi_araddr),
	.s_axi_arprot(0),
	.s_axi_arvalid(s_axi_arvalid),
	.s_axi_arready(s_axi_arready),
	.s_axi_rdata(s_axi_rdata),
	.s_axi_rresp(),
	.s_axi_rvalid(s_axi_rvalid),
	.s_axi_rready(s_axi_rready),
	.axis_in_data(in),
	.axis_in_data_valid(in_valid),
	.axis_in_data_ready(),
	.intr(intr)
);
	initial begin
		clock = 1'b0;
		s_axi_awvalid = 1'b0;
		s_axi_bready = 1'b0;
		s_axi_wvalid = 1'b0;
		s_axi_arvalid = 1'b0;
	end

	always #5 clock = ~clock;

	function [7:0] to_ascii;
		input integer a;
		begin
		    to_ascii = a + 48;
		end
	endfunction

	always @(posedge clock) begin
		s_axi_bready <= s_axi_bvalid;
		s_axi_rready <= s_axi_rvalid;
	end

	task writeAxi(input [31:0] address, input [31:0] data);
	begin 
		@(posedge clock); 
		s_axi_awvalid <= 1'b1;
		s_axi_awaddr <= address;
		s_axi_wdata <= data;
		s_axi_wvalid <= 1'b1;
		wait(s_axi_wready);
		@(posedge clock);
		s_axi_awvalid <= 1'b0;
		s_axi_wvalid <= 1'b0;
		@(posedge clock);
	end
	endtask

	task readAxi(input [31:0] address);
	begin
		@(posedge clock);
		s_axi_arvalid <= 1'b1;
		s_axi_araddr <= address;
		wait(s_axi_arready);
		@(posedge clock);
		s_axi_arvalid <= 1'b0;
		wait(s_axi_rvalid);
		@(posedge clock);
		axiRdData <= s_axi_rdata;
		@(posedge clock);
	end
	endtask

	// Configure Weights
	task configWeights();
	integer i, j, k, t;
	integer neuronNo_int;
	reg [`dataWidth:0] config_mem[783:0];
	begin
	    @(posedge clock);
	    for (k = 1; k <= `numLayers; k = k + 1) begin
		writeAxi(12, k); 
		for (j = 0; j < numNeurons[k]; j = j + 1) begin
		    neuronNo_int = j;
		    fileName[0] = "f";
		    fileName[1] = "i";
		    fileName[2] = "m";
		    fileName[3] = ".";
		    if (j > 9) begin
		        fileName[4] = 48;
		        fileName[5] = 48;
		        i = 0;
		        while (neuronNo_int != 0) begin
		            fileName[i + 4] = to_ascii(neuronNo_int % 10);
		            neuronNo_int = neuronNo_int / 10;
		            i = i + 1;
		        end
		        fileName[6] = "_";
		        fileName[7] = to_ascii(k);
		        fileName[8] = "_";
		        fileName[9] = "w";
		        $readmemb({fileName[9], fileName[8], fileName[7], fileName[6], fileName[5], fileName[4], fileName[3],
		                   fileName[2], fileName[1], fileName[0]}, config_mem);
		    end else begin
		        fileName[4] = 48;
		        i = 0;
		        while (neuronNo_int != 0) begin
		            fileName[i + 4] = to_ascii(neuronNo_int % 10);
		            neuronNo_int = neuronNo_int / 10;
		            i = i + 1;
		        end
		        fileName[5] = "_";
		        fileName[6] = to_ascii(k);
		        fileName[7] = "_";
		        fileName[8] = "w";
		        $readmemb({fileName[8], fileName[7], fileName[6], fileName[5], fileName[4], fileName[3],
		                   fileName[2], fileName[1], fileName[0]}, config_mem);
		    end
		    writeAxi(16, j); 
		    for (t = 0; t < numWeights[k]; t = t + 1) begin
		        writeAxi(0, {15'd0, config_mem[t]});
		    end
		end
	    end
	end
	endtask

	// Configure Bias
	task configBias();
	integer i, j, k;
	integer neuronNo_int;
	reg [31:0] bias[0:0];
	begin
	    @(posedge clock);
	    for (k = 1; k <= `numLayers; k = k + 1) begin
		writeAxi(12, k); 
		for (j = 0; j < numNeurons[k]; j = j + 1) begin
		    neuronNo_int = j;
		    fileName[0] = "f";
		    fileName[1] = "i";
		    fileName[2] = "m";
		    fileName[3] = ".";
		    if (j > 9) begin
		        fileName[4] = 48;
		        fileName[5] = 48;
		        i = 0;
		        while (neuronNo_int != 0) begin
		            fileName[i + 4] = to_ascii(neuronNo_int % 10);
		            neuronNo_int = neuronNo_int / 10;
		            i = i + 1;
		        end
		        fileName[6] = "_";
		        fileName[7] = to_ascii(k);
		        fileName[8] = "_";
		        fileName[9] = "b";
		        $readmemb({fileName[9], fileName[8], fileName[7], fileName[6], fileName[5], fileName[4], fileName[3],
		                   fileName[2], fileName[1], fileName[0]}, bias);
		    end else begin
		        fileName[4] = 48;
		        i = 0;
		        while (neuronNo_int != 0) begin
		            fileName[i + 4] = to_ascii(neuronNo_int % 10);
		            neuronNo_int = neuronNo_int / 10;
		            i = i + 1;
		        end
		        fileName[5] = "_";
		        fileName[6] = to_ascii(k);
		        fileName[7] = "_";
		        fileName[8] = "b";
		        $readmemb({fileName[8], fileName[7], fileName[6], fileName[5], fileName[4], fileName[3],
		                   fileName[2], fileName[1], fileName[0]}, bias);
		    end
		    writeAxi(16, j); // Write neuron number
		    writeAxi(4, {15'd0, bias[0]});
		end
	    end
	end
	endtask

	task sendData();
	integer t;
	begin
	    $readmemb({fileName[17], fileName[16], fileName[15], fileName[14], fileName[13], fileName[12], fileName[11],
		       fileName[10], fileName[9], fileName[8], fileName[7], fileName[6], fileName[5], fileName[4], fileName[3],
		       fileName[2], fileName[1], fileName[0]}, in_mem);
	    @(posedge clock);
	    @(posedge clock);
	    @(posedge clock);
	    for (t = 0; t < 784; t = t + 1) begin
		@(posedge clock);
		in <= in_mem[t];
		in_valid <= 1;
	    end
	    @(posedge clock);
	    in_valid <= 0;
	    expected = in_mem[t];
	end
	endtask


	// Configuring Test Data 
	integer i, j, layerNo = 1, k;
	integer start;
	integer testDataCount;
	integer testDataCount_int;
	initial begin
	reset = 1;
	in_valid = 0;
	#100;
	reset = 0;
	#100;
	writeAxi(28, 0); // clear soft reset
	start = $time;
	`ifndef pretrained
	    configWeights();
	    configBias();
	`endif
	$display("Configuration completed in %0d ns", $time - start);
	start = $time;
	for (testDataCount = 0; testDataCount < `MaxTestSamples; testDataCount = testDataCount + 1) begin
	    testDataCount_int = testDataCount;
	    fileName[0] = "t";
	    fileName[1] = "x";
	    fileName[2] = "t";
	    fileName[3] = ".";
	    fileName[4] = "0";
	    fileName[5] = "0";
	    fileName[6] = "0";
	    fileName[7] = "0";
	    i = 0;
	    while (testDataCount_int != 0) begin
		fileName[i + 4] = to_ascii(testDataCount_int % 10);
		testDataCount_int = testDataCount_int / 10;
		i = i + 1;
	    end
	    fileName[8] = "_";
	    fileName[9] = "a";
	    fileName[10] = "t";
	    fileName[11] = "a";
	    fileName[12] = "d";
	    fileName[13] = "_";
	    fileName[14] = "t";
	    fileName[15] = "s";
	    fileName[16] = "e";
	    fileName[17] = "t";
	    sendData();
	    @(posedge intr);
	    readAxi(8);
	    if (axiRdData == expected)
		right = right + 1;
	    $display("%0d. Accuracy: %f, Detected number: %0x, Expected: %x", testDataCount + 1, right * 100.0 / (testDataCount + 1), axiRdData, expected);
	end
	$display("Final Accuracy: %f", right * 100.0 / `MaxTestSamples);
	$display("Number of clock cycles: %d", cycle_count);
	$stop;
	end
    
    
	always @(posedge clock) begin 
	if (reset)
		cycle_count <= 0;
	else
		cycle_count <= cycle_count + 1; 
	end

	initial begin
		$dumpfile("perceptron_output.vcd"); // Name of the VCD file
		$dumpvars(0, perceptron_tb);       // Dump all variables in the module
		clock = 1'b0;
		s_axi_awvalid = 1'b0;
		s_axi_bready = 1'b0;
		s_axi_wvalid = 1'b0;
		s_axi_arvalid = 1'b0;
	end

endmodule

