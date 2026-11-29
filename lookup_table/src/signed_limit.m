function y = signed_limit(x, limit)
%SIGNED_LIMIT Preserve sign while limiting absolute magnitude.
arguments
    x (1, 1) double {mustBeReal, mustBeFinite}
    limit (1, 1) double {mustBeReal, mustBeFinite, mustBeNonnegative}
end

if x == 0 || limit == 0
    y = 0;
else
    y = sign(x) * min(abs(x), limit);
end
end
