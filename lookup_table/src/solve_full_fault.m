function out = solve_full_fault(c,currentMap)
%SOLVE_FULL_FAULT Damped multi-IBR fixed-point solution and residual audit.
% v1.1 (2026-10-11): use the known pre-fault current as the fault-current initial guess.
% full_fault_response subtracts c.Ipref, so the first incremental injection is zero.
if nargin<2, currentMap=@parametric_ibr_current; end
nDev=numel(c.devices); Iibr=c.Ipref(:); initialIibr=Iibr; Vold=c.Vpref; alpha=0.7;
maxIter=100; tol=1e-10; converged=(nDev==0); history=zeros(maxIter,5);
for k=1:maxIter
    r=full_fault_response(c,Iibr); cmd=zeros(nDev,1);
    for d=1:nDev
        q=currentMap(r.V1(c.ibrBuses(d)),c.devices(d),c.model,c.baseMVA);
        cmd(d)=q.Isystem;
    end
    if nDev==0, vstep=0; istep=0; mapResidual=0; break; end
    Inew=Iibr+alpha*(cmd-Iibr);
    vstep=max(abs(r.V1-Vold)); istep=max(abs(Inew-Iibr)); mapResidual=max(abs(cmd-Iibr));
    history(k,:)=[k,vstep,istep,mapResidual,alpha]; Iibr=Inew; Vold=r.V1;
    if vstep<tol && istep<tol, converged=true; break; end
end
r=full_fault_response(c,Iibr); currents=cell(nDev,1); mapResidual=0;
for d=1:nDev
    currents{d}=currentMap(r.V1(c.ibrBuses(d)),c.devices(d),c.model,c.baseMVA);
    mapResidual=max(mapResidual,abs(Iibr(d)-currents{d}.Isystem));
end
[boundary,VabcFault,IabcFault]=full_fault_boundary_residual(r,c);
rhs1=r.injection; rhs1(c.faultBus)=rhs1(c.faultBus)-r.Iseq(2);
rhs2=zeros(size(c.Vpref)); rhs2(c.faultBus)=-r.Iseq(3);
rhs0=zeros(size(c.Vpref)); rhs0(c.faultBus)=-r.Iseq(1);
k1=max(abs(c.net.Y1*(r.V1-c.Vpref)-rhs1)); k2=max(abs(c.net.Y2*r.V2-rhs2));
res0=c.net.Y0*r.V0-rhs0; k0=max(abs(res0(c.net.active0)));
Vabc=zeros(numel(c.Vpref),3);
for b=1:numel(c.Vpref), Vabc(b,:)=sequence_to_phase([r.V0(b);r.V1(b);r.V2(b)]).'; end
out=r; out.Iibr=Iibr; out.initialIibr=initialIibr; out.currents=currents; out.Vabc=Vabc;
out.VabcFault=VabcFault; out.IabcFault=IabcFault;
out.maxPhaseFaultCurrent=max(abs(IabcFault)); out.converged=converged;
out.iterations=max(0,k*(nDev>0)); out.currentMapResidual=mapResidual;
out.boundaryResidual=boundary; out.kclResidual=max([k0,k1,k2]);
out.history=history(1:max(out.iterations,0),:); out.caseData=c;
end

