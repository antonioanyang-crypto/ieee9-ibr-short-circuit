function net = build_iec_networks(data,scenarioId)
%BUILD_IEC_NETWORKS Build the documented IEC-style sequence networks.
% This benchmark omits static loads and line shunt admittances in all sequences.
% Converter sources have no finite positive shunt or negative-sequence branch.
% Zero-sequence transformer paths are retained on the grounded high-voltage side.
% Available Xd-prime and assumed X2 stand in for missing IEC equipment data.
n=data.nBus; p=data.params; Y1=zeros(n); Y2=zeros(n); Y0=zeros(n);
for k=1:numel(p.transformers)
    tr=json_item(p.transformers,k);
    Y1=add_series_branch(Y1,tr.lv_bus,tr.hv_bus,tr.r1_pu,tr.x1_pu);
    Y2=add_series_branch(Y2,tr.lv_bus,tr.hv_bus,tr.r2_pu,tr.x2_pu);
    Y0(tr.hv_bus,tr.hv_bus)=Y0(tr.hv_bus,tr.hv_bus)+1/complex(tr.r0_pu,tr.x0_pu);
end
for k=1:height(data.lines)
    r=data.lines(k,:); f=r.from_bus; t=r.to_bus;
    Y1=add_series_branch(Y1,f,t,r.r1_pu,r.x1_pu);
    Y2=add_series_branch(Y2,f,t,r.r2_pu,r.x2_pu);
    Y0=add_series_branch(Y0,f,t,r.r0_pu,r.x0_pu);
end
def=iec_scenario_definition(data,scenarioId);
active=cellstr(string(def.synchronous_generators));
for k=1:numel(p.generators)
    g=json_item(p.generators,k);
    if ~any(strcmp(active,g.id)), continue; end
    Y1(g.bus,g.bus)=Y1(g.bus,g.bus)+1/(1j*g.xdp_pu);
    Y2(g.bus,g.bus)=Y2(g.bus,g.bus)+1/(1j*g.x2_assumed_pu);
end
active0=find(max(abs(Y0),[],2)>1e-14);
Z0=zeros(n); Z0(active0,active0)=inv(Y0(active0,active0));
net=struct('Y1',Y1,'Y2',Y2,'Y0',Y0,'Z1',inv(Y1),'Z2',inv(Y2), ...
    'Z0',Z0,'active0',active0);
end
