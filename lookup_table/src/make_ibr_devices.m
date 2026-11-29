function devices = make_ibr_devices(frozenJsonPath)
%MAKE_IBR_DEVICES Read IBR records from the frozen v6.2 snapshot.
raw = jsondecode(fileread(frozenJsonPath));
src = raw.ibr_devices;
devices = repmat(struct('id','','bus',0,'SratedMVA',0,'P0MW',0, ...
    'Q0Mvar',0,'p0Device',0,'q0Device',0), numel(src), 1);
for k = 1:numel(src)
    devices(k).id = src(k).id;
    devices(k).bus = src(k).bus;
    devices(k).SratedMVA = src(k).Srated_MVA;
    devices(k).P0MW = src(k).P0_MW;
    devices(k).Q0Mvar = src(k).Q0_Mvar;
    devices(k).p0Device = src(k).p0_device_pu;
    devices(k).q0Device = src(k).q0_device_pu;
end
end

