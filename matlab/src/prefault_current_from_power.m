function Ipref = prefault_current_from_power(device, Vpref, SbaseMVA)
%PREFAULT_CURRENT_FROM_POWER Current injection satisfying S=V*conj(I).
Ssystem = complex(device.P0MW, device.Q0Mvar) / SbaseMVA;
Ipref = conj(Ssystem / Vpref);
end
