function test_run_meta_conditions_smoke()
%TEST_RUN_META_CONDITIONS_SMOKE  run_meta.json records conditions, resolved values and results (offline).
%
%   ADR-006 D1, D3, D7. webread is shadowed by a stub, so no network access and no
%   API credits are used.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = string(fileparts(fileparts(thisDir)));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

workDir = string(tempname);
stubDir = fullfile(workDir, 'stub');
mkdir(stubDir);
local_write_stub(stubDir);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
previousMailto = getenv('ANYRESEARCH_OPENALEX_MAILTO');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
setenv('ANYRESEARCH_OPENALEX_MAILTO', '');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, previousMailto, warningState, workDir));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

fprintf('\n=== test_run_meta_conditions_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'completed, zero and failed runs record the same conditions', @() t_same_conditions(workDir); ...
    'every run_pipeline argument is recorded',                    @() t_all_arguments(workDir, projectRoot); ...
    'unspecified values are null and resolved holds what was used', @() t_resolved(workDir); ...
    'results hold the known counts',                              @() t_results(workDir); ...
    'rerun from conditions gives the same filter',                @() t_rerun(workDir); ...
    'existing items are unchanged',                               @() t_existing_items(workDir); ...
    'paths outside the project lose their folders',               @() t_paths(workDir, projectRoot); ...
    'failure after the fetch is recorded',                        @() t_late_failure(workDir); ...
    'no API key in a run record',                                 @() t_no_key(workDir)};

for i = 1:size(cases, 1)
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_run_meta_conditions_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_run_meta_conditions_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_same_conditions(workDir)
args = local_args();
ok = local_run(workDir, "ok", args);
zero = local_run(workDir, "zero", args);
failed = local_run(workDir, "fail", args);
assert(ok.status == "completed" && zero.status == "completed" && failed.status == "failed", ...
    'unexpected statuses');
for meta = {ok, zero, failed}
    m = meta{1};
    assert(string(m.schema_version) == "2.2", 'schema_version is %s', m.schema_version);
    assert(all(isfield(m, {'conditions', 'resolved', 'results', 'environment'})), ...
        'a %s run lacks conditions / resolved / results / environment', m.status);
    assert(string(m.environment.matlab_version) == string(version), 'matlab_version');
end
% Each run here writes under its own folder, so runRootDir is the one argument that differs.
ok.conditions = rmfield(ok.conditions, 'runRootDir');
zero.conditions = rmfield(zero.conditions, 'runRootDir');
failed.conditions = rmfield(failed.conditions, 'runRootDir');
assert(isequal(ok.conditions, zero.conditions), 'zero-result conditions differ');
assert(isequal(ok.conditions, failed.conditions), 'failed-run conditions differ');
assert(isequal(ok.resolved, zero.resolved) && isequal(ok.resolved, failed.resolved), 'resolved differs');
end

function t_all_arguments(workDir, projectRoot)
% A new run_pipeline argument must be recorded, or be listed here on purpose.
notRecorded = "mailto";
source = fileread(fullfile(projectRoot, 'src', 'pipeline', 'run_pipeline.m'));
declared = regexp(source, '^arguments\r?$.*?^end\r?$', 'match', 'once', 'lineanchors');
declared = regexp(declared, '^\s*options\.(\w+)', 'tokens', 'lineanchors');
names = unique(string(cellfun(@(c) c{1}, declared, 'UniformOutput', false)));
assert(numel(names) > 40, 'could not read the arguments block (%d names)', numel(names));

expected = sort([setdiff(names(:), notRecorded); "query"; "fromDate"; "toDate"]);
meta = local_run(workDir, "ok", {});
actual = sort(string(fieldnames(meta.conditions)));
missing = setdiff(expected, actual);
extra = setdiff(actual, expected);
assert(isempty(missing) && isempty(extra), 'missing: %s / extra: %s', ...
    strjoin(missing, ', '), strjoin(extra, ', '));
end

function t_resolved(workDir)
[meta, raw] = local_run(workDir, "ok", local_args());
c = meta.conditions;
assert(isempty(c.maxRecords), 'maxRecords was not given, so it must be null');
assert(c.maxPages == 3 && c.candidateMaxPages == 2, 'conditions must keep the values as given');
assert(logical(c.useArxiv), 'conditions must keep useArxiv as given');
assert(logical(c.enablePdfTextExtraction) && ~logical(c.enablePdfDownload), 'PDF arguments as given');
assert(string(c.firstAuthorInstitutionId) == "https://openalex.org/I1", 'the ID must be kept as given');

