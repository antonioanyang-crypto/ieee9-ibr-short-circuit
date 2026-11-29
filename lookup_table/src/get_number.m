function value = get_number(item, fieldName, defaultValue)
%GET_NUMBER Read an optional numeric JSON field.
if isfield(item, fieldName) && ~isempty(item.(fieldName))
    value = item.(fieldName);
else
    value = defaultValue;
end
end

