function report = f16com_run_validation(rootDir)
%F16COM_RUN_VALIDATION Official OpenDSS COM check of all 16 primary cases.
Sbase=100.0; kvLL=230.0;
Ibase=Sbase*1e6/(sqrt(3)*kvLL*1e3); VbaseLN=kvLL*1e3/sqrt(3);
magTol=1e-6; angleTol=1e-4; mapTol=1e-8; alpha=0.7;
stepTol=1e-10; maxIter=100; limitTol=1e-8;

frozen=jsondecode(fileread(fullfile(rootDir,'data','IEEE9_IBR_frozen_parameters_v6.2.json')));
assert(strcmp(frozen.archive.version,'6.2'),'Expected frozen parameter archive v6.2.');
modelFile=jsondecode(fileread(fullfile(rootDir,'data','step5_model_parameters.json')));
model=modelFile.base_model;
assert(abs(model.Vsupport_pu-1.0)<1e-12 && abs(model.Vpriority_pu-1.0)<1e-12, ...
    'This package requires the accepted 1.0 pu voltage-support/priority thresholds.');
reference=jsondecode(fileread(fullfile(rootDir,'data','full16_reference.json')));
assert(numel(reference.cases)==16,'Expected exactly 16 frozen reference cases.');
manifest=jsondecode(fileread(fullfile(rootDir,'data','comparison_manifest.json')));
assert(manifest.matrix.case_count==16 && manifest.matrix.fault_bus==8, ...
    'Comparison manifest does not describe the required 16 Bus-8 cases.');
prefault=readtable(fullfile(rootDir,'data','prefault_scenarios_v6.1.csv'), ...
    'TextType','string','VariableNamingRule','preserve');
initializationEvidence=readtable(fullfile(rootDir,'data','matlab_v1_1_snapshot', ...
    'full_initialization_evidence.csv'),'TextType','string','VariableNamingRule','preserve');

engine=f16com_connect(); cleanupEngine=onCleanup(@() delete(engine)); %#ok<NASGU>
try, engineVersion=char(get(engine,'Version'));
catch, engineVersion='OpenDSSEngine.DSS COM (version unavailable)'; end

fprintf('IEEE 9-bus: official OpenDSS COM validation of all 16 primary cases\n');
fprintf('==================================================================\n');
fprintf('Engine: %s\n',engineVersion);
fprintf('Scope: P0/P26/P50/P76 x 3PH/LL/SLG/LLG, Bus 8, bolted fault\n');
fprintf('IBR: voltage-dependent I1; commanded I2=I0=0; alpha=0.7\n');
fprintf('Initialization: pre-fault IBR current; voltage stopping scope: original buses 1:9\n');
fprintf('Two layers per case: frozen injection and closed-loop iteration\n\n');

nCase=numel(reference.cases); cases=repmat(struct(),nCase,1); allPass=true;
scenarioCol=strings(nCase,1); faultCol=strings(nCase,1);
frozenCol=false(nCase,1); closedCol=false(nCase,1); iterCol=zeros(nCase,1);
mapCol=zeros(nCase,1); ifCol=zeros(nCase,1); maxErrCol=zeros(nCase,1);

