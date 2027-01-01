function test_app_institution_picker_smoke()
%TEST_APP_INSTITUTION_PICKER_SMOKE  Choose institutions from a list when a name matches none.
%
%   The candidates only appeared in an error message, and their IDs had to be typed
%   in by hand. (docs/dev/v2_plan.md, B1.) webread is shadowed by a stub and the search
%   itself is replaced, so no network access and no API credits are used.
%
%   Interface:
%     When a search has a first-author institution name and no ID, and the name selects
%     no institution (none matches, or several share it), a modal uifigure opens before
%     anything is counted or fetched:
%       uilabel Tag 'InstitutionPickerMessage'   why the list is shown
%       uitable Tag 'InstitutionCandidates'      columns: select (logical, editable,
%                                                initially false), name, ID, country, relation
%       uibutton Tag 'InstitutionPickerConfirm'  disabled until a row is selected
%       uibutton Tag 'InstitutionPickerCancel'
%     Confirm writes the selected IDs, joined with "|", into the ID field and searches.
%     Cancel or closing the window searches nothing and leaves the fields unchanged.
%     app.setInstitutionPickerDriverForTesting(fn): fn(figure) is called instead of
%     waiting for the user. The window is deleted afterwards.

thisDir = fileparts(mfilename('fullpath'));
projectRoot = string(fileparts(fileparts(thisDir)));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));
for d = ["util", "config", "openalex", "pipeline"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

tmp = string(tempname);
stubDir = fullfile(tmp, "stub");
mkdir(stubDir);
local_write_stub(stubDir);

previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, tmp)); %#ok<NASGU>
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;
app.QueryEditField.Value = 'control';
log = containers.Map();
app.setCountPreviewForTesting(@(o) local_preview(log, o));
app.setSearchRunnerForTesting(@(o) local_runner(log, o, tmp));

%% Case 1: a name that matches -> no window, search as before
local_reset(app, log, 'Alpha University');
app.setInstitutionPickerDriverForTesting(@(fig) local_drive(log, fig, "confirm", 1));
local_search(app);
assert(~isKey(log, 'shown') && log('runs') == 1, "Case1: a matching name must search without a window");
assert(isempty(app.InstitutionIdEditField.Value), "Case1: the ID field must stay empty");
fprintf("[PASS] Case1: matching name\n");

%% Case 2: an ID -> no lookup and no window
local_reset(app, log, 'Old Name University');
app.InstitutionIdEditField.Value = 'I1';
local_search(app);
assert(~isKey(log, 'shown') && log('runs') == 1 && local_lookups() == 0, "Case2: an ID must be used as is");
fprintf("[PASS] Case2: ID given\n");

%% Case 3: no match -> candidates are listed, the chosen IDs are searched
local_reset(app, log, 'Old Name University');
app.setInstitutionPickerDriverForTesting(@(fig) local_drive(log, fig, "confirm", [1 2]));
local_search(app);
assert(isKey(log, 'shown'), "Case3: the window did not open");
data = log('data');
assert(width(data) == 5 && height(data) == 2, "Case3: table was %d x %d", height(data), width(data));
assert(~any(local_selected(data)), "Case3: nothing may be selected in advance");
assert(isequal(string(data{:, 3}), ["I2"; "I3"]), "Case3: IDs were %s", strjoin(string(data{:, 3}), ", "));
assert(string(data{1, 2}) == "New Name University" && string(data{1, 4}) == "JP" ...
    && contains(string(data{1, 5}), "another name"), "Case3: first row was wrong");
assert(contains(log('message'), "Old Name University"), "Case3: message was '%s'", log('message'));
assert(~log('enabledBefore') && log('enabledAfter'), "Case3: confirm must be enabled by a selection only");
assert(~isgraphics(log('figure')), "Case3: the window must be closed");
assert(string(app.InstitutionIdEditField.Value) == "I2|I3", "Case3: ID field was '%s'", app.InstitutionIdEditField.Value);
assert(log('runs') == 1 && log('runnerId') == "I2|I3", "Case3: the search must use the chosen IDs");
assert(log('previewId') == "I2|I3", "Case3: the count preview must use the chosen IDs");
fprintf("[PASS] Case3: choose from the candidates\n");

%% Case 4: cancel, and closing the window -> nothing is counted or searched
for action = ["cancel", "close"]
    local_reset(app, log, 'Old Name University');
    app.setInstitutionPickerDriverForTesting(@(fig) local_drive(log, fig, action, 1));
    local_search(app);
    assert(isKey(log, 'shown') && log('runs') == 0 && ~isKey(log, 'previewId'), "Case4 (%s): searched", action);
    assert(isempty(app.InstitutionIdEditField.Value), "Case4 (%s): the ID field changed", action);
    assert(~isgraphics(log('figure')), "Case4 (%s): the window is still open", action);
    assert(contains(string(app.StatusLabel.Text), "cancelled"), "Case4 (%s): status '%s'", action, app.StatusLabel.Text);
    assert(strcmp(app.SearchRunButton.Enable, 'on'), "Case4 (%s): the screen must be idle", action);
