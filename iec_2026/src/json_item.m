function item = json_item(items,k)
%JSON_ITEM Return one item from a jsondecode array independent of shape.
if iscell(items), item=items{k}; else, item=items(k); end
end
