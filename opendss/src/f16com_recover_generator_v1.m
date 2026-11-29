function lowVoltage=f16com_recover_generator_v1(highVoltage,preLow,preHigh,xdp,zt)
% Recover an eliminated SG terminal from its retained HV Thevenin model.
% All quantities use consistent system per-unit and angular references.
zg=1i*xdp;
assert(abs(zt)>0 && abs(zg+zt)>0);
preCurrent=(preLow-preHigh)/zt;
internalVoltage=preLow+zg*preCurrent;
current=(internalVoltage-highVoltage)/(zg+zt);
lowVoltage=highVoltage+zt*current;
end
