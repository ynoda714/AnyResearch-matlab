function test_app_arxiv_and_batch_args_smoke()
%TEST_APP_ARXIV_AND_BATCH_ARGS_SMOKE  The screen and the code offer the same choices.
%
%   arXiv could only be turned on from code, and the batch could not set requireAbstract or
%   maxRecords at all. (docs/dev/v2_plan.md, A3.) webread is shadowed by a stub, so no
%   network access and no API credits are used.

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
listPath = fullfile(tmp, "list.csv");
writelines(["account,openalex_institution_id,include"; "Alpha University,I1,1"], listPath);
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

%% Case 1: the arXiv box exists, is off, and says when arXiv is left out
assert(~logical(app.UseArxivCheckBox.Value), "Case1: arXiv must be off by default");
tooltip = strjoin(string(app.UseArxivCheckBox.Tooltip), " ");
assert(contains(tooltip, "country") && contains(tooltip, "institution"), "Case1: tooltip was '%s'", tooltip);
assert(~app.getSearchOptionsForTesting().useArxiv, "Case1: the option must be off");
fprintf("[PASS] Case1: arXiv box, off by default\n");

%% Case 2: off -> arXiv is not queried
app.CountryCodeEditField.Value = '';
local_search(app);
assert(~any(contains(local_urls(), "arxiv.org")), "Case2: arXiv was queried although off");
fprintf("[PASS] Case2: off means no arXiv query\n");

%% Case 3: on without conditions -> arXiv is queried
app.UseArxivCheckBox.Value = true;
local_search(app);
assert(any(contains(local_urls(), "arxiv.org")), "Case3: arXiv was not queried, status '%s'", app.StatusLabel.Text);
assert(~contains(string(app.StatusLabel.Text), "arXiv not added"), "Case3: status was '%s'", app.StatusLabel.Text);
fprintf("[PASS] Case3: on means arXiv is queried\n");

%% Case 4: on with a country -> not queried, and the status says why
app.CountryCodeEditField.Value = 'JP';
local_search(app);
assert(~any(contains(local_urls(), "arxiv.org")), "Case4: arXiv cannot satisfy a country");
status = string(app.StatusLabel.Text);
assert(contains(status, "arXiv not added") && contains(status, "country"), "Case4: status was '%s'", status);
fprintf("[PASS] Case4: the reason for leaving arXiv out is shown\n");

%% Case 5: the batch takes requireAbstract (dry run shows the filter)
batchRoot = fullfile(tmp, "batch");
evalc(['r = run_batch_from_institutions_list(listPath, "control", "", "", ' ...
    'batchRootDir=batchRoot, dryRun=true);']);
assert(contains(local_filter(r), "has_abstract:true"), "Case5: the default must still require an abstract");
pause(1.05);
evalc(['r = run_batch_from_institutions_list(listPath, "control", "", "", ' ...
    'batchRootDir=batchRoot, dryRun=true, requireAbstract=false);']);
assert(~contains(local_filter(r), "has_abstract"), "Case5: requireAbstract=false was not used");
fprintf("[PASS] Case5: the batch takes requireAbstract\n");

%% Case 6: the batch takes maxRecords, per institution
pause(1.05);
evalc('r = run_batch_from_institutions_list(listPath, "control", "", "", batchRootDir=batchRoot, maxRecords=1);');
summary = local_summary(r);
assert(summary.rows_fetched(1) == 1, "Case6: rows_fetched was %d (%s)", summary.rows_fetched(1), summary.status(1));
try
    evalc('run_batch_from_institutions_list(listPath, "control", "", "", batchRootDir=batchRoot, maxRecords=0);');
    error("test:noError", "Case6: maxRecords=0 must be refused");
catch err
    assert(strcmp(err.identifier, "run_batch_from_institutions_list:InvalidInput"), "Case6: got %s", err.identifier);
end
fprintf("[PASS] Case6: the batch takes maxRecords\n");

%% Case 7: the batch script shows both
script = fileread(fullfile(projectRoot, 'main_run_batch.m'));
for name = ["requireAbstract", "maxRecords"]
    assert(~isempty(regexp(script, "(?m)^" + name + "\s*=", 'once')), "Case7: main_run_batch.m has no %s line", name);
    assert(contains(script, name + "=" + name), "Case7: main_run_batch.m does not pass %s", name);
end
fprintf("[PASS] Case7: main_run_batch.m shows the new settings\n");

fprintf("Smoke test passed: arXiv box and batch arguments\n");
end

function local_search(app)
pause(1.05);   % run folders are named by the second
setappdata(0, 'ar_a3_urls', strings(0, 1));
evalc('app.runSearchForTesting()');
drawnow;
assert(startsWith(string(app.StatusLabel.Text), "Search complete"), "search failed: '%s'", app.StatusLabel.Text);
end

function urls = local_urls()
urls = getappdata(0, 'ar_a3_urls');
end

function summary = local_summary(result)
summary = readtable(result.summary_csv, TextType="string", Delimiter=",");
end

function filterText = local_filter(result)
summary = local_summary(result);
filterText = summary.filter(1);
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
if isappdata(0, 'ar_a3_urls'), rmappdata(0, 'ar_a3_urls'); end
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
    "% Offline stand-in used only by test_app_arxiv_and_batch_args_smoke."
    "urls = strings(0, 1);"
    "if isappdata(0, 'ar_a3_urls'), urls = getappdata(0, 'ar_a3_urls'); end"
    "setappdata(0, 'ar_a3_urls', [urls; string(url)]);"
    "if contains(string(url), ""arxiv.org"")"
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
