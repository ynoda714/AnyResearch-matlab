function test_mlapp_health_smoke()
%TEST_MLAPP_HEALTH_SMOKE  Verify the release .mlapp starts independently.

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
% The start-up status is 'Ready.' only when a key is configured.
originalKey = getenv('ANYRESEARCH_OPENALEX_API_KEY');
keyCleanup = onCleanup(@() setenv('ANYRESEARCH_OPENALEX_API_KEY', originalKey));
setenv('ANYRESEARCH_OPENALEX_API_KEY', 'OFFLINE_STUB_KEY');
appSourceDir = fullfile(projectRoot, "src", "app");
releaseAppPath = release_app_path(projectRoot);
originalDir = pwd;
directoryCleanup = onCleanup(@() cd(originalDir));

assert(isfile(releaseAppPath), ...
    "The release AnyResearchApp.mlapp must exist in mlapp/.");
assert(~local_path_contains(appSourceDir), ...
    "src/app must not be on the MATLAB path for the release .mlapp health check.");

clear AnyResearchApp;
cd(fileparts(releaseAppPath));

candidateClassFiles = string(which("AnyResearchApp", "-all"));
assert(any(strcmpi(candidateClassFiles, string(releaseAppPath))), ...
    "AnyResearchApp must resolve to the release .mlapp before startup.");
assert(~any(strcmpi(candidateClassFiles, ...
    string(fullfile(appSourceDir, "AnyResearchApp.m")))), ...
    "The development AnyResearchApp.m must not be a load candidate for this test.");

app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete_app(app));
drawnow;
assert(string(AnyResearchApp.resolveProjectRoot()) == string(projectRoot), ...
    "The release .mlapp must find the repository root (regenerate it from the current src/app).");

loadedClassFile = string(which(class(app)));
assert(strcmpi(loadedClassFile, string(releaseAppPath)), ...
    "The instantiated app must be loaded from AnyResearchApp.mlapp, not src/app/AnyResearchApp.m.");

assert(numel(app.MainTabGroup.Children) == 4, ...
    "The release app must provide four top-level tabs.");
assert(string(app.SearchTab.Title) == "Search");
assert(string(app.BatchTab.Title) == "Batch");
assert(string(app.AnalyticsPdfTab.Title) == "Analytics & PDF");
assert(string(app.SettingsTab.Title) == "Settings");
assert(string(app.StatusLabel.Text) == "Ready.");
assert(isequal(app.BasicGrid.ColumnWidth, {170, 170, '1x'}), ...
    "The release .mlapp must carry the compact short-input layout (regenerate it from the current src/app).");
assert(isa(app.QueryEditField.Label, "matlab.ui.control.Label") && app.QueryEditField.Label == app.QueryLabel, ...
    "The release .mlapp must associate inputs with their labels (regenerate it from the current src/app).");

% Phase W layout: a stale .mlapp built before the Search tab regrouping lacks these panels.
assert(string(app.BasicPanel.Title) == "Basic" && string(app.FiltersPanel.Title) == "Filters" ...
    && string(app.AdvancedPanel.Title) == "Advanced", ...
    "The release .mlapp must be regenerated from the current src/app (Search tab groups missing).");

% Phase X (v1.13.0): components added after v1.12.3. A .mlapp saved before these existed lacks them
% (or lacks the startupFcn lines that wire the buttons), so these checks make the regeneration a gate.
regenerateHint = " (regenerate AnyResearchApp.mlapp from the current src/app)";
assert(isa(app.MaxRecordsField, "matlab.ui.control.NumericEditField") && app.MaxRecordsField.Value == 1000 ...
    && isequal(app.MaxRecordsField.Limits, [1 Inf]) && app.MaxRecordsField.Label == app.MaxRecordsLabel, ...
    "The release .mlapp must carry the Max records field (default 1000, labelled)." + regenerateHint);
assert(strcmp(app.OpenOutputButton.Text, 'Open output folder') && strcmp(app.OpenOutputButton.Enable, 'off'), ...
    "The release .mlapp must carry the Open output folder button, disabled at start." + regenerateHint);
assert(strcmp(app.IncludeAllButton.Text, 'Include all') && strcmp(app.IncludeNoneButton.Text, 'Include none'), ...
    "The release .mlapp must carry the Include all / Include none buttons." + regenerateHint);
% The three buttons are wired in startupFcn (ButtonPushedFcn assigned in code, not registered as callbacks).
for button = [app.OpenOutputButton, app.IncludeAllButton, app.IncludeNoneButton]
    assert(~isempty(button.ButtonPushedFcn), ...
        "startupFcn of the release .mlapp must assign ButtonPushedFcn for '" + string(button.Text) + "'." + regenerateHint);
end
% ...and the code behind them exists: pressing them on an empty state must not error.
openOutput = app.OpenOutputButton.ButtonPushedFcn;
openOutput(app.OpenOutputButton, []);
app.CandidateTable.Data = cell(0, 8);
includeAll = app.IncludeAllButton.ButtonPushedFcn;
includeAll(app.IncludeAllButton, []);
assert(startsWith(string(app.StatusLabel.Text), "Included 0 of 0 rows"), ...
    "Include all in the release .mlapp gave status '" + string(app.StatusLabel.Text) + "'." + regenerateHint);
