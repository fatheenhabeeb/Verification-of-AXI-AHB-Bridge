class ahb_xtn extends uvm_sequence_item;

`uvm_object_utils(ahb_xtn)

//ahb output
bit [31:0] haddr;
bit [1:0] htrans;
bit hwrite;
bit [2:0] hsize;
bit [2:0] hburst;
bit [63:0] hwdata;
bit hbusreq;
bit hlock;

//ahb input
rand bit [63:0] hrdata;
rand bit hready;
rand bit [1:0] hresp;
rand bit hgrant;
rand bit [3:0] hmaster;

// ADDED (from class code): slave driver control
rand bit [1:0] delay_cycles;                                  // wait cycles before the slave responds
rand enum {okay, okay_with_wait_state, error} resp;           // which kind of response to give

// ADDED (from class code)
constraint delay_c  {delay_cycles inside {[2:5]};}   // note: 2-bit field, so really only 2 or 3
constraint h_resp_c {hresp inside {[0:1]};}           // OKAY or ERROR only


function new(string name="ahb_xtn");
super.new(name);
endfunction

// ADDED (from class code, extended): prints every field incl. delay_cycles and resp
function void do_print(uvm_printer printer);
super.do_print(printer);
printer.print_field("haddr",        this.haddr,        32, UVM_HEX);
printer.print_field("htrans",       this.htrans,        2, UVM_DEC);
printer.print_field("hwrite",       this.hwrite,        1, UVM_DEC);
printer.print_field("hsize",        this.hsize,         3, UVM_DEC);
printer.print_field("hburst",       this.hburst,        3, UVM_DEC);
printer.print_field("hwdata",       this.hwdata,       64, UVM_HEX);
printer.print_field("hbusreq",      this.hbusreq,       1, UVM_DEC);
printer.print_field("hlock",        this.hlock,         1, UVM_DEC);
printer.print_field("hrdata",       this.hrdata,       64, UVM_HEX);
printer.print_field("hready",       this.hready,        1, UVM_DEC);
printer.print_field("hresp",        this.hresp,         1, UVM_DEC);   // width 1 kept as in class code
printer.print_field("hgrant",       this.hgrant,        1, UVM_DEC);
printer.print_field("hmaster",      this.hmaster,       4, UVM_DEC);
printer.print_field("delay_cycles", this.delay_cycles,  2, UVM_DEC);
printer.print_string("resp",        this.resp.name());
endfunction

endclass
