function out = parametric_ibr_current(V1, device, model, SbaseMVA)
%PARAMETRIC_IBR_CURRENT Positive-sequence GFL IBR current model.
%
% Sign convention:
%   - d-axis is aligned with V1.
%   - Positive id and iq inject positive P and Q into the network.
%   - I1_device = (id - 1j*iq) * exp(1j*angle(V1)).

arguments
    V1 (1, 1) double
    device (1, 1) struct
    model (1, 1) struct
    SbaseMVA (1, 1) double {mustBeReal, mustBeFinite, mustBePositive}
end

requiredDevice = {'SratedMVA','P0MW','Q0Mvar','Vprefault'};
requiredModel = {'Imax','Kq','Vsupport','Vpriority','Vfloor'};
for k = 1:numel(requiredDevice)
    assert(isfield(device, requiredDevice{k}), ...
        'parametric_ibr_current:MissingDeviceField', ...
        'Missing device field: %s', requiredDevice{k});
end
for k = 1:numel(requiredModel)
    assert(isfield(model, requiredModel{k}), ...
        'parametric_ibr_current:MissingModelField', ...
        'Missing model field: %s', requiredModel{k});
end

assert(isfinite(real(V1)) && isfinite(imag(V1)), ...
    'parametric_ibr_current:InvalidVoltage', 'V1 must be finite.');
assert(device.SratedMVA > 0 && abs(device.Vprefault) > 0 && ...
    isfinite(real(device.Vprefault)) && isfinite(imag(device.Vprefault)), ...
    'parametric_ibr_current:InvalidDevice', ...
    'SratedMVA and Vprefault must be positive.');
assert(model.Imax > 0 && model.Kq >= 0 && ...
    model.Vsupport > 0 && model.Vpriority > 0 && model.Vfloor > 0, ...
    'parametric_ibr_current:InvalidModel', 'Invalid model parameters.');

Vmag = abs(V1);
theta = angle(V1);
Vcalc = max(Vmag, model.Vfloor);

p0Device = device.P0MW / device.SratedMVA;
q0Device = device.Q0Mvar / device.SratedMVA;
idRef = p0Device / Vcalc;
iqPrefault = q0Device / abs(device.Vprefault);
iqRef = iqPrefault + model.Kq * max(0, model.Vsupport - Vmag);

if Vmag < model.Vpriority
    priority = 'reactive';
    iq = signed_limit(iqRef, model.Imax);
    idCapacity = sqrt(max(0, model.Imax^2 - iq^2));
    id = signed_limit(idRef, idCapacity);
else
    priority = 'active';
    id = signed_limit(idRef, model.Imax);
    iqCapacity = sqrt(max(0, model.Imax^2 - id^2));
    iq = signed_limit(iqRef, iqCapacity);
end

Idevice = complex(id, -iq) * exp(1j * theta);
baseScale = device.SratedMVA / SbaseMVA;
Isystem = baseScale * Idevice;
IprefaultSystem = conj(complex(device.P0MW, device.Q0Mvar) / ...
    (SbaseMVA * device.Vprefault));

out = struct();
out.Vmag = Vmag;
out.theta = theta;
out.p0Device = p0Device;
out.q0Device = q0Device;
out.idRef = idRef;
out.iqRef = iqRef;
out.id = id;
out.iq = iq;
out.ImagDevice = abs(Idevice);
out.Idevice = Idevice;
out.Isystem = Isystem;
out.IprefaultSystem = IprefaultSystem;
out.deltaIsystem = Isystem - IprefaultSystem;
out.priority = priority;
out.currentLimited = abs(Idevice) >= model.Imax - 1e-12;
out.baseScale = baseScale;
end
