function test_load_run_conditions_smoke()
%TEST_LOAD_RUN_CONDITIONS_SMOKE  The conditions of a past run or batch can be read back (offline).
%
%   ADR-006 (A4-2). webread is shadowed by a stub, so no network access and no API
%   credits are used.
%
%   loaded = load_run_conditions(folderOrJsonFile) returns a struct with
%     kind ("pipeline" | "batch"), source, query, fromDate, toDate,
%     institutionsCsv (batch), options (struct), args (name-value cell),
%     resolved (pipeline), nonDefault (names in options that differ from the
%     default), notRestored (recorded output settings that are not read back).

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
writelines(["account,openalex_institution_id,include"; ...
    "Alpha University,I101,1"; "Beta College,I202,1"], listPath);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
previousMailto = getenv('ANYRESEARCH_OPENALEX_MAILTO');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
setenv('ANYRESEARCH_OPENALEX_MAILTO', '');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, previousMailto, warningState, workDir));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

fprintf('\n=== test_load_run_conditions_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'a run without options reads back as all defaults', @() t_defaults(workDir); ...
    'running again gives the same conditions',          @() t_round_trip(workDir); ...
    'lists stay string columns with one or no value',   @() t_shapes(workDir); ...
    'output settings are not read back',                @() t_outputs(workDir); ...
    'a folder, a json file and a relative path work',   @() t_paths(workDir, projectRoot); ...
    'a failed run can be read back',                    @() t_failed(workDir); ...
    'an old record is reported, not rebuilt',           @() t_old_record(workDir); ...
    'a missing record is an error',                     @() t_missing(workDir); ...
    'a batch reads back and runs again',                @() t_batch(workDir, listPath); ...
    'a batch without its list copy is an error',        @() t_batch_no_list(workDir, listPath)};

for i = 1:size(cases, 1)
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_load_run_conditions_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_load_run_conditions_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_defaults(workDir)
% Guards the defaults known to the loader against changes in run_pipeline.
[~, runDir] = local_run(workDir, "ok", {});
c = load_run_conditions(runDir);
assert(c.kind == "pipeline" && c.query == "matlab", 'kind / query');
assert(c.fromDate == "2025-01-01" && c.toDate == "2025-12-31", 'dates');
assert(isempty(c.nonDefault), 'nonDefault: %s', strjoin(c.nonDefault, ', '));
assert(isequal(c.notRestored(:), "runRootDir"), 'notRestored: %s', strjoin(c.notRestored, ', '));
assert(~isfield(c.options, 'maxRecords'), 'a maxRecords that was not given must be left out');
assert(~isfield(c.options, 'mailto'), 'mailto is never read back');
assert(isequal(c.args, namedargs2cell(c.options)), 'args must be the name-value form of options');
end

function t_round_trip(workDir)
args = {'firstAuthorInstitutionId', "https://openalex.org/I101", 'maxPages', 3, 'candidateMaxPages', 2, ...
    'filterType', "article", 'citedByMin', 1, 'requireOpenAccess', false, 'excludeRetracted', false, ...
    'sortBy', "publication_date:desc", 'useArxiv', true};
[first, runDir] = local_run(workDir, "ok", args);
c = load_run_conditions(runDir);
for name = ["maxPages", "candidateMaxPages", "filterType", "citedByMin", "requireOpenAccess", ...
        "excludeRetracted", "sortBy", "useArxiv"]
    assert(any(c.nonDefault == name), '%s must be listed in nonDefault', name);
end
assert(c.resolved.maxRecords == 300, 'resolved values are returned');
[again, ~] = local_run(workDir, "ok", c.args, c.query, c.fromDate, c.toDate);
assert(strcmp(first.filter, again.filter), 'filter: %s / %s', first.filter, again.filter);
assert(isequal(first.resolved, again.resolved), 'resolved differs');
a = rmfield(first.conditions, {'runRootDir', 'firstAuthorInstitutionId'});
b = rmfield(again.conditions, {'runRootDir', 'firstAuthorInstitutionId'});
assert(isequal(a, b), 'conditions differ: %s / %s', jsonencode(a), jsonencode(b));
assert(isequal(c.options.firstAuthorInstitutionId, "I101"), 'the settled institution ID is used');
end