r = meta.resolved;
assert(string(r.institutionIds) == "I1", 'resolved.institutionIds is %s', strjoin(string(r.institutionIds), ','));
assert(~logical(r.useArxiv), 'arXiv is skipped with an institution');
assert(r.maxRecords == 300 && r.maxPages == 3 && r.candidateMaxPages == 2, 'resolved limits');
assert(~any([r.enablePdfDownload, r.enablePdfTextExtraction, r.enableKeywordEvidence]), 'resolved PDF switches');

% Lists stay lists when they hold one value or none.
for name = ["firstAuthorInstitutionId", "firstAuthorInstitutionAliases", "institutionIds"]
    assert(~isempty(regexp(raw, '"' + name + '":\s*\[', 'once')), '%s is not a JSON array', name);
end
[~, raw] = local_run(workDir, "ok", {});
for name = ["firstAuthorInstitutionId", "firstAuthorInstitutionAliases", "institutionIds"]
    assert(~isempty(regexp(raw, '"' + name + '":\s*\[\s*\]', 'once')), 'empty %s is not []', name);
end
end

function t_results(workDir)
ok = local_run(workDir, "ok", local_args());
assert(ok.results.rows_fetched == 1 && ok.results.api_total_matches == 1 ...
    && ok.results.candidates_checked == 1, 'completed: %s', jsonencode(ok.results));
zero = local_run(workDir, "zero", local_args());
assert(zero.results.rows_fetched == 0 && zero.results.api_total_matches == 0, ...
    'zero: %s', jsonencode(zero.results));
plain = local_run(workDir, "ok", {});
assert(plain.results.rows_fetched == 1 && plain.results.api_total_matches == 1, 'plain: %s', jsonencode(plain.results));
assert(~isfield(plain.results, 'candidates_checked'), 'no institution, so no first authors were checked');
failed = local_run(workDir, "fail", {});
assert(isempty(fieldnames(failed.results)), 'a failed request knows no counts');
end

function t_rerun(workDir)
first = local_run(workDir, "ok", [local_args(), {'filterType', "article", 'citedByMin', 1, ...
    'requireOpenAccess', false}]);
c = first.conditions;
args = {};
names = setdiff(string(fieldnames(c)), ["query", "fromDate", "toDate", "runRootDir"]);
for name = names(:)'
    value = c.(name);
    if name == "firstAuthorInstitutionId", value = first.resolved.institutionIds; end
    if name == "maxRecords" && isempty(value), continue; end
    if isempty(value) && ~ischar(value), value = strings(0, 1); end
    if ischar(value) || iscell(value), value = string(value); end
    args = [args, {char(name), value}]; %#ok<AGROW>
end
second = local_run(workDir, "ok", args, string(c.query), string(c.fromDate), string(c.toDate));
assert(string(second.filter) == string(first.filter), 'filter: %s / %s', second.filter, first.filter);
assert(isequal(second.resolved, first.resolved), 'resolved differs');
end

function t_existing_items(workDir)
meta = local_run(workDir, "ok", local_args());
assert(meta.status == "completed" && meta.mode == "pipeline" && meta.query == "matlab", 'basic items');
assert(string(meta.first_author_institution_ids) == "I1", 'first_author_institution_ids');
assert(meta.first_author_candidates_checked == 1 && meta.api_total_matches == 1, 'count items');
assert(all(isfield(meta, {'run_id', 'run_dir', 'filter', 'sort_by', 'search_field', 'filter_type', ...
    'first_author_institution', 'use_arxiv', 'seed_id', 'snowball_mode', 'steps', 'outputs', ...
    'arxiv_skipped_reason', 'created_at'})), 'an existing item was removed');
failed = local_run(workDir, "fail", local_args());
assert(all(isfield(failed, {'run_id', 'run_dir', 'query', 'seed_id', 'snowball_mode', 'filter', ...
    'first_author_institution', 'first_author_institution_ids', 'error_id', 'error_message', 'hint'})), ...
    'an existing failure item was removed');
end

function t_paths(workDir, projectRoot)
inside = fullfile(projectRoot, 'result', 'candidates', 'ledger.jsonl');
outside = fullfile(workDir, 'private-folder', 'resume.csv');
[meta, raw] = local_run(workDir, "ok", {'ledgerPath', inside, 'resumePdfReportCsv', outside});
assert(string(meta.conditions.ledgerPath) == "result/candidates/ledger.jsonl", ...
    'ledgerPath is %s', meta.conditions.ledgerPath);
