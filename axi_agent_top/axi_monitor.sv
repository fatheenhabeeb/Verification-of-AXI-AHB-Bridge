class axi_monitor extends uvm_monitor;

`uvm_component_utils(axi_monitor)

axi_agent_config a_cfg;
virtual axi_if.AXI_MON_MP vif;

uvm_analysis_port #(axi_xtn) axi_mp;
uvm_analysis_port #(axi_xtn) axi_wd_mp;
uvm_analysis_port #(axi_xtn) axi_rd_mp;

axi_xtn req,req1,req2,req3,req4,axi_wd,axi_rd;
//axi_xtn q1[$],q2[$];                 // ORIGINAL
axi_xtn q1[$],q2[$],q3[$];             // FIX: q3 = separate queue for write data -> write response

semaphore sem1 = new();
semaphore sem2 = new();
semaphore sem3 = new(1);
semaphore sem4 = new(1);
semaphore sem5 = new(1);
semaphore sem6 = new();
semaphore sem7 = new(1);
semaphore sem8 = new(1);

function new(string name="axi_monitor",uvm_component parent);
super.new(name,parent);

axi_mp=new("axi_mp",this);
axi_wd_mp=new("axi_wd_mp",this);
axi_rd_mp=new("axi_rd_mp",this);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(axi_agent_config)::get(this,"","axi_agent_config",a_cfg))
  `uvm_fatal(get_type_name(),"Cannot get config")

endfunction

function void connect_phase(uvm_phase phase);
  super.connect_phase(phase);
  vif=a_cfg.vif;
endfunction

task run_phase(uvm_phase phase);
  super.run_phase(phase);
  forever
    begin
      collect_data();
    end
endtask


task collect_data();
  req=axi_xtn::type_id::create("axi_xtn");
  fork
    begin
      sem3.get(1);
      write_address_channel();         // FIX: this call was missing -> caused the zero-time infinite loop
      sem1.put(1);
      sem3.put(1);
    end
    begin
      sem4.get(1);
      sem1.get(1);
      write_data_channel(q1.pop_front());
      sem2.put(1);
      sem4.put(1);
    end
    begin
      sem5.get(1);
      sem2.get(1);
      //write_response_channel(q1.pop_front());   // ORIGINAL
      write_response_channel(q3.pop_front());     // FIX: pop from q3 so transactions don't get mixed up
      sem5.put(1);
    end
    begin
      sem7.get(1);
      read_address_channel();
      sem6.put(1);
      sem7.put(1);
    end
    begin
      sem8.get(1);
      sem6.get(1);
      read_data_channel(q2.pop_front());
      sem8.put(1);
    end
  join_any
  //req.print();                                                                         // ORIGINAL
  //`uvm_info(get_full_name(),$sformatf("From the axi monitor \n %0s",req.sprint()),UVM_LOW);  // ORIGINAL - prints mostly empty req every time
endtask