function t_shapes(workDir)
[~, runDir] = local_run(workDir, "ok", {'firstAuthorInstitutionId', ["I101"; "I202"]});
c = load_run_conditions(runDir);
assert(isstring(c.options.firstAuthorInstitutionId) && isequal(c.options.firstAuthorInstitutionId, ["I101"; "I202"]), 'two IDs');
assert(isstring(c.options.firstAuthorInstitutionAliases) ...
    && isequal(size(c.options.firstAuthorInstitutionAliases), [0 1]), 'no alias');
[~, runDir] = local_run(workDir, "ok", {'firstAuthorInstitution', "Alpha University", ...
    'firstAuthorInstitutionId', "I101", 'firstAuthorInstitutionAliases', "Alpha Univ.", 'maxRecords', 50});
c = load_run_conditions(runDir);
assert(isequal(c.options.firstAuthorInstitutionAliases, "Alpha Univ."), 'one alias');
assert(isstring(c.options.firstAuthorInstitution) && isstring(c.options.language), 'text is string');
assert(islogical(c.options.requireOpenAccess) && c.options.maxRecords == 50, 'types');
end

function t_outputs(workDir)
ledger = fullfile(workDir, 'private-folder', 'ledger.jsonl');
[~, runDir] = local_run(workDir, "ok", {'ledgerPath', ledger, 'appendToCandidates', true, ...
    'resumePdfReportCsv', fullfile(workDir, 'private-folder', 'resume.csv')});
c = load_run_conditions(runDir);
names = ["runRootDir", "ledgerPath", "resumePdfReportCsv", "appendToCandidates"];
assert(isempty(setxor(c.notRestored(:), names(:))), 'notRestored: %s', strjoin(c.notRestored, ', '));
for name = names
    assert(~isfield(c.options, name), '%s must not be in options', name);
end
assert(~any(contains(string(struct2cell(rmfield(c.options, {'firstAuthorInstitutionId', ...
    'firstAuthorInstitutionAliases'}))), "outside-project")), 'a hidden path leaked into options');
end

function t_paths(workDir, projectRoot)
[~, runDir] = local_run(workDir, "ok", {});
a = load_run_conditions(runDir);
b = load_run_conditions(fullfile(runDir, 'logs', 'run_meta.json'));
assert(isequal(a.options, b.options), 'folder and file differ');
inside = fullfile('result', "load_conditions_test_" + string(feature('getpid')));
target = fullfile(projectRoot, inside, 'logs');
mkdir(target);
remove = onCleanup(@() rmdir(char(fullfile(projectRoot, inside)), 's'));
copyfile(fullfile(runDir, 'logs', 'run_meta.json'), target);
previous = cd(char(workDir));
restore = onCleanup(@() cd(previous));
c = load_run_conditions(inside);
assert(c.query == "matlab", 'a relative path is read from the project root');
end

function t_failed(workDir)
[meta, runDir] = local_run(workDir, "fail", {'citedByMin', 5});
assert(strcmp(meta.status, 'failed'), 'the fixture run must fail');
c = load_run_conditions(runDir);
assert(c.options.citedByMin == 5, 'conditions of a failed run');
end

function t_old_record(workDir)
[~, runDir] = local_run(workDir, "ok", {});
file = fullfile(runDir, 'logs', 'run_meta.json');
meta = jsondecode(fileread(file));
meta = rmfield(meta, {'conditions', 'resolved'});
writelines(jsonencode(meta), file);
assert(isfile(fullfile(runDir, 'logs', 'settings_front_override.json')), 'fixture: settings file');
local_assert_error(@() load_run_conditions(runDir), "load_run_conditions:NoConditions");
end

function t_missing(workDir)
empty = string(tempname(workDir));
mkdir(empty);
local_assert_error(@() load_run_conditions(empty), "load_run_conditions:NotFound");
local_assert_error(@() load_run_conditions(fullfile(empty, 'absent.json')), "load_run_conditions:NotFound");
end

function t_batch(workDir, listPath)
root = string(tempname(workDir));
setappdata(0, 'ar_stub_mode', "ok");
first = run_batch_from_institutions_list(listPath, "matlab", "2025-01-01", "", ...
    batchRootDir=root, dryRun=true, filterType="review", citedByMin=2, filterCountryCode="JP");
