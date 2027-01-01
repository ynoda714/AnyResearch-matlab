function test_app_environment_notice_smoke()
%TEST_APP_ENVIRONMENT_NOTICE_SMOKE  Say on screen what the current environment cannot do.
%
%   Two cases that were silent or ended in an OS error:
%     - the repository has venv/, but MATLAB uses another Python (the PDF fallback engine)
%     - the system cannot open folders (MATLAB Online: "xdg-open: command not found")
%
%   Interfaces used (new):
%     app.setPythonEnvForTesting(info)          info replaces check_python_env() (status, message)
%     app.setCanOpenFoldersForTesting(tf)       replaces the OS check
%   Existing: setFolderOpenerForTesting, onSearchCompleteForTesting

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
keyCleanup = onCleanup(@() setenv('ANYRESEARCH_OPENALEX_API_KEY', originalKey)); %#ok<NASGU>
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir)); %#ok<NASGU>
clear AnyResearchApp;
cd(app_source_dir(projectRoot));

runDir = fullfile(tempdir, "anyresearch_env_" + string(datetime("now", "Format", "yyyyMMdd_HHmmss")));
mkdir(runDir);
tempCleanup = onCleanup(@() local_remove(runDir)); %#ok<NASGU>

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app)); %#ok<NASGU>
drawnow;
mismatch = struct("status", "mismatch", "message", "MATLAB uses X; repository venv: Y");
searchResult = struct("rows_fetched", int32(3), "run_dir", string(runDir));

%% Case 1: turning PDF download on, with text extraction on, reports the unused venv
app.setPythonEnvForTesting(mismatch);
app.EnablePdfTextCheckBox.Value = true;
local_toggle(app.EnablePdfDownloadCheckBox, true);
status = string(app.StatusLabel.Text);
assert(contains(status, "venv"), "Case1: status was '%s'", status);
assert(contains(string(app.EnablePdfTextCheckBox.Tooltip), mismatch.message), ...
    "Case1: the tooltip must carry the full message");
fprintf("[PASS] Case1: unused venv is reported when PDF text extraction becomes active\n");

%% Case 2: the same from the text extraction box
app.StatusLabel.Text = 'Ready.';
local_toggle(app.EnablePdfTextCheckBox, false);
assert(string(app.StatusLabel.Text) == "Ready.", "Case2: nothing to report when extraction is off");
local_toggle(app.EnablePdfTextCheckBox, true);
assert(contains(string(app.StatusLabel.Text), "venv"), "Case2: status was '%s'", app.StatusLabel.Text);
fprintf("[PASS] Case2: the text extraction box reports it too\n");

%% Case 3: nothing is said without a mismatch, or while PDF download is off
for state = ["ok", "no_venv"]
    app.setPythonEnvForTesting(struct("status", state, "message", "unused"));
    app.StatusLabel.Text = 'Ready.';
    local_toggle(app.EnablePdfDownloadCheckBox, true);
    assert(string(app.StatusLabel.Text) == "Ready.", "Case3: %s must stay silent", state);
end
app.setPythonEnvForTesting(mismatch);
app.StatusLabel.Text = 'Ready.';
local_toggle(app.EnablePdfDownloadCheckBox, false);
local_toggle(app.EnablePdfTextCheckBox, true);
assert(string(app.StatusLabel.Text) == "Ready.", "Case3: silent while PDF download is off");
fprintf("[PASS] Case3: silent when there is nothing to fix\n");

%% Case 4: a system that cannot open folders shows the location instead of calling the OS
opened = containers.Map("KeyType", "double", "ValueType", "any");
opened(1) = strings(0, 1);
app.setFolderOpenerForTesting(@(p) local_record(opened, p));
app.setCanOpenFoldersForTesting(false);
app.onSearchCompleteForTesting(searchResult, []);
assert(strcmp(app.OpenOutputButton.Enable, 'on'), "Case4: the button still gives the location");
app.StatusLabel.Text = 'Ready.';
local_click(app);
status = string(app.StatusLabel.Text);
assert(isempty(opened(1)), "Case4: the OS must not be called");
assert(contains(status, runDir) && contains(status, "cannot open folders"), "Case4: status was '%s'", status);
assert(~contains(status, "Could not"), "Case4: this is not a failure; status was '%s'", status);
fprintf("[PASS] Case4: location shown instead of an OS error\n");

%% Case 5: otherwise the folder opens as before
app.setCanOpenFoldersForTesting(true);
local_click(app);
assert(numel(opened(1)) == 1, "Case5: the folder must be opened");
fprintf("[PASS] Case5: unchanged where folders can be opened\n");

fprintf("Smoke test passed: environment notices\n");
end

function local_toggle(box, value)
box.Value = value;
callback = box.ValueChangedFcn;
assert(~isempty(callback), "ValueChangedFcn must be assigned (in startupFcn)");
callback(box, []);
drawnow;
end

function local_record(map, folder)
map(1) = [map(1); string(folder)];
end

function local_click(app)
callback = app.OpenOutputButton.ButtonPushedFcn;
callback(app.OpenOutputButton, []);
drawnow;
end

function local_remove(folder)
if isfolder(folder)
    rmdir(folder, "s");
end
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
