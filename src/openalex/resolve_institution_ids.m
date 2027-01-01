function [primaryId, allIds, candidates, ambiguousNames] = resolve_institution_ids(instName, currentId, aliases, timeoutSec, countryCode)
%RESOLVE_INSTITUTION_IDS  Resolves OpenAlex institution IDs from an institution name.
%
%   When currentId is given, it is used as is and no name lookup is made: an
%   explicit ID is never widened by a name or an alias.
%
%   Otherwise instName and every alias are searched in the OpenAlex institutions
%   API, and only institutions whose display name is one of them (see
%   NORMALIZE_INSTITUTION_NAME) are selected. Child organizations (hospitals,
%   institutes), other-name matches and similarly named universities are
%   reported in CANDIDATES but not selected.
%
%   A name that several institutions have selects none of them and is returned in
%   AMBIGUOUSNAMES, unless COUNTRYCODE (a single two-letter code) leaves one.
%
%   Usage:
%     [primaryId, allIds, candidates] = resolve_institution_ids("Nagoya City University", "", [], 30)
%
%   CANDIDATES is a table with columns id, display_name, country_code, selected,
%   relation (see INSTITUTION_RELATION).

% mask_api_key lives in src/util and the key is read through src/config; make sure both are
% callable when only src/openalex is on the path.
srcDir = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(srcDir, 'util'), fullfile(srcDir, 'config'));

candidates = table(strings(0,1), strings(0,1), strings(0,1), false(0,1), strings(0,1), ...
    'VariableNames', {'id', 'display_name', 'country_code', 'selected', 'relation'});
if nargin < 5
    countryCode = "";
end
ambiguousNames = strings(0, 1);
primaryId = "";
allIds = normalize_openalex_ids(currentId);
if ~isempty(allIds)
    primaryId = allIds(1);
    return;
end
if strlength(strtrim(string(instName))) == 0
    return;
end

names = [strtrim(string(instName)); strtrim(string(aliases(:)))];
names = names(names ~= "");

apiKey = load_openalex_api_key(fullfile(fileparts(srcDir), 'config', 'settings.json'), false);
keyParam = "";
if apiKey ~= ""
    keyParam = "&api_key=" + string(urlencode(char(apiKey)));
end

started = tic;
records = parse_institution_records([]);
for n = 1:numel(names)
    url = "https://api.openalex.org/institutions?search=" + ...
        string(urlencode(char(names(n)))) + ...
        "&per-page=25&select=id,display_name,country_code,type,lineage,associated_institutions,display_name_alternatives" + keyParam;
    log_info("resolving institution ids: name=%s", names(n));
    try
        resp = webread(char(url), weboptions('Timeout', timeoutSec));
    catch ex
        log_warn("institution id lookup failed: %s", mask_api_key(string(ex.message)));
        continue;
    end
    if isfield(resp, 'results')
        found = parse_institution_records(resp.results);
        for i = 1:numel(found)
            if ~any(arrayfun(@(r) r.id == found(i).id, records))
                records(end+1, 1) = found(i); %#ok<AGROW>
            end
        end
    end
end

relation = institution_relation(records, names);
for i = 1:numel(records)
    candidates(end+1, :) = {records(i).id, records(i).display_name, records(i).country_code, ...
        relation(i) == "exact", relation(i)}; %#ok<AGROW>
end

countryCode = upper(strtrim(string(countryCode)));
singleCountry = ~isempty(regexp(countryCode, '^[A-Z]{2}$', 'once'));
displayKeys = normalize_institution_name(candidates.display_name);
for n = 1:numel(names)
    same = find(candidates.relation == "exact" & displayKeys == normalize_institution_name(names(n)));
    if numel(same) < 2
        continue;
    end
    inCountry = same(singleCountry & upper(candidates.country_code(same)) == countryCode);
    if isscalar(inCountry)
        candidates.selected(setdiff(same, inCountry)) = false;
    else
        ambiguousNames(end+1, 1) = names(n); %#ok<AGROW>
    end
end
if ~isempty(ambiguousNames)
    candidates.selected(:) = false;
    log_warn("institution id resolve: several institutions are named ""%s""", strjoin(ambiguousNames, """, """));
    allIds = strings(0, 1);
    return;
end

allIds = candidates.id(candidates.selected);
if isempty(allIds)
    log_warn("institution id resolve: no institution is named ""%s""", strtrim(string(instName)));
    return;
end
primaryId = allIds(1);
for i = find(candidates.relation == "child" | candidates.relation == "alternative")'
    log_info("related institution not selected: %s %s (%s)", ...
        candidates.id(i), candidates.display_name(i), candidates.relation(i));
end
log_info("institution id resolve done: selected=%s (%d of %d candidates) elapsed=%s", ...
    strjoin(allIds, " | "), numel(allIds), height(candidates), format_duration(toc(started)));
end
