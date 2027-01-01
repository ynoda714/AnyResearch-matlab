function A = build_first_author_affiliations(outputWorks, rawWorks, targetIds, targetNames)
%BUILD_FIRST_AUTHOR_AFFILIATIONS Count affiliations among output works.
A = table(strings(0,1), zeros(0,1), false(0,1), ...
    'VariableNames', {'institution', 'paper_count', 'matched'});
if isempty(outputWorks) || isempty(rawWorks)
    return;
end
targetIds = lower(normalize_openalex_ids(targetIds));
targetNames = normalize_institution_name(targetNames(:));
for i = 1:height(outputWorks)
    idx = find(string(rawWorks.openalex_id) == string(outputWorks.openalex_id(i)), 1);
    if isempty(idx), continue; end
    pairs = jsondecode(char(string(rawWorks.first_author_affiliations(idx))));
    names = strings(0,1);
    matches = false(0,1);
    for j = 1:numel(pairs)
        name = string(pairs(j).name);
        id = string(pairs(j).id);
        if isempty(name) || ismissing(name) || strlength(name) == 0, continue; end
        if ~isempty(targetIds)
            id = regexprep(lower(strtrim(id)), '^https?://openalex\.org/', '');
            matched = any(id == targetIds);
        else
            matched = any(normalize_institution_name(name) == targetNames);
        end
        if any(names == name & matches == matched), continue; end
        names(end+1,1) = name; %#ok<AGROW>
        matches(end+1,1) = matched; %#ok<AGROW>
    end
    for j = 1:numel(names)
        row = find(A.institution == names(j) & A.matched == matches(j), 1);
        if isempty(row)
            A = [A; {names(j), 1, matches(j)}]; %#ok<AGROW>
        else
            A.paper_count(row) = A.paper_count(row) + 1;
        end
    end
end
A = sortrows(A, {'matched', 'paper_count', 'institution'}, {'descend', 'descend', 'ascend'});
end
