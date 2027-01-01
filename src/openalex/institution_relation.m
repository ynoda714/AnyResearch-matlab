function [relation, parentNames] = institution_relation(records, names)
%INSTITUTION_RELATION  How each institution record relates to the wanted names.
%
%   RELATION(i) is one of
%     "exact"       the display name is one of NAMES (see NORMALIZE_INSTITUTION_NAME)
%     "child"       an "exact" record is one of its parents (e.g. a university
%                   hospital; see PARSE_INSTITUTION_RECORDS)
%     "alternative" only another name of it (old name, abbreviation) is in NAMES
%     "other"       none of these
%   Only "exact" may be selected without the reviewer. PARENTNAMES(i) holds the
%   display names of the matched parents of a "child" record.

targets = normalize_institution_name(names);
targets = targets(targets ~= "");
n = numel(records);
relation = repmat("other", n, 1);
parentNames = repmat("", n, 1);
for i = 1:n
    if any(normalize_institution_name(records(i).display_name) == targets)
        relation(i) = "exact";
    end
end

exact = records(relation == "exact");
exactIds = strings(numel(exact), 1);
for i = 1:numel(exact)
    exactIds(i) = exact(i).id;
end

for i = 1:n
    if relation(i) == "exact"
        continue;
    end
    isParent = ismember(exactIds, records(i).parent_ids);
    if any(isParent)
        relation(i) = "child";
        parentNames(i) = strjoin(string({exact(isParent).display_name}), ", ");
    elseif any(ismember(normalize_institution_name(records(i).alternatives), targets))
        relation(i) = "alternative";
    end
end
end
