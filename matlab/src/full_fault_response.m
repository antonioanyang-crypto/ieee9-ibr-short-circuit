function r = full_fault_response(c,Iibr)
%FULL_FAULT_RESPONSE Solve the three sequence networks for fixed IBR currents.
nBus=numel(c.Vpref); inj=zeros(nBus,1);
for k=1:numel(Iibr), inj(c.ibrBuses(k))=inj(c.ibrBuses(k))+Iibr(k)-c.Ipref(k); end
f=c.faultBus; zf=c.Zf; n=c.net;
Eth=c.Vpref(f)+n.Z1(f,:)*inj; z1=n.Z1(f,f); z2=n.Z2(f,f); z0=n.Z0(f,f);
switch upper(c.faultType)
    case '3PH'
        I1=Eth/(z1+zf); I2=0; I0=0;
    case 'LL'
        I1=Eth/(z1+z2+zf); I2=-I1; I0=0;
    case 'SLG'
        I1=Eth/(z1+z2+z0+3*zf); I2=I1; I0=I1;
    case 'LLG'
        den=z2+z0+3*zf;
        I1=Eth/(z1+z2*(z0+3*zf)/den);
        I2=-I1*(z0+3*zf)/den; I0=-I1*z2/den;
    otherwise
        error('Use 3PH, LL, SLG, or LLG.');
end
r.V1=c.Vpref+n.Z1*inj-n.Z1(:,f)*I1;
r.V2=-n.Z2(:,f)*I2; r.V0=-n.Z0(:,f)*I0;
r.Iseq=[I0;I1;I2]; r.injection=inj; r.Eth=Eth;
end
