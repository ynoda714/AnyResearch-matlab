function test_mailto_not_recorded_smoke()
%TEST_MAILTO_NOT_RECORDED_SMOKE  mailto is sent to OpenAlex but never written to a run (offline).
%
%   webread is shadowed by a stub, so no network access and no API credits are used.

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
previousMailto = getenv('ANYRESEARCH_OPENALEX_MAILTO');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
setenv('ANYRESEARCH_OPENALEX_MAILTO', '');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, previousMailto, warningState, workDir));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

fprintf('\n=== test_mailto_not_recorded_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'completed run',               @() t_run(workDir, "ok", {}); ...
    'completed run with preview',  @() t_run(workDir, "ok", {'showCountPreview', true}); ...
    'zero results',                @() t_run(workDir, "zero", {}); ...
    'seed mode',                   @() t_run(workDir, "ok", {'seedId', "W100"}); ...
    'failed request',              @() t_run(workDir, "fail", {}); ...
    'mask_api_key hides mailto',   @() t_mask()};

for i = 1:size(cases, 1)
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_mailto_not_recorded_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_mailto_not_recorded_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_run(workDir, mode, args)
setappdata(0, 'ar_stub_mode', mode);
setappdata(0, 'ar_stub_log', strings(0, 1));
runRoot = string(tempname(workDir));
args = [{'showCountPreview', false}, args];
failed = false;
try
    run_pipeline("matlab", "", "", args{:}, mailto="person@example.org", runRootDir=runRoot);
catch ex
    if mode ~= "fail", rethrow(ex); end
    failed = true;
    assert(~contains(ex.message, "example.org"), 'the error message quotes mailto');
end
assert(failed == (mode == "fail"), 'unexpected outcome for mode %s', mode);

requests = getappdata(0, 'ar_stub_log');
requests = requests(contains(requests, "/works?") & ~contains(requests, "cites:"));
if ~any(strcmp(args(1:2:end), 'seedId'))
    assert(~isempty(requests) && all(contains(requests, "mailto=person%40example.org")), ...
        'mailto must still be sent to OpenAlex');
end

metaFiles = dir(fullfile(runRoot, '**', 'run_meta.json'));
assert(isscalar(metaFiles), 'run_meta.json was not written');
files = dir(fullfile(runRoot, '**', '*'));
files = files(~[files.isdir]);
for i = 1:numel(files)
    if endsWith(files(i).name, {'.mat', '.xlsx'}), continue; end
    text = fileread(fullfile(files(i).folder, files(i).name));
    assert(~contains(text, "person@example.org") && ~contains(text, "person%40example.org"), ...
        'mailto was written to %s', files(i).name);
end
pause(1.05);   % run folders are named by the second
end

function t_mask()
out = mask_api_key("GET https://api.openalex.org/works?mailto=person%40example.org&api_key=abc&x=1");
assert(out == "GET https://api.openalex.org/works?mailto=***&api_key=***&x=1", 'got %s', out);
end

% ── Helpers ──────────────────────────────────────────────────────────────

function local_cleanup(previousPath, previousKey, previousMailto, warningState, workDir)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
setenv('ANYRESEARCH_OPENALEX_MAILTO', previousMailto);
warning(warningState);
for name = ["ar_stub_mode", "ar_stub_log"]
    if isappdata(0, char(name)), rmappdata(0, char(name)); end
end
if isfolder(workDir), rmdir(char(workDir), 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_mailto_not_recorded_smoke."
    "url = string(url);"
    "setappdata(0, 'ar_stub_log', [getappdata(0, 'ar_stub_log'); url]);"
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
    "if contains(url, ""/works?"")"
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
