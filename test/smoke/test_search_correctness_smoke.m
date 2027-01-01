function test_search_correctness_smoke()
%TEST_SEARCH_CORRECTNESS_SMOKE  Search conditions must mean what they say (offline).
%
%   webread is shadowed by a stub that returns fixed OpenAlex / arXiv responses and
%   records every requested URL, so no network access and no API credits are used.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(thisDir));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

workDir = string(tempname);
stubDir = fullfile(workDir, 'stub');
mkdir(stubDir);
local_write_stub(stubDir);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, workDir)); %#ok<NASGU>
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

institutions = { ...
    local_inst("I1", "Nagoya University", "JP"), ...
    local_inst("I2", "Nagoya University Hospital", "JP"), ...
    local_inst("I3", "Nagoya University of Foreign Studies", "JP"), ...
    local_inst("I4", "Nagoya City University", "JP"), ...
    local_inst("I5", "Nagoya", "JP")};
works = { ...
    local_work("W1", "Exact institution", "I1", "Nagoya University"), ...
    local_work("W2", "ID that only starts with the target", "I12", "Another University"), ...
    local_work("W3", "Hospital", "I2", "Nagoya University Hospital")};
local_set_fixture(institutions, works);

fprintf('\n=== test_search_correctness_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'D1/S1 name resolves to the exact name only', @() t_resolve_exact(); ...
    'D1 aliases are searched and included',       @() t_resolve_alias(); ...
    'S2 an explicit ID is not widened by a name', @() t_id_wins(workDir); ...
    'D1 unresolved name stops with candidates',   @() t_unresolved(workDir); ...
    'S6 IDs are compared whole',                  @() t_id_whole(workDir); ...
    'S11 names are compared whole',               @() t_name_whole(workDir); ...
    'S5 seed mode applies the first-author filter', @() t_seed_filter(workDir); ...
    'S3/S12 arXiv is not merged into filtered results', @() t_arxiv_gate(workDir); ...
    'S4/S13 arXiv query keeps the query logic',   @() t_arxiv_query(); ...
    'S9 reserved characters are URL-encoded',     @() t_url_encoding(); ...
    'S7 count preview reflects the institution name', @() t_preview_name(); ...
    'S10 only exact candidates are pre-included', @() t_candidates(workDir); ...
    'D3 the script front end leaves arXiv off',   @() t_script_default(projectRoot)};

for i = 1:size(cases, 1)
    local_clear_log();
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_search_correctness_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_search_correctness_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_resolve_exact()
[~, ids] = resolve_institution_ids("nagoya university", "", strings(0, 1), 5);
assert(isequal(ids(:), "I1"), 'expected I1 only, got %s', strjoin(ids, ','));
end

function t_resolve_alias()
[~, ids] = resolve_institution_ids("Nagoya University", "", "Nagoya University Hospital", 5);
assert(isequal(sort(ids(:)), ["I1"; "I2"]), 'expected I1,I2, got %s', strjoin(ids, ','));
assert(nnz(contains(local_log(), "/institutions?")) == 2, 'the alias must be searched too');
end

function t_id_wins(workDir)
r = local_run(workDir, firstAuthorInstitution="Nagoya University", firstAuthorInstitutionId="I2");
assert(isequal(local_ids(r), "W3"), 'only the hospital work matches I2');
assert(~any(contains(local_log(), "/institutions?")), 'no name lookup when an ID is given');
assert(~any(contains(local_log(), "I1|") | contains(local_log(), "|I1")), 'the filter was widened');
end

function t_unresolved(workDir)
try
    local_run(workDir, firstAuthorInstitution="Nagoya Univ");
    error('test:NoError', 'an unresolved name must not run');
catch ex
    assert(strcmp(ex.identifier, 'run_pipeline:InstitutionNotResolved'), 'got %s: %s', ex.identifier, ex.message);
    assert(contains(ex.message, "I1") && contains(ex.message, "Nagoya University"), 'candidates must be listed');
end
assert(~any(contains(local_log(), "/works")), 'nothing may be fetched');
end

function t_id_whole(workDir)
r = local_run(workDir, firstAuthorInstitutionId="I1");
assert(isequal(local_ids(r), "W1"), 'got %s', strjoin(local_ids(r), ','));
assert(r.candidates_checked == 3, 'the number of checked candidates must be reported');
end

function t_name_whole(workDir)
r = local_run(workDir, firstAuthorInstitution="Nagoya University", resolveInstitutionIds=false);
assert(isequal(local_ids(r), "W1"), 'got %s', strjoin(local_ids(r), ','));
end

function t_seed_filter(workDir)
r = local_run(workDir, seedId="W100", firstAuthorInstitutionId="I1");
assert(isequal(local_ids(r), "W1"), 'got %s', strjoin(local_ids(r), ','));
end

function t_arxiv_gate(workDir)
blocked = { ...
    {'firstAuthorInstitutionId', "I1"}, ...
    {'filterCountryCode', "JP"}, ...
    {'filterType', "article"}, ...
    {'citedByMin', 5}, ...
    {'citedByMax', 5}, ...
    {'seedId', "W100"}};
for i = 1:numel(blocked)
    local_clear_log();
    local_run(workDir, blocked{i}{:}, useArxiv=true);
    assert(~any(contains(local_log(), "arxiv.org")), 'arXiv was queried with %s set', blocked{i}{1});
