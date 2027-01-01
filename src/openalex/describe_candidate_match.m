function [label, matches] = describe_candidate_match(accounts, ids, displayNames, notes, status)
%DESCRIBE_CANDIDATE_MATCH  Whether each candidate row is the named institution, and if not why.
%
%   [label, matches] = describe_candidate_match(accounts, ids, displayNames, notes, status)
%   takes the columns of a candidate CSV written by prepare_institutions_csv and
%   returns one label per row:
%     "name matches"              the only ID of the account with that name
%     "same name as another ID"   several IDs of the account have that name
%     "ID is another institution" the ID check found another institution
%     "child organization"        e.g. a university hospital
%     "other name"                another name of the institution matched
%     "name differs"              none of the above
%     "no candidate"              nothing was found
%     "lookup failed"             the search request failed
%   MATCHES is true for "name matches". Spelling variants of a name are allowed
%   (see NORMALIZE_INSTITUTION_NAME).

accounts = local_column(accounts);
ids = local_column(ids);
displayNames = local_column(displayNames);
notes = local_column(notes);
status = local_column(status);

account = normalize_institution_name(accounts);
displayName = normalize_institution_name(displayNames);
% A mismatch note wins over the listed name: the name can be right and the ID wrong.
wrongId = contains(notes, "name mismatch:");
sameName = ids ~= "" & account ~= "" & displayName == account & ~wrongId;

label = repmat("name differs", numel(ids), 1);
label(contains(notes, "matches another name")) = "other name";
label(contains(notes, "child organization of")) = "child organization";
label(sameName) = "name matches";
for row = find(sameName)'
    if numel(unique(ids(sameName & account == account(row)))) > 1
        label(row) = "same name as another ID";
    end
end
label(wrongId) = "ID is another institution";
label(ids == "") = "no candidate";
label(ids == "" & status == "api_error") = "lookup failed";
matches = label == "name matches";
end

function out = local_column(values)
out = strtrim(string(values(:)));
out(ismissing(out)) = "";
end
