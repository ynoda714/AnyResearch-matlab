function test_run_args_over_env_smoke()
%TEST_RUN_ARGS_OVER_ENV_SMOKE  Run arguments beat environment variables; run folders are unique (offline).
%
%   ADR-006 D8 and F3. webread is shadowed by a stub, so no network access and no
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

envNames = "ANYRESEARCH_OPENALEX_" + ["API_KEY", "MAILTO", "SEARCH_QUERY", "FILTER", "SORT", ...
    "SEARCH_FIELD", "PER_PAGE", "MAX_PAGES", "MAX_RECORDS", "FIRST_AUTHOR_INSTITUTION", ...
    "FIRST_AUTHOR_FILTER_MODE"];
previousEnv = arrayfun(@(n) string(getenv(n)), envNames);
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, envNames, previousEnv, warningState, workDir));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

fprintf('\n=== test_run_args_over_env_smoke ===\n');
failures = strings(0, 1);
cases = { ...
    'search conditions come from the arguments', @() t_conditions(workDir, envNames); ...
    'count preview uses the arguments too',      @() t_preview(workDir, envNames); ...
    'the API key still comes from the environment', @() t_key(workDir, envNames); ...
    'mailto: argument first, else environment',  @() t_mailto(workDir, envNames); ...
    'a settings file passed directly is still overridden', @() t_direct(workDir, envNames); ...
    'contexts made in the same second differ',   @() t_contexts(workDir); ...
    'runs started in the same second differ',    @() t_runs(workDir, envNames)};

for i = 1:size(cases, 1)
    try
        evalc('feval(cases{i, 2})');
        fprintf('  ok    %s\n', cases{i, 1});
    catch ex
        fprintf('  NG    %s -- %s\n', cases{i, 1}, ex.message);
        failures(end+1, 1) = string(cases{i, 1}); %#ok<AGROW>
    end
end

assert(isempty(failures), 'test_run_args_over_env_smoke: %d of %d cases failed: %s', ...
    numel(failures), size(cases, 1), strjoin(failures, '; '));
fprintf('[PASS] test_run_args_over_env_smoke: %d cases\n', size(cases, 1));
end

% ── Cases ────────────────────────────────────────────────────────────────

function t_conditions(workDir, envNames)
local_set_env(envNames);
setenv('ANYRESEARCH_OPENALEX_SEARCH_QUERY', 'from_env_query');
setenv('ANYRESEARCH_OPENALEX_FILTER', 'language:ja');
setenv('ANYRESEARCH_OPENALEX_SORT', 'publication_date:desc');
setenv('ANYRESEARCH_OPENALEX_PER_PAGE', '7');
setenv('ANYRESEARCH_OPENALEX_MAX_RECORDS', '0');
setenv('ANYRESEARCH_OPENALEX_FIRST_AUTHOR_INSTITUTION', 'Somewhere Else');
setenv('ANYRESEARCH_OPENALEX_FIRST_AUTHOR_FILTER_MODE', 'two_stage');
[result, meta, urls] = local_run(workDir, {'sortBy', "cited_by_count:desc"});
assert(result.rows_fetched == 1, 'rows_fetched is %d', result.rows_fetched);
url = urls(end);
assert(contains(url, "search=matlab"), 'query: %s', url);
assert(contains(url, "filter=" + string(meta.filter)), 'the recorded filter was not sent: %s', url);
assert(contains(url, "sort=cited_by_count:desc"), 'sort: %s', url);
assert(contains(url, "per_page=100") || contains(url, "per-page=100"), 'per page: %s', url);
end

function t_preview(workDir, envNames)
local_set_env(envNames);
setenv('ANYRESEARCH_OPENALEX_FILTER', 'language:ja');
[~, meta, urls] = local_run(workDir, {'showCountPreview', true});
assert(numel(urls) >= 2, 'no preview request');
assert(all(contains(urls, "filter=" + string(meta.filter))), 'a request used another filter');
end

function t_key(workDir, envNames)
local_set_env(envNames);
[~, ~, urls] = local_run(workDir, {});
assert(all(contains(urls, "api_key=OFFLINE_STUB_KEY")), 'the key from the environment was not sent');
end

