function net = build_sequence_networks(data,scenarioId,Vpref)
%BUILD_SEQUENCE_NETWORKS Build Y/Z matrices for one frozen source scenario.
n=data.nBus; p=data.params; Y1=zeros(n); Y2=zeros(n); Y0=zeros(n);
for k=1:numel(p.transformers)
    tr=json_item(p.transformers,k);
    Y1=add_pi_branch(Y1,tr.lv_bus,tr.hv_bus,tr.r1_pu,tr.x1_pu,0);
    Y2=add_pi_branch(Y2,tr.lv_bus,tr.hv_bus,tr.r2_pu,tr.x2_pu,0);
    % Delta(LV)-Yg(HV): only the grounded HV bus enters zero sequence.
    Y0(tr.hv_bus,tr.hv_bus)=Y0(tr.hv_bus,tr.hv_bus)+1/complex(tr.r0_pu,tr.x0_pu);
end
for k=1:height(data.lines)
    r=data.lines(k,:); f=r.from_bus; t=r.to_bus;
    Y1=add_pi_branch(Y1,f,t,r.r1_pu,r.x1_pu,r.b1_total_pu);
    Y2=add_pi_branch(Y2,f,t,r.r2_pu,r.x2_pu,r.b2_total_pu);
    Y0=add_pi_branch(Y0,f,t,r.r0_pu,r.x0_pu,r.b0_total_pu);
end

Sload=zeros(n,1);
for k=1:numel(p.buses)
    b=json_item(p.buses,k);
    Sload(b.bus)=complex(get_number(b,'Pd_MW',0),get_number(b,'Qd_Mvar',0))/data.baseMVA;
end
assert(abs(sum(Sload)-complex(3.15,1.15))<1e-12,'Full:LoadAudit', ...
    'Expected total load 315+j115 MVA.');
Yload=conj(Sload)./abs(Vpref).^2;
Y1=Y1+diag(Yload); Y2=Y2+diag(Yload); % frozen balanced Z loads; Y0=0

def=get_scenario_definition(data,scenarioId);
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
    'Z0',Z0,'active0',active0,'Sload',Sload,'Yload',Yload);
end
