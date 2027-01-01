function test_batch_meta_smoke()
%TEST_BATCH_META_SMOKE  A batch records batch_meta.json and the institutions list it used (offline).
%
%   ADR-006 D4, D9 and F3 for batch folders. webread is shadowed by a stub, so no
%   network access and no API credits are used.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = string(fileparts(fileparts(thisDir)));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

workDir = string(tempname);
stubDir = fullfile(workDir, 'stub');
mkdir(stubDir);
local_write_stub(stubDir);
listPath = fullfile(workDir, 'list.csv');
writelines(["account,openalex_institution_id,include,note"; ...
    "Alpha University,I101,1,first"; ...
    "Beta College,I202,1,second"; ...
    "Gamma Institute,,1,no id"], listPath);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
previousMailto = getenv('ANYRESEARCH_OPENALEX_MAILTO');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
setenv('ANYRESEARCH_OPENALEX_MAILTO', 'person@example.org');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, previousMailto, warningState, workDir));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

fprintf('\n=== test_batch_meta_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'completed batch',                       @() t_completed(workDir, listPath); ...
    'zero results',                          @() t_zero(workDir, listPath); ...
    'one institution fails',                 @() t_partial(workDir, listPath); ...
    'dry run',                               @() t_dry_run(workDir, listPath); ...
    'every batch argument is recorded',      @() t_all_arguments(workDir, listPath, projectRoot); ...
    'record says running during the batch',  @() t_running(workDir, listPath); ...
    'a batch that stops is recorded failed', @() t_stopped(workDir, listPath); ...
    'paths outside the project lose their folders', @() t_paths(workDir, listPath); ...
    'no API key or mailto in the record',    @() t_secrets(workDir, listPath); ...
    'batches in the same second differ',     @() t_folders(workDir, listPath)};

for i = 1:size(cases, 1)
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_batch_meta_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_batch_meta_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_completed(workDir, listPath)
[meta, raw, result] = local_batch(workDir, listPath, "ok", {});
assert(string(meta.schema_version) == "2.2" && string(meta.mode) == "batch", 'header');
assert(string(meta.status) == "completed", 'status is %s', meta.status);
assert(string(meta.batch_id) == result.batch_id, 'batch_id');
assert(string(meta.environment.matlab_version) == string(version), 'matlab_version');
assert(string(meta.conditions.query) == "matlab" && isempty(meta.conditions.maxRecords), 'conditions');

used = fullfile(result.batch_dir, 'institutions_used.csv');
assert(isfile(used), 'institutions_used.csv is missing');
assert(strcmp(fileread(used), fileread(listPath)), 'institutions_used.csv differs from the list');

list = meta.institutions_list;
assert(string(list.copy) == "institutions_used.csv", 'copy name');
assert(numel(list.targets) == 2, 'targets');
assert(string(list.targets(1).account) == "Alpha University" ...
    && string(list.targets(1).institution_ids) == "I101", 'first target');
assert(isequal(string(list.accounts_without_targets), "Gamma Institute"), 'accounts without targets');
assert(string(list.id_check.state) == "ok", 'id check state');

items = local_cells(meta.institutions);
assert(numel(items) == 2, 'institutions');
for i = 1:2
    assert(string(items{i}.status) == "ok" && items{i}.rows_fetched == 1, 'institution %d', i);
    assert(strlength(string(items{i}.run_id)) > 0, 'run_id of institution %d', i);
    assert(isfolder(fullfile(result.batch_dir, 'runs', items{i}.run_id)), 'run folder %d', i);
end
assert(meta.results.success_count == 2 && meta.results.failed_count == 0 ...
    && meta.results.dry_run_count == 0, 'results');
% Lists stay lists when they hold one value.
for name = ["institution_ids", "accounts_without_targets"]
    assert(~isempty(regexp(raw, '"' + name + '":\s*\[', 'once')), '%s is not a JSON array', name);
end
end

function t_zero(workDir, listPath)
meta = local_batch(workDir, listPath, "zero", {});
items = local_cells(meta.institutions);
assert(string(meta.status) == "completed" && numel(items) == 2, 'zero batch');
assert(string(items{1}.status) == "ok" && items{1}.rows_fetched == 0, 'zero institution');
end