function t_mailto(workDir, envNames)
local_set_env(envNames);
setenv('ANYRESEARCH_OPENALEX_MAILTO', 'env@example.org');
[~, ~, urls] = local_run(workDir, {});
assert(all(contains(urls, "mailto=env%40example.org")), 'mailto from the environment was lost');
[~, ~, urls] = local_run(workDir, {'mailto', "arg@example.org"});
assert(all(contains(urls, "mailto=arg%40example.org")), 'the mailto argument was overridden');
end

function t_direct(workDir, envNames)
local_set_env(envNames);
settingsPath = fullfile(workDir, 'direct_settings.json');
writelines(jsonencode(struct('openalex', struct('search_query', "matlab", 'filter', "language:en", ...
    'per_page', 100))), settingsPath);
setenv('ANYRESEARCH_OPENALEX_FILTER', 'language:ja');
setappdata(0, 'ar_stub_log', strings(0, 1));
fetch_and_normalize_works(settingsPath, dryRun=true);
urls = getappdata(0, 'ar_stub_log');
assert(all(contains(urls, "filter=language:ja")), 'direct call: %s', strjoin(urls, ' '));
end

function t_contexts(workDir)
root = string(tempname(workDir));
ids = strings(4, 1);
dirs = strings(4, 1);
for i = 1:4
    ctx = create_run_context(root);
    ids(i) = ctx.run_id;
    dirs(i) = ctx.run_dir;
    assert(endsWith(ctx.run_dir, ctx.run_id), 'run_dir does not end with run_id');
    assert(~isempty(regexp(ctx.run_id, '^\d{8}_\d{6}(_\d{2})?$', 'once')), 'run_id %s', ctx.run_id);
end
assert(numel(unique(dirs)) == 4 && numel(unique(ids)) == 4, 'ids: %s', strjoin(ids, ', '));
assert(isequal(ids, sort(ids)), 'name order is not creation order: %s', strjoin(ids, ', '));
end

function t_runs(workDir, envNames)
local_set_env(envNames);
runRoot = string(tempname(workDir));
setappdata(0, 'ar_stub_log', strings(0, 1));
dirs = strings(3, 1);
for i = 1:3
    r = run_pipeline("matlab", "", "", showCountPreview=false, runRootDir=runRoot);
    dirs(i) = r.run_dir;
end
assert(numel(unique(dirs)) == 3, 'runs shared a folder: %s', strjoin(dirs, ', '));
end

% ── Helpers ──────────────────────────────────────────────────────────────

function local_set_env(envNames)
for name = envNames
    setenv(name, '');
end
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
end

function [result, meta, urls] = local_run(workDir, args)
setappdata(0, 'ar_stub_log', strings(0, 1));
if ~any(strcmp(args(1:2:end), 'showCountPreview'))
    args = [{'showCountPreview', false}, args];
end
result = run_pipeline("matlab", "2025-01-01", "2025-12-31", args{:}, runRootDir=string(tempname(workDir)));
meta = jsondecode(fileread(fullfile(result.run_dir, 'logs', 'run_meta.json')));
urls = getappdata(0, 'ar_stub_log');
urls = urls(contains(urls, "/works?"));
assert(~isempty(urls), 'no works request was made');
end

function local_cleanup(previousPath, envNames, previousEnv, warningState, workDir)
path(previousPath);
for i = 1:numel(envNames)
    setenv(envNames(i), previousEnv(i));
end
warning(warningState);
if isappdata(0, 'ar_stub_log'), rmappdata(0, 'ar_stub_log'); end
if isfolder(workDir), rmdir(char(workDir), 's'); end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_run_args_over_env_smoke."
    "url = string(url);"
    "setappdata(0, 'ar_stub_log', [getappdata(0, 'ar_stub_log'); url]);"
    "authorship = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "    'institutions', {{}});"
    "work = struct('id', ""https://openalex.org/W1"", 'display_name', ""Title"", 'publication_year', 2025, ..."
    "    'publication_date', ""2025-01-15"", 'cited_by_count', 1, 'authorships', {{authorship}});"
    "payload = struct('meta', struct('count', 1, 'next_cursor', []), 'results', {{work}});"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