task write_address_channel();
  //wait((vif.axi_mon_cb.awvalid===1) && (vif.axi_mon_cb.awready===1))   // ORIGINAL - could catch the same handshake twice
  @(vif.axi_mon_cb);                                                                                   // FIX: sample on a clock edge
  while(!((vif.axi_mon_cb.awvalid===1) && (vif.axi_mon_cb.awready===1))) @(vif.axi_mon_cb);            // FIX: one check per edge
  req.awid = vif.axi_mon_cb.awid;
  req.awvalid=vif.axi_mon_cb.awvalid;
  req.awready=vif.axi_mon_cb.awready;
  req.awaddr = vif.axi_mon_cb.awaddr;
  req.awlen = vif.axi_mon_cb.awlen;
  req.awsize = vif.axi_mon_cb.awsize;
  req.awburst = vif.axi_mon_cb.awburst;
  q1.push_back(req);
  //@(vif.axi_mon_cb);   // ORIGINAL - not needed, next call starts with its own @
  `uvm_info(get_full_name(),$sformatf("From the axi_monitor - WRITE ADDRESS CHANNEL \n %0s", req.sprint()),UVM_LOW);
endtask

task write_data_channel(axi_xtn req1);
  //req=axi_xtn::type_id::create("req1");   // ORIGINAL - threw away the popped req1 (lost awlen)
  //req1=req;                               // ORIGINAL
  req1.wdata = new[req1.awlen+1];
  req1.wstrb = new[req1.awlen+1];

  foreach(req1.wdata[i])
    begin
      //wait((vif.axi_mon_cb.wvalid==1'b1) && (vif.axi_mon_cb.wready==1'b1))   // ORIGINAL - could catch the same beat twice
      @(vif.axi_mon_cb);                                                                               // FIX
      while(!((vif.axi_mon_cb.wvalid===1) && (vif.axi_mon_cb.wready===1))) @(vif.axi_mon_cb);   // FIX: === so X doesn't count
      axi_wd=axi_xtn::type_id::create("axi_wd");
      req1.wready = vif.axi_mon_cb.wready;
      req1.wvalid = vif.axi_mon_cb.wvalid;
      req1.wid = vif.axi_mon_cb.wid;
      req1.wdata[i] = vif.axi_mon_cb.wdata;
      req1.wstrb[i] = vif.axi_mon_cb.wstrb;
      if(i==(req1.wdata.size-1))
        req1.wlast = vif.axi_mon_cb.wlast;

      axi_wd.temp_wdata[7:0]   = vif.axi_mon_cb.wstrb[0]?vif.axi_mon_cb.wdata[7:0]  :8'b0;
      axi_wd.temp_wdata[15:8]  = vif.axi_mon_cb.wstrb[1]?vif.axi_mon_cb.wdata[15:8] :8'b0;
      axi_wd.temp_wdata[23:16] = vif.axi_mon_cb.wstrb[2]?vif.axi_mon_cb.wdata[23:16]:8'b0;
      axi_wd.temp_wdata[31:24] = vif.axi_mon_cb.wstrb[3]?vif.axi_mon_cb.wdata[31:24]:8'b0;
      axi_wd.temp_wdata[39:32] = vif.axi_mon_cb.wstrb[4]?vif.axi_mon_cb.wdata[39:32]:8'b0;
      axi_wd.temp_wdata[47:40] = vif.axi_mon_cb.wstrb[5]?vif.axi_mon_cb.wdata[47:40]:8'b0;
      axi_wd.temp_wdata[55:48] = vif.axi_mon_cb.wstrb[6]?vif.axi_mon_cb.wdata[55:48]:8'b0;
      axi_wd.temp_wdata[63:56] = vif.axi_mon_cb.wstrb[7]?vif.axi_mon_cb.wdata[63:56]:8'b0;
      //@(vif.axi_mon_cb);   // ORIGINAL - not needed, next beat starts with its own @
      axi_wd_mp.write(axi_wd);
    end
//	`uvm_info(get_full_name(),$sformatf("from the axi_monitor - WR_DATA_CHANNEL \n %0s",req1.sprint()),UVM_LOW);

  //q1.push_back(req1);   // ORIGINAL
  q3.push_back(req1);     // FIX: hand over to write response through q3
  `uvm_info(get_full_name(),$sformatf("from the axi_monitor - WR_DATA_CHANNEL \n %0s",req1.sprint()),UVM_LOW);
//req1.print();
endtask

task write_response_channel(axi_xtn req1);
  $display("entered into wr_rsp_channel---------------------");

  //req1 = axi_xtn::type_id::create("req1");   // ORIGINAL - threw away the popped req1
  req2 = req1;
  //wait((vif.axi_mon_cb.bvalid)&&(vif.axi_mon_cb.bready))   // ORIGINAL
  @(vif.axi_mon_cb);                                                                   // FIX
  while(!((vif.axi_mon_cb.bvalid===1)&&(vif.axi_mon_cb.bready===1))) @(vif.axi_mon_cb);   // FIX: === so X (during reset) doesn't count as a handshake

  req1.bvalid = vif.axi_mon_cb.bvalid;
  req1.bready = vif.axi_mon_cb.bready;
  req2.bid = vif.axi_mon_cb.bid;
  req2.bresp = vif.axi_mon_cb.bresp;
  req2.bvalid = vif.axi_mon_cb.bvalid;
  //@(vif.axi_mon_cb);   // ORIGINAL - not needed
  `uvm_info(get_full_name(),$sformatf("from the axi_monitor - WRITE RESPONSE CHANNEL \n %0s",req2.sprint()),UVM_LOW);

  //	axi_mp.write(req2);
  //	req2.print();
endtask


task read_address_channel();
  //$display("entered into rd_addr_channel---------------------");
  //	$display("arvalid=%od arready=%0d",arvalid,arready);

  req3 = axi_xtn::type_id::create("req3");
  @(vif.axi_mon_cb);
  //	$display("arvalid=%0b arready=%0b",vif.axi_mon_cb.arvalid,vif.axi_mon_cb.arready);

  //wait((vif.axi_mon_cb.arvalid)&&(vif.axi_mon_cb.arready))   // ORIGINAL
  while(!((vif.axi_mon_cb.arvalid===1)&&(vif.axi_mon_cb.arready===1))) @(vif.axi_mon_cb);   // FIX: one check per edge, === so X doesn't count

  req3.arid = vif.axi_mon_cb.arid;
  req3.arready = vif.axi_mon_cb.arready;
  req3.arvalid = vif.axi_mon_cb.arvalid;
  req3.araddr = vif.axi_mon_cb.araddr;
  req3.arlen = vif.axi_mon_cb.arlen;
  req3.arsize = vif.axi_mon_cb.arsize;
  req3.arburst = vif.axi_mon_cb.arburst;
  //@(vif.axi_mon_cb);   // ORIGINAL - not needed, next call starts with its own @
