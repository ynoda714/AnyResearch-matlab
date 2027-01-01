function test_app_api_key_notice_smoke()
%TEST_APP_API_KEY_NOTICE_SMOKE  A missing API key is announced at start-up and points to Settings.
%
%   Without a key the first sign was "Search failed" after pressing Run, with no mention of the
%   Settings tab. (docs/dev/v2_plan.md, A9.) Nothing here uses the network.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
envCleanup = onCleanup(@() setenv('ANYRESEARCH_OPENALEX_API_KEY', originalKey));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
cd(app_source_dir(projectRoot));

%% Case 1: with a key the start-up status is unchanged
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
clear AnyResearchApp;
app = AnyResearchApp;
drawnow;
assert(string(app.StatusLabel.Text) == "Ready.", "Case1: status was '%s'", app.StatusLabel.Text);
delete(app.UIFigure);
fprintf("[PASS] Case1: no notice when a key is set\n");

%% Case 2: without a key the start-up status names the Settings tab
setenv('ANYRESEARCH_OPENALEX_API_KEY', '');
app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;
if isfile(fullfile(projectRoot, 'config', 'settings.json'))
    fprintf("[SKIP] Case2: config/settings.json exists, the key cannot be hidden\n");
else
    local_assert_points_to_settings(app, "Case2");
    fprintf("[PASS] Case2: the missing key is announced at start-up\n");
end

%% Case 3: a search, a batch or candidate generation that lacks the key says where to enter it
app.setCountPreviewForTesting(@(~) struct('ok', false, 'total', NaN, 'message', ""));
for id = ["run_pipeline:NoApiKey", "openalex:NoApiKey"]
    app.StatusLabel.Text = 'Ready.';
    app.setSearchRunnerForTesting(@(~) local_fail(id));
    app.QueryEditField.Value = 'control';
    app.runSearchForTesting();
    drawnow;
    local_assert_points_to_settings(app, "Case3 " + id);
end
app.StatusLabel.Text = 'Ready.';
app.setSearchRunnerForTesting(@(~) local_fail("some:other"));
app.runSearchForTesting();
assert(string(app.StatusLabel.Text) == "Search failed.", "Case3: other errors keep their status, was '%s'", app.StatusLabel.Text);
fprintf("[PASS] Case3: a failure without a key points to Settings\n");

fprintf("Smoke test passed: missing API key notice\n");
end

function local_assert_points_to_settings(app, label)
status = string(app.StatusLabel.Text);
assert(contains(status, "API key") && contains(status, "Settings tab"), "%s: status was '%s'", label, status);
end

function result = local_fail(id)
result = [];
error(char(id), 'OpenAlex API key is not configured.');
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