function t_partial(workDir, listPath)
meta = local_batch(workDir, listPath, "partial", {});
items = local_cells(meta.institutions);
assert(string(meta.status) == "completed", 'a failed institution does not fail the batch');
assert(meta.results.success_count == 1 && meta.results.failed_count == 1, 'counts');
assert(string(items{2}.status) == "failed" && strlength(string(items{2}.error_message)) > 0, 'failed institution');
assert(~isfield(items{2}, 'rows_fetched') || isempty(items{2}.rows_fetched), 'a failed institution has no count');
end

function t_dry_run(workDir, listPath)
[meta, ~, result] = local_batch(workDir, listPath, "ok", {'dryRun', true});
items = local_cells(meta.institutions);
assert(string(meta.status) == "completed" && logical(meta.conditions.dryRun), 'dry run');
assert(meta.results.dry_run_count == 2, 'dry_run_count');
assert(string(items{1}.status) == "dry_run" && items{1}.api_total_matches == 1, 'dry-run count');
assert(~isfield(items{1}, 'rows_fetched') || isempty(items{1}.rows_fetched), 'a dry run fetches no rows');
assert(isfile(fullfile(result.batch_dir, 'institutions_used.csv')), 'institutions_used.csv is missing');
end

function t_all_arguments(workDir, listPath, projectRoot)
source = fileread(fullfile(projectRoot, 'src', 'pipeline', 'run_batch_from_institutions_list.m'));
block = regexp(source, '^arguments\r?$.*?^end\r?$', 'match', 'once', 'lineanchors');
names = regexp(block, '^\s*options\.(\w+)', 'tokens', 'lineanchors');
names = string(cellfun(@(c) c{1}, names, 'UniformOutput', false));
assert(numel(names) > 20, 'could not read the arguments block (%d names)', numel(names));
expected = sort([names(:); "institutionsCsv"; "query"; "fromDate"; "toDate"]);
meta = local_batch(workDir, listPath, "ok", {'dryRun', true});
actual = sort(string(fieldnames(meta.conditions)));
missing = setdiff(expected, actual);
extra = setdiff(actual, expected);
assert(isempty(missing) && isempty(extra), 'missing: %s / extra: %s', ...
    strjoin(missing, ', '), strjoin(extra, ', '));
end

function t_running(workDir, listPath)
if isappdata(0, 'ar_stub_seen'), rmappdata(0, 'ar_stub_seen'); end
local_batch(workDir, listPath, "ok", {'dryRun', true});
assert(isappdata(0, 'ar_stub_seen'), 'no batch_meta.json existed while the batch ran');
assert(getappdata(0, 'ar_stub_seen') == "running", 'status during the batch was %s', getappdata(0, 'ar_stub_seen'));
end

function t_stopped(workDir, listPath)
previousFolder = cd(fullfile(workDir, 'stub', 'late'));
restoreFolder = onCleanup(@() cd(previousFolder)); %#ok<NASGU>
root = string(tempname(workDir));
setappdata(0, 'ar_stub_mode', "ok");
setappdata(0, 'ar_stub_root', root);
thrown = "";
try
    run_batch_from_institutions_list(listPath, "matlab", "", "", batchRootDir=root);
catch ex
    thrown = string(ex.identifier);
end
assert(thrown == "test:LateFailure", 'the original error must be thrown, got "%s"', thrown);
files = dir(fullfile(root, '*', 'batch_meta.json'));
assert(isscalar(files), 'batch_meta.json was not written');
meta = jsondecode(fileread(fullfile(files.folder, files.name)));
assert(string(meta.status) == "failed" && string(meta.error_id) == "test:LateFailure", 'failed record');
end

function t_paths(workDir, listPath)
meta = local_batch(workDir, listPath, "ok", {'dryRun', true});
assert(string(meta.conditions.institutionsCsv) == "<outside-project>/list.csv", ...
    'institutionsCsv is %s', meta.conditions.institutionsCsv);
assert(string(meta.institutions_list.path) == "<outside-project>/list.csv", 'list path');
assert(startsWith(string(meta.conditions.batchRootDir), "<outside-project>/"), 'batchRootDir');
assert(string(meta.conditions.ledgerPath) == "result/candidates/candidates.jsonl", 'ledgerPath');
end

function t_secrets(workDir, listPath)
for mode = ["ok", "partial"]
    [~, raw] = local_batch(workDir, listPath, mode, {});
    assert(~contains(raw, 'OFFLINE_STUB_KEY'), 'the API key is in batch_meta.json');
    assert(~contains(raw, 'example.org'), 'mailto is in batch_meta.json');
