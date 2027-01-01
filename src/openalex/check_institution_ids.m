function report = check_institution_ids(accounts, ids, apiKey, timeoutSec)
%CHECK_INSTITUTION_IDS  Does each listed ID belong to the institution it is listed under?
%
%   REPORT = CHECK_INSTITUTION_IDS(ACCOUNTS, IDS, APIKEY, TIMEOUTSEC) takes one
%   account name and one institution ID per row and returns a table with columns
%   account, id, display_name, country_code, status:
%     "match"    the account is the institution's name or one of its other names,
%                or those of one of its parents (see PARSE_INSTITUTION_RECORDS)
%     "mismatch" the ID belongs to something else
%     "unknown"  OpenAlex returned nothing for the ID
%   A failed request is an error.

accounts = strtrim(string(accounts(:)));
ids = strtrim(string(ids(:)));
n = numel(ids);
report = table(accounts, ids, repmat("", n, 1), repmat("", n, 1), repmat("unknown", n, 1), ...
    'VariableNames', {'account', 'id', 'display_name', 'country_code', 'status'});

records = fetch_institutions_by_ids(ids, apiKey, timeoutSec);
found = local_ids(records);
rows = zeros(n, 1);
parentIds = strings(0, 1);
for i = 1:n
    id = normalize_openalex_ids(ids(i));
    if isempty(id)
        continue;
    end
    k = find(found == id(1), 1);
    if isempty(k)
        continue;
    end
    rows(i) = k;
    report.display_name(i) = records(k).display_name;
    report.country_code(i) = records(k).country_code;
    if local_is_named(records(k), accounts(i))
        report.status(i) = "match";
    else
        report.status(i) = "mismatch";
        parentIds = [parentIds; records(k).parent_ids]; %#ok<AGROW>
    end
end

% A hospital or institute listed under its university is correct.
parentIds = setdiff(parentIds, found);
if ~isempty(parentIds)
    records = [records; fetch_institutions_by_ids(parentIds, apiKey, timeoutSec)];
    found = local_ids(records);
end
for i = find(report.status == "mismatch")'
    % reshape: an empty list must give zero iterations, whatever its shape.
    for parentId = reshape(records(rows(i)).parent_ids, 1, [])
        k = find(found == parentId, 1);
        if ~isempty(k) && local_is_named(records(k), accounts(i))
            report.status(i) = "match";
            break;
        end
    end
end
end

function ids = local_ids(records)
ids = strings(numel(records), 1);
for i = 1:numel(records)
    ids(i) = records(i).id;
end
end

function tf = local_is_named(record, account)
target = normalize_institution_name(account);
tf = target ~= "" && any(normalize_institution_name([record.display_name; record.alternatives]) == target);
end
