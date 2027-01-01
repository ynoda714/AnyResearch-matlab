function test_app_limit_question_smoke()
%TEST_APP_LIMIT_QUESTION_SMOKE  The "too many matches" dialog says what the count means.
%
%   With a first-author institution, the count comes from before the first-author filter, and
%   works that are not fetched are never checked. The dialog said neither.
%   (docs/dev/v2_plan.md, N3.) Nothing here uses the network or opens a dialog.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;
app.setCountPreviewForTesting(@(~) struct('ok', true, 'total', 2407, 'message', ""));
app.setSearchRunnerForTesting(@(~) error("test:notExpected", "the search must not run"));
app.setLimitAnswerForTesting("cancel");
app.QueryEditField.Value = 'control';

%% Case 1: no institution -> the plain question
question = local_ask(app, "", "");
assert(contains(question, "2407 works match") && ~contains(question, "first-author"), ...
    "Case1: question was '%s'", question);
fprintf("[PASS] Case1: without an institution the question is unchanged\n");

%% Case 2: an institution by name or by ID -> the count and the unchecked rest are explained
for institution = ["Example University", ""; "", "I123"]'
    question = local_ask(app, institution(1), institution(2));
    assert(contains(question, "2407") && contains(question, "before the first-author filter"), ...
        "Case2: question was '%s'", question);
    assert(contains(question, "not fetched are not checked"), "Case2: question was '%s'", question);
end
fprintf("[PASS] Case2: with an institution the dialog explains the count\n");

fprintf("Smoke test passed: result limit question\n");
end

function question = local_ask(app, institutionName, institutionId)
app.InstitutionEditField.Value = char(institutionName);
app.InstitutionIdEditField.Value = char(institutionId);
app.runSearchForTesting();
drawnow;
question = string(app.getLimitQuestionForTesting());
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
