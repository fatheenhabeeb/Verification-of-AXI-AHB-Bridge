class axi_rst_xtn extends uvm_sequence_item;

`uvm_object_utils(axi_rst_xtn)

rand bit aresetn;

function new(string name="axi_rst_xtn");
super.new(name);
endfunction

function void do_print(uvm_printer printer);
super.do_print(printer);
printer.print_field("ARESETN",this.aresetn,1,UVM_BIN);
endfunction

endclass
