module fifo2axi(
	input					aclk,
	input					aresetn,
	//rdata_fifo
	output					rdata_r_en,
	input		[63:0]		axi_rdata,
	input					rdata_fifo_empty,
	//resp_fifo
	output					resp_r_en,
	input		[1:0]		axi_resp,
	input					resp_fifo_empty,
	//id_resp
	output					id_resp_r_en,
	input		[9:0]		axi_id_resp,
	input					id_resp_fifo_empty,
	//b response
	output reg	[7:0]		bid,
	output reg	[1:0]		bresp,
	output reg				bvalid,
	input					bready,
	//r response
	output reg	[7:0]		rid,
	output reg	[63:0]		rdata,
	output reg	[1:0]		rresp,
	output reg				rlast,
	output reg				rvalid,
	input					rready
);//read directly

	// ORIGINAL: wire ready;
	// ORIGINAL: assign ready = bready&rready;
	// PROBLEM:  BUG 2 (original design). A new reply could only be taken out of the FIFOs when
	//           BOTH bready and rready were 1. A master that keeps bready low while it has no
	//           write outstanding (legal AXI) never gets any read data, and vice versa.
	// FIX:      take the next reply whenever the output stage is free: i.e. no write response
	//           is waiting for bready and no read beat is waiting for rready.
	//           B and R are now independent.
	wire ready;
	assign ready = !(bvalid && !bready) && !(rvalid && !rready);

	wire fifo_empty;
	assign fifo_empty = rdata_fifo_empty|resp_fifo_empty|id_resp_fifo_empty;

	// ORIGINAL:
	//   assign rdata_r_en=(!rdata_fifo_empty)&ready;
	//   assign resp_r_en=(!resp_fifo_empty)&ready;
	//   assign id_resp_r_en=(!id_resp_fifo_empty)&ready;
	// PROBLEM:  BUG 3 (Maven-inserted). Each FIFO was popped on its own, so once one FIFO
	//           had an extra/missing entry, ID (with the "last" flag), response and data
	//           drifted apart: bvalid lost, rlast one beat early.
	// FIX:      pop all three together, only when all three have an entry (GitHub original),
	//           so an ID always stays with its own response and data.
	wire read_en;
	assign read_en = (!rdata_fifo_empty)&(!resp_fifo_empty)&(!id_resp_fifo_empty)&ready;

	assign rdata_r_en = read_en;
	assign resp_r_en = read_en;
	assign id_resp_r_en = read_en;

	// ADDED (bug 6 fix): remembers whether ANY beat of the current write burst failed
	// ORIGINAL: (nothing here)
	// PROBLEM:  BUG 6 (original design). Only the LAST beat's response reached bresp, so an
	//           ERROR on an earlier beat of the burst was silently lost.
	reg wr_err_acc;   // FIX

	// ADDED (bug 5 fix): AHB ERROR -> AXI SLVERR
	// ORIGINAL: bresp <= axi_resp;  /  rresp <= axi_resp;
	// PROBLEM:  BUG 5 (original design). The AHB hresp was copied straight to AXI. AHB ERROR is
	//           2'b01, but on AXI 2'b01 means EXOKAY ("exclusive access OK"), so a failed
	//           transfer was reported to the master as a success.
	wire ahb_err;
	assign ahb_err = (axi_resp == 2'b01);   // FIX: 1 = this AHB transfer got ERROR

	// ORIGINAL: four separate "if" statements in one always block; the last one
	//           ("else if(fifo_empty)") could overwrite bvalid <= 1 set by the first one
	//           in the same clock.
	// PROBLEM:  BUG 3 (Maven-inserted): bvalid set and cleared in the same clock -> never seen.
	// FIX:      a single if / else-if chain (GitHub original), so only one branch acts per clock.
	always@(posedge aclk or negedge aresetn)
		if(!aresetn)begin
			bid <= 8'b0;
			bresp <= 2'b0;
			bvalid <= 1'b0;

			rid <= 8'b0;
			rdata <= 64'b0;
			rresp <= 2'b0;
			rlast <= 1'b0;
			rvalid <= 1'b0;

			wr_err_acc <= 1'b0;   // FIX (bug 6)
		end
		else if(read_en == 1'b1)begin
			if(axi_id_resp[9] == 1'b1)begin        // write response entry
				if(axi_id_resp[8] == 1'b1)begin    // last beat of the burst -> report it
					bid <= axi_id_resp[7:0];
					// ORIGINAL: bresp <= axi_resp;
					bresp <= (wr_err_acc || ahb_err) ? 2'b10 : 2'b00;   // FIX (bugs 5+6): SLVERR if ANY beat failed
					bvalid <= 1'b1;
					wr_err_acc <= 1'b0;                                 // FIX (bug 6): next burst starts clean
				end
				else begin                         // not the last beat -> just remember errors
					bid <= 8'b0;
					bresp <= 2'b0;
					bvalid <= 1'b0;
					wr_err_acc <= wr_err_acc | ahb_err;                 // FIX (bug 6)
				end

				rid <= 8'b0;
				rdata <= 64'b0;
				rresp <= 2'b0;
				rlast <= 1'b0;
				rvalid <= 1'b0;
			end
			else begin                             // read data entry
				bid <= 8'b0;
				bresp <= 2'b0;
				bvalid <= 1'b0;

				rid <= axi_id_resp[7:0];
				rdata <= axi_rdata;
				// ORIGINAL: rresp <= axi_resp;
				rresp <= ahb_err ? 2'b10 : 2'b00;   // FIX (bug 5): AHB ERROR -> SLVERR, else OKAY
				rlast <= axi_id_resp[8];
				rvalid <= 1'b1;
			end
		end
		else if(rvalid == 1'b1 && rready == 1'b0)begin   // hold read beat until accepted
			bid <= 8'b0;
			bresp <= 2'b0;
			bvalid <= 1'b0;

			rid <= rid;
			rdata <= rdata;
			rresp <= rresp;
			rlast <= rlast;
			rvalid <= 1'b1;
		end
		else if(bvalid == 1'b1 && bready == 1'b0)begin   // hold write response until accepted
			bid <= bid;
			bresp <= bresp;
			bvalid <= 1'b1;

			rid <= 8'b0;
			rdata <= 64'b0;
			rresp <= 2'b0;
			rlast <= 1'b0;
			rvalid <= 1'b0;
		end
		else if(fifo_empty == 1'b1)begin   // nothing new to send -> output stage goes idle
			bid <= 8'b0;
			bresp <= 2'b0;
			bvalid <= 1'b0;

			rid <= 8'b0;
			rdata <= 64'b0;
			rresp <= 2'b0;
			rlast <= 1'b0;
			rvalid <= 1'b0;
		end


endmodule
