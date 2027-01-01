function test_app_save_failure_smoke()
%TEST_APP_SAVE_FAILURE_SMOKE  Batch Step 2 and 3 say on screen when a file cannot be written.
%
%   With the CSV open elsewhere the error only reached the Command Window and the screen did not
%   change. (docs/dev/v2_plan.md, A10.) A read-only file stands in for a locked one.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
addpath(fullfile(projectRoot, 'src', 'openalex'));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));
app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;

candidatePath = string(tempname) + "_candidate.csv";
blockerPath = string(tempname) + "_blocker.txt";
fileCleanup = onCleanup(@() local_delete_files([candidatePath, blockerPath]));
candidates = table("Nagoya University", "I111", "Nagoya University", "JP", 3, 1, "", "", "found", ...
    'VariableNames', {'account','openalex_institution_id','display_name','country_code', ...
    'works_count','include','role','note','status'});
writetable(candidates, candidatePath);
writelines("not a folder", blockerPath);
app.setBatchPathsForTesting(candidatePath, string(tempname) + "_reviewed.csv");
app.loadCandidateReviewForTesting();
app.setBatchStepForTesting(2);
drawnow;

%% Case 1: Step 2 cannot write the candidate CSV
fileattrib(candidatePath, '-w');
app.reviewCandidatesForTesting();
drawnow;
local_assert_reported(app, "Case1");
assert(app.BatchReviewPanel.Visible == "on" && app.BatchPromotePanel.Visible == "off", ...
    "Case1: an unsaved review must stay on Step 2");
fprintf("[PASS] Case1: a failed save in Step 2 is shown\n");

%% Case 2: Step 3 cannot write the candidate CSV
app.setBatchStepForTesting(3);
app.setSaveListAnswerForTesting(string(tempname) + "_list.csv");
app.StatusLabel.Text = 'Ready.';
app.promoteCandidatesForTesting();
drawnow;
local_assert_reported(app, "Case2");
assert(app.BatchPromotePanel.Visible == "on", "Case2: stay on Step 3");
fprintf("[PASS] Case2: a failed save before promotion is shown\n");

%% Case 3: Step 3 cannot write the destination list
fileattrib(candidatePath, '+w');
app.setSaveListAnswerForTesting(fullfile(blockerPath, "institutions.csv"));
app.StatusLabel.Text = 'Ready.';
app.promoteCandidatesForTesting();
drawnow;
local_assert_reported(app, "Case3");
assert(app.BatchPromotePanel.Visible == "on" && app.BatchRunPanel.Visible == "off", "Case3: stay on Step 3");
fprintf("[PASS] Case3: a failed promotion is shown\n");

fprintf("Smoke test passed: save failures are shown\n");
end

function local_assert_reported(app, label)
status = string(app.StatusLabel.Text);
assert(contains(lower(status), "could not save"), "%s: status was '%s'", label, status);
end

function local_delete_files(paths)
for p = paths
    if isfile(p)
        fileattrib(p, '+w');
        delete(p);
    end
end
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