//	`uvm_info(get_full_name(),$sformatf("from the axi_monitor - READ ADDRESS CHANNEL\n %0s",req3.sprint()),UVM_LOW);

  q2.push_back(req3);

  `uvm_info(get_full_name(),$sformatf("from the axi_monitor - READ ADDRESS CHANNEL\n %0s",req3.sprint()),UVM_LOW);
//req3.print();
endtask

task read_data_channel(axi_xtn req3);

  //	$display("entered into rd_data_channel---------------------");

  bit a;
  req4 = axi_xtn::type_id::create("req4");
  req4 = req3;
  req4.rdata = new[req4.arlen+1];
  req4.rresp=new[req4.arlen+1];
  foreach(req4.rdata[i])
    begin
      //wait((vif.axi_mon_cb.rvalid)&&(vif.axi_mon_cb.rready))   // ORIGINAL
      @(vif.axi_mon_cb);                                                                   // FIX
      while(!((vif.axi_mon_cb.rvalid===1)&&(vif.axi_mon_cb.rready===1))) @(vif.axi_mon_cb);   // FIX: === so X doesn't count
      // ORIGINAL: //axi_read_data = axi_xtn::type_id::create("axi_read_data");
      // PROBLEM:  per-beat read object was never created, and your handle is called axi_rd
      axi_rd = axi_xtn::type_id::create("axi_rd");   // FIX: new object every beat
      req4.rid = vif.axi_mon_cb.rid;
      req4.rvalid = vif.axi_mon_cb.rvalid;
      req4.rready = vif.axi_mon_cb.rready;
      req4.rdata[i] = vif.axi_mon_cb.rdata;
      // ORIGINAL: //axi_read_data.temp_rdata =vif.axi_mon_cb.rdata;
      // PROBLEM:  temp_rdata never filled, so scoreboard would compare hrdata against 0
      axi_rd.temp_rdata = vif.axi_mon_cb.rdata;   // FIX: this beat's read data (no strobe on reads)
      req4.rresp[i] = vif.axi_mon_cb.rresp;
      //	axi_read_data.temp_rdata=vif.axi_mon_cb.rdata;   // ORIGINAL - duplicate of the line above, left commented
      if(i==(req4.rdata.size-1))
        begin
          req4.rlast = vif.axi_mon_cb.rlast;
          a = vif.axi_mon_cb.rlast;
        end
      // ORIGINAL: (nothing here)
      // PROBLEM:  rlast was recorded but never checked, so the bridge raising rlast on the
      //           wrong beat (seen in the waveform: beat 5 of 6) went unnoticed
      else if(vif.axi_mon_cb.rlast === 1'b1)   // FIX: rlast must be 0 on every beat except the last
        `uvm_error(get_type_name(), $sformatf("RLAST high early: on beat %0d of %0d (ARID=%0d)",
                                              i, req4.rdata.size(), req4.arid))
      //@(vif.axi_mon_cb);   // ORIGINAL - not needed, next beat starts with its own @
  //`uvm_info(get_full_name(),$sformatf("from the axi_monitor - READ DATA CHANNEL \n %0s",req4.sprint()),UVM_LOW);

      // ORIGINAL: //	axi_rd_mp.write(axi_rd);
      // PROBLEM:  read beats never reached the scoreboard
      axi_rd_mp.write(axi_rd);   // FIX: send each read beat to fifo_axi_rdata_h
    end
  //	axi_mp.write(req4);
  // ORIGINAL: (nothing here - bit a was set but never used)
  // PROBLEM:  a missing rlast on the final beat was never flagged
  if(a !== 1'b1)   // FIX: rlast must be 1 on the last beat
    `uvm_error(get_type_name(), $sformatf("RLAST not set on the last beat (beat %0d, ARID=%0d)",
                                          req4.rdata.size()-1, req4.arid))
  `uvm_info(get_full_name(),$sformatf("from the axi_monitor - READ DATA CHANNEL \n %0s",req4.sprint()),UVM_LOW);
endtask


endclass
