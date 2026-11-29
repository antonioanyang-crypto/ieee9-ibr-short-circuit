function y = f16com_signed_limit(value,limit)
if value == 0 || limit == 0
    y = 0;
else
    y = sign(value)*min(abs(value),limit);
end
end

