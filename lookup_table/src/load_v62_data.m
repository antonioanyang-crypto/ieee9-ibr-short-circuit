function data = load_v62_data(rootDir)
%LOAD_V62_DATA Read the corrected v6.2 JSON and referenced CSV files.

jsonPath = fullfile(rootDir, 'data', 'IEEE9_IBR_frozen_parameters_v6.2.json');
params = jsondecode(fileread(jsonPath));
assert(strcmp(params.archive.version, '6.2'), 'The input archive is not v6.2.');

linePath = fullfile(rootDir, 'data', params.lines.file);
prefaultPath = fullfile(rootDir, 'data', params.prefault_solutions.file);
data.lines = readtable(linePath, 'VariableNamingRule', 'preserve');
data.prefault = readtable(prefaultPath, 'VariableNamingRule', 'preserve');
assert(height(data.lines) == params.lines.count, 'Line CSV row count mismatch.');

data.rootDir = rootDir;
data.jsonPath = jsonPath;
data.params = params;
data.baseMVA = params.base.Sbase_MVA;
data.nBus = numel(params.buses);
end