end
local_clear_log();
r = local_run(workDir, useArxiv=true);
assert(any(contains(local_log(), "arxiv.org")) && height(r.T) == 4, 'without such conditions arXiv is merged');
end

function t_arxiv_query()
q = build_arxiv_query("MATLAB (Simulink|Octave)", "all", "", "");
assert(q == "all:MATLAB+AND+%28all:Simulink+OR+all:Octave%29", 'got %s', q);
q = build_arxiv_query("a|b", "all", "2025-01-01", "2025-01-31");
assert(q == "%28all:a+OR+all:b%29+AND+submittedDate:[202501010000+TO+202501312359]", 'got %s', q);
q = build_arxiv_query("""model predictive"" AND R&D", "all", "", "");
assert(q == "all:%22model+predictive%22+AND+all:R%26D", 'got %s', q);
q = build_arxiv_query("drone", "title_and_abstract", "", "");
assert(q == "%28ti:drone+OR+abs:drone%29", 'got %s', q);
end

function t_url_encoding()
fetch_openalex_works(searchQuery="R&D C# C++ 5%", searchField="title_and_abstract", ...
    filter="language:en", apiKey="k");
url = local_log();
assert(contains(url(end), "title_and_abstract.search:R%26D%20C%23%20C%2B%2B%205%25&"), 'got %s', url(end));
end

function t_preview_name()
preview = preview_search_count("x", "", "", firstAuthorInstitution="Nagoya University");
assert(contains(preview.filter, "authorships.institutions.id:I1,") ...
    || endsWith(preview.filter, "authorships.institutions.id:I1"), 'got %s', preview.filter);
end

function t_candidates(workDir)
[~, T] = prepare_institutions_csv("Nagoya University", outputPath=fullfile(workDir, "cand.csv"));
assert(isequal(T.openalex_institution_id(T.include == 1), "I1"), 'only the exact name is pre-included');
[~, T] = prepare_institutions_csv("Nagoya Univ", outputPath=fullfile(workDir, "cand2.csv"));
assert(~any(T.include == 1), 'no exact name: nothing may be pre-included');
end

function t_script_default(projectRoot)
text = fileread(fullfile(projectRoot, 'main_run_pipeline.m'));
assert(~isempty(regexp(text, '(?m)^useArxiv\s*=\s*false;', 'once')), 'useArxiv must default to false');
end

% ── Helpers ──────────────────────────────────────────────────────────────

function r = local_run(workDir, varargin)
r = run_pipeline("matlab", "", "", varargin{:}, showCountPreview=false, ...
    saveRawResponses=false, runRootDir=fullfile(workDir, 'runs'));
pause(1.05);   % run folders are named by the second
end

function ids = local_ids(r)
ids = strings(0, 1);
if height(r.T) > 0
    ids = upper(erase(string(r.T.openalex_id), "https://openalex.org/"));
end
ids = ids(:);
end

function s = local_inst(id, name, country)
s = struct('id', "https://openalex.org/" + id, 'display_name', name, 'country_code', country, 'works_count', 10);
end

function s = local_work(id, title, instId, instName)
inst = struct('id', "https://openalex.org/" + instId, 'display_name', instName);
authorship = struct('author_position', "first", 'author', struct('display_name', "A. Author"), ...
    'institutions', {{inst}});
s = struct('id', "https://openalex.org/" + id, 'display_name', title, 'publication_year', 2025, ...
    'publication_date', "2025-01-15", 'cited_by_count', 1, 'authorships', {{authorship}});
end

function local_set_fixture(institutions, works)
setappdata(0, 'ar_stub_institutions', institutions);
setappdata(0, 'ar_stub_works', works);
local_clear_log();
end

function local_clear_log()
setappdata(0, 'ar_stub_log', strings(0, 1));
end

function log = local_log()
log = getappdata(0, 'ar_stub_log');
end

function local_cleanup(previousPath, previousKey, warningState, workDir)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
for name = ["ar_stub_institutions", "ar_stub_works", "ar_stub_log"]
    if isappdata(0, char(name)), rmappdata(0, char(name)); end
end
if isfolder(workDir), rmdir(char(workDir), 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_search_correctness_smoke."
    "url = string(url);"
    "setappdata(0, 'ar_stub_log', [getappdata(0, 'ar_stub_log'); url]);"
    "if contains(url, ""arxiv.org"")"
    "    out = ['<feed><opensearch:totalResults>1</opensearch:totalResults><entry>' ..."
    "        '<id>http://arxiv.org/abs/2501.00001v1</id><title>Preprint</title><summary>Text</summary>' ..."
    "        '<published>2025-01-10T00:00:00Z</published><author><name>B. Author</name></author></entry></feed>'];"
    "    return;"
    "end"
    "works = getappdata(0, 'ar_stub_works');"
    "if contains(url, ""/institutions?"")"
    "    payload = struct('results', {getappdata(0, 'ar_stub_institutions')});"
    "elseif contains(url, ""/works?"")"
    "    payload = struct('meta', struct('count', numel(works), 'next_cursor', []), 'results', {works});"
    "else"
    "    payload = struct('id', ""https://openalex.org/W100"", 'referenced_works', {{""https://openalex.org/W1""}});"
    "end"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
