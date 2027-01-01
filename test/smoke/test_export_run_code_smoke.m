function test_export_run_code_smoke()
%TEST_EXPORT_RUN_CODE_SMOKE  Code that repeats a past run or batch can be written (offline).
%
%   ADR-006 (A4-3). webread is shadowed by a stub, so no network access and no API
%   credits are used. Folders written under result/ by this test are removed.
%
%   scriptPath = export_run_code(folderOrJsonFile) writes a script into the folder
%   of the record and returns its full path.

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
setenv('ANYRESEARCH_OPENALEX_MAILTO', 'someone@example.invalid');
previousPath = path;
previousDir = pwd;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
inside = fullfile(projectRoot, 'result', "export_code_test_" + string(feature('getpid')));
runsBefore = local_folders(fullfile(projectRoot, 'result', 'runs'));
batchBefore = local_folders(fullfile(projectRoot, 'result', 'batch'));
cleanup = onCleanup(@() local_cleanup(previousPath, previousDir, previousKey, previousMailto, ...
    warningState, workDir, inside, projectRoot, runsBefore, batchBefore));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');
cd(char(projectRoot));

ctx = struct('workDir', workDir, 'inside', inside, 'projectRoot', projectRoot, 'listPath', listPath);
fprintf('\n=== test_export_run_code_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'the written code runs with the same conditions',     @() t_round_trip(ctx); ...
    'every recorded argument is written',                 @() t_all_arguments(ctx); ...
    'no key, mailto or output setting is written',        @() t_left_out(ctx); ...
    'the script is named after the run and kept',         @() t_names(ctx); ...
    'a folder, a json file and a relative path work',     @() t_paths(ctx); ...
    'a failed run can be exported',                       @() t_failed(ctx); ...
    'an old or missing record is an error',               @() t_errors(ctx); ...
    'a batch inside the project runs again',              @() t_batch(ctx, fullfile(ctx.inside, 'batch')); ...
    'a batch outside the project points beside itself',   @() t_batch(ctx, fullfile(ctx.workDir, 'batch')); ...
    'a batch without its list copy is an error',          @() t_batch_no_list(ctx); ...
    'the exporter does not need the loader (ADR-006 D2)', @() t_no_loader(ctx)};

for i = 1:size(cases, 1)
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_export_run_code_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_export_run_code_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_round_trip(ctx)
alias = "Alpha Univ. " + string(char([22823 23398]));   % non-ASCII text must survive
args = {'firstAuthorInstitution', "Alpha University", 'firstAuthorInstitutionId', ["I101"; "I202"], ...
    'firstAuthorInstitutionAliases', alias, 'maxRecords', 50, 'filterType', "article", ...
    'citedByMin', 1, 'requireOpenAccess', false, 'excludeRetracted', false, ...
    'sortBy', "publication_date:desc", 'saveRawResponses', false};
