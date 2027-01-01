function test_app_batch_conditions_smoke()
%TEST_APP_BATCH_CONDITIONS_SMOKE  Batch Step 4 sets country, language, Open Access and sort order.
%
%   The app ran every batch with the pipeline's hidden defaults and never said that each
%   institution stops at 1,000 works. (docs/dev/v2_plan.md, A2.) webread is shadowed by a
%   stub, so no network access and no API credits are used.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = string(fileparts(fileparts(thisDir)));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));

tmp = string(tempname);
stubDir = fullfile(tmp, "stub");
mkdir(stubDir);
local_write_stub(stubDir);
listPath = fullfile(tmp, "list.csv");
writelines(["account,openalex_institution_id,include"; "Alpha University,I1,1"], listPath);
batchRoot = fullfile(projectRoot, "result", "batch");
before = local_batch_dirs(batchRoot);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, tmp, batchRoot, before)); %#ok<NASGU>
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;
app.setBatchPathsForTesting(fullfile(tmp, "institutions_candidate.csv"), listPath);
app.setBatchStepForTesting(4);
app.BatchQueryEditField.Value = 'control';

%% Case 1: the fields and their defaults
assert(string(app.BatchCountryEditField.Value) == "", "Case1: no country by default");
assert(string(app.BatchLanguageEditField.Value) == "en", "Case1: language defaults to en");
assert(logical(app.BatchRequireOpenAccessCheckBox.Value), "Case1: Open Access is required by default");
assert(string(app.BatchSortByDropDown.Value) == "cited_by_count:desc", "Case1: most cited first by default");
assert(isequal(string(app.BatchSortByDropDown.Items), string(app.SortByDropDown.Items)), ...
    "Case1: the same sort orders as the Search tab");
limit = strjoin(string(app.BatchLimitLabel.Text), " ");
assert(contains(limit, "1,000") && contains(limit, "per institution"), "Case1: limit text was '%s'", limit);
fprintf("[PASS] Case1: fields, defaults and the limit\n");

%% Case 2: the fields are passed to the run
options = app.getBatchRunOptionsForTesting();
assert(options.filterCountryCode == "" && options.language == "en" && options.requireOpenAccess ...
    && options.sortBy == "cited_by_count:desc", "Case2: defaults were not passed");
app.BatchCountryEditField.Value = ' jp ';
app.BatchLanguageEditField.Value = 'ja';
app.BatchRequireOpenAccessCheckBox.Value = false;
app.BatchSortByDropDown.Value = 'publication_date:desc';
options = app.getBatchRunOptionsForTesting();
assert(options.filterCountryCode == "JP" && options.language == "ja" && ~options.requireOpenAccess ...
    && options.sortBy == "publication_date:desc", "Case2: the chosen values were not passed");
fprintf("[PASS] Case2: the chosen conditions are passed\n");

%% Case 3: a bad country code is refused like on the Search tab
app.BatchCountryEditField.Value = 'Japan';
try
    app.getBatchRunOptionsForTesting();
    error("test:noError", "Case3: 'Japan' must be refused");
catch err
    assert(strcmp(err.identifier, "AnyResearch:invalidCountry"), "Case3: got %s", err.identifier);
end
fprintf("[PASS] Case3: a bad country code is refused\n");

%% Case 4: a dry run from the app really queries with these conditions
app.BatchCountryEditField.Value = 'JP';
app.BatchDryRunCheckBox.Value = true;
evalc('app.runBatchForTesting()');
drawnow;
created = setdiff(local_batch_dirs(batchRoot), before);
assert(isscalar(created), "Case4: no batch folder, status '%s'", app.StatusLabel.Text);
summary = readtable(fullfile(batchRoot, created, "batch_summary.csv"), TextType="string", Delimiter=",");
filterText = summary.filter(1);
assert(contains(filterText, "language:ja") && contains(filterText, "country_code:JP") ...
    && ~contains(filterText, "is_oa"), "Case4: filter was '%s'", filterText);
urls = getappdata(0, 'ar_batch_conditions_urls');
works = urls(contains(urls, "/works?"));
assert(any(contains(works, ["sort=publication_date%3Adesc", "sort=publication_date:desc"])), ...
    "Case4: the sort order was not sent");
fprintf("[PASS] Case4: the dry run uses the conditions\n");

fprintf("Smoke test passed: batch conditions\n");
end

function names = local_batch_dirs(batchRoot)
names = strings(0, 1);
if isfolder(batchRoot)
    entries = dir(batchRoot);
    names = string({entries([entries.isdir]).name})';
    names = names(~ismember(names, [".", ".."]));
end
end

function local_cleanup(previousPath, previousKey, warningState, tmp, batchRoot, before)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
if isappdata(0, 'ar_batch_conditions_urls'), rmappdata(0, 'ar_batch_conditions_urls'); end
for name = setdiff(local_batch_dirs(batchRoot), before)'
    rmdir(fullfile(batchRoot, name), 's');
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
    "% Offline stand-in used only by test_app_batch_conditions_smoke."
    "urls = strings(0, 1);"
    "if isappdata(0, 'ar_batch_conditions_urls'), urls = getappdata(0, 'ar_batch_conditions_urls'); end"
    "setappdata(0, 'ar_batch_conditions_urls', [urls; string(url)]);"
    "if contains(string(url), ""filter=openalex:"")"
    "    hit = struct('id', ""https://openalex.org/I1"", 'display_name', ""Alpha University"", 'country_code', ""JP"");"
    "    payload = struct('results', {{hit}});"
    "else"
    "    payload = struct('meta', struct('count', 7, 'next_cursor', []), 'results', {{}});"
    "end"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
