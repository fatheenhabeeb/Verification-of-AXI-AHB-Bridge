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


function new(string name="ahb_xtn");
super.new(name);
endfunction

endclass
