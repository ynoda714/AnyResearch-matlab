function test_app_run_with_list_smoke()
%TEST_APP_RUN_WITH_LIST_SMOKE  Batch: a loaded list can be run without generating candidates.
%
%   With a reviewed list in hand, the only way to the run step was through candidate
%   generation and promotion. (docs/dev/v2_plan.md, A1.) Nothing here uses the network.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));

tmp = string(tempname);
mkdir(tmp);
tmpCleanup = onCleanup(@() rmdir(tmp, "s"));
listPath = fullfile(tmp, "list.csv");
writelines(["account,openalex_institution_id,include"; "Alpha University,I1,1"], listPath);
candidatePath = fullfile(tmp, "institutions_candidate.csv");

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;
app.setBatchPathsForTesting(candidatePath, "");
app.setBatchStepForTesting(1);

%% Case 1: without a list there is nothing to run
assert(~logical(app.RunWithListButton.Enable), "Case1: the button must be disabled without a list");
fprintf("[PASS] Case1: disabled without a list\n");

%% Case 2: with a loaded list, one press reaches the run step
app.BatchQueryEditField.Value = 'control';
app.setLoadListAnswerForTesting(listPath);
app.loadInstitutionsListForTesting();
assert(logical(app.RunWithListButton.Enable), "Case2: the button must be enabled with a list");
local_press(app.RunWithListButton);
assert(logical(app.BatchRunPanel.Visible), "Case2: the run step must be shown");
assert(string(app.getBatchRunOptionsForTesting().institutionsCsv) == listPath, "Case2: Run Batch must use the list");
assert(~isfile(candidatePath), "Case2: no candidate file may be written");
fprintf("[PASS] Case2: the loaded list goes straight to the run step\n");

%% Case 3: Back returns to Step 1, not to the promote step
local_press(app.BatchBackButton);
assert(logical(app.BatchGeneratePanel.Visible), "Case3: Back must return to Step 1");
assert(~logical(app.BatchBackButton.Enable), "Case3: Back is disabled on Step 1");
fprintf("[PASS] Case3: Back returns to Step 1\n");

%% Case 4: the usual order is unchanged, also after the shortcut was used
app.setBatchStepForTesting(3);
app.setBatchStepForTesting(4);
local_press(app.BatchBackButton);
assert(logical(app.BatchPromotePanel.Visible), "Case4: Back from the usual run step goes to Step 3");
fprintf("[PASS] Case4: the usual Back is unchanged\n");

%% Case 5: a busy run disables the button and restores it according to the list
app.setBatchStepForTesting(1);
seen = containers.Map();
app.setCountPreviewForTesting(@(~) struct('ok', false, 'total', NaN, 'message', ""));
app.setSearchRunnerForTesting(@(~) local_runner(app, seen));
app.QueryEditField.Value = 'control';
app.runSearchForTesting();
assert(seen("enable") == "off", "Case5: the button must be disabled while running");
assert(logical(app.RunWithListButton.Enable), "Case5: enabled again with a list");
app.startNewListForTesting();
app.runSearchForTesting();
assert(~logical(app.RunWithListButton.Enable), "Case5: stays disabled without a list");
fprintf("[PASS] Case5: busy state respects the list\n");

fprintf("Smoke test passed: run with the loaded list\n");
end

function local_press(button)
button.ButtonPushedFcn(button, []);
drawnow;
end

function result = local_runner(app, seen)
seen("enable") = string(app.RunWithListButton.Enable);
result = struct("rows_fetched", int32(0), "run_dir", "stub_run_dir");
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
