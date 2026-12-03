class axi_xtn extends uvm_sequence_item;

`uvm_object_utils(axi_xtn)

rand bit aresetn;
//aw channel
rand bit [7:0] awid;
rand bit [31:0] awaddr;
rand bit [7:0] awlen;
rand bit [2:0] awsize;
rand bit [1:0] awburst;
rand bit awvalid;
 bit awready;

//w channel
rand bit [7:0] wid;
rand bit [63:0] wdata[];
rand bit [7:0] wstrb[];
rand bit wlast;
rand bit wvalid;
bit wready;

//ar channel
rand bit [7:0] arid;
rand bit [31:0] araddr;
rand bit [7:0] arlen;
rand bit [2:0] arsize;
rand bit [1:0] arburst;
rand bit arvalid;
bit arready;

//b response
rand bit [7:0] bid;
rand bit [1:0] bresp;
rand bit bvalid ;
bit bready;

//r response 
rand bit [7:0] rid;
rand bit [63:0] rdata[];
rand bit [1:0] rresp[];
rand bit rlast;
rand bit rvalid;
bit rready;

int delay_cycles;
bit [63:0] temp_wdata;   // one write beat's data (wdata masked by wstrb), filled by monitor
bit [63:0] temp_rdata;   // one read beat's data, filled by monitor

constraint write_id_c{awid==wid; bid==wid;}

constraint read_id_c{rid==arid;}

// ORIGINAL: constraint arburst_c{arburst == 1;}
// ORIGINAL: constraint awburst_c{awburst == 1;}
// PROBLEM:  hard "== 1" makes randomize() with {arburst==0} (FIXED) or {arburst==2} (WRAP) fail
constraint arburst_c{arburst inside {0,1,2}; soft arburst == 1;}   // FIX: INCR by default, overridable
constraint awburst_c{awburst inside {0,1,2}; soft awburst == 1;}   // FIX

constraint arsize_c{arsize inside {0,1,2,3};}

constraint awsize_c{awsize inside {0,1,2,3};}

constraint write_align1_c {((awburst==2'b10) && awsize==1) -> awaddr%2==0;}

constraint write_align2_c {((awburst==2'b10) && awsize==2) -> awaddr%4==0;}

constraint write_align3_c {((awburst==2'b10) && awsize==3) -> awaddr%8==0;}

constraint read_align1_c {((arburst==2'b10) && arsize==1)  -> araddr%2==0;}

constraint read_align2_c {((arburst==2'b10) && arsize==2)  -> araddr%4==0;}

constraint read_align3_c {((arburst==2'b10) && arsize==3)  -> araddr%8==0;}

constraint wdata_c{wdata.size==awlen+1;}

constraint awlen_c {awlen inside {[0:15]};}
constraint arlen_c {arlen inside {[0:15]};}

function new(string name="axi_xtn");
super.new(name);
endfunction

function void post_randomize();
int j=0;
bit [31:0]start_address=awaddr;
int number_of_bytes = 2**(awsize);
int burst_length = awlen+1;
bit [31:0] aligned_address =((start_address/number_of_bytes)*(number_of_bytes));
wstrb=new[awlen+1];

for(int i=(start_address%8);i<((aligned_address%8)+number_of_bytes);i++)
  begin
    wstrb[j][i]=1'b1;
  end

for(int l=1;l<burst_length;l++)
  begin
    aligned_address=aligned_address+number_of_bytes;
    j++;
    for(int k=(aligned_address%8);k<((aligned_address%8)+number_of_bytes);k++)
      wstrb[j][k]=1'b1;

   end
endfunction

function void do_print(uvm_printer printer);
super.do_print(printer);

printer.print_field("ARESETN",this.aresetn,1,UVM_DEC);
printer.print_field("AWADDR",this.awaddr,8,UVM_DEC);
printer.print_field("AWLEN",this.awlen,8,UVM_DEC);
printer.print_field("AWSIZE",this.awsize,3,UVM_DEC);
printer.print_field("AWBURST",this.awburst,2,UVM_DEC);
printer.print_field("AWVALID",this.awvalid,1,UVM_DEC);
printer.print_field("AWREADY",this.awready,1,UVM_DEC);

printer.print_field("WID",this.wid,8,UVM_DEC);
//printer.print_field("WDATA",this.wdata,64,UVM_DEC);
//printer.print_field("WSTRB",this.wstrb,8,UVM_DEC);
foreach(wdata[i])
  begin
    printer.print_field($sformatf("WDATA[%0d]",i),this.wdata[i],64,UVM_DEC);
  end

foreach(wstrb[i])
  begin
    printer.print_field($sformatf("WSTRB[%0d]",i),this.wstrb[i],8,UVM_BIN);
  end

printer.print_field("WLAST",this.wlast,1,UVM_DEC);
printer.print_field("WVALID",this.wvalid,1,UVM_DEC);
printer.print_field("WREADY",this.wready,1,UVM_DEC);

printer.print_field("ARID",this.arid,8,UVM_DEC);
printer.print_field("ARADDR",this.araddr,32,UVM_DEC);
printer.print_field("ARLEN",this.arlen,8,UVM_DEC);
printer.print_field("ARSIZE",this.arsize,3,UVM_DEC);
printer.print_field("ARBURST",this.arburst,2,UVM_DEC);
printer.print_field("ARVALID",this.arvalid,1,UVM_DEC);
printer.print_field("ARREADY",this.arready,1,UVM_DEC);

printer.print_field("BID",this.bid,8,UVM_DEC);
printer.print_field("BRESP",this.bresp,2,UVM_DEC);
printer.print_field("BVALID",this.bvalid,1,UVM_DEC);
printer.print_field("BREADY",this.bready,1,UVM_DEC);

printer.print_field("RID",this.rid,8,UVM_DEC);
//printer.print_field("RDATA",this.rdata,64,UVM_DEC);
//printer.print_field("RRESP",this.rresp,2,UVM_DEC);
foreach(rdata[i])
  printer.print_field($sformatf("RDATA[%0d]",i),this.rdata[i],64,UVM_DEC);
foreach(rresp[i])
 printer.print_field($sformatf("RRESP[%0d]",i),this.rresp[i],64,UVM_DEC);

printer.print_field("RLAST",this.rlast,1,UVM_DEC);
printer.print_field("RVALID",this.rvalid,1,UVM_DEC);
printer.print_field("RREADY",this.rready,1,UVM_DEC);

endfunction


endclass
