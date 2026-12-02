class axi_rst_sequence extends uvm_sequence #(axi_rst_xtn);

`uvm_object_utils(axi_rst_sequence)

function new(string name="axi_rst_sequence");
super.new(name);
endfunction

task body();
  req=axi_rst_xtn::type_id::create("req");

  start_item(req);
  assert(req.randomize());
  finish_item(req);

endtask
  

endclass
