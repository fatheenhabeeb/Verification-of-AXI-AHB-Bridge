class ahb_sequence extends uvm_sequence #(ahb_xtn);

`uvm_object_utils(ahb_sequence)

function new(string name="ahb_sequence");
super.new(name);
endfunction


task body();
forever
  begin
    req=ahb_xtn::type_id::create("req");

    start_item(req);
    assert(req.randomize() with {hresp == 0; resp == okay;});
    finish_item(req);
  end
endtask

endclass