c = load_run_conditions(first.batch_dir);
assert(c.kind == "batch" && c.query == "matlab" && c.fromDate == "2025-01-01" && c.toDate == "", 'header');
assert(c.institutionsCsv == fullfile(first.batch_dir, "institutions_used.csv"), 'list copy: %s', c.institutionsCsv);
assert(c.options.dryRun && c.options.filterType == "review" && c.options.citedByMin == 2, 'options');
assert(~isfield(c.options, 'maxRecords') && ~isfield(c.options, 'batchRootDir'), 'left out');
assert(any(c.notRestored == "batchRootDir"), 'batchRootDir must be listed');
for name = ["dryRun", "filterType", "citedByMin", "filterCountryCode"]
    assert(any(c.nonDefault == name), '%s must be listed in nonDefault', name);
end
assert(numel(c.nonDefault) == 4, 'nonDefault: %s', strjoin(c.nonDefault, ', '));
again = run_batch_from_institutions_list(c.institutionsCsv, c.query, c.fromDate, c.toDate, c.args{:}, ...
    batchRootDir=root);
a = jsondecode(fileread(fullfile(first.batch_dir, 'batch_meta.json')));
b = jsondecode(fileread(fullfile(again.batch_dir, 'batch_meta.json')));
skip = {'institutionsCsv', 'batchRootDir'};
assert(isequal(rmfield(a.conditions, skip), rmfield(b.conditions, skip)), 'batch conditions differ');
assert(isequal(a.institutions_list.targets, b.institutions_list.targets), 'targets differ');
end

function t_batch_no_list(workDir, listPath)
root = string(tempname(workDir));
setappdata(0, 'ar_stub_mode', "ok");
r = run_batch_from_institutions_list(listPath, "matlab", "", "", batchRootDir=root, dryRun=true);
delete(fullfile(r.batch_dir, 'institutions_used.csv'));
local_assert_error(@() load_run_conditions(r.batch_dir), "load_run_conditions:NoInstitutionsList");
end

% ── Helpers ──────────────────────────────────────────────────────────────

function local_assert_error(action, identifier)
thrown = "";
try
    action();
catch ex
    thrown = string(ex.identifier);
end
assert(thrown == identifier, 'expected %s, got "%s"', identifier, thrown);
end

function [meta, runDir] = local_run(workDir, mode, args, query, fromDate, toDate)
if nargin < 4
    query = "matlab";
    fromDate = "2025-01-01";
    toDate = "2025-12-31";
end
root = string(tempname(workDir));
setappdata(0, 'ar_stub_mode', mode);
try
    run_pipeline(query, fromDate, toDate, args{:}, runRootDir=root);
catch ex
    if mode ~= "fail", rethrow(ex); end
end
files = dir(fullfile(root, '*', 'logs', 'run_meta.json'));
assert(isscalar(files), 'run_meta.json was not written');
runDir = string(fileparts(files.folder));
meta = jsondecode(fileread(fullfile(files.folder, files.name)));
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
    "% Offline stand-in used only by test_load_run_conditions_smoke."
    "url = string(url);"
    "mode = getappdata(0, 'ar_stub_mode');"
    "if mode == ""fail"""
    "    error('test:StubFailure', 'stub failure');"
    "end"
    "if contains(url, ""arxiv"")"
    "    out = '<feed></feed>';"
    "    return;"
    "end"
    "if contains(url, ""filter=openalex:"")"
    "    hits = {struct('id', ""https://openalex.org/I101"", 'display_name', ""Alpha University""), ..."
    "        struct('id', ""https://openalex.org/I202"", 'display_name', ""Beta College"")};"
    "    out = jsonencode(struct('results', {hits}));"
    "else"
    "    inst = struct('id', ""https://openalex.org/I101"", 'display_name', ""Alpha University"");"
    "    authorship = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "        'institutions', {{inst}});"
    "    work = struct('id', ""https://openalex.org/W1"", 'display_name', ""Title"", ..."
    "        'publication_year', 2025, 'publication_date', ""2025-01-15"", 'cited_by_count', 10, ..."
    "        'abstract_inverted_index', struct('word', 0), 'authorships', {{authorship}});"
    "    out = jsonencode(struct('meta', struct('count', 1, 'next_cursor', []), 'results', {{work}}));"
    "end"
    "isText = ~isempty(varargin) && isa(varargin{end}, 'weboptions') && varargin{end}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
