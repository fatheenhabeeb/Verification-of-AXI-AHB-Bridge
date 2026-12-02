class ahb_monitor extends uvm_monitor;

`uvm_component_utils(ahb_monitor)

ahb_agent_config a_cfg;
virtual ahb_if.AHB_MON_MP vif;
uvm_analysis_port #(ahb_xtn) mp;

function new(string name="ahb_monitor",uvm_component parent);
super.new(name,parent);
// ORIGINAL: (nothing here)
// PROBLEM:  mp is declared but never created, so mp.write() would crash with a null handle
//           as soon as you connect the scoreboard and uncomment it
mp=new("mp",this);   // FIX: create the analysis port
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(ahb_agent_config)::get(this,"","ahb_agent_config",a_cfg))
  `uvm_fatal(get_type_name(),"cannot get config")

endfunction

function void connect_phase(uvm_phase phase);
  super.connect_phase(phase);
  vif=a_cfg.vif;
endfunction

task run_phase(uvm_phase phase);
  super.run_phase(phase);

  forever
    begin
      // ORIGINAL: $display("====Entered Collect data state");
      // PROBLEM:  prints twice for every AHB transfer -> floods the log
      collect_data();
      // ORIGINAL: $display("=====finished collect data");
    end
  endtask


  task collect_data();
    ahb_xtn req;
    req=ahb_xtn::type_id::create("req");

    begin
      // ORIGINAL: wait((vif.ahb_mon_cb.hready==1'b1)&&(vif.ahb_mon_cb.htrans==2'b10))
      // PROBLEM:  1) == lets X through oddly around reset
      //           2) only NONSEQ (2) is caught; SEQ (3) transfers of a burst would be missed
      //              (this bridge only sends NONSEQ today, but a correct AHB monitor catches both)
      // NOTE:     no @ before this check on purpose. AHB is pipelined: the edge where we
      //           capture transfer 1's data is the SAME edge where transfer 2's address is
      //           on the bus. An extra @ here would skip transfer 2.
      while(!((vif.ahb_mon_cb.hready===1'b1) &&
              ((vif.ahb_mon_cb.htrans===2'b10) || (vif.ahb_mon_cb.htrans===2'b11))))
        @(vif.ahb_mon_cb); // FIX: address phase = edge where hready=1 and htrans is NONSEQ or SEQ

      // ADDRESS PHASE: what the bridge is asking for
      req.haddr = vif.ahb_mon_cb.haddr;
      req.htrans = vif.ahb_mon_cb.htrans;
      req.hburst = vif.ahb_mon_cb.hburst;
      req.hsize = vif.ahb_mon_cb.hsize;
      req.hwrite = vif.ahb_mon_cb.hwrite;
      // ORIGINAL: req.hready = vif.ahb_mon_cb.hready;
      // ORIGINAL: req.hresp = vif.ahb_mon_cb.hresp;
      // PROBLEM:  hready/hresp here belong to the PREVIOUS transfer's data phase (AHB is pipelined),
      //           so this transfer got someone else's response
      // FIX:      moved into the data phase below

      // DATA PHASE: next clock(s), held until the slave says hready=1
      if(vif.ahb_mon_cb.hwrite==1'b1)
        begin
          @(vif.ahb_mon_cb);
          // ORIGINAL: wait(vif.ahb_mon_cb.hready==1'b1)
          // PROBLEM:  level wait with ==; same X / same-edge issues as above
          while(vif.ahb_mon_cb.hready!==1'b1) @(vif.ahb_mon_cb);   // FIX: one check per edge
          req.hwdata = vif.ahb_mon_cb.hwdata;
          req.hready = vif.ahb_mon_cb.hready;   // FIX: response captured in its own data phase
          req.hresp  = vif.ahb_mon_cb.hresp;    // FIX
          //mp.write(req);
        end
        else
          begin
            @(vif.ahb_mon_cb);
            // ORIGINAL: wait(vif.ahb_mon_cb.hready==1'b1);
            // PROBLEM:  same as the write branch
            while(vif.ahb_mon_cb.hready!==1'b1) @(vif.ahb_mon_cb);   // FIX
            req.hrdata = vif.ahb_mon_cb.hrdata;
            req.hready = vif.ahb_mon_cb.hready;   // FIX: response captured in its own data phase
            req.hresp  = vif.ahb_mon_cb.hresp;    // FIX
            //mp.write(req);
            end
          end
          `uvm_info(get_full_name(),$sformatf("Printing Transaction from ahb_slave_monitor \n %0s",req.sprint()),UVM_LOW);
        //  req.print();
  endtask


endclass

