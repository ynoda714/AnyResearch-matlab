function test_app_arxiv_status_smoke()
%TEST_APP_ARXIV_STATUS_SMOKE  The status line tells what arXiv added or why it did not.
%
%   A failed arXiv fetch only went to the log, and arXiv rows were counted into
%   "N of M works (limit reached)", where M is the OpenAlex match count. webread is
%   shadowed by a stub, so no network access and no API credits are used.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = string(fileparts(fileparts(thisDir)));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

tmp = string(tempname);
stubDir = fullfile(tmp, "stub");
mkdir(stubDir);
local_write_stub(stubDir);
runsRoot = fullfile(projectRoot, "result", "runs");
before = local_dirs(runsRoot);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, tmp, runsRoot, before)); %#ok<NASGU>
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;
app.QueryEditField.Value = 'control';
app.CountryCodeEditField.Value = '';
app.UseArxivCheckBox.Value = true;
app.setLimitAnswerForTesting("limit");

%% Case 1: below the limit, the total includes the arXiv row
app.setCountPreviewForTesting(@(o) struct('ok', true, 'total', 3, 'message', ""));
status = local_search(app);
assert(contains(status, "Search complete: 4 works.") && ~contains(status, "arXiv"), "Case1: status was '%s'", status);
fprintf("[PASS] Case1: below the limit the count is unchanged\n");

%% Case 2: limit reached -> the arXiv rows are counted apart from the OpenAlex matches
app.MaxRecordsField.Value = 3;
app.setCountPreviewForTesting(@(o) struct('ok', true, 'total', 10, 'message', ""));
status = local_search(app);
assert(contains(status, "3 of 10 works (limit reached), plus 1 from arXiv."), "Case2: status was '%s'", status);
fprintf("[PASS] Case2: arXiv rows are not counted into the limit\n");

%% Case 3: a failed arXiv fetch is shown, and the OpenAlex result is kept
setappdata(0, 'ar_arxiv_down', true);
status = local_search(app);
assert(contains(status, "3 of 10 works (limit reached)") && ~contains(status, "from arXiv"), ...
    "Case3: status was '%s'", status);
assert(contains(status, "(arXiv not added: arXiv is down for this test)"), "Case3: status was '%s'", status);
assert(local_arxiv_step(status) == "error", "Case3: arxiv_fetch was '%s'", local_arxiv_step(status));
fprintf("[PASS] Case3: the arXiv failure is shown\n");

%% Case 4: a successful fetch that adds nothing is not an error
rmappdata(0, 'ar_arxiv_down');
setappdata(0, 'ar_arxiv_empty', true);
status = local_search(app);
assert(~contains(status, "arXiv"), "Case4: status was '%s'", status);
assert(local_arxiv_step(status) == "ok", "Case4: arxiv_fetch was '%s'", local_arxiv_step(status));
fprintf("[PASS] Case4: no added row is recorded as ok\n");

fprintf("Smoke test passed: arXiv status\n");
end

function value = local_arxiv_step(status)
% run_meta.json of the run whose folder the status line names.
runDir = strtrim(extractAfter(status, "Output: "));
meta = jsondecode(fileread(fullfile(runDir, 'logs', 'run_meta.json')));
value = string(meta.steps.arxiv_fetch.status);
end

function status = local_search(app)
pause(1.05);   % run folders are named by the second
evalc('app.runSearchForTesting()');
drawnow;
status = string(app.StatusLabel.Text);
assert(startsWith(status, "Search complete"), "search failed: '%s'", status);
end

function names = local_dirs(root)
names = strings(0, 1);
if isfolder(root)
    entries = dir(root);
    names = string({entries([entries.isdir]).name})';
    names = names(~ismember(names, [".", ".."]));
end
end

function local_cleanup(previousPath, previousKey, warningState, tmp, runsRoot, before)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
if isappdata(0, 'ar_arxiv_down'), rmappdata(0, 'ar_arxiv_down'); end
if isappdata(0, 'ar_arxiv_empty'), rmappdata(0, 'ar_arxiv_empty'); end
for name = setdiff(local_dirs(runsRoot), before)'
    rmdir(fullfile(runsRoot, name), 's');
end
if isfolder(tmp), rmdir(tmp, 's'); end
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_app_arxiv_status_smoke."
    "if contains(string(url), ""arxiv.org"")"
    "    if isappdata(0, 'ar_arxiv_down'), error('test:arxivDown', 'arXiv is down for this test'); end"
    "    if isappdata(0, 'ar_arxiv_empty'), out = '<feed><opensearch:totalResults>0</opensearch:totalResults></feed>'; return; end"
    "    out = ['<feed><opensearch:totalResults>1</opensearch:totalResults><entry>' ..."
    "        '<id>http://arxiv.org/abs/2501.00001v1</id><title>Preprint</title><summary>Text</summary>' ..."
    "        '<published>2025-01-10T00:00:00Z</published><author><name>B. Author</name></author></entry></feed>'];"
    "    return;"
    "end"
    "inst = struct('id', ""https://openalex.org/I1"", 'display_name', ""Alpha University"", 'country_code', ""JP"");"
    "if contains(string(url), ""filter=openalex:"")"
    "    payload = struct('results', {{inst}});"
    "else"
    "    authorship = struct('author_position', ""first"", 'author', struct('display_name', ""A. Author""), ..."
    "        'institutions', {{inst}});"
    "    works = cell(1, 3);"
    "    for k = 1:3"
    "        works{k} = struct('id', ""https://openalex.org/W"" + k, 'display_name', ""Work "" + k, ..."
    "            'publication_year', 2025, 'publication_date', ""2025-01-15"", 'cited_by_count', k, ..."
    "            'authorships', {{authorship}});"
    "    end"
    "    payload = struct('meta', struct('count', 3, 'next_cursor', []), 'results', {works});"
    "end"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
