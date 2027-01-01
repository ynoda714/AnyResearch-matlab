function records = parse_institution_records(results)
%PARSE_INSTITUTION_RECORDS  OpenAlex institution results in one fixed shape.
%
%   RECORDS = PARSE_INSTITUTION_RECORDS(RESP.RESULTS) returns a column struct
%   array with id, display_name, country_code, works_count, parent_ids (string
%   column) and alternatives (string column of other names). PARENT_IDS holds
%   the other institutions in the lineage and, for a healthcare organization,
%   those it is "related" to: OpenAlex does not put a university hospital in
%   the lineage of its university. jsondecode gives a struct array or a cell array
%   depending on the response; both are accepted.

records = struct('id', {}, 'display_name', {}, 'country_code', {}, 'works_count', {}, ...
    'parent_ids', {}, 'alternatives', {});
records = reshape(records, 0, 1);
if isempty(results)
    return;
end
if ~iscell(results)
    results = num2cell(results);
end

for i = 1:numel(results)
    item = results{i};
    id = normalize_openalex_ids(local_text(item, 'id'));
    if isempty(id)
        continue;
    end
    worksCount = 0;
    if isfield(item, 'works_count') && ~isempty(item.works_count)
        worksCount = double(item.works_count);
    end
    records(end+1, 1) = struct( ...
        'id', id(1), ...
        'display_name', local_text(item, 'display_name'), ...
        'country_code', local_text(item, 'country_code'), ...
        'works_count', worksCount, ...
        'parent_ids', setdiff(local_parent_ids(item), id(1), 'stable'), ...
        'alternatives', local_list(item, 'display_name_alternatives')); %#ok<AGROW>
end
end

function value = local_text(item, field)
value = "";
if isfield(item, field) && ~isempty(item.(field))
    value = strtrim(string(item.(field)));
end
end

function ids = local_parent_ids(item)
ids = local_list(item, 'lineage');
if local_text(item, 'type') == "healthcare" && isfield(item, 'associated_institutions') ...
        && ~isempty(item.associated_institutions)
    associated = item.associated_institutions;
    if ~iscell(associated)
        associated = num2cell(associated);
    end
    for i = 1:numel(associated)
        if any(local_text(associated{i}, 'relationship') == ["parent", "related"])
            ids(end+1, 1) = local_text(associated{i}, 'id'); %#ok<AGROW>
        end
    end
end
ids = normalize_openalex_ids(ids);
end

function values = local_list(item, field)
values = strings(0, 1);
if isfield(item, field) && ~isempty(item.(field))
    values = string(item.(field));
    values = values(:);
end
end
