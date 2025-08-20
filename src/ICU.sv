module ICU_module #(
	parameter NUM_INTR = 8,
	parameter VECTOR_BASE = 8'h40
	)(
	input logic clk_i,
	input logic rst_i,
	input logic [NUM_INTR-1:0]intr_i,
	input logic imr_wr_en,
	input logic [NUM_INTR-1:0] mask_i,
	input logic inta_i, //output from the CPU
	input logic eoi_i, //output from CPU
	output logic [3:0] cause_code_o,
	output logic intr_o, // input to CPU
	output logic [7:0] vector_o
);

logic [NUM_INTR-1:0] irr; //Interrupt request register
logic [NUM_INTR-1:0] isr; //Interrupt service register
logic [NUM_INTR-1:0] imr; //Interrupt mask register
logic [$clog2(NUM_INTR)-1:0] current_intr;
logic [1:0] inta_count;

integer i;

always @(posedge clk_i) begin
	if(rst_i == 1'b1) begin
		irr <= 8'b0;
		isr <= 8'b0;
		imr <= 8'b0;
		vector_o <= 8'b00;
		current_intr <= '0;
		inta_count <= 2'b00;
		cause_code_o <= 4'd0;
	end else begin
	intr_o <= 1'b0;

	if(imr_wr_en == 1'b1) begin
		imr <= mask_i;
	end
	
	for(i=0; i < NUM_INTR; i++) begin //iterate interrupt field 8 times 
		if(intr_i[i] == 1'b1 && !irr[i] && !isr[i] && !imr[i]) begin //check if interrupt is valid
			irr[i] <=1'b1;  // store the interrupt in ISR
		end
	end
	
	if(|irr & !intr_o)begin
		for(i=0;i<NUM_INTR;i++) begin
			if(irr[i] && !isr[i] && !imr[i]) begin // valid interrupt, not yet serviced
			current_intr <= i[$clog2(NUM_INTR)-1:0]; 
			cause_code_o <= i[$clog2(NUM_INTR)-1:0];
			intr_o <= 1'b1; // INT to CPU
			break;
			end
		end
	end
		
		//3 INTA pulse logic
	   if(inta_i) begin
	       //$display("Inta_ value:%h, inta_count:%0h",inta_i,inta_count);
			case(inta_count)
				2'b00:begin //set ISR, reset IRR
					isr[current_intr] <= 1'b1;
					irr[current_intr] <= 1'b0;
					inta_count <= 2'b01;
					vector_o <= VECTOR_BASE + current_intr; 
					//$display("First INTA pulse::Set ISR:%0h, Reset IRR:%0h",isr[current_intr],irr[current_intr]);
					
				end

				2'b01:begin // 2nd INTA pulse, send vector base address, lower 8 bits
					inta_count <= 2'b10;
					//$display("Set ISR:%0h, Reset IRR:%0h",isr[current_intr],irr[current_intr]);
				end

				2'b10:begin //3rd INTA pulse, send vector base address, upper 8 bits
					inta_count <= 2'b00;
				end
			endcase
		end

		if(eoi_i) begin // End of interrupt
			isr[current_intr] <= 1'b0;
			current_intr <= '0;
			intr_o <= 1'b0 ;
			//$display("EOI::ISR:%0h",isr[current_intr]);
		
		for(i=0;i<NUM_INTR;i++) begin
			if(irr[i] && !isr[i] && !imr[i]) begin // valid interrupt, not yet serviced
			current_intr <= i[$clog2(NUM_INTR)-1:0];
		        cause_code_o <= i[$clog2(NUM_INTR)-1:0];	
			intr_o <= 1'b1; // INT to CPU
			break;
			end
		end
	end
end
end
endmodule