app.StatusLabel.Text = 'Ready.';
% Start-up dates follow today (a .mlapp built before v1.13.0 starts at the old fixed dates).
today = dateshift(datetime("now"), "start", "day");
assert(app.ToDatePicker.Value == today && app.FromDatePicker.Value == today - calyears(1) ...
    && app.BatchToDatePicker.Value == today && app.BatchFromDatePicker.Value == today - calyears(1), ...
    "The release .mlapp must start with the last year up to today." + regenerateHint);

% Phase Y (v1.14.0): the Search in dropdown, and the Query / Country validation behind it.
assert(isa(app.SearchFieldDropDown, "matlab.ui.control.DropDown") ...
    && isequal(string(app.SearchFieldDropDown.Items), ["all", "title_and_abstract"]) ...
    && string(app.SearchFieldDropDown.Value) == "all" ...
    && app.SearchFieldDropDown.Label == app.SearchFieldLabel ...
    && app.SearchFieldDropDown.Parent == app.BasicGrid && numel(app.BasicGrid.RowHeight) == 8, ...
    "The release .mlapp must carry the Search in dropdown (all / title_and_abstract, labelled, Basic grid row 8)." + regenerateHint);
assert(contains(strjoin(string(app.QueryEditField.Tooltip), ""), "parenthes") ...
    && contains(strjoin(string(app.CountryCodeEditField.Tooltip), ""), "JP+US"), ...
    "The release .mlapp must carry the Query and Country tooltips that explain the AND/OR syntax." + regenerateHint);
app.QueryEditField.Value = 'a b | c';
try
    app.getSearchOptionsForTesting();
    error("health:noValidation", "Mixed AND/OR without parentheses must be rejected.");
catch err
    assert(err.identifier == "AnyResearch:invalidQuery", ...
        "The release .mlapp must validate Query (got '" + string(err.identifier) + "')." + regenerateHint);
end
app.QueryEditField.Value = 'MATLAB';
app.CountryCodeEditField.Value = 'jp, us';
assert(app.getSearchOptionsForTesting().filterCountryCode == "JP|US", ...
    "The release .mlapp must normalize Country ('jp, us' -> 'JP|US')." + regenerateHint);

% Phase AA (v1.15.0): the Batch institutions-list controls, wired in startupFcn.
assert(isa(app.LoadInstitutionsButton, "matlab.ui.control.Button") && isa(app.StartNewListButton, "matlab.ui.control.Button") ...
    && isa(app.InstitutionsListLabel, "matlab.ui.control.Label") && app.LoadInstitutionsButton.Parent == app.BatchGenerateGrid, ...
    "The release .mlapp must carry the Batch institutions-list controls in Step 1." + regenerateHint);
assert(~isempty(app.LoadInstitutionsButton.ButtonPushedFcn) && ~isempty(app.StartNewListButton.ButtonPushedFcn), ...
    "startupFcn of the release .mlapp must assign ButtonPushedFcn for the institutions-list buttons." + regenerateHint);
defaultList = fullfile(projectRoot, "data", "list", "institutions.csv");
expectedList = "";
if isfile(defaultList), expectedList = string(defaultList); end
assert(app.getReviewedInstitutionsPathForTesting() == expectedList, ...
    "The release .mlapp must start with data/list/institutions.csv when it exists, otherwise no list." + regenerateHint);
startNew = app.StartNewListButton.ButtonPushedFcn;
startNew(app.StartNewListButton, []);
assert(app.getReviewedInstitutionsPathForTesting() == "" && contains(string(app.InstitutionsListLabel.Text), "No list"), ...
    "Start new list in the release .mlapp must clear the list and say so." + regenerateHint);

% v2.0.0: Load past conditions and Export code. The buttons are wired in startupFcn.
conditionButtons = [app.LoadConditionsButton, app.BatchLoadConditionsButton];
for button = conditionButtons
    assert(strcmp(button.Text, 'Load past conditions...') && strcmp(button.Visible, 'on') && ~isempty(button.ButtonPushedFcn), ...
        "The release .mlapp must carry a wired Load past conditions button on Search and Batch." + regenerateHint);
end
assert(~isempty(app.ClearCarriedConditionsButton.ButtonPushedFcn) && ~isempty(app.BatchClearCarriedConditionsButton.ButtonPushedFcn), ...
    "startupFcn of the release .mlapp must assign ButtonPushedFcn for the buttons that clear carried conditions." + regenerateHint);
assert(strcmp(app.ExportCodeButton.Text, 'Export code') && strcmp(app.ExportCodeButton.Visible, 'on') ...
    && strcmp(app.ExportCodeButton.Enable, 'off') && ~isempty(app.ExportCodeButton.ButtonPushedFcn), ...
    "The release .mlapp must carry a wired Export code button, disabled at start." + regenerateHint);

delete(app);
assert(~isvalid(app), "The release app must close cleanly when deleted.");

fprintf("Smoke test passed: release AnyResearchApp.mlapp health check\n");
end

function tf = local_path_contains(targetDir)
pathEntries = split(string(path), pathsep);
tf = any(strcmpi(pathEntries, string(targetDir)));
end

function local_delete_app(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app);
end
end
