function records = fetch_institutions_by_ids(ids, apiKey, timeoutSec)
%FETCH_INSTITUTIONS_BY_IDS  Looks up institutions by OpenAlex ID, 50 per request.
%
%   RECORDS = FETCH_INSTITUTIONS_BY_IDS(IDS, APIKEY, TIMEOUTSEC) returns records
%   as PARSE_INSTITUTION_RECORDS does. IDs unknown to OpenAlex are simply absent.
%   A failed request is an error: the caller decides whether to continue.

ids = unique(normalize_openalex_ids(ids), 'stable');
records = parse_institution_records([]);
options = weboptions('Timeout', timeoutSec, 'ContentType', 'json');
for first = 1:50:numel(ids)
    chunk = ids(first:min(first + 49, numel(ids)));
    url = "https://api.openalex.org/institutions?filter=openalex:" + strjoin(chunk, "|") + ...
        "&per-page=50&select=id,display_name,country_code,works_count,type,lineage,associated_institutions,display_name_alternatives";
    if strlength(string(apiKey)) > 0
        url = url + "&api_key=" + string(apiKey);
    end
    response = webread(char(url), options);
    records = [records; parse_institution_records(response.results)]; %#ok<AGROW>
end
end
