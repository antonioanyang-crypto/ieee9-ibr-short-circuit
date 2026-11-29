#!/usr/bin/env python3
"""Independent NumPy reference for the 16-case MATLAB acceptance matrix."""
from __future__ import annotations
import csv, json
from pathlib import Path
import numpy as np

ROOT=Path(__file__).resolve().parents[1]; DATA=ROOT/'data'
P=json.loads((DATA/'IEEE9_IBR_frozen_parameters_v6.2.json').read_text(encoding='utf-8'))
M=json.loads((DATA/'step5_model_parameters.json').read_text(encoding='utf-8'))['base_model']
with (DATA/'line_sequence_parameters_v6.1.csv').open(encoding='utf-8-sig') as f: L=list(csv.DictReader(f))
with (DATA/'prefault_scenarios_v6.1.csv').open(encoding='utf-8-sig') as f: PF=list(csv.DictReader(f))
SBASE=P['base']['Sbase_MVA']; NB=9; A=np.exp(2j*np.pi/3); T=np.array([[1,1,1],[1,A*A,A],[1,A,A*A]],complex)

def add(Y,f,t,r,x,b):
    f-=1;t-=1;y=1/complex(r,x);sh=1j*b/2
    Y[f,f]+=y+sh;Y[t,t]+=y+sh;Y[f,t]-=y;Y[t,f]-=y

def prefault(sid):
    rows=sorted((r for r in PF if r['scenario']==sid),key=lambda r:int(r['bus']))
    return np.array([float(r['Vm_pu'])*np.exp(1j*np.deg2rad(float(r['Va_deg']))) for r in rows])

def networks(sid,V):
    Y1=np.zeros((NB,NB),complex);Y2=Y1.copy();Y0=Y1.copy()
    for tr in P['transformers']:
        add(Y1,tr['lv_bus'],tr['hv_bus'],tr['r1_pu'],tr['x1_pu'],0)
        add(Y2,tr['lv_bus'],tr['hv_bus'],tr['r2_pu'],tr['x2_pu'],0)
        h=tr['hv_bus']-1;Y0[h,h]+=1/complex(tr['r0_pu'],tr['x0_pu'])
    for r in L:
        f=int(r['from_bus']);t=int(r['to_bus'])
        add(Y1,f,t,float(r['r1_pu']),float(r['x1_pu']),float(r['b1_total_pu']))
        add(Y2,f,t,float(r['r2_pu']),float(r['x2_pu']),float(r['b2_total_pu']))
        add(Y0,f,t,float(r['r0_pu']),float(r['x0_pu']),float(r['b0_total_pu']))
    S=np.zeros(NB,complex)
    for b in P['buses']: S[b['bus']-1]=complex(b.get('Pd_MW',0),b.get('Qd_Mvar',0))/SBASE
    Yload=np.conj(S)/np.abs(V)**2;Y1+=np.diag(Yload);Y2+=np.diag(Yload)
    active=next(s for s in P['scenarios'] if s['id']==sid)['synchronous_generators']
    for g in P['generators']:
        if g['id'] in active:
            i=g['bus']-1;Y1[i,i]+=1/(1j*g['xdp_pu']);Y2[i,i]+=1/(1j*g['x2_assumed_pu'])
    active0=np.where(np.max(np.abs(Y0),axis=1)>1e-14)[0]
    Z0=np.zeros_like(Y0);Z0[np.ix_(active0,active0)]=np.linalg.inv(Y0[np.ix_(active0,active0)])
    return np.linalg.inv(Y1),np.linalg.inv(Y2),Z0

def current(V,d,Vpf):
    vm=abs(V);imax=M['Imax_device_pu'];p=d['P0_MW']/d['Srated_MVA'];q=d['Q0_Mvar']/d['Srated_MVA']
    idref=p/max(vm,M['Vfloor_pu']);iqref=q/abs(Vpf)+M['Kq']*max(0,M['Vsupport_pu']-vm)
    limit=lambda x,m: min(max(x,-m),m)
    if vm<M['Vpriority_pu']:
        iq=limit(iqref,imax);idd=limit(idref,np.sqrt(max(0,imax**2-iq**2)))
    else:
        idd=limit(idref,imax);iq=limit(iqref,np.sqrt(max(0,imax**2-idd**2)))
    idev=complex(idd,-iq)*np.exp(1j*np.angle(V))
    return d['Srated_MVA']/SBASE*idev

