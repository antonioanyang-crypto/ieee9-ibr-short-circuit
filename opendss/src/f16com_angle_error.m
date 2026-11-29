function value = f16com_angle_error(a,b)
value = abs(mod(a-b+180,360)-180);
end