for k=1:nCase
    ref=f16com_json_item(reference.cases,k);
    sid=upper(ref.scenario); faultType=upper(ref.fault);
    devices=local_devices(frozen,ref.devices,prefault,sid);
    refCurrents=local_reference_currents(ref.devices);
    rows=prefault(prefault.scenario==sid,:); rows=sortrows(rows,'bus');
    assert(height(rows)==9 && isequal(rows.bus(:),(1:9).'));
    Vprefault=rows.Vm_pu.*exp(1i*deg2rad(rows.Va_deg));
    caseFile=fullfile(rootDir,'cases',sprintf('%s_%s_frozen.dss',sid,faultType));

    % Layer 1: the accepted MATLAB fixed-point currents are frozen in DSS.
    circuit=f16com_compile_case(engine,caseFile);
    frozenCheck=local_compare(circuit,ref,devices,refCurrents,VbaseLN,Ibase,magTol,angleTol,frozen,sid,Vprefault);
    frozenPass=frozenCheck.accepted;

    % Layer 2: same initial current and stopping state as MATLAB v1.1.
    circuit=f16com_compile_case(engine,caseFile);
    nDev=numel(devices); current=complex(zeros(nDev,1));
    for d=1:nDev
        current(d)=conj(complex(devices(d).P0_MW,devices(d).Q0_Mvar)/ ...
            (Sbase*devices(d).Vprefault));
    end
    initialCurrent=current; previousV=Vprefault; initialDelta=complex(zeros(nDev,1));
    for d=1:nDev
        ir=initializationEvidence(initializationEvidence.scenario==sid & ...
            initializationEvidence.fault==faultType & initializationEvidence.device==devices(d).id,:);
        assert(height(ir)==1,'Missing MATLAB initialization evidence.');
        expected=complex(ir.prefault_current_real_system_pu,ir.prefault_current_imag_system_pu);
        initialDelta(d)=initialCurrent(d)-expected;
    end
    assert(all(abs(initialDelta)<1e-14),'Initial IBR current differs from the MATLAB pre-fault current.');
    converged=(nDev==0); iteration=0; history=zeros(maxIter,5);
    minTerminal=[];
    if nDev>0
        minTerminal=Inf;
        f16com_edit_ibrs(engine,circuit,devices,current,Ibase);
        for iteration=1:maxIter
            [nodeV,nodeInfo]=f16com_read_all_v1(circuit,frozen,sid,Vprefault,VbaseLN);
            terminalV=nodeV([devices.bus]); command=complex(zeros(nDev,1));
            minTerminal=min(minTerminal,min(abs(terminalV)));
            for d=1:nDev
                command(d)=f16com_ibr_command(terminalV(d),devices(d),model,Sbase,devices(d).Vprefault);
            end
            updated=current+alpha*(command-current);
            vStep=max(abs(nodeV-previousV)); iStep=max(abs(updated-current));
            history(iteration,:)=[iteration,vStep,iStep,max(abs(command-current)),min(abs(terminalV))];
            current=updated; previousV=nodeV;
            % This solve produces the next/final network state, as in the main solver.
            f16com_edit_ibrs(engine,circuit,devices,current,Ibase);
            if vStep<stepTol && iStep<stepTol, converged=true; break; end
        end
    end
    [finalNodeV,nodeInfo]=f16com_read_all_v1(circuit,frozen,sid,Vprefault,VbaseLN);
    if nDev>0,minTerminal=min(minTerminal,min(abs(finalNodeV([devices.bus]))));end
    command=complex(zeros(nDev,1));
    for d=1:nDev
        v=f16com_read_v1(circuit,sprintf('bus%d',devices(d).bus),VbaseLN);
        command(d)=f16com_ibr_command(v,devices(d),model,Sbase,devices(d).Vprefault);
    end
    if nDev==0, mapResidual=0; else, mapResidual=max(abs(current-command)); end
    closedCheck=local_compare(circuit,ref,devices,current,VbaseLN,Ibase,magTol,angleTol,frozen,sid,Vprefault);
    deviceMagnitudes=zeros(nDev,1);
    for d=1:nDev,deviceMagnitudes(d)=abs(current(d))*Sbase/devices(d).Srated_MVA;end
    currentLimitPass=all(deviceMagnitudes<=model.Imax_device_pu+limitTol);
    closedPass=converged && mapResidual<mapTol && currentLimitPass && closedCheck.accepted;
    casePass=frozenPass && closedPass; allPass=allPass && casePass;

    fprintf('%s/%s\n',sid,faultType);
    fprintf('  Frozen: %s | max comparison error %.3e\n',local_word(frozenPass),frozenCheck.maxNormalizedError);
    fprintf('  Closed: %s | iterations %d, map %.3e pu, max comparison error %.3e\n', ...
        local_word(closedPass),iteration,mapResidual,closedCheck.maxNormalizedError);
    fprintf('  Result: max|If| %.12f pu | reference %.12f pu\n\n', ...
        closedCheck.maxFaultCurrent,ref.max_phase_current_pu);

    cases(k).scenario=sid; cases(k).fault=faultType;
    cases(k).frozen_network_pass=frozenPass; cases(k).closed_loop_pass=closedPass;
    cases(k).accepted=casePass; cases(k).iterations=iteration;
    cases(k).converged=converged; cases(k).map_residual_pu=mapResidual;
    cases(k).max_phase_fault_current_pu=closedCheck.maxFaultCurrent;
    cases(k).frozen_comparison=frozenCheck; cases(k).closed_comparison=closedCheck;
    cases(k).matlab_reference_iterations=ref.iterations;
    cases(k).initial_current_polar=[abs(initialCurrent),rad2deg(angle(initialCurrent))];
    cases(k).initial_incremental_current_pu=abs(initialDelta);
    cases(k).voltage_stopping_nodes=nodeInfo.stopping_nodes;
    cases(k).native_voltage_nodes=nodeInfo.native_nodes;
    cases(k).recovered_generator_nodes=nodeInfo.recovered_generator_nodes;
    cases(k).final_node_V1_polar=[abs(finalNodeV),rad2deg(angle(finalNodeV))];
    cases(k).iteration_history=history(1:iteration,:);
    cases(k).minimum_ibr_terminal_voltage_pu=minTerminal;
    cases(k).current_limit_pass=currentLimitPass;
    cases(k).final_current_magnitudes_device_pu=deviceMagnitudes;
    scenarioCol(k)=sid; faultCol(k)=faultType; frozenCol(k)=frozenPass;
    closedCol(k)=closedPass; iterCol(k)=iteration; mapCol(k)=mapResidual;
    ifCol(k)=closedCheck.maxFaultCurrent; maxErrCol(k)=closedCheck.maxNormalizedError;
end

report.validation='OpenDSS COM full 16 primary scenarios v1.2 (2026-11-05), pre-fault initialization and original nine-node voltage check';
report.initialization='pre-fault complex IBR current';
report.voltage_stopping_nodes=1:9;
report.node_recovery='SG LV terminals recovered from the retained HV Thevenin equivalent; auxiliary winding buses excluded';
report.engine=engineVersion; report.reference_source=reference.source;
report.scope=reference.scope; report.relaxation=alpha; report.comparison_manifest=manifest;
report.tolerances=struct('magnitude_pu',magTol,'angle_deg',angleTol,'map_pu',mapTol,'step_pu',stepTol,'limit_device_pu',limitTol,'max_iterations',maxIter);
report.cases=cases; report.case_count=nCase; report.passed_count=sum([cases.accepted]);
report.accepted=allPass;

outDir=fullfile(rootDir,'outputs'); if ~isfolder(outDir),mkdir(outDir);end
fid=fopen(fullfile(outDir,'opendss_com_full16_validation_v1_2.json'),'w');
assert(fid>=0,'Could not create validation JSON.');
fprintf(fid,'%s\n',jsonencode(report,'PrettyPrint',true)); fclose(fid);
summary=table(scenarioCol,faultCol,frozenCol,closedCol,iterCol,mapCol,ifCol,maxErrCol, ...
    'VariableNames',{'scenario','fault','frozen_pass','closed_loop_pass','iterations', ...
    'current_map_residual_pu','max_fault_phase_current_pu','max_normalized_comparison_error'});
summary.matlab_reference_iterations=reshape([cases.matlab_reference_iterations],[],1);
summary.iteration_difference=summary.iterations-summary.matlab_reference_iterations;
writetable(summary,fullfile(outDir,'opendss_com_full16_summary_v1_2.csv'));
for k=1:nCase
    hist=array2table(cases(k).iteration_history,'VariableNames', ...
        {'iteration','voltage_step_all9_pu','current_step_pu','unrelaxed_map_before_update_pu','min_ibr_terminal_voltage_pu'});
    writetable(hist,fullfile(outDir,sprintf('history_%s_%s.csv',cases(k).scenario,cases(k).fault)));
end
fprintf('Cases passed: %d/%d\n',report.passed_count,nCase);
fprintf('Detailed outputs written to: %s\n',outDir);
end

function devices=local_devices(frozen,refDevices,prefault,sid)
devices=struct([]);
for d=1:numel(refDevices)
    rd=f16com_json_item(refDevices,d); found=[];
    for j=1:numel(frozen.ibr_devices)
        candidate=f16com_json_item(frozen.ibr_devices,j);
        if strcmpi(candidate.id,rd.id),found=candidate;break;end
    end
    assert(~isempty(found),'Missing frozen device %s.',rd.id);
    row=prefault(prefault.scenario==sid & prefault.bus==found.bus,:);
    assert(height(row)==1,'Expected one %s prefault row at Bus %d.',sid,found.bus);
    found.Vprefault=row.Vm_pu(1)*exp(1i*deg2rad(row.Va_deg(1)));
    if isempty(devices),devices=found;else,devices(end+1,1)=found;end %#ok<AGROW>
end
end

function currents=local_reference_currents(refDevices)
currents=complex(zeros(numel(refDevices),1));
for d=1:numel(refDevices)
    rd=f16com_json_item(refDevices,d);
    currents(d)=rd.I_system_polar(1)*exp(1i*deg2rad(rd.I_system_polar(2)));
end
end

function check=local_compare(circuit,ref,devices,currents,VbaseLN,Ibase,magTol,angleTol,frozen,sid,Vprefault)
v8=f16com_read_v1(circuit,'bus8',VbaseLN);
check.V1_Bus8_magnitude_error_pu=abs(abs(v8)-ref.V1_Bus8_polar(1));
if strcmpi(ref.fault,'3PH') && ref.V1_Bus8_polar(1)<1e-8
    check.V1_Bus8_angle_error_deg=0; % angle is undefined at zero voltage
else
    check.V1_Bus8_angle_error_deg=f16com_angle_error(rad2deg(angle(v8)),ref.V1_Bus8_polar(2));
end
ifault=f16com_read_fault_currents(circuit,ref.fault,Ibase);
check.maxFaultCurrent=max(abs(ifault));
check.max_fault_current_error_pu=abs(check.maxFaultCurrent-ref.max_phase_current_pu);
[allV,nodeInfo]=f16com_read_all_v1(circuit,frozen,sid,Vprefault,VbaseLN);
nodeMagnitudeError=abs(abs(allV)-ref.node_V1_polar(:,1));
nodeAngleError=zeros(9,1);
for b=1:9
    if ref.node_V1_polar(b,1)>=1e-8
        nodeAngleError(b)=f16com_angle_error(rad2deg(angle(allV(b))),ref.node_V1_polar(b,2));
    end
end
check.all_node_voltage_magnitude_errors_pu=nodeMagnitudeError;
check.all_node_voltage_angle_errors_deg=nodeAngleError;
check.angle_excluded_nodes=find(ref.node_V1_polar(:,1)<1e-8).';
check.voltage_comparison_nodes=nodeInfo.stopping_nodes;
deviceErrors=struct([]);
maxMag=max([check.V1_Bus8_magnitude_error_pu,check.max_fault_current_error_pu,max(nodeMagnitudeError)]);
maxAng=max(check.V1_Bus8_angle_error_deg,max(nodeAngleError));
for d=1:numel(devices)
    rd=f16com_json_item(ref.devices,d);
    v=f16com_read_v1(circuit,sprintf('bus%d',devices(d).bus),VbaseLN);
    e.V1_magnitude_error_pu=abs(abs(v)-rd.V1_terminal_polar(1));
    e.V1_angle_error_deg=f16com_angle_error(rad2deg(angle(v)),rd.V1_terminal_polar(2));
    e.I_magnitude_error_pu=abs(abs(currents(d))-rd.I_system_polar(1));
    e.I_angle_error_deg=f16com_angle_error(rad2deg(angle(currents(d))),rd.I_system_polar(2));
    e.device=devices(d).id;
    if isempty(deviceErrors),deviceErrors=e;else,deviceErrors(end+1,1)=e;end %#ok<AGROW>
    maxMag=max([maxMag,e.V1_magnitude_error_pu,e.I_magnitude_error_pu]);
    maxAng=max([maxAng,e.V1_angle_error_deg,e.I_angle_error_deg]);
end
check.device_errors=deviceErrors; check.max_magnitude_error_pu=maxMag;
check.max_angle_error_deg=maxAng;
check.maxNormalizedError=max(maxMag/magTol,maxAng/angleTol);
check.accepted=(maxMag<magTol && maxAng<angleTol);
end

function word=local_word(value)
if value,word='PASS';else,word='FAIL';end
end