def response(V,Zs,buses,Ipref,I,fault):
    Z1,Z2,Z0=Zs;inj=np.zeros(NB,complex)
    for k,b in enumerate(buses):inj[b]+=I[k]-Ipref[k]
    f=7;eth=V[f]+Z1[f]@inj;z1=Z1[f,f];z2=Z2[f,f];z0=Z0[f,f]
    if fault=='3PH': i1=eth/z1;i2=i0=0j
    elif fault=='LL': i1=eth/(z1+z2);i2=-i1;i0=0j
    elif fault=='SLG': i1=eth/(z1+z2+z0);i2=i0=i1
    else:
        den=z2+z0;i1=eth/(z1+z2*z0/den);i2=-i1*z0/den;i0=-i1*z2/den
    return V+Z1@inj-Z1[:,f]*i1,-Z2[:,f]*i2,-Z0[:,f]*i0,np.array([i0,i1,i2])

def solve(sid,fault):
    V=prefault(sid);Zs=networks(sid,V);sc=next(s for s in P['scenarios'] if s['id']==sid)
    devices=[next(d for d in P['ibr_devices'] if d['id']==x) for x in sc['ibrs']]
    buses=[d['bus']-1 for d in devices]
    Ipref=np.array([np.conj(complex(d['P0_MW'],d['Q0_Mvar'])/SBASE/V[b]) for d,b in zip(devices,buses)])
    # v1.1: pre-fault current initialization; first incremental injection is zero.
    I=Ipref.copy();Vold=V.copy();iterations=0
    converged=not devices
    for k in range(1,101):
        V1,V2,V0,Iseq=response(V,Zs,buses,Ipref,I,fault)
        cmd=np.array([current(V1[b],d,V[b]) for d,b in zip(devices,buses)])
        if not devices:break
        Inew=I+0.7*(cmd-I);vstep=np.max(np.abs(V1-Vold));istep=np.max(np.abs(Inew-I));I=Inew;Vold=V1;iterations=k
        if vstep<1e-10 and istep<1e-10:converged=True;break
    V1,V2,V0,Iseq=response(V,Zs,buses,Ipref,I,fault)
    Vabc=np.array([T@np.array([V0[b],V1[b],V2[b]]) for b in range(NB)])
    Iabc=T@Iseq;Vf=Vabc[7]
    if fault=='3PH': terms=Vf
    elif fault=='LL': terms=np.array([Iabc[0],Iabc[1]+Iabc[2],Vf[1]-Vf[2]])
    elif fault=='SLG': terms=np.array([Iabc[1],Iabc[2],Vf[0]])
    else: terms=np.array([Iabc[0],Vf[1]-Vf[2],Vf[1]])
    cmd=np.array([current(V1[b],d,V[b]) for d,b in zip(devices,buses)])
    map_res=float(np.max(np.abs(I-cmd))) if devices else 0.0
    boundary=float(np.max(np.abs(terms)))
    assert converged and iterations<=100 and map_res<1e-8 and boundary<1e-8
    assert all(abs(x)<=1.1*d['Srated_MVA']/SBASE+1e-8 for x,d in zip(I,devices))
    return dict(scenario=sid,fault=fault,I1_fault_mag_pu=abs(Iseq[1]),
        I_fault_phase_max_pu=np.max(np.abs(Iabc)),min_phase_voltage_pu=np.min(np.abs(Vabc)),
        I_IBR2_system_mag_pu=abs(I[devices.index(next(d for d in devices if d['id']=='IBR2'))]) if any(d['id']=='IBR2' for d in devices) else np.nan,
        I_IBR3_system_mag_pu=abs(I[devices.index(next(d for d in devices if d['id']=='IBR3'))]) if any(d['id']=='IBR3' for d in devices) else np.nan,
        iterations=iterations,current_map_residual_pu=map_res,boundary_residual_pu=boundary)

rows=[solve(s,f) for s in ('P0','P26','P50','P76') for f in ('3PH','LL','SLG','LLG')]
with (ROOT/'validation'/'full_scenario_reference.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.DictWriter(f,fieldnames=rows[0].keys());w.writeheader();w.writerows(rows)
print('INDEPENDENT FULL-SCENARIO REFERENCE: PASS')
for r in rows:print(r)