end
fprintf("[PASS] Case4: cancel and close\n");

%% Case 5: several institutions share the name; a country that leaves one needs no window
local_reset(app, log, 'Twin College');
app.setInstitutionPickerDriverForTesting(@(fig) local_drive(log, fig, "confirm", 2));
local_search(app);
assert(isKey(log, 'shown') && contains(log('message'), "Several institutions"), "Case5: ambiguity was not shown");
assert(log('runnerId') == "I61", "Case5: searched '%s'", log('runnerId'));
local_reset(app, log, 'Twin College');
app.CountryCodeEditField.Value = 'JP';
local_search(app);
assert(~isKey(log, 'shown') && log('runs') == 1, "Case5: the country already leaves one");
fprintf("[PASS] Case5: same name\n");

%% Case 6: a seed search asks in the same way
local_reset(app, log, 'Old Name University');
app.SeedIdEditField.Value = 'W100';
app.setInstitutionPickerDriverForTesting(@(fig) local_drive(log, fig, "confirm", 1));
local_search(app);
assert(isKey(log, 'shown') && log('runs') == 1 && log('runnerId') == "I2", "Case6: seed search");
fprintf("[PASS] Case6: seed search\n");

fprintf("Smoke test passed: institution picker\n");
end

function local_search(app)
out = evalc('app.runSearchForTesting(); drawnow;');
assert(~contains(out, 'onCleanup'), 'the search printed a clean-up error:\n%s', out);
end

function local_reset(app, log, name)
remove(log, keys(log));
log('runs') = 0;
app.InstitutionEditField.Value = name;
app.InstitutionIdEditField.Value = '';
app.SeedIdEditField.Value = '';
app.CountryCodeEditField.Value = '';
setappdata(0, 'ar_b1_lookups', 0);
end

function n = local_lookups()
n = getappdata(0, 'ar_b1_lookups');
end

function selected = local_selected(data)
selected = data{:, 1};
if iscell(selected), selected = cell2mat(selected); end
selected = logical(selected);
end

function local_drive(log, fig, action, rows)
tbl = findall(fig, 'Tag', 'InstitutionCandidates');
confirm = findall(fig, 'Tag', 'InstitutionPickerConfirm');
cancel = findall(fig, 'Tag', 'InstitutionPickerCancel');
message = findall(fig, 'Tag', 'InstitutionPickerMessage');
log('shown') = true;
log('figure') = fig;
log('data') = tbl.Data;
log('message') = strjoin(string(message.Text), " ");
log('enabledBefore') = strcmp(confirm.Enable, 'on');
switch action
    case "confirm"
        data = tbl.Data;
        for r = rows
            if iscell(data), data{r, 1} = true; else, data{r, 1} = true; end
        end
        tbl.Data = data;
        tbl.CellEditCallback(tbl, []);
        log('enabledAfter') = strcmp(confirm.Enable, 'on');
        confirm.ButtonPushedFcn(confirm, []);
    case "cancel"
        cancel.ButtonPushedFcn(cancel, []);
    case "close"
        close(fig);
end
end

function preview = local_preview(log, options)
log('previewId') = string(options.firstAuthorInstitutionId);
preview = struct('ok', true, 'total', 1, 'message', "");
end

function result = local_runner(log, options, tmp)
log('runs') = log('runs') + 1;
log('runnerId') = string(options.firstAuthorInstitutionId);
result = struct('rows_fetched', 1, 'run_dir', tmp);
end

function local_cleanup(previousPath, previousKey, warningState, tmp)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
if isappdata(0, 'ar_b1_lookups'), rmappdata(0, 'ar_b1_lookups'); end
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
    "% Offline stand-in used only by test_app_institution_picker_smoke."
    "url = string(url);"
    "assert(contains(url, ""/institutions?search=""), 'unexpected request');"
    "setappdata(0, 'ar_b1_lookups', getappdata(0, 'ar_b1_lookups') + 1);"
    "inst = @(id, name, country, other) struct('id', ""https://openalex.org/"" + id, 'display_name', name, ..."
    "    'country_code', country, 'type', ""education"", 'lineage', {cellstr(""https://openalex.org/"" + id)}, ..."
    "    'associated_institutions', {{}}, 'display_name_alternatives', {cellstr(other)});"
    "if contains(url, ""Alpha"")"
    "    results = {inst(""I1"", ""Alpha University"", ""JP"", ""AU"")};"
    "elseif contains(url, ""Twin"")"
    "    results = {inst(""I60"", ""Twin College"", ""JP"", ""TC""), inst(""I61"", ""Twin College"", ""US"", ""TC"")};"
    "else"
    "    results = {inst(""I2"", ""New Name University"", ""JP"", ""Old Name University""), ..."
    "        inst(""I3"", ""Old Name Institute of Arts"", ""JP"", ""ONIA"")};"
    "end"
    "out = jsondecode(jsonencode(struct('results', {results})));"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
