function item = json_item(arrayValue, index)
%JSON_ITEM Return one object from a jsondecode struct array or cell array.
if iscell(arrayValue)
    item = arrayValue{index};
else
    item = arrayValue(index);
end
end

