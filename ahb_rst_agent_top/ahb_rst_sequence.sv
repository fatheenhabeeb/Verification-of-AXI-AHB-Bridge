class ahb_rst_sequence extends uvm_sequence #(ahb_rst_xtn);

`uvm_object_utils(ahb_rst_sequence)

function new(string name="ahb_rst_sequence");
super.new(name);
endfunction


task body();
req=ahb_rst_xtn::type_id::create("req");

start_item(req);
assert(req.randomize());
finish_item(req);

endtask

endclass
