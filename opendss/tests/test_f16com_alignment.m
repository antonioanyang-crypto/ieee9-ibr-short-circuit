function test_f16com_alignment(rootDir)
% Preflight against the MATLAB snapshot; catches stale references/bases.
reference=jsondecode(fileread(fullfile(rootDir,'data','full16_reference.json')));
assert(contains(reference.source,'MATLAB v1.1'));
assert(numel(reference.cases)==16);
for k=1:16
    ref=f16com_json_item(reference.cases,k);
    assert(isequal(size(ref.node_V1_polar),[9,2]));
end
% A known eliminated-source circuit has a recoverable LV terminal.
v=f16com_recover_generator_v1(0.4+0.1i,1,0.98,0.1,0.05i);
assert(abs(v-(0.613333333333333+0.066666666666667i))<1e-13);
assert(abs(f16com_recover_generator_v1(0.98,1,0.98,0.1,0.05i)-1)<1e-14);
% Device -> system base must not use 230-kV current bases at device kV.
Sbase=100; vpre=1.03*exp(0.17i); P=163; Q=0;
direct=conj(complex(P,Q)/(Sbase*vpre));
device=(192/Sbase)*(P/192)/abs(vpre)*exp(1i*angle(vpre));
assert(abs(direct-device)<1e-14);
fprintf('Reference, node-recovery and current-base preflight: PASS.\n\n');
end
