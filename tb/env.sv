class env extends uvm_env;

`uvm_component_utils(env)

axi_agent_top axih;
axi_rst_agent_top axirh;
ahb_agent_top ahbh;
ahb_rst_agent_top ahbrh;
scoreboard sbh;
env_config e_cfg;

function new(string name="env", uvm_component parent);
super.new(name,parent);
endfunction

function void build_phase(uvm_phase phase);
super.build_phase(phase);

if(!uvm_config_db #(env_config)::get(this,"","env_config",e_cfg))
  `uvm_fatal(get_type_name(),"Cannot get env_config")

axih=axi_agent_top::type_id::create("axih",this);
axirh=axi_rst_agent_top::type_id::create("axirh",this);
ahbh=ahb_agent_top::type_id::create("ahbh",this);
ahbrh=ahb_rst_agent_top::type_id::create("ahbrh",this);

if(e_cfg.has_scoreboard)
sbh=scoreboard::type_id::create("sbh",this);

endfunction

function void connect_phase(uvm_phase phase);
  super.connect_phase(phase);
  foreach(axih.agnth[i])
    begin
      axih.agnth[i].monh.axi_mp.connect(sbh.fifo_axi_h[i].analysis_export);

      axih.agnth[i].monh.axi_wd_mp.connect(sbh.fifo_axi_wdata_h[i].analysis_export);

      axih.agnth[i].monh.axi_rd_mp.connect(sbh.fifo_axi_rdata_h[i].analysis_export);
    end
  foreach(ahbh.agnth[i])
    ahbh.agnth[i].monh.mp.connect(sbh.fifo_ahb_h[i].analysis_export);

  foreach(axirh.agnth[i])
    axirh.agnth[i].monh.axi_rst_mp.connect(sbh.fifo_axi_rst_h[i].analysis_export);

  foreach(ahbrh.agnth[i])
    ahbrh.agnth[i].monh.ahb_rst_mp.connect(sbh.fifo_ahb_rst_h[i].analysis_export);

endfunction

endclass

