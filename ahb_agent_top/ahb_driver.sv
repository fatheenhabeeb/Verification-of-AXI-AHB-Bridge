class ahb_driver extends uvm_driver #(ahb_xtn);

`uvm_component_utils(ahb_driver)

//ahb_xtn axtn;
ahb_agent_config a_cfg;
//ahb_rst_agent_config ar_cfg;
//env_config e_cfg;

virtual ahb_if.AHB_DRV_MP vif;
//virtual ahb_rst_if.AHB_MON_MP r_vif;


function new(string name="ahb_driver", uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(ahb_agent_config)::get(this,"","ahb_agent_config",a_cfg))
  `uvm_fatal(get_type_name(),"Cannot get config")

/*if(!uvm_config_db #(ahb_rst_agent_config)::get(this,"","ahb_rst_agent_config",ar_cfg))
  `uvm_fatal(get_type_name(),"Cannot get config")*/
endfunction

function void connect_phase(uvm_phase phase);
  super.connect_phase(phase);
  vif=a_cfg.vif;
  //r_vif=ar_cfg.vif;
endfunction

task run_phase(uvm_phase phase);
  forever begin
    seq_item_port.get_next_item(req);
    send_to_dut(req);
    seq_item_port.item_done();
  end
endtask

task send_to_dut(ahb_xtn req);

  // ORIGINAL: (nothing here)
  // PROBLEM:  no way to know later whether this item used up any clock time
  time start_t = $time;          // FIX: remember when this item started (checked at the end of the task)

  vif.ahb_drv_cb.hmaster<=4'b0;

  // ORIGINAL: (nothing here - hgrant was never assigned anywhere)
  // PROBLEM:  hgrant stayed X. The bridge is a full AHB master (hbusreq/hgrant)
  //           and needs hgrant=1 to own the bus, so it stalled after one transfer.
  vif.ahb_drv_cb.hgrant<=1'b1;   // FIX: always grant the bus to the bridge

  if(req.resp==0) //okay
    begin
      if(vif.ahb_drv_cb.hwrite==1'b1)
      begin
      vif.ahb_drv_cb.hready<=1'b1;
      vif.ahb_drv_cb.hresp<=2'b0;
      @(vif.ahb_drv_cb);
      vif.ahb_drv_cb.hready<=1'b1;
      vif.ahb_drv_cb.hresp<=2'b0;
    end

  else if(vif.ahb_drv_cb.hwrite==1'b0)
    begin
      vif.ahb_drv_cb.hready<=1'b1;
      vif.ahb_drv_cb.hresp<=2'b0;
      vif.ahb_drv_cb.hrdata<=req.hrdata;
      @(vif.ahb_drv_cb);
    end
  end
  else if(req.resp==1) //okay with wait state
    begin
      if(vif.ahb_drv_cb.hwrite==1'b1)
        begin
          vif.ahb_drv_cb.hready<=1'b0;

          vif.ahb_drv_cb.hresp<=2'b0;
          repeat(req.delay_cycles)
            @(vif.ahb_drv_cb);
            @(vif.ahb_drv_cb);

            vif.ahb_drv_cb.hready<=1'b1;
            vif.ahb_drv_cb.hresp<=2'b0;

            @(vif.ahb_drv_cb);
            vif.ahb_drv_cb.hready<=1'b1;
            vif.ahb_drv_cb.hresp<=2'b0;

            @(vif.ahb_drv_cb);
            // ORIGINAL: vif.ahb_drv_cb.hready<=1'b0;
            //           vif.ahb_drv_cb.hresp<=2'b0;
            // PROBLEM:  leaves hready low after the item, so the bus stays stalled until the next item
            vif.ahb_drv_cb.hready<=1'b1;     // FIX: leave the slave ready (idle state)
            vif.ahb_drv_cb.hresp<=2'b0;
          end
        else if(vif.ahb_drv_cb.hwrite==1'b0)
          begin
            vif.ahb_drv_cb.hready<=1'b0;
            repeat(req.delay_cycles)
              @(vif.ahb_drv_cb);
              vif.ahb_drv_cb.hready<=1'b0;
              vif.ahb_drv_cb.hresp<=2'b0;
              vif.ahb_drv_cb.hrdata<=req.hrdata;
              @(vif.ahb_drv_cb);
              vif.ahb_drv_cb.hready<=1'b1;
              vif.ahb_drv_cb.hresp<=2'b0;
              vif.ahb_drv_cb.hrdata<=req.hrdata;
              @(vif.ahb_drv_cb);
              // ORIGINAL: vif.ahb_drv_cb.hready<=1'b0;
              // PROBLEM:  leaves hready low after the item, so the bus stays stalled until the next item
              vif.ahb_drv_cb.hready<=1'b1;     // FIX: leave the slave ready (idle state)
            end
          end
          else if(req.resp==2)  //error
            begin
              if(vif.ahb_drv_cb.hwrite==1'b1)
                begin
                  @(vif.ahb_drv_cb);
                  if(vif.ahb_drv_cb.htrans==2'b10) //non seq
                    begin
                      vif.ahb_drv_cb.hready<=1'b0;
                      vif.ahb_drv_cb.hresp<=2'b1;

                      @(vif.ahb_drv_cb);
                      vif.ahb_drv_cb.hready<=1'b1;
                      vif.ahb_drv_cb.hresp<=2'b1;
                      @(vif.ahb_drv_cb);
                      // ORIGINAL: vif.ahb_drv_cb.hready<=1'b0;
                      // PROBLEM:  leaves hready low (bus stalled) AND hresp stuck at 1 (ERROR)
                      vif.ahb_drv_cb.hready<=1'b1;     // FIX: back to ready
                      vif.ahb_drv_cb.hresp<=2'b0;      // FIX: back to OKAY
                    end
                  end
                end

  // ORIGINAL: (nothing here)
  // PROBLEM:  hwrite is 'logic', so it is X around reset. Then hwrite==1 and hwrite==0 are both
  //           false, no branch runs, no clock passes, item_done() is called instantly and the
  //           forever ahb_sequence sends the next item -> zero-time infinite loop.
  //           (Same for the error branch when hwrite==0.)
  if($time == start_t)           // FIX: if this item used no time at all...
    @(vif.ahb_drv_cb);           // FIX: ...wait one clock so time always moves forward

endtask


endclass
