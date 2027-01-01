function test_excel_config_run_info_smoke()
%TEST_EXCEL_CONFIG_RUN_INFO_SMOKE  The Config sheet holds the hit count and a project-relative run folder.
%
%   The app runs the search with showCountPreview=false, so total_hits stayed empty in Excel,
%   and run_dir was an absolute path that shows the user name. (docs/dev/v2_plan.md, N2.)
%   webread is shadowed by a stub, so no network access and no API credits are used.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = string(fileparts(fileparts(thisDir)));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

stubDir = string(tempname);
mkdir(stubDir);
local_write_stub(stubDir);
% The run folder must be inside the project for the relative path to apply.
[~, unique] = fileparts(tempname);
runRoot = fullfile(projectRoot, "result", "test_" + string(unique));

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, [stubDir, runRoot])); %#ok<NASGU>
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');
local_set_response(1234, true);

%% Case 1: a run without the count preview (as the app does) still records the API hit count
evalc(['result = run_pipeline("matlab", "", "", showCountPreview=false, ' ...
    'saveRawResponses=false, runRootDir=runRoot);']);
assert(isfile(result.search_results_xlsx), "Case1: no Excel file was written");
[totalHits, runDir] = local_read_config(result.search_results_xlsx);
assert(isequal(totalHits, 1234), "Case1: total_hits was '%s'", string(totalHits));
fprintf("[PASS] Case1: total_hits is filled without the count preview\n");

%% Case 2: run_dir is relative to the project root
runDir = replace(string(runDir), "\", "/");
assert(startsWith(runDir, "result/test_"), "Case2: run_dir was '%s'", runDir);
fprintf("[PASS] Case2: run_dir is project-relative\n");

%% Case 3: a folder outside the project keeps its full path
outside = fullfile(string(tempdir), "outside_run");
spec = excel_write_config(table(), struct('run_dir', outside));
shown = string(spec.data{strcmp(spec.data(:, 1), 'run_dir'), 2});
assert(replace(shown, "\", "/") == replace(outside, "\", "/"), "Case3: run_dir was '%s'", shown);
fprintf("[PASS] Case3: an outside folder is left as it is\n");

%% Case 4: a run with no matches still records the conditions and a count of zero
local_set_response(0, false);
config = local_run_empty(runRoot, "");
assert(isequal(config("total_hits"), 0), "Case4: total_hits was '%s'", string(config("total_hits")));
for key = ["query", "from_date", "to_date", "filter"]
    assert(string(config(key)) ~= "(not set)", "Case4: %s was not recorded", key);
end
fprintf("[PASS] Case4: an empty result records its conditions\n");

%% Case 5: works matched but none by the named first-author institution
local_set_response(1234, true);
config = local_run_empty(runRoot, "I999");
assert(isequal(config("rows_fetched"), 0), "Case5: rows_fetched was '%s'", string(config("rows_fetched")));
assert(isequal(config("total_hits"), 1234), "Case5: total_hits was '%s'", string(config("total_hits")));
fprintf("[PASS] Case5: the count survives when the institution filter drops every work\n");

fprintf("Smoke test passed: Excel Config run information\n");
end

function config = local_run_empty(runRoot, institutionId)
pause(1.05);   % run folders are named by the second
evalc(['result = run_pipeline("matlab", "2025-01-01", "2025-12-31", showCountPreview=false, ' ...
    'firstAuthorInstitutionId=institutionId, saveRawResponses=false, runRootDir=runRoot);']);
assert(isfile(result.search_results_xlsx), "no Excel file was written");
cells = readcell(result.search_results_xlsx, Sheet="Config");
config = containers.Map(cellstr(string(cells(:, 1))), cells(:, 2), "UniformValues", false);
end

function local_set_response(count, hasWork)
setappdata(0, 'ar_config_count', count);
setappdata(0, 'ar_config_has_work', hasWork);
end

function [totalHits, runDir] = local_read_config(xlsxPath)
cells = readcell(xlsxPath, Sheet="Config");
keys = string(cells(:, 1));
totalHits = cells{keys == "total_hits", 2};
runDir = cells{keys == "run_dir", 2};
end

function local_cleanup(previousPath, previousKey, warningState, folders)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
for name = ["ar_config_count", "ar_config_has_work"]
    if isappdata(0, char(name)), rmappdata(0, char(name)); end
end
for folder = folders
    if isfolder(folder), rmdir(char(folder), 's'); end
end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(~, varargin)"
    "% Offline stand-in used only by test_excel_config_run_info_smoke."
    "inst = struct('id', ""https://openalex.org/I1"", 'display_name', ""Example University"");"
    "authorship = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "    'institutions', {{inst}});"
    "work = struct('id', ""https://openalex.org/W1"", 'display_name', ""A work"", 'publication_year', 2025, ..."
    "    'publication_date', ""2025-01-15"", 'cited_by_count', 1, 'authorships', {{authorship}});"
    "if getappdata(0, 'ar_config_has_work'), works = {work}; else, works = {}; end"
    "count = getappdata(0, 'ar_config_count');"
    "out = jsonencode(struct('meta', struct('count', count, 'next_cursor', []), 'results', {works}));"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