assert(string(meta.conditions.resumePdfReportCsv) == "<outside-project>/resume.csv", ...
    'resumePdfReportCsv is %s', meta.conditions.resumePdfReportCsv);
assert(startsWith(string(meta.conditions.runRootDir), "<outside-project>/"), ...
    'runRootDir is %s', meta.conditions.runRootDir);
conditionsText = jsonencode(meta.conditions);
assert(~contains(conditionsText, 'private-folder') && ~isempty(raw), 'a folder outside the project was recorded');
end

function t_late_failure(workDir)
meta = local_run(workDir, "latefail", local_args());
assert(meta.status == "failed", 'status is %s', meta.status);
assert(string(meta.error_id) == "test:LateFailure", 'error_id is %s', meta.error_id);
assert(all(isfield(meta, {'conditions', 'resolved', 'results', 'environment'})), 'late failure lacks sections');
assert(meta.results.api_total_matches == 1, 'the count known from the fetch is missing');
end

function t_no_key(workDir)
for mode = ["ok", "zero", "fail"]
    [~, raw] = local_run(workDir, mode, {});
    assert(~contains(raw, 'OFFLINE_STUB_KEY'), 'the API key is in run_meta.json (%s)', mode);
end
end

% ── Helpers ──────────────────────────────────────────────────────────────

function args = local_args()
args = {'firstAuthorInstitutionId', "https://openalex.org/I1", 'useArxiv', true, ...
    'maxPages', 3, 'candidateMaxPages', 2};
end

function [meta, raw] = local_run(workDir, mode, args, query, fromDate, toDate)
if nargin < 4
    query = "matlab";
    fromDate = "2025-01-01";
    toDate = "2025-12-31";
end
setappdata(0, 'ar_stub_mode', mode);
runRoot = string(tempname(workDir));
if ~any(strcmp(args(1:2:end), 'showCountPreview'))
    args = [{'showCountPreview', false}, args];
end
if mode == "latefail"
    previousFolder = cd(fullfile(workDir, 'stub', 'late'));
    restoreFolder = onCleanup(@() cd(previousFolder)); %#ok<NASGU>
end
try
    run_pipeline(query, fromDate, toDate, args{:}, runRootDir=runRoot);
catch ex
    if ~any(mode == ["fail", "latefail"]), rethrow(ex); end
end
files = dir(fullfile(runRoot, '**', 'run_meta.json'));
assert(isscalar(files), 'run_meta.json was not written (mode %s)', mode);
raw = fileread(fullfile(files.folder, files.name));
meta = jsondecode(raw);
meta.status = string(meta.status);
pause(1.05);   % run folders are named by the second
end

function local_cleanup(previousPath, previousKey, previousMailto, warningState, workDir)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
setenv('ANYRESEARCH_OPENALEX_MAILTO', previousMailto);
warning(warningState);
if isappdata(0, 'ar_stub_mode'), rmappdata(0, 'ar_stub_mode'); end
if isfolder(workDir), rmdir(char(workDir), 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_run_meta_conditions_smoke."
    "url = string(url);"
    "mode = getappdata(0, 'ar_stub_mode');"
    "if mode == ""fail"""
    "    error('MATLAB:webservices:HTTP400StatusCodeError', '400 for URL %s', char(url));"
    "end"
    "inst = struct('id', ""https://openalex.org/I1"", 'display_name', ""Test University"");"
    "authorship = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "    'institutions', {{inst}});"
    "work = struct('id', ""https://openalex.org/W1"", 'display_name', ""Title"", 'publication_year', 2025, ..."
    "    'publication_date', ""2025-01-15"", 'cited_by_count', 1, 'authorships', {{authorship}});"
    "works = {work};"
    "if mode == ""zero"", works = {}; end"
    "payload = struct('meta', struct('count', numel(works), 'next_cursor', []), 'results', {works});"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));

% A step after the fetch that fails. It lives in its own folder, used as the current
% folder, because run_pipeline puts src/ at the front of the path.
lateDir = fullfile(stubDir, 'late');
mkdir(lateDir);
writelines([ ...
    "function varargout = build_final_table(varargin) %#ok<STOUT>"
    "error('test:LateFailure', 'late failure for the test');"
    "end"], fullfile(lateDir, 'build_final_table.m'));
end
