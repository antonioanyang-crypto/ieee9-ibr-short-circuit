function f16com_edit_ibrs(engine,circuit,devices,currents,Ibase)
%F16COM_EDIT_IBRS Update every active IBR current, then solve once.
for k=1:numel(devices)
    name=lower(devices(k).id);
    f16com_command(engine,sprintf('Edit Isource.%s amps=%.15g angle=%.15g', ...
        name,abs(currents(k))*Ibase,rad2deg(angle(currents(k)))));
end
f16com_command(engine,'Solve mode=direct');
solution=get(circuit,'Solution');
if ~logical(get(solution,'Converged'))
    error('OpenDSS did not converge after updating the active IBR currents.');
end
end
