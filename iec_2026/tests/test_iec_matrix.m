function audit = test_iec_matrix(rootDir,report)
%TEST_IEC_MATRIX Check placement, decomposition, and the independent Python results.
ref=readtable(fullfile(rootDir,'validation','iec60909_reference.csv'), ...
    'TextType','string','VariableNamingRule','preserve');
assert(height(ref)==16 && report.caseCount==16,'IEC:ReferenceRows','Expected 16 cases.');
fields={'cmax','I_PFO_pu','I_PF_pu','I_total_pu','I_total_kA_at_230kV', ...
    'I_L2_pu','I_L3_pu','I_earth_pu','Z1ii_mag_pu','Z2ii_mag_pu','Z0ii_mag_pu', ...
    'transfer_IBR2_pu_voltage','transfer_IBR3_pu_voltage','parametric_model_pu', ...
    'IEC_minus_parametric_pu','IEC_minus_parametric_percent'};
expected=[NaN NaN; NaN 9; 7 NaN; 7 9];
expectedEquations=["(51)","(52)","(57)","(54)-(56)"];
maxError=0;
for k=1:16
    q=report.rows(k);
    mask=strcmp(ref.scenario,q.scenario)&strcmp(ref.fault,q.fault);
    assert(nnz(mask)==1,'IEC:ReferenceKey');
    scenarioIndex=find(strcmp(report.scenarios,q.scenario));
    faultIndex=find(strcmp(report.faults,q.fault));
    assert(q.equation=="IEC 60909-0:2026 "+expectedEquations(faultIndex) && ...
        q.equation==ref.equation(mask),'IEC:FormulaReference');
    buses=[q.source_bus_IBR2,q.source_bus_IBR3];
    assert(isequaln(buses,expected(scenarioIndex,:)) && ...
        isequaln(buses,[ref.source_bus_IBR2(mask),ref.source_bus_IBR3(mask)]), ...
        'IEC:SourceBus','Incorrect high-voltage source bus for %s/%s.',q.scenario,q.fault);
    for j=1:numel(fields)
        name=fields{j};
        actual=q.(name); reference=ref.(name)(mask);
        if q.fault~="LLG" && any(strcmp(name,{'I_L2_pu','I_L3_pu','I_earth_pu'}))
            assert(isnan(actual)&&isnan(reference),'IEC:UnexpectedGroundFaultOutput');
        else
            assert(isfinite(actual)&&isfinite(reference),'IEC:NonfiniteResult');
            err=abs(actual-reference);
            assert(err<1e-9,'IEC:ReferenceMismatch','%s/%s %s differs by %.3e.',q.scenario,q.fault,name,err);
            maxError=max(maxError,err);
        end
    end
    if q.fault=="LLG"
        assert(abs(q.I_total_pu-max(q.I_L2_pu,q.I_L3_pu))<1e-12,'IEC:MaxPhaseCurrent');
    end
    if q.scenario=="P0"
        assert(q.I_PF_pu==0,'IEC:UnexpectedConverterContribution');
    end
end
scenarioNames=[report.rows.scenario]; faultNames=[report.rows.fault];
p03=report.rows(scenarioNames=="P0" & faultNames=="3PH");
p0ll=report.rows(scenarioNames=="P0" & faultNames=="LL");
assert(abs(p0ll.I_total_pu-sqrt(3)*p03.I_total_pu/2)<1e-10,'IEC:Formula53');
audit=struct('passed',true,'maxReferenceError',maxError, ...
    'cases_checked',16,'source_mapping_checked',true,'llg_phase_and_earth_currents_checked',true);
end
