function test_app_include_checkbox_smoke()
%TEST_APP_INCLUDE_CHECKBOX_SMOKE  Batch Step 2: include is a checkbox, and the CSV stays 1 / 0.
%
%   include was a number cell, so switching a row meant typing 1 or 0. (docs/dev/v2_plan.md, N4.)

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));
app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;

candidatePath = string(tempname) + "_candidate.csv";
fileCleanup = onCleanup(@() local_delete_file(candidatePath));
app.setBatchPathsForTesting(candidatePath, string(tempname) + "_reviewed.csv");
variableNames = {'account','openalex_institution_id','display_name','country_code', ...
    'works_count','include','role','note','status'};
candidates = table( ...
    ["Nagoya University"; "Nagoya University"; "Old Institute"], ...
    ["I111"; "I222"; "I444"], ...
    ["Nagoya University"; "Nagoya University Hospital"; "Old Institute"], ...
    repmat("JP", 3, 1), [3; 2; 1], [1; 0; NaN], repmat("", 3, 1), repmat("", 3, 1), ...
    repmat("found", 3, 1), 'VariableNames', variableNames);
writetable(candidates, candidatePath);
app.loadCandidateReviewForTesting();
app.MainTabGroup.SelectedTab = app.BatchTab;
app.setBatchStepForTesting(2);
drawnow;

column = find(string(app.CandidateTable.ColumnName(:))' == "include", 1);

%% Case 1: every include cell is a logical value (drawn as a checkbox); blank means off
local_assert_checks(app, column, [true; false; false], "Case1");
fprintf("[PASS] Case1: include loads as checkboxes\n");

%% Case 2: clicking a checkbox switches the row
testCase = matlab.uitest.TestCase.forInteractiveUse;
testCase.choose(app.CandidateTable, [1 column], false);
testCase.choose(app.CandidateTable, [2 column], true);
drawnow;
local_assert_checks(app, column, [false; true; false], "Case2");
fprintf("[PASS] Case2: a click toggles include\n");

%% Case 3: the CSV keeps 1 / 0
app.setMissingAccountsAnswerForTesting("continue");
app.reviewCandidatesForTesting();
lines = readlines(candidatePath);
saved = readtable(candidatePath, TextType="string");
assert(isnumeric(saved.include) && isequal(saved.include, [0; 1; 0]), "Case3: saved include was wrong");
assert(~any(contains(lower(lines), ["true", "false"])), "Case3: the CSV must hold 1 / 0, not true / false");
fprintf("[PASS] Case3: the CSV holds 1 / 0\n");

%% Case 4: Include all / Include none keep the checkboxes
local_click(app.IncludeAllButton);
local_assert_checks(app, column, [true; true; true], "Case4 all");
local_click(app.IncludeNoneButton);
local_assert_checks(app, column, [false; false; false], "Case4 none");
fprintf("[PASS] Case4: the bulk buttons keep the checkboxes\n");

fprintf("Smoke test passed: include checkboxes\n");
end

function local_assert_checks(app, column, expected, label)
cells = app.CandidateTable.Data(:, column);
assert(all(cellfun(@islogical, cells)), "%s: every include cell must be logical", label);
assert(isequal(cell2mat(cells), expected), "%s: include was [%s]", label, num2str(cell2mat(cells)'));
end

function local_click(button)
callback = button.ButtonPushedFcn;
callback(button, []);
drawnow;
end

function local_delete_file(path)
if isfile(path); delete(path); end
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
