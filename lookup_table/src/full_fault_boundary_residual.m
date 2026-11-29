function [residual,Vabc,Iabc] = full_fault_boundary_residual(r,c)
%FULL_FAULT_BOUNDARY_RESIDUAL Check the selected fault in phase quantities.
Vabc=sequence_to_phase([r.V0(c.faultBus);r.V1(c.faultBus);r.V2(c.faultBus)]);
Iabc=sequence_to_phase(r.Iseq); zf=c.Zf;
switch upper(c.faultType)
    case '3PH', terms=Vabc-zf*Iabc;
    case 'LL',  terms=[Iabc(1);Iabc(2)+Iabc(3);Vabc(2)-Vabc(3)-zf*Iabc(2)];
    case 'SLG', terms=[Iabc(2);Iabc(3);Vabc(1)-zf*Iabc(1)];
    case 'LLG', terms=[Iabc(1);Vabc(2)-Vabc(3);Vabc(2)-zf*(Iabc(2)+Iabc(3))];
    otherwise, error('Unknown fault type.');
end
residual=max(abs(terms));
end
