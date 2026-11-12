class ahb_rst_xtn extends uvm_sequence_item;

`uvm_object_utils(ahb_rst_xtn)

rand bit hresetn;

function new(string name="ahb_rst_xtn");
super.new(name);
endfunction

function void do_print(uvm_printer printer);
  super.do_print(printer);
  printer.print_field("HRESETN",this.hresetn,1,UVM_BIN);
endfunction

endclass

