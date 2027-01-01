function test_app_developer_labels_smoke()
%TEST_APP_DEVELOPER_LABELS_SMOKE  No developer terms on screen; Settings shows whether a key is set.
%
%   "Layer 0/2/3" is the project's internal vocabulary. The Settings tab could save a key but
%   never said whether one was already in use. (docs/dev/v2_plan.md, N7.) Nothing here uses
%   the network.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
envCleanup = onCleanup(@() setenv('ANYRESEARCH_OPENALEX_API_KEY', originalKey));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
cd(app_source_dir(projectRoot));

tmpDir = string(tempname);
mkdir(tmpDir);
tmpCleanup = onCleanup(@() rmdir(tmpDir, "s"));

envKey = "OFFLINE_STUB_ENV_KEY";
setenv('ANYRESEARCH_OPENALEX_API_KEY', char(envKey));
clear AnyResearchApp;
app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;

%% Case 1: no component shows the word "Layer"
shown = local_shown_texts(app);
offending = shown(~cellfun(@isempty, regexpi(cellstr(shown), '\<layers?\>', 'once')));
assert(isempty(offending), "Case1: developer term on screen: %s", strjoin(offending, " | "));
fprintf("[PASS] Case1: no 'Layer' on screen\n");
helpText = string(app.SettingsHelpLabel.Text);
assert(~contains(helpText, "mechanism") && contains(helpText, "ANYRESEARCH_OPENALEX_API_KEY") ...
    && contains(helpText, "instead of"), "Case1: settings help was '%s'", helpText);
fprintf("[PASS] Case1: the settings help is written for users\n");

%% Case 2: a key from the environment variable is reported without its value
local_assert_status(app, "environment variable", envKey, "Case2");
fprintf("[PASS] Case2: a key from the environment variable is reported\n");
delete(app.UIFigure);

%% Case 3: without a key the Settings tab says so
setenv('ANYRESEARCH_OPENALEX_API_KEY', '');
app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
app.setSettingsPathForTesting(fullfile(tmpDir, "settings.json"));
drawnow;
local_assert_status(app, "not set", envKey, "Case3");
fprintf("[PASS] Case3: a missing key is reported\n");

%% Case 4: saving a key updates the status and never shows the value
savedKey = "OFFLINE_STUB_SAVED_KEY";
app.ApiKeyEditField.Value = char(savedKey);
app.saveApiKeyForTesting();
drawnow;
local_assert_status(app, "config/settings.json", savedKey, "Case4");
assert(~contains(string(app.ApiKeyStatusLabel.Text), "not set"), "Case4: status still says 'not set'");
fprintf("[PASS] Case4: the saved key is reported without its value\n");

fprintf("Smoke test passed: developer labels and API key status\n");
end

function local_assert_status(app, expected, secretKey, label)
status = string(app.ApiKeyStatusLabel.Text);
assert(contains(status, expected), "%s: status was '%s'", label, status);
assert(~any(contains(local_shown_texts(app), secretKey)), "%s: the key value is shown on screen", label);
end

function texts = local_shown_texts(app)
texts = strings(0, 1);
components = findall(app.UIFigure);
for componentIndex = 1:numel(components)
    component = components(componentIndex);
    for propertyName = ["Name", "Title", "Text", "Tooltip", "Placeholder", "Value", "Items"]
        if ~isprop(component, propertyName)
            continue;
        end
        value = component.(propertyName);
        if ischar(value) || isstring(value) || iscellstr(value)
            value = string(value);
            texts = [texts; value(:)]; %#ok<AGROW>
        end
    end
end
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
