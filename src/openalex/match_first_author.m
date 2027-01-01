function tf = match_first_author(idText, nameText, targetIds, targetNames)
%MATCH_FIRST_AUTHOR  Does each work's first author belong to a target institution?
%
%   TF = MATCH_FIRST_AUTHOR(IDTEXT, NAMETEXT, TARGETIDS, TARGETNAMES)
%
%   IDTEXT / NAMETEXT hold one string per work, listing the first author's
%   institutions separated by "|". IDs (ignoring case) and names (see
%   NORMALIZE_INSTITUTION_NAME) are compared whole, never as substrings. Names are
%   used only when TARGETIDS is empty.
%   With no target at all, every work matches.

idText = string(idText);
nameText = string(nameText);
targets = lower(normalize_openalex_ids(targetIds));
source = idText;
useNames = false;
if isempty(targets)
    targets = normalize_institution_name(targetNames(:));
    targets = targets(targets ~= "");
    source = nameText;
    useNames = true;
end
if isempty(targets)
    tf = true(size(source));
    return;
end

tf = false(size(source));
for i = 1:numel(source)
    if ismissing(source(i))
        continue;
    end
    parts = split(source(i), "|");
    if useNames
        parts = normalize_institution_name(parts);
    else
        parts = regexprep(lower(strtrim(parts)), '^https?://openalex\.org/', '');
    end
    tf(i) = any(ismember(parts, targets));
end
end
