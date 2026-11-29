clear; clc;
rootDir=fileparts(mfilename('fullpath'));
srcDir=fullfile(rootDir,'src'); testDir=fullfile(rootDir,'tests');
addpath(srcDir,'-begin'); addpath(testDir,'-begin'); clear functions; rehash path;
required={'f16com_run_validation','f16com_connect','f16com_command', ...
 'f16com_compile_case','f16com_read_v1','f16com_read_all_v1', ...
 'f16com_recover_generator_v1','f16com_read_fault_currents','f16com_ibr_command', ...
 'f16com_edit_ibrs','f16com_signed_limit','f16com_json_item','f16com_angle_error','test_f16com_alignment'};
fprintf('Function-origin audit, OpenDSS COM v1.2 (2026-11-05):\n');
for k=1:numel(required)
 actual=which(required{k});
 if strcmp(required{k},'test_f16com_alignment'),expected=fullfile(testDir,[required{k} '.m']);
 else,expected=fullfile(srcDir,[required{k} '.m']);end
 fprintf('  %-34s %s\n',required{k},actual);
 assert(strcmpi(actual,expected),'Wrong function origin: %s',required{k});
end
fprintf('Function-origin audit: PASS.\n\n');
test_f16com_alignment(rootDir);
report=f16com_run_validation(rootDir);
if report.accepted
 fprintf('\nFULL 16-SCENARIO OFFICIAL OPENDSS COM VALIDATION v1.2: PASS\n');
else
 error('FULL 16-SCENARIO OFFICIAL OPENDSS COM VALIDATION v1.2: FAIL');
end
