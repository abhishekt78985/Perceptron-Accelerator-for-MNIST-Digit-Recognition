`timescale 1ns / 1ps

`include "include.v"

module neuron #(parameter layerNo=0,neuronNo=0,numWeight=784,dataWidth=8,sigmoidSize=10,weightIntWidth=1,actType="sigmoid",biasFile="b_1_0.mif",weightFile="w_1_0.mif")
(

	input	clk,
	input	rst,
	input [dataWidth-1:0]	myinput,
	input	myinputValid,
	input	weightValid,
	input	biasValid,
	input [31:0]	weightValue,
	input [31:0]	biasValue,
	input [31:0]	config_layer_num,
	input [31:0]	config_neuron_num,
	output[dataWidth-1:0]	out,
	output reg	outvalid   

);
    
	parameter addressWidth = $clog2(numWeight);
	wire	ren;
	reg [addressWidth:0]	r_addr;
	wire [dataWidth-1:0]	w_out;
	reg [2*dataWidth-1:0]	mul; 
	reg [2*dataWidth-1:0]	sum;
	reg [2*dataWidth-1:0]	bias;
	reg [31:0]	biasReg[0:0];
	reg	weight_valid;
	reg	mult_valid;
	wire	mux_valid;
	reg	sigValid; 
	wire [2*dataWidth:0]	weightedSum;
	wire [2*dataWidth:0]	biasSum;
	reg [dataWidth-1:0]	myinputd;
	reg muxValid_d;
	reg muxValid_f;
	reg addr=0;
    
	assign mux_valid = mult_valid;
	assign weightedSum = mul + sum;
	assign biasSum = bias + sum;
	assign ren = myinputValid;
	
	//Initialize Weight Memory
    	
	weightMemory #(.numWeight(numWeight),.neuronNo(neuronNo),.layerNo(layerNo),.addressWidth(addressWidth),.dataWidth(dataWidth),.weightFile(weightFile)) 
	Weight_Memory(
		.clk(clk),
		.ren(ren),
		.radd(r_addr),
		.wout(w_out)
	);
	
	// Read Address Control
	always @(posedge clk)
	begin
	if(rst|outvalid)
		r_addr <= 0;
	else if(myinputValid)
		r_addr <= r_addr + 1;
	end
	
	
	//Initialize Pre-Trained Bias 
	`ifdef pretrained
		initial
		begin
			$readmemb(biasFile,biasReg);
		end
		always @(posedge clk)
		begin
			bias <= {biasReg[addr][dataWidth-1:0],{dataWidth{1'b0}}};
        	end
	`endif
    
    

    	// Multiply Input and Weight
	always @(posedge clk)
	begin
		mul  <= $signed(myinputd) * $signed(w_out);
	end
    	
    	
    	
    	// Accumulate Weighted Sum and Bias
	always @(posedge clk)
	begin
	if(rst|outvalid)
		sum <= 0;
	else if((r_addr == numWeight) & muxValid_f) // checking if all weight*input are calculated
		begin	
			//If bias and sum are positive but after addition (sum+bias) is -ve, set sum = highest +ve no
			if(!bias[2*dataWidth-1] &!sum[2*dataWidth-1] & biasSum[2*dataWidth-1]) 
				begin
				sum[2*dataWidth-1] <= 1'b0;
				sum[2*dataWidth-2:0] <= {2*dataWidth-1{1'b1}};
				end
			//If bias and sum are negative but after addition (sum+bias) is +ve, set sum = lowest -ve no
			else if(bias[2*dataWidth-1] & sum[2*dataWidth-1] &  !biasSum[2*dataWidth-1]) 
				begin
				sum[2*dataWidth-1] <= 1'b1;
				sum[2*dataWidth-2:0] <= {2*dataWidth-1{1'b0}};
				end
			else
				sum <= biasSum; 
			end
	else if(mux_valid)
		begin	
			//If mul and sum are positive but after addition (weightedSum) is -ve, set sum = highest +ve no
			if(!mul[2*dataWidth-1] & !sum[2*dataWidth-1] & weightedSum[2*dataWidth-1])
				begin
					sum[2*dataWidth-1] <= 1'b0;
					sum[2*dataWidth-2:0] <= {2*dataWidth-1{1'b1}};
				end
			//If mul and sum are negative but after addition (weightedSum) is +ve, set sum = lowest -ve no
			else if(mul[2*dataWidth-1] & sum[2*dataWidth-1] & !weightedSum[2*dataWidth-1])
				begin
					sum[2*dataWidth-1] <= 1'b1;
					sum[2*dataWidth-2:0] <= {2*dataWidth-1{1'b0}};
				end
			else
				sum <= weightedSum; 
			end
	end
    	
    	// Valid Signal Generation
	always @(posedge clk)
	begin
		myinputd <= myinput;
		weight_valid <= myinputValid;
		mult_valid <= weight_valid;
		sigValid <= ((r_addr == numWeight) & muxValid_f) ? 1'b1 : 1'b0;
		outvalid <= sigValid;
		muxValid_d <= mux_valid;
		muxValid_f <= !mux_valid & muxValid_d;
	end
        
	generate
		// Activation Function: Sigmoid
		if(actType == "sigmoid")
		begin:siginst
			Sigmoid #(.inWidth(sigmoidSize),.dataWidth(dataWidth)) 
			ActSigmoid(
				.clk(clk),
				.x(sum[2*dataWidth-1-:sigmoidSize]),
				.out(out)
			);
		end
		else
		// Activation Function: ReLU
		begin:ReLUinst
			ReLU #(.dataWidth(dataWidth),.weightIntWidth(weightIntWidth)) 
			ActReLU(
				.clk(clk),
				.x(sum),
				.out(out)
			);
		end
	endgenerate

endmodule
