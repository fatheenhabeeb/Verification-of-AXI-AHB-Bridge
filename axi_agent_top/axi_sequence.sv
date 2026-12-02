// ============================================================================
// Base sequence
// ============================================================================
// ORIGINAL: class axi_sequence extends uvm_sequence#(axi_trans);
// PROBLEM:  your transaction class is axi_xtn, not axi_trans -> compile error
class axi_sequence extends uvm_sequence #(axi_xtn);   // FIX

  `uvm_object_utils(axi_sequence)

  function new(string name="axi_sequence");
    super.new(name);
  endfunction

  // ORIGINAL (your old sequence):
  //   task body();
  //     req=axi_xtn::type_id::create("req");
  //     start_item(req);
  //     assert(req.randomize());
  //     finish_item(req);
  //   endtask
  // PROBLEM:  every specific sequence below extends this class, so the base
  //           should do nothing on its own. Run one of the specific
  //           sequences from the test instead.
  task body();   // FIX: empty base body (same as the file you got)
  endtask

endclass

// NOTE for ALL sequences below:
// ORIGINAL: env_config env_cfgh; + uvm_config_db get + awlen==env_cfgh.ahb_lenth
// PROBLEM:  depends on an env_config field "ahb_lenth" that your env_config
//           probably doesn't have -> compile error or fatal
// FIX:      removed; the burst length is constrained directly in each sequence
//
// awvalid / arvalid are used as "which direction" flags:
//   awvalid=1, arvalid=0 -> write only
//   awvalid=0, arvalid=1 -> read only
// (the updated axi_driver checks these flags)


// ============================================================================
// 1) FIXED write
// ============================================================================
class axi_fixed_write_sequence extends axi_sequence;
  `uvm_object_utils(axi_fixed_write_sequence)

  function new(string name="axi_fixed_write_sequence");
    super.new(name);
  endfunction

  task body();
    repeat(1) begin
      req=axi_xtn::type_id::create("req");
      start_item(req);
      // ORIGINAL: assert(req.randomize() with{awburst==2'd0;awvalid==1;arvalid==0;wvalid==1;awlen==env_cfgh.ahb_lenth;});
      // PROBLEM:  awlen came from the missing env_config field
      assert(req.randomize() with {awburst==2'd0; awvalid==1; arvalid==0; wvalid==1;
                                   awlen inside {[0:15]};});   // FIX: length 1-16 beats
      finish_item(req);
    end
  endtask
endclass


// ============================================================================
// 2) FIXED read
// ============================================================================
class axi_fixed_read_sequence extends axi_sequence;
  `uvm_object_utils(axi_fixed_read_sequence)

  function new(string name="axi_fixed_read_sequence");
    super.new(name);
  endfunction

  task body();
    // ORIGINAL: $display("FRDH SEQUENCE STARTED");
    // PROBLEM:  leftover debug print
    repeat(1) begin
      req=axi_xtn::type_id::create("req");
      start_item(req);
      // ORIGINAL: assert(req.randomize() with{arburst==2'd0;awvalid==0;arvalid==1;wvalid==0;arlen==env_cfgh.ahb_lenth;});
      // PROBLEM:  arlen came from the missing env_config field
      assert(req.randomize() with {arburst==2'd0; awvalid==0; arvalid==1; wvalid==0;
                                   arlen inside {[0:15]};});   // FIX
      finish_item(req);
    end
  endtask
endclass


// ============================================================================
// 3) INCR write
// ============================================================================
class axi_increment_write_sequence extends axi_sequence;
  `uvm_object_utils(axi_increment_write_sequence)

  function new(string name="axi_increment_write_sequence");
    super.new(name);
  endfunction

  task body();
    repeat(1) begin
      req=axi_xtn::type_id::create("req");
      start_item(req);
      // ORIGINAL: assert(req.randomize() with{arburst==2'd1;awvalid==1;arvalid==0;wvalid==0;arlen==5;});
      // PROBLEM:  copy-paste from the read sequence: constrains the READ fields
      //           (arburst, arlen) and sets wvalid==0, so the write burst type
      //           and length were left random
      assert(req.randomize() with {awburst==2'd1; awvalid==1; arvalid==0; wvalid==1;
                                   awlen==5;});   // FIX: write fields, 6-beat INCR
      finish_item(req);
    end
  endtask
endclass


// ============================================================================
// 4) INCR read
// ============================================================================
class axi_increment_read_sequence extends axi_sequence;
  `uvm_object_utils(axi_increment_read_sequence)

  function new(string name="axi_increment_read_sequence");
    super.new(name);
  endfunction

  task body();
    repeat(1) begin
      req=axi_xtn::type_id::create("req");
      start_item(req);
      // (no change - this one was already correct)
      assert(req.randomize() with {arburst==2'd1; awvalid==0; arvalid==1; wvalid==0;
                                   arlen==5;});
      finish_item(req);
    end
  endtask
endclass


// ============================================================================
// 5) WRAP write
// ============================================================================
class axi_wrap_write_sequence extends axi_sequence;
  `uvm_object_utils(axi_wrap_write_sequence)

  function new(string name="axi_wrap_write_sequence");
    super.new(name);
  endfunction

  task body();
    repeat(1) begin
      req=axi_xtn::type_id::create("req");
      start_item(req);
      // ORIGINAL: assert(req.randomize() with{arburst==2'd2;awvalid==1;arvalid==0;wvalid==1;arlen==5;});
      // PROBLEM:  1) constrains the READ fields (arburst, arlen) instead of the write fields
      //           2) len 5 = 6 beats; WRAP bursts must be 2, 4, 8 or 16 beats
      assert(req.randomize() with {awburst==2'd2; awvalid==1; arvalid==0; wvalid==1;
                                   awlen inside {1,3,7,15};});   // FIX: write fields, legal WRAP length
      finish_item(req);
    end
  endtask
endclass


// ============================================================================
// 6) WRAP read
// ============================================================================
class axi_wrap_read_sequence extends axi_sequence;
  `uvm_object_utils(axi_wrap_read_sequence)

  function new(string name="axi_wrap_read_sequence");
    super.new(name);
  endfunction

  task body();
    repeat(1) begin
      req=axi_xtn::type_id::create("req");
      start_item(req);
      // ORIGINAL: assert(req.randomize() with{arburst==2'd2;awvalid==0;arvalid==1;wvalid==0;arlen==5;});
      // PROBLEM:  len 5 = 6 beats; WRAP bursts must be 2, 4, 8 or 16 beats
      assert(req.randomize() with {arburst==2'd2; awvalid==0; arvalid==1; wvalid==0;
                                   arlen inside {1,3,7,15};});   // FIX: legal WRAP length
      finish_item(req);
    end
  endtask
endclass


// ============================================================================
// 7) INCR write + INCR read at the SAME time (to demonstrate DUT bug #1)
// ============================================================================
// ORIGINAL: (nothing here - your old axi_sequence did this by accident, because
//           the old driver always drove all 5 channels for every item)
// PROBLEM:  the new driver only drives the directions you ask for, so a test that
//           sends a write and a read together needs its own sequence
class axi_write_read_sequence extends axi_sequence;   // FIX: ADDED
  `uvm_object_utils(axi_write_read_sequence)

  function new(string name="axi_write_read_sequence");
    super.new(name);
  endfunction

  task body();
    repeat(1) begin
      req=axi_xtn::type_id::create("req");
      start_item(req);
      assert(req.randomize() with {awburst==2'd1; arburst==2'd1;
                                   awvalid==1; wvalid==1; arvalid==1;});   // both directions
      finish_item(req);
    end
  endtask
endclass
