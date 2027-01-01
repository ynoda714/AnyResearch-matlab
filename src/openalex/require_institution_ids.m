function [primaryId, allIds] = require_institution_ids(instName, currentId, aliases, timeoutSec, countryCode)
%REQUIRE_INSTITUTION_IDS  RESOLVE_INSTITUTION_IDS, but stop when a name matches nothing.
%
%   A search restricted to an institution must not silently widen to other
%   institutions, so an unresolved name, or one that several institutions share,
%   is an error that lists the candidates.

if nargin < 5
    countryCode = "";
end
[primaryId, allIds, candidates, ambiguousNames] = resolve_institution_ids( ...
    instName, currentId, aliases, timeoutSec, countryCode);
if ~isempty(allIds) || strlength(strtrim(string(instName))) == 0
    return;
end

% The likeliest intended rows first: a renamed institution, then child organizations.
[~, rank] = ismember(candidates.relation, ["exact", "alternative", "child", "other"]);
[~, order] = sort(rank);
candidates = candidates(order, :);
lines = strings(height(candidates), 1);
for i = 1:height(candidates)
    lines(i) = sprintf('  %s  %s (%s)', candidates.id(i), candidates.display_name(i), candidates.country_code(i));
    if candidates.relation(i) == "alternative"
        lines(i) = lines(i) + " [matches another name of this institution]";
    elseif candidates.relation(i) == "child"
        lines(i) = lines(i) + " [child organization]";
    end
end
if isempty(lines)
    lines = "  (no candidates returned; check the spelling and the network connection)";
end
if isempty(ambiguousNames)
    reason = sprintf('No institution is named "%s". Use the full OpenAlex name or an institution ID.', ...
        strtrim(string(instName)));
else
    reason = sprintf('Several institutions are named "%s". Use an institution ID.', ...
        strjoin(ambiguousNames, '", "'));
end
error('run_pipeline:InstitutionNotResolved', '%s', ...
    sprintf('%s Candidates:\n%s', reason, strjoin(lines, newline)));
end
