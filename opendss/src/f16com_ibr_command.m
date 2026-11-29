function current = f16com_ibr_command(v1,device,model,Sbase,Vprefault)
%F16COM_IBR_COMMAND Frozen positive-sequence GFL current command.
vm=abs(v1); theta=angle(v1);
idRef=(device.P0_MW/device.Srated_MVA)/max(vm,model.Vfloor_pu);
iqRef=(device.Q0_Mvar/device.Srated_MVA)/abs(Vprefault);
iqRef=iqRef+model.Kq*max(0,model.Vsupport_pu-vm);
imax=model.Imax_device_pu;
if vm<model.Vpriority_pu
    iq=f16com_signed_limit(iqRef,imax);
    id=f16com_signed_limit(idRef,sqrt(max(0,imax^2-iq^2)));
else
    id=f16com_signed_limit(idRef,imax);
    iq=f16com_signed_limit(iqRef,sqrt(max(0,imax^2-id^2)));
end
current=(device.Srated_MVA/Sbase)*complex(id,-iq)*exp(1i*theta);
end