query = """machine learning"" (matlab|simulink)";
[first, runDir] = local_run(ctx, "ok", args, query);
script = export_run_code(runDir);
before = local_folders(fullfile(ctx.projectRoot, 'result', 'runs'));
local_execute(script);
added = setdiff(local_folders(fullfile(ctx.projectRoot, 'result', 'runs')), before);
assert(isscalar(added), 'the script must make one run under result/runs');
again = jsondecode(fileread(fullfile(ctx.projectRoot, 'result', 'runs', added, 'logs', 'run_meta.json')));
assert(strcmp(first.filter, again.filter), 'filter: %s / %s', first.filter, again.filter);
assert(strcmp(first.query, again.query), 'query: %s / %s', first.query, again.query);
assert(isequal(first.resolved, again.resolved), 'resolved: %s / %s', ...
    jsonencode(first.resolved), jsonencode(again.resolved));
a = rmfield(first.conditions, 'runRootDir');
b = rmfield(again.conditions, 'runRootDir');
assert(isequal(a, b), 'conditions: %s / %s', jsonencode(a), jsonencode(b));
end

function t_all_arguments(ctx)
[meta, runDir] = local_run(ctx, "ok", {});
text = local_read(export_run_code(runDir));
skip = ["query", "fromDate", "toDate", "maxRecords", "runRootDir", "ledgerPath", ...
    "resumePdfReportCsv", "appendToCandidates"];
for name = setdiff(string(fieldnames(meta.conditions))', skip)
    assert(contains(text, " " + name + "="), '%s is not written', name);
end
assert(~contains(text, " maxRecords="), 'a maxRecords that was not given must be left out');
assert(contains(text, "run_pipeline("), 'the code must call run_pipeline');
comments = regexp(text, '(?m)(^\s*%|\.\.\.)[^\n]*', 'match');
assert(all(arrayfun(@(c) all(char(c) < 128), string(comments))), 'comments must be English (ASCII)');
end

function t_left_out(ctx)
ledger = fullfile(ctx.workDir, 'private-folder', 'ledger.jsonl');
[~, runDir] = local_run(ctx, "ok", {'ledgerPath', ledger, 'appendToCandidates', true, ...
    'resumePdfReportCsv', fullfile(ctx.workDir, 'private-folder', 'resume.csv')});
% A record edited by hand, or written by an older version, may hold mailto.
file = fullfile(runDir, 'logs', 'run_meta.json');
meta = jsondecode(fileread(file));
meta.conditions.mailto = "someone@example.invalid";
writelines(jsonencode(meta), file);
text = local_read(export_run_code(runDir));
for banned = ["OFFLINE_STUB_KEY", "example.invalid", "mailto", "private-folder", ...
        "outside-project", ctx.workDir, ctx.projectRoot]
    assert(~contains(text, banned), '"%s" must not be in the code', banned);
end
for name = ["runRootDir", "ledgerPath", "resumePdfReportCsv", "appendToCandidates"]
    assert(~contains(text, name + "="), '%s must not be passed', name);
    assert(contains(text, name), '%s must be named in a comment', name);
end
end

function t_names(ctx)
[meta, runDir] = local_run(ctx, "ok", {});
first = export_run_code(runDir);
assert(first == fullfile(runDir, "rerun_pipeline_" + meta.run_id + ".m"), 'name: %s', first);
writelines("% edited by hand", first);
second = export_run_code(runDir);
third = export_run_code(runDir);
assert(second == fullfile(runDir, "rerun_pipeline_" + meta.run_id + "_2.m"), 'second: %s', second);
assert(third == fullfile(runDir, "rerun_pipeline_" + meta.run_id + "_3.m"), 'third: %s', third);
assert(strtrim(local_read(first)) == "% edited by hand", 'an existing script was overwritten');
end

function t_paths(ctx)
[~, runDir] = local_run(ctx, "ok", {});
a = local_read(export_run_code(runDir));
b = local_read(export_run_code(fullfile(runDir, 'logs', 'run_meta.json')));
assert(a == b, 'folder and file differ');
target = fullfile(ctx.inside, 'relative', 'logs');
mkdir(target);
copyfile(fullfile(runDir, 'logs', 'run_meta.json'), target);
relative = extractAfter(fullfile(ctx.inside, 'relative'), strlength(ctx.projectRoot) + 1);
previous = cd(char(ctx.workDir));
restore = onCleanup(@() cd(previous));
script = export_run_code(relative);
assert(startsWith(script, fullfile(ctx.inside, 'relative')), 'a relative path is read from the project root: %s', script);
end

function t_failed(ctx)
[meta, runDir] = local_run(ctx, "fail", {'citedByMin', 5});
assert(strcmp(meta.status, 'failed'), 'the fixture run must fail');
text = local_read(export_run_code(runDir));
assert(contains(text, " citedByMin=5"), 'conditions of a failed run');
end

function t_errors(ctx)
[~, runDir] = local_run(ctx, "ok", {});
file = fullfile(runDir, 'logs', 'run_meta.json');
meta = jsondecode(fileread(file));
writelines(jsonencode(rmfield(meta, {'conditions', 'resolved'})), file);
local_assert_error(@() export_run_code(runDir), "export_run_code:NoConditions");
assert(isempty(dir(fullfile(runDir, '*.m'))), 'no script may be written for an old record');
empty = string(tempname(ctx.workDir));
mkdir(empty);
local_assert_error(@() export_run_code(empty), "export_run_code:NotFound");
end

function t_batch(ctx, root)
setappdata(0, 'ar_stub_mode', "ok");
first = run_batch_from_institutions_list(ctx.listPath, "matlab", "2025-01-01", "", ...
    batchRootDir=root, dryRun=true, filterType="review", citedByMin=2, filterCountryCode="JP");
script = export_run_code(first.batch_dir);
[~, batchName] = fileparts(first.batch_dir);
assert(script == fullfile(first.batch_dir, "rerun_batch_" + batchName + ".m"), 'name: %s', script);
text = local_read(script);
assert(contains(text, "run_batch_from_institutions_list(") && contains(text, "institutions_used.csv"), ...
    'the code must use the copy of the list');
assert(~contains(text, ctx.projectRoot) && ~contains(text, ctx.workDir) && ~contains(text, "batchRootDir="), ...
    'no absolute path or output folder');
before = local_folders(fullfile(ctx.projectRoot, 'result', 'batch'));
local_execute(script);
added = setdiff(local_folders(fullfile(ctx.projectRoot, 'result', 'batch')), before);
assert(isscalar(added), 'the script must make one batch under result/batch');
a = jsondecode(fileread(fullfile(first.batch_dir, 'batch_meta.json')));
b = jsondecode(fileread(fullfile(ctx.projectRoot, 'result', 'batch', added, 'batch_meta.json')));
skip = {'institutionsCsv', 'batchRootDir'};
assert(isequal(rmfield(a.conditions, skip), rmfield(b.conditions, skip)), 'batch conditions differ');
assert(isequal(a.institutions_list.targets, b.institutions_list.targets), 'targets differ');
end

function t_batch_no_list(ctx)
setappdata(0, 'ar_stub_mode', "ok");
r = run_batch_from_institutions_list(ctx.listPath, "matlab", "", "", ...
    batchRootDir=string(tempname(ctx.workDir)), dryRun=true);
delete(fullfile(r.batch_dir, 'institutions_used.csv'));
local_assert_error(@() export_run_code(r.batch_dir), "export_run_code:NoInstitutionsList");
end

function t_no_loader(ctx)
source = local_read(fullfile(ctx.projectRoot, 'src', 'pipeline', 'export_run_code.m'));
assert(~contains(source, "load_run_conditions"), 'export_run_code must work without load_run_conditions');
end

% ── Helpers ──────────────────────────────────────────────────────────────

function local_execute(scriptPath)
% Runs the script by name, so that the current folder does not move to its folder.
[folder, name] = fileparts(scriptPath);
addpath(char(folder));
remove = onCleanup(@() rmpath(char(folder)));
rehash;
eval(char(name));
end

function text = local_read(file)
text = string(fileread(file, Encoding="UTF-8"));
end

function local_assert_error(action, identifier)
thrown = "";
try
    action();
catch ex
    thrown = string(ex.identifier);
end
assert(thrown == identifier, 'expected %s, got "%s"', identifier, thrown);
end

function [meta, runDir] = local_run(ctx, mode, args, query)
if nargin < 4
    query = "matlab";
end
root = string(tempname(char(ctx.workDir)));
setappdata(0, 'ar_stub_mode', mode);
try
    run_pipeline(query, "2025-01-01", "2025-12-31", args{:}, runRootDir=root);
catch ex
    if mode ~= "fail", rethrow(ex); end
end
setappdata(0, 'ar_stub_mode', "ok");
files = dir(fullfile(root, '*', 'logs', 'run_meta.json'));
assert(isscalar(files), 'run_meta.json was not written');
runDir = string(fileparts(files.folder));
meta = jsondecode(fileread(fullfile(files.folder, files.name)));
pause(1.05);   % run IDs name the script, and they are per second
end

function names = local_folders(root)
entries = dir(root);
names = string({entries([entries.isdir]).name})';
names = names(~startsWith(names, "."));
end

function local_cleanup(previousPath, previousDir, previousKey, previousMailto, warningState, ...
        workDir, inside, projectRoot, runsBefore, batchBefore)
cd(previousDir);
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
setenv('ANYRESEARCH_OPENALEX_MAILTO', previousMailto);
warning(warningState);
if isappdata(0, 'ar_stub_mode'), rmappdata(0, 'ar_stub_mode'); end
roots = [string(fullfile(projectRoot, 'result', 'runs')), string(fullfile(projectRoot, 'result', 'batch'))];
kept = {runsBefore, batchBefore};
for i = 1:2
    for name = setdiff(local_folders(roots(i)), kept{i})'
        rmdir(char(fullfile(roots(i), name)), 's');
    end
end
if isfolder(inside), rmdir(char(inside), 's'); end
if isfolder(workDir), rmdir(char(workDir), 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_export_run_code_smoke."
    "url = string(url);"
    "mode = getappdata(0, 'ar_stub_mode');"
    "if mode == ""fail"""
    "    error('test:StubFailure', 'stub failure');"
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
