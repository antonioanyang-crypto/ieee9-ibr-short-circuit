function item = f16com_json_item(container,index)
%F16COM_JSON_ITEM Robust access for MATLAB JSON struct or cell arrays.
if iscell(container)
    item = container{index};
else
    item = container(index);
end
end