end
end

function t_folders(workDir, listPath)
% Every name the batch could pick in the next minute is already taken, as if another
% batch had started in the same second.
root = string(tempname(workDir));
mkdir(root);
stamps = datetime('now') + seconds(0:60);
stamps.Format = 'yyyyMMdd_HHmmss';
taken = string(stamps);
for name = taken
    mkdir(fullfile(root, name));
end
setappdata(0, 'ar_stub_mode', "ok");
setappdata(0, 'ar_stub_root', fullfile(root, 'unused'));
r = run_batch_from_institutions_list(listPath, "matlab", "", "", dryRun=true, batchRootDir=root);
assert(~any(r.batch_id == taken), 'the batch reused the folder %s', r.batch_id);
assert(endsWith(r.batch_id, "_02") && endsWith(r.batch_dir, r.batch_id), 'batch_id is %s', r.batch_id);
end

% ── Helpers ──────────────────────────────────────────────────────────────

function [meta, raw, result] = local_batch(workDir, listPath, mode, args)
root = string(tempname(workDir));
setappdata(0, 'ar_stub_mode', mode);
setappdata(0, 'ar_stub_root', root);
result = run_batch_from_institutions_list(listPath, "matlab", "", "", args{:}, batchRootDir=root);
file = fullfile(result.batch_dir, 'batch_meta.json');
assert(isfile(file), 'batch_meta.json was not written (mode %s)', mode);
raw = fileread(file);
meta = jsondecode(raw);
end

function items = local_cells(value)
% jsondecode gives a struct array or a cell array depending on whether the fields match.
if isstruct(value)
    items = num2cell(value);
else
    items = value;
end
end

function local_cleanup(previousPath, previousKey, previousMailto, warningState, workDir)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
setenv('ANYRESEARCH_OPENALEX_MAILTO', previousMailto);
warning(warningState);
for name = ["ar_stub_mode", "ar_stub_root", "ar_stub_seen"]
    if isappdata(0, char(name)), rmappdata(0, char(name)); end
end
if isfolder(workDir), rmdir(char(workDir), 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_batch_meta_smoke."
    "url = string(url);"
    "mode = getappdata(0, 'ar_stub_mode');"
    "seen = dir(fullfile(getappdata(0, 'ar_stub_root'), '*', 'batch_meta.json'));"
    "if isscalar(seen)"
    "    record = jsondecode(fileread(fullfile(seen.folder, seen.name)));"
    "    setappdata(0, 'ar_stub_seen', string(record.status));"
    "end"
    "if contains(url, ""filter=openalex:"")"
    "    hits = {struct('id', ""https://openalex.org/I101"", 'display_name', ""Alpha University""), ..."
    "        struct('id', ""https://openalex.org/I202"", 'display_name', ""Beta College"")};"
    "    out = jsonencode(struct('results', {hits}));"
    "else"
    "    if mode == ""partial"" && contains(url, ""I202"", 'IgnoreCase', true)"
    "        error('MATLAB:webservices:HTTP400StatusCodeError', '400 for URL %s', char(url));"
    "    end"
    "    id = ""I101"";"
    "    if contains(url, ""I202"", 'IgnoreCase', true), id = ""I202""; end"
    "    inst = struct('id', ""https://openalex.org/"" + id, 'display_name', ""Test"");"
    "    authorship = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "        'institutions', {{inst}});"
    "    work = struct('id', ""https://openalex.org/W"" + extractAfter(id, 1), 'display_name', ""Title"", ..."
    "        'publication_year', 2025, 'publication_date', ""2025-01-15"", 'cited_by_count', 1, ..."
    "        'authorships', {{authorship}});"
    "    works = {work};"
    "    if mode == ""zero"", works = {}; end"
    "    out = jsonencode(struct('meta', struct('count', numel(works), 'next_cursor', []), 'results', {works}));"
    "end"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));

% A step after the batch folder is made that stops the whole batch. It lives in its
% own folder, used as the current folder, because the batch puts src/ first on the path.
lateDir = fullfile(stubDir, 'late');
mkdir(lateDir);
writelines([ ...
    "function varargout = list_accounts_without_targets(varargin) %#ok<STOUT>"
    "error('test:LateFailure', 'late failure for the test');"
    "end"], fullfile(lateDir, 'list_accounts_without_targets.m'));
end
