class test extends uvm_test;

`uvm_component_utils(test)
env envh;
env_config e_cfg;


function new(string name="test",uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

e_cfg=env_config::type_id::create("e_cfg");

//Pick Count

e_cfg.no_of_ahb_agents=1;
e_cfg.no_of_ahb_rst_agents=1;
e_cfg.no_of_axi_agents=1;
e_cfg.no_of_axi_rst_agents=1;

//Size the arrays[for configs]

e_cfg.ahb_cfg=new[e_cfg.no_of_ahb_agents];
e_cfg.ahb_rst_cfg=new[e_cfg.no_of_ahb_rst_agents];
e_cfg.axi_cfg=new[e_cfg.no_of_axi_agents];
e_cfg.axi_rst_cfg=new[e_cfg.no_of_axi_rst_agents];

//Create each config and pull it's vif

foreach(e_cfg.ahb_cfg[i])
begin
e_cfg.ahb_cfg[i]=ahb_agent_config::type_id::create($sformatf("ahb_cfg_%0d",i));
if(!uvm_config_db #(virtual ahb_if)::get(this,"","ahb_if",e_cfg.ahb_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get ahb_if")
end

//ahb_rst agent

foreach(e_cfg.ahb_rst_cfg[i])
begin
e_cfg.ahb_rst_cfg[i]=ahb_rst_agent_config::type_id::create($sformatf("ahb_rst_cfg_%0d",i));
if(!uvm_config_db #(virtual ahb_rst_if)::get(this,"","ahb_rst_if",e_cfg.ahb_rst_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get ahb_rst_if")
end

//axi agent

foreach(e_cfg.axi_cfg[i])
begin
e_cfg.axi_cfg[i]=axi_agent_config::type_id::create($sformatf("axi_cfg_%0d",i));
if(!uvm_config_db #(virtual axi_if)::get(this,"","axi_if",e_cfg.axi_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get axi_if")
end

//axi_rst agent

foreach(e_cfg.axi_rst_cfg[i])
begin
e_cfg.axi_rst_cfg[i]=axi_rst_agent_config::type_id::create($sformatf("axi_rst_cfg_%0d",i));
if(!uvm_config_db #(virtual axi_rst_if)::get(this,"","axi_rst_if",e_cfg.axi_rst_cfg[i].vif))
  `uvm_fatal(get_type_name(),"Failed to get axi_rst_if")
end

//Set the env config here

uvm_config_db #(env_config)::set(this,"*","env_config",e_cfg);

//Create an instance of environment
envh=env::type_id::create("envh",this);
endfunction

function void end_of_elaboration_phase(uvm_phase phase);
uvm_top.print();
endfunction

endclass




