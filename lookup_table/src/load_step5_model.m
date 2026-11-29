function model = load_step5_model(rootDir)
%LOAD_STEP5_MODEL Load the frozen Step-5 model, not the old v6.2 threshold.
raw = jsondecode(fileread(fullfile(rootDir, 'data', 'step5_model_parameters.json')));
assert(strcmp(raw.version, 'step5-v1.0'), 'Unexpected Step-5 model version.');
b = raw.base_model;
model.Imax = b.Imax_device_pu;
model.Kq = b.Kq;
model.Vsupport = b.Vsupport_pu;
model.Vpriority = b.Vpriority_pu;
model.Vfloor = b.Vfloor_pu;
assert(model.Vsupport == 1.0 && model.Vpriority == 1.0, ...
    'Step 7 requires the frozen Step-5 1.0-pu thresholds.');
end
