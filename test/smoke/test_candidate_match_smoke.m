function test_candidate_match_smoke()
%TEST_CANDIDATE_MATCH_SMOKE  Batch Step 2 says which candidates do not match the name, and why.
%
%   The review table showed a different institution next to the entered name with nothing
%   but a note in the last column (and no note at all for many of them). (docs/dev/v2_plan.md, B2.)
%
%   Interfaces used (new):
%     [label, matches] = describe_candidate_match(accounts, ids, displayNames, notes, status)
%   The review table gets a read-only "match" column after display_name, and rows that do not
%   match get a background colour. The column is not written to the CSV.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
addpath(fullfile(projectRoot, 'src', 'openalex'));

%% Case 1: every reason has its own label
rows = [ ...
    ... account            id     display_name                 note                                           status       expected
    "The A & B College", "I1",  "A and B College",            "",                                            "found",     "name matches"; ...
    "The A & B College", "I2",  "A and B College Hospital",   "child organization of A and B College",       "found",     "child organization"; ...
    "The A & B College", "I3",  "C Institute",                "matches another name of this institution",    "found",     "other name"; ...
    "The A & B College", "I4",  "D University",               "name mismatch: this ID is D University",      "found",     "ID is another institution"; ...
    "The A & B College", "I5",  "E University",               "",                                            "found",     "name differs"; ...
    "Twin College",      "I6",  "Twin College",               "several institutions have this name",         "found",     "same name as another ID"; ...
    "Twin College",      "I7",  "Twin College",               "several institutions have this name",         "found",     "same name as another ID"; ...
    "Nowhere Institute", "",    "",                           "",                                            "not_found", "no candidate"; ...
    "Offline Institute", "",    "",                           "",                                            "api_error", "lookup failed"; ...
    "Listed College",    "I8",  "Listed College",             "name mismatch: this ID is F University",      "found",     "ID is another institution"];

[label, matches] = describe_candidate_match(rows(:, 1), rows(:, 2), rows(:, 3), rows(:, 4), rows(:, 5));
expected = rows(:, 6);
assert(isequal(label, expected), "Case1: labels were\n%s", strjoin(label, newline));
assert(isequal(matches, expected == "name matches"), "Case1: only 'name matches' rows count as matching");
fprintf("[PASS] Case1: each kind of candidate has its own label\n");

%% Case 2: the review table shows the label and marks the rows that do not match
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
    ["Nagoya University"; "Nagoya City University"; "Old Institute"], ...
    repmat("JP", 3, 1), [3; 2; 1], [1; 0; 1], repmat("", 3, 1), ...
    [""; ""; "not returned by API on 2026-09-01"], repmat("found", 3, 1), ...
    'VariableNames', variableNames);
writetable(candidates, candidatePath);
app.loadCandidateReviewForTesting();

columns = string(app.CandidateTable.ColumnName(:))';
matchColumn = find(columns == "match");
assert(isscalar(matchColumn) && matchColumn == find(columns == "display_name") + 1, ...
    "Case2: a 'match' column must follow display_name; columns were %s", strjoin(columns, ", "));
assert(~app.CandidateTable.ColumnEditable(matchColumn), "Case2: the match column is read-only");
shown = string(app.CandidateTable.Data(:, matchColumn));
assert(isequal(shown, ["name matches"; "name differs"; "name matches"]), ...
    "Case2: match column was %s", strjoin(shown, ", "));
fprintf("[PASS] Case2: the table has a read-only match column\n");

%% Case 3: background only on the row that does not match; carried-over rows stay grey
assert(isequal(local_rows_with(app.CandidateTable, "BackgroundColor"), 2), "Case3: only row 2 gets a background");
assert(isequal(local_rows_with(app.CandidateTable, "FontColor"), 3), "Case3: only row 3 is grey");
tooltip = lower(string(app.CandidateTable.Tooltip));
assert(contains(tooltip, "match") && contains(tooltip, "carried"), ...
    "Case3: the tooltip must explain both colours; was '%s'", app.CandidateTable.Tooltip);
fprintf("[PASS] Case3: rows that do not match are highlighted\n");

%% Case 4: saving the review does not add the column to the CSV
app.setMissingAccountsAnswerForTesting("continue");
app.reviewCandidatesForTesting();
saved = readtable(candidatePath, TextType="string", VariableNamingRule="preserve");
assert(isequal(string(saved.Properties.VariableNames), string(variableNames)), ...
    "Case4: the CSV columns must be unchanged");
fprintf("[PASS] Case4: the match column is not written to the CSV\n");

fprintf("Smoke test passed: candidate match labels\n");
end

function rows = local_rows_with(tableHandle, property)
% Rows that carry a row style setting the given colour property.
rows = [];
styles = tableHandle.StyleConfigurations;
for k = 1:height(styles)
    if string(styles.Target(k)) == "row" && ~isempty(styles.Style(k).(property))
        index = styles.TargetIndex{k};
        rows = [rows, index(:)']; %#ok<AGROW>
    end
end
rows = unique(rows);
end

function local_delete_file(path)
if isfile(path); delete(path); end
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