// ============================================================================
// axi_test: the common flow for every AXI test (reset -> AHB slave -> AXI traffic)
// ============================================================================
// Child tests below only choose WHICH AXI sequence runs. They do it with a
// factory override, so this run_phase never has to change.
class axi_test extends test;

  `uvm_component_utils(axi_test)

  axi_sequence     seqh;
  ahb_sequence     ahb_seqh;       // FIX: AHB sequence - the AHB driver needs items to drive hready/hresp
  axi_rst_sequence axi_rst_seqh;   // FIX: AXI reset sequence - nothing drove ARESETn before
  ahb_rst_sequence ahb_rst_seqh;   // FIX: AHB reset sequence - nothing drove HRESETn before

  function new(string name="axi_test", uvm_component parent);
    super.new(name,parent);
  endfunction

  task run_phase(uvm_phase phase);
    super.run_phase(phase);
    phase.raise_objection(this);

    //seqh=axi_sequence::type_id::create("seqh",this);   // ORIGINAL - "this" not needed, sequences are objects, not components
    // NOTE: create() goes through the factory. A child test's override
    //       (below) makes this line build the child's sequence instead.
    seqh         = axi_sequence::type_id::create("seqh");           // FIX
    ahb_seqh     = ahb_sequence::type_id::create("ahb_seqh");       // FIX
    axi_rst_seqh = axi_rst_sequence::type_id::create("axi_rst_seqh"); // FIX
    ahb_rst_seqh = ahb_rst_sequence::type_id::create("ahb_rst_seqh"); // FIX

    `uvm_info(get_type_name(), $sformatf("no of axi agents = %0d", e_cfg.axi_cfg.size()), UVM_LOW)
    // ADDED: shows in the log which sequence this test actually runs
    `uvm_info(get_type_name(), $sformatf("AXI sequence running = %s", seqh.get_type_name()), UVM_LOW)

    // FIX: 1. reset both sides of the bridge first (in parallel, wait for both)
    //         PROBLEM: without reset the bridge stays in reset/X and never raises awready
    fork
      axi_rst_seqh.start(envh.axirh.agnth[0].seqrh);
      ahb_rst_seqh.start(envh.ahbrh.agnth[0].seqrh);
    join

    // FIX: 2. start the AHB slave in the background (it runs forever)
    //         PROBLEM: with no AHB sequence the AHB driver never drives hready/hgrant,
    //         so the bridge can't finish transfers and the AXI side stalls
    fork
      ahb_seqh.start(envh.ahbh.agnth[0].seqrh);
    join_none

    // ORIGINAL:
    // fork
    //   foreach(e_cfg.axi_cfg[i])
    //     begin
    //       seqh.start(envh.axih.agnth[i].seqrh);
    //     end
    // join_any
    // PROBLEM: the whole foreach is ONE thread inside the fork, so agents run one after another,
    //          not in parallel; the same seqh object is reused on every sequencer;
    //          and join_any would drop the objection after the first one finishes.
    //          (Works by luck with only 1 agent.)

    // FIX: 3. AXI traffic (only one AXI agent, so index 0 directly)
    seqh.start(envh.axih.agnth[0].seqrh);

    // FIX: 4. give the monitor time to see the last response before the test ends
    // ORIGINAL: #1000;
    // PROBLEM:  test ends before the bridge finishes the read
    #5000;   // FIX: give the read time to complete

    phase.drop_objection(this);
  endtask

endclass


// ============================================================================
// ADDED: one small test per sequence
// ============================================================================
// ORIGINAL: (nothing here - axi_test always ran the base axi_sequence)
// PROBLEM:  the base axi_sequence's body() is now empty, so axi_test alone sends
//           no AXI traffic. Each test below swaps in one specific sequence.
// HOW:      set_type_override_by_type(A, B) tells the factory:
//           "whenever someone creates an A, build a B instead".
//           axi_test's run_phase creates an axi_sequence -> it gets the child one.

class axi_incr_write_test extends axi_test;     // INCR write only
  `uvm_component_utils(axi_incr_write_test)
  function new(string name="axi_incr_write_test", uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    set_type_override_by_type(axi_sequence::get_type(), axi_increment_write_sequence::get_type());
  endfunction
endclass

class axi_incr_read_test extends axi_test;      // INCR read only
  `uvm_component_utils(axi_incr_read_test)
  function new(string name="axi_incr_read_test", uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    set_type_override_by_type(axi_sequence::get_type(), axi_increment_read_sequence::get_type());
  endfunction
endclass

class axi_fixed_write_test extends axi_test;    // FIXED write only
  `uvm_component_utils(axi_fixed_write_test)
  function new(string name="axi_fixed_write_test", uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    set_type_override_by_type(axi_sequence::get_type(), axi_fixed_write_sequence::get_type());
  endfunction
endclass

class axi_fixed_read_test extends axi_test;     // FIXED read only
  `uvm_component_utils(axi_fixed_read_test)
  function new(string name="axi_fixed_read_test", uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    set_type_override_by_type(axi_sequence::get_type(), axi_fixed_read_sequence::get_type());
  endfunction
endclass

class axi_wrap_write_test extends axi_test;     // WRAP write only (should expose bug D)
  `uvm_component_utils(axi_wrap_write_test)
  function new(string name="axi_wrap_write_test", uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    set_type_override_by_type(axi_sequence::get_type(), axi_wrap_write_sequence::get_type());
  endfunction
endclass

class axi_wrap_read_test extends axi_test;      // WRAP read only
  `uvm_component_utils(axi_wrap_read_test)
  function new(string name="axi_wrap_read_test", uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    set_type_override_by_type(axi_sequence::get_type(), axi_wrap_read_sequence::get_type());
  endfunction
endclass

class axi_write_read_test extends axi_test;     // write + read together (demonstrates bug #1)
  `uvm_component_utils(axi_write_read_test)
  function new(string name="axi_write_read_test", uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    set_type_override_by_type(axi_sequence::get_type(), axi_write_read_sequence::get_type());
  endfunction
endclass


/*class axi_rst_test extends test;

  `uvm_component_utils(axi_rst_test)

  axi_rst_sequence seqh;

  function new(string name="axi_rst_test", uvm_component parent);
    super.new(name,parent);
  endfunction

  task run_phase(uvm_phase phase);
    super.run_phase(phase);
    phase.raise_objection(this);
    seqh=axi_rst_sequence::type_id::create("seqh",this);
    fork
      foreach(e_cfg.axi_rst_cfg[i])
        begin
          seqh.start(envh.axirh.agnth[i].seqrh);
        end
      join_any
    phase.drop_objection(this);
  endtask

endclass




class ahb_test extends test;

  `uvm_component_utils(ahb_test)

  ahb_sequence seqh;

  function new(string name="ahb_test", uvm_component parent);
    super.new(name,parent);
  endfunction

  task run_phase(uvm_phase phase);
    super.run_phase(phase);
    phase.raise_objection(this);
    seqh=ahb_sequence::type_id::create("seqh",this);
    fork
      foreach(e_cfg.ahb_cfg[i])
        begin
          seqh.start(envh.ahbh.agnth[i].seqrh);
        end
      join_any
    phase.drop_objection(this);
  endtask

endclass


class ahb_rst_test extends test;

  `uvm_component_utils(ahb_rst_test)

  ahb_rst_sequence seqh;

  function new(string name="ahb_rst_test", uvm_component parent);
    super.new(name,parent);
  endfunction

  task run_phase(uvm_phase phase);
    super.run_phase(phase);
    phase.raise_objection(this);
    seqh=ahb_rst_sequence::type_id::create("seqh",this);
    fork
      foreach(e_cfg.ahb_rst_cfg[i])
        begin
          seqh.start(envh.ahbrh.agnth[i].seqrh);
        end
      join_any
    phase.drop_objection(this);
  endtask

endclass */








  
  
