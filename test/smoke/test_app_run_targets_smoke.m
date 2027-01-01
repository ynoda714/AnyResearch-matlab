function test_app_run_targets_smoke()
%TEST_APP_RUN_TARGETS_SMOKE  Batch Step 4 says which institutions and which list will run.
%
%   The run step showed only the query and dates, so the user could not tell what Run batch
%   was about to search. (docs/dev/v2_plan.md, N6.) Nothing here uses the network.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));

tmp = string(tempname);
mkdir(tmp);
tmpCleanup = onCleanup(@() rmdir(tmp, "s"));
listPath = fullfile(tmp, "list.csv");
candidatePath = fullfile(tmp, "institutions_candidate.csv");
header = "account,openalex_institution_id,include";
writelines([header; "Alpha University,I1,1"; "Alpha University,I2,1"; "Beta Institute,I3,1"; ...
    "Gamma College,I4,0"], listPath);

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;

%% Case 1: the run step names the institutions, the list and what is left out
app.setBatchPathsForTesting(candidatePath, listPath);
app.setBatchStepForTesting(4);
shown = string(app.RunTargetsLabel.Text);
text = strjoin(shown(:), newline);
assert(contains(text, "Institutions to search: 2"), "Case1: text was '%s'", text);
assert(contains(text, "Alpha University, Beta Institute"), "Case1: text was '%s'", text);
assert(contains(text, listPath), "Case1: the list path is missing: '%s'", text);
assert(contains(text, "Not searched (no included row): Gamma College"), "Case1: text was '%s'", text);
fprintf("[PASS] Case1: institutions, list and left-out accounts are shown\n");

%% Case 2: an edited list is read again when the step is shown
writelines([header; "Delta School,I5,1"], listPath);
app.setBatchStepForTesting(1);
app.setBatchStepForTesting(4);
text = local_text(app);
assert(contains(text, "Institutions to search: 1") && contains(text, "Delta School") ...
    && ~contains(text, "Alpha") && ~contains(text, "Not searched"), "Case2: text was '%s'", text);
fprintf("[PASS] Case2: the list is read again\n");

%% Case 3: a long list is shortened, the tooltip has every name
rows = compose("School %02d,I%d,1", (1:12)', (101:112)');
writelines([header; rows], listPath);
app.setBatchStepForTesting(4);
text = local_text(app);
assert(contains(text, "Institutions to search: 12") && contains(text, "School 10") ...
    && contains(text, "and 2 more") && ~contains(text, "School 11"), "Case3: text was '%s'", text);
tooltip = strjoin(string(app.RunTargetsLabel.Tooltip), newline);
assert(contains(tooltip, "School 11") && contains(tooltip, "School 12"), "Case3: tooltip was '%s'", tooltip);
fprintf("[PASS] Case3: a long list is shortened\n");

%% Case 4: nothing to search, unreadable list and no list are all said plainly
writelines([header; "Gamma College,I4,0"], listPath);
app.setBatchStepForTesting(4);
text = local_text(app);
assert(contains(text, "Institutions to search: 0") && contains(text, "Gamma College"), "Case4: text was '%s'", text);
writelines(["foo,bar"; "1,2"], listPath);
app.setBatchStepForTesting(4);
assert(contains(local_text(app), "cannot be read"), "Case4: text was '%s'", local_text(app));
app.setBatchPathsForTesting(candidatePath, "");
app.setBatchStepForTesting(4);
assert(contains(local_text(app), "No institutions list"), "Case4: text was '%s'", local_text(app));
fprintf("[PASS] Case4: problems with the list are shown\n");

fprintf("Smoke test passed: run targets on Step 4\n");
end

function text = local_text(app)
shown = string(app.RunTargetsLabel.Text);
text = strjoin(shown(:), newline);
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
