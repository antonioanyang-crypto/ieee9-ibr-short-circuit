function data = load_iec_data(rootDir)
%LOAD_IEC_DATA Load the frozen IEEE 9-bus inputs and main-model reference.
jsonPath=fullfile(rootDir,'data','IEEE9_IBR_frozen_parameters_v6.2.json');
params=jsondecode(fileread(jsonPath));
assert(strcmp(params.archive.version,'6.2'),'IEC:DataVersion','Expected frozen data v6.2.');
data.params=params;
data.lines=readtable(fullfile(rootDir,'data','line_sequence_parameters_v6.1.csv'), ...
    'VariableNamingRule','preserve');
data.parametric=readtable(fullfile(rootDir,'data','full_scenario_reference.csv'), ...
    'TextType','string','VariableNamingRule','preserve');
assert(height(data.parametric)==16,'IEC:MainReferenceRows','Expected 16 main-model cases.');
data.parametricProvenance=jsondecode(fileread(fullfile(rootDir,'data','parametric_reference_provenance.json')));
data.rootDir=rootDir; data.baseMVA=params.base.Sbase_MVA;
data.IbaseHVkA=params.base.Ibase_HV_kA; data.nBus=numel(params.buses);
end
