function test_batch_missing_accounts_smoke()
%TEST_BATCH_MISSING_ACCOUNTS_SMOKE  An account with no usable row must never drop out silently (offline).
%
%   A batch runs only the rows with include=1 and an institution ID. An account
%   that has none of them used to disappear while the run reported "2/2
%   succeeded" (stage 2c, N1).
%
%   webread is shadowed by a stub, so no network access and no API credits are used.
%
%   Interfaces:
%     list_accounts_without_targets(accounts, ids, include)  -> string column
%     run_batch_from_institutions_list(...).accounts_without_targets
%     app.setMissingAccountsAnswerForTesting("continue" | "back")

thisDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(thisDir));
for d = ["util", "config", "openalex", "adapters", "pipeline", "export", "pdf"]
    addpath(char(fullfile(projectRoot, 'src', d)));
end

workDir = string(tempname);
stubDir = fullfile(workDir, 'stub');
mkdir(stubDir);
local_write_stub(stubDir);
previousKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
previousPath = path;
warningState = warning('off', 'MATLAB:dispatcher:nameConflict');
addpath(char(stubDir));
cleanup = onCleanup(@() local_cleanup(previousPath, previousKey, warningState, workDir));
assert(startsWith(string(which('webread')), stubDir), 'webread stub is not active; refusing to call the network.');

%% 1: which accounts have nothing to run
accounts = ["Beta College"; "Alpha University"; "Alpha University"; "Gamma Institute"; ""];
ids = ["I2"; "I1"; "I11"; ""; "I9"];
include = [0; 1; 0; 1; 0];
missing = list_accounts_without_targets(accounts, ids, include);
assert(isequal(missing, ["Beta College"; "Gamma Institute"]), 'got "%s"', strjoin(missing, ', '));
none = list_accounts_without_targets("Alpha University", "I1", 1);
assert(isempty(none) && isstring(none), 'no account is missing here');
fprintf('[PASS] 1: accounts without an included ID are listed in order\n');

%% 2: the batch reports and warns about them, dry run included
listPath = fullfile(workDir, 'list.csv');
writelines(["account,openalex_institution_id,include"; ...
    "Alpha University,I1,1"; ...
    "Beta College,I2,0"; ...
    "Gamma Institute,,1"], listPath);
log = evalc(['r = run_batch_from_institutions_list(listPath, "control", "", "", ' ...
    'dryRun=true, batchRootDir=fullfile(workDir, "batch"));']);
assert(r.total_institutions == 1, 'only Alpha University can run');
assert(isequal(r.accounts_without_targets, ["Beta College"; "Gamma Institute"]), ...
    'got "%s"', strjoin(r.accounts_without_targets, ', '));
assert(contains(log, 'WARN') && contains(log, 'Beta College') && contains(log, 'Gamma Institute'), ...
    'the log must warn about the accounts that did not run');
fprintf('[PASS] 2: the batch result and log name the accounts that did not run\n');

%% 3: the app asks before saving a review that leaves an account out
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));
app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;

candidatePath = fullfile(workDir, 'candidate.csv');
T = table(["Alpha University"; "Beta College"], ["I1"; "I2"], ["Alpha University"; "Beta State"], ...
    ["JP"; "JP"], [10; 20], [1; 0], ["main"; ""], [""; ""], ["found"; "found"], ...
    'VariableNames', {'account', 'openalex_institution_id', 'display_name', 'country_code', ...
    'works_count', 'include', 'role', 'note', 'status'});
writetable(T, candidatePath);
app.setBatchPathsForTesting(candidatePath, fullfile(workDir, 'reviewed.csv'));
app.loadCandidateReviewForTesting();
app.setBatchStepForTesting(2);

app.setMissingAccountsAnswerForTesting("back");
before = fileread(candidatePath);
app.reviewCandidatesForTesting();
drawnow;
assert(logical(app.BatchReviewPanel.Visible), '"back" must stay on the review step');
assert(strcmp(fileread(candidatePath), before), '"back" must not rewrite the candidate file');
status = string(app.StatusLabel.Text);
assert(contains(status, "Beta College") && ~contains(status, "Alpha University"), 'status was "%s"', status);
fprintf('[PASS] 3: "back" stays on the review step and names the account\n');

%% 4: continuing keeps the choice and says what will not run
app.setMissingAccountsAnswerForTesting("continue");
app.reviewCandidatesForTesting();
drawnow;
assert(logical(app.BatchPromotePanel.Visible), '"continue" must move to the promote step');
status = string(app.StatusLabel.Text);
assert(startsWith(status, "Review saved.") && contains(status, "Beta College"), 'status was "%s"', status);
fprintf('[PASS] 4: "continue" saves and names the account that will not run\n');

%% 5: no question when every account has a row
app.setBatchStepForTesting(2);
data = app.CandidateTable.Data;
data{2, string(app.CandidateTable.ColumnName) == "include"} = true;
app.CandidateTable.Data = data;
app.setMissingAccountsAnswerForTesting("back");
app.reviewCandidatesForTesting();
drawnow;
assert(logical(app.BatchPromotePanel.Visible), 'nothing is missing, so nothing is asked');
assert(string(app.StatusLabel.Text) == "Review saved. Promote the reviewed candidates to use them in a batch run.", ...
    'status was "%s"', app.StatusLabel.Text);
fprintf('[PASS] 5: no question when every account has an included row\n');

%% 6: the completion message names them before the output path
result = struct('dry_run', false, 'total_institutions', int32(1), 'success_count', int32(1), ...
    'failed_count', int32(0), 'dry_run_count', int32(0), 'batch_dir', "result/batch/x", ...
    'accounts_without_targets', "Beta College");
app.onBatchRunCompleteForTesting(result, []);
drawnow;
status = string(app.StatusLabel.Text);
assert(contains(extractBefore(status, "Output:"), "Beta College"), 'status was "%s"', status);
result.dry_run = true;
result.dry_run_count = int32(1);
app.onBatchRunCompleteForTesting(result, []);
drawnow;
status = string(app.StatusLabel.Text);
assert(contains(extractBefore(status, "Output:"), "Beta College"), 'dry-run status was "%s"', status);
fprintf('[PASS] 6: batch completion names the accounts that did not run\n');

fprintf('Smoke test passed: accounts without targets are reported\n');
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end

function local_cleanup(previousPath, previousKey, warningState, workDir)
path(previousPath);
setenv('ANYRESEARCH_OPENALEX_API_KEY', previousKey);
warning(warningState);
if isfolder(workDir)
    rmdir(workDir, 's');
end
end

function local_write_stub(stubDir)
lines = [ ...
    "function out = webread(url, varargin)"
    "% Offline stand-in used only by test_batch_missing_accounts_smoke."
    "if contains(string(url), ""filter=openalex:"")"
    "    hit = struct('id', ""https://openalex.org/I1"", 'display_name', ""Alpha University"", 'country_code', ""JP"");"
    "    payload = struct('results', {{hit}});"
    "else"
    "    payload = struct('meta', struct('count', 0, 'next_cursor', []), 'results', {{}});"
    "end"
    "out = jsonencode(payload);"
    "isText = ~isempty(varargin) && isa(varargin{1}, 'weboptions') && varargin{1}.ContentType == ""text"";"
    "if ~isText"
    "    out = jsondecode(out);"
    "end"
    "end"];
writelines(lines, fullfile(stubDir, 'webread.m'));
end
