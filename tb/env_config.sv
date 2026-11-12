class env_config extends uvm_object;

`uvm_object_utils(env_config)

int no_of_ahb_agents;
int no_of_ahb_rst_agents;
int no_of_axi_agents;
int no_of_axi_rst_agents;

bit has_scoreboard=1;

ahb_agent_config ahb_cfg[];
ahb_rst_agent_config ahb_rst_cfg[];
axi_agent_config axi_cfg[];
axi_rst_agent_config axi_rst_cfg[];

function new(string name="env_config");
super.new(name);
endfunction

endclass
