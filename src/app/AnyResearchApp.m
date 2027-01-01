classdef AnyResearchApp < matlab.apps.App

    % Used to locate and load the app's XML configuration file
    properties (Access = public, Constant)
        AppConfigFilename = './AnyResearchApp.xml'; % File path to the app configuration file containing component layout and settings
    end

    % Properties that correspond to app components
    properties (Access = public)
        UIFigure                        matlab.ui.Figure
        RootGrid                        matlab.ui.container.GridLayout
        OpenOutputButton                matlab.ui.control.Button
        ExportCodeButton                matlab.ui.control.Button
        StatusLabel                     matlab.ui.control.Label
        MainTabGroup                    matlab.ui.container.TabGroup
        SearchTab                       matlab.ui.container.Tab
        SearchGrid                      matlab.ui.container.GridLayout
        SearchRunButton                 matlab.ui.control.Button
        LoadConditionsButton            matlab.ui.control.Button
        ClearCarriedConditionsButton    matlab.ui.control.Button
        CarriedConditionsLabel          matlab.ui.control.Label
        SearchParametersPanel           matlab.ui.container.Panel
        SearchParametersGrid            matlab.ui.container.GridLayout
        AdvancedPanel                   matlab.ui.container.Panel
        AdvancedGrid                    matlab.ui.container.GridLayout
        UseArxivCheckBox                matlab.ui.control.CheckBox
        InstitutionIdEditField          matlab.ui.control.EditField
        InstitutionIdLabel              matlab.ui.control.Label
        InstitutionEditField            matlab.ui.control.EditField
        InstitutionLabel                matlab.ui.control.Label
        MaxRecordsField                 matlab.ui.control.NumericEditField
        MaxRecordsLabel                 matlab.ui.control.Label
        TopNField                       matlab.ui.control.NumericEditField
        TopNLabel                       matlab.ui.control.Label
        SnowballModeDropDown            matlab.ui.control.DropDown
        SnowballModeLabel               matlab.ui.control.Label
        SeedIdEditField                 matlab.ui.control.EditField
        SeedIdLabel                     matlab.ui.control.Label
        FiltersPanel                    matlab.ui.container.Panel
        FiltersGrid                     matlab.ui.container.GridLayout
        RequireAbstractCheckBox         matlab.ui.control.CheckBox
        RequireOpenAccessCheckBox       matlab.ui.control.CheckBox
        CountryCodeEditField            matlab.ui.control.EditField
        LanguageEditField               matlab.ui.control.EditField
        CountryCodeLabel                matlab.ui.control.Label
        LanguageLabel                   matlab.ui.control.Label
        CitedByMaxField                 matlab.ui.control.NumericEditField
        CitedByMinField                 matlab.ui.control.NumericEditField
        CitedByMaxLabel                 matlab.ui.control.Label
        CitedByMinLabel                 matlab.ui.control.Label
        FilterTypeEditField             matlab.ui.control.EditField
        FilterTypeLabel                 matlab.ui.control.Label
        BasicPanel                      matlab.ui.container.Panel
        BasicGrid                       matlab.ui.container.GridLayout
        SearchFieldDropDown             matlab.ui.control.DropDown
        SearchFieldLabel                matlab.ui.control.Label
        SortByDropDown                  matlab.ui.control.DropDown
        SortByLabel                     matlab.ui.control.Label
        ToDatePicker                    matlab.ui.control.DatePicker
        FromDatePicker                  matlab.ui.control.DatePicker
        ToDateLabel                     matlab.ui.control.Label
        FromDateLabel                   matlab.ui.control.Label
        QueryEditField                  matlab.ui.control.EditField
        QueryLabel                      matlab.ui.control.Label
        BatchTab                        matlab.ui.container.Tab
        BatchGrid                       matlab.ui.container.GridLayout
        BatchBackButton                 matlab.ui.control.Button
        BatchContentGrid                matlab.ui.container.GridLayout
        BatchRunPanel                   matlab.ui.container.Panel
        BatchRunGrid                    matlab.ui.container.GridLayout
        BatchClearCarriedConditionsButton matlab.ui.control.Button
        BatchCarriedConditionsLabel     matlab.ui.control.Label
        BatchLimitLabel                 matlab.ui.control.Label
        BatchSortByDropDown             matlab.ui.control.DropDown
        BatchSortByLabel                matlab.ui.control.Label
        BatchRequireOpenAccessCheckBox  matlab.ui.control.CheckBox
        BatchLanguageEditField          matlab.ui.control.EditField
        BatchCountryEditField           matlab.ui.control.EditField
        BatchLanguageLabel              matlab.ui.control.Label
        BatchCountryLabel               matlab.ui.control.Label
        RunTargetsLabel                 matlab.ui.control.Label
        RunBatchButton                  matlab.ui.control.Button
        BatchDryRunCheckBox             matlab.ui.control.CheckBox
        BatchToDatePicker               matlab.ui.control.DatePicker
        BatchFromDatePicker             matlab.ui.control.DatePicker
        BatchToDateLabel                matlab.ui.control.Label
        BatchFromDateLabel              matlab.ui.control.Label
        BatchQueryEditField             matlab.ui.control.EditField
        BatchQueryLabel                 matlab.ui.control.Label
        BatchPromotePanel               matlab.ui.container.Panel
        BatchPromoteGrid                matlab.ui.container.GridLayout
        PromoteCandidatesButton         matlab.ui.control.Button
        PromoteHelpLabel                matlab.ui.control.Label
        BatchReviewPanel                matlab.ui.container.Panel
        BatchReviewGrid                 matlab.ui.container.GridLayout
        ReviewCandidatesButton          matlab.ui.control.Button
        IncludeNoneButton               matlab.ui.control.Button
        IncludeAllButton                matlab.ui.control.Button
        CandidateTable                  matlab.ui.control.Table
        BatchGeneratePanel              matlab.ui.container.Panel
        BatchGenerateGrid               matlab.ui.container.GridLayout
        BatchLoadConditionsButton       matlab.ui.control.Button
        RunWithListButton               matlab.ui.control.Button
        GenerateCandidatesButton        matlab.ui.control.Button
        PrepareCountryEditField         matlab.ui.control.EditField
        PrepareCountryLabel             matlab.ui.control.Label
        TargetNamesTextArea             matlab.ui.control.TextArea
        TargetNamesLabel                matlab.ui.control.Label
        StartNewListButton              matlab.ui.control.Button
        LoadInstitutionsButton          matlab.ui.control.Button
        InstitutionsListLabel           matlab.ui.control.Label
        BatchStepLabel                  matlab.ui.control.Label
        AnalyticsPdfTab                 matlab.ui.container.Tab
        AnalyticsPdfGrid                matlab.ui.container.GridLayout
        PdfPanel                        matlab.ui.container.Panel
        PdfOptionsGrid                  matlab.ui.container.GridLayout
        EnableKeywordEvidenceCheckBox   matlab.ui.control.CheckBox
        EnablePdfTextCheckBox           matlab.ui.control.CheckBox
        PdfMaxRowsField                 matlab.ui.control.NumericEditField
        PdfMaxRowsLabel                 matlab.ui.control.Label
        EnablePdfDownloadCheckBox       matlab.ui.control.CheckBox
        AnalyticsPanel                  matlab.ui.container.Panel
        AnalyticsStatusGrid             matlab.ui.container.GridLayout
        AnalyticsStatusLabel            matlab.ui.control.Label
        SettingsTab                     matlab.ui.container.Tab
        SettingsGrid                    matlab.ui.container.GridLayout
        ApiKeyStatusLabel               matlab.ui.control.Label
        SettingsHelpLabel               matlab.ui.control.Label
        SaveApiKeyButton                matlab.ui.control.Button
        ApiKeyEditField                 matlab.ui.control.EditField
        ApiKeyLabel                     matlab.ui.control.Label
        AppTitleLabel                   matlab.ui.control.Label
    end

    properties (Access = private)
        BatchCandidatePath = "data/list/institutions_candidate.csv"
        BatchStep = 1
        RunStepFromList = false       % the run step was reached from Step 1, so Back returns there
        ReviewedInstitutionsPath = ""
        SettingsPathOverride
        PromotionConfirmAnswer = []   % empty: ask; true/false: answer given by a test
        LoadListAnswerForTesting = [] % empty: show the load dialog; "": cancel; path: selected file
        SaveListAnswerForTesting = [] % empty: show the save dialog; "": cancel; path: selected file
        SeedHintAnswer = []           % empty: ask; "move"/"keyword"/"cancel": answer given by a test
        InstitutionPickerDriverForTesting = []
        CountPreviewForTesting = []   % empty: call preview_search_count
        SearchRunnerForTesting = []   % empty: call runSearchPipeline
        LimitAnswerForTesting = []    % empty: ask with uiconfirm
        LastLimitQuestion = ""
        MissingAccountsAnswerForTesting = [] % empty: ask; "continue"/"back": answer given by a test
        LastOutputFolder = ""
        CodeExporterPath = ""
        FolderOpener = []             % empty: call the operating system
        CanOpenFoldersForTesting = [] % empty: ask the operating system
        PythonEnvForTesting = []      % empty: call check_python_env
        PdfTextTooltip = ""           % tooltip of the text extraction box, before any notice
        SearchCarried = struct()      % loaded settings of a search that have no field
        BatchCarried = struct()       % loaded settings of a batch that have no field
        LoadedMaxRecords = NaN        % Max records as filled in by the last loaded search
        ConditionsLoaderPath = ""     % the loader may be left out of a copy of the repository
        LoadConditionsAnswerForTesting = [] % empty: show the dialog; "": cancel; path: record
        LastLoadReport = ""
    end

    methods (Access = private)
        function applyResponsiveLayout(app)
            if app.UIFigure.Position(3) < 600
                columns = {'1x', '1x', '1x'};
                generateColumns = {'1x', '1x', 'fit'};
                pdfColumns = {'1x', '1x'};
            else
                columns = {170, 170, '1x'};
                generateColumns = {170, '1x', 'fit'};
                pdfColumns = {170, '1x'};
            end
            app.BasicGrid.ColumnWidth = columns;
            app.FiltersGrid.ColumnWidth = columns;
            app.AdvancedGrid.ColumnWidth = columns;
            app.BatchRunGrid.ColumnWidth = columns;
            app.BatchGenerateGrid.ColumnWidth = generateColumns;
            app.PdfOptionsGrid.ColumnWidth = pdfColumns;
        end

        function options = getBatchPrepareOptions(app)
            names = string(app.TargetNamesTextArea.Value);
            options = struct('targetNames', names, 'countryFilter', strtrim(string(app.PrepareCountryEditField.Value)), ...
                'candidatePath', app.BatchCandidatePath, 'reviewedPath', app.ReviewedInstitutionsPath);
        end

        function options = getBatchRunOptions(app)
            if strlength(strtrim(string(app.BatchQueryEditField.Value))) == 0
                error('AnyResearch:emptyBatchQuery', 'Enter a search query before running the batch.');
            end
            AnyResearchApp.validatedQuery(app.BatchQueryEditField.Value);
            AnyResearchApp.assertDateRange(app.BatchFromDatePicker.Value, app.BatchToDatePicker.Value);
            fromDate = ""; if ~isnat(app.BatchFromDatePicker.Value); fromDate = string(app.BatchFromDatePicker.Value, "yyyy-MM-dd"); end
            toDate = ""; if ~isnat(app.BatchToDatePicker.Value); toDate = string(app.BatchToDatePicker.Value, "yyyy-MM-dd"); end
            options = struct('institutionsCsv', app.ReviewedInstitutionsPath, 'query', strtrim(string(app.BatchQueryEditField.Value)), ...
                'fromDate', fromDate, ...
                'toDate', toDate, ...
                'language', strtrim(string(app.BatchLanguageEditField.Value)), ...
                'requireOpenAccess', logical(app.BatchRequireOpenAccessCheckBox.Value), ...
                'filterCountryCode', AnyResearchApp.validatedCountry(app.BatchCountryEditField.Value), ...
                'sortBy', string(app.BatchSortByDropDown.Value), ...
                'batchRootDir', string(fullfile(AnyResearchApp.resolveProjectRoot(), 'result', 'batch')), 'dryRun', logical(app.BatchDryRunCheckBox.Value));
            options.carried = app.BatchCarried;
        end

        function associateFieldLabels(app)
            % Associate each input with its visible label so screen readers announce the
            % label text. The plain-text XML loader cannot resolve Label references
            % (R2026b), so the association is made after the components exist.
            pairs = {'QueryEditField', 'QueryLabel'; 'FromDatePicker', 'FromDateLabel'; ...
                'ToDatePicker', 'ToDateLabel'; 'SortByDropDown', 'SortByLabel'; 'SearchFieldDropDown', 'SearchFieldLabel'; ...
                'FilterTypeEditField', 'FilterTypeLabel'; 'CitedByMinField', 'CitedByMinLabel'; ...
                'CitedByMaxField', 'CitedByMaxLabel'; 'LanguageEditField', 'LanguageLabel'; ...
                'CountryCodeEditField', 'CountryCodeLabel'; 'SeedIdEditField', 'SeedIdLabel'; ...
                'SnowballModeDropDown', 'SnowballModeLabel'; 'TopNField', 'TopNLabel'; ...
                'MaxRecordsField', 'MaxRecordsLabel'; ...
                'InstitutionEditField', 'InstitutionLabel'; 'InstitutionIdEditField', 'InstitutionIdLabel'; ...
                'TargetNamesTextArea', 'TargetNamesLabel'; 'PrepareCountryEditField', 'PrepareCountryLabel'; ...
                'BatchQueryEditField', 'BatchQueryLabel'; 'BatchFromDatePicker', 'BatchFromDateLabel'; ...
                'BatchToDatePicker', 'BatchToDateLabel'; 'BatchCountryEditField', 'BatchCountryLabel'; ...
                'BatchLanguageEditField', 'BatchLanguageLabel'; 'BatchSortByDropDown', 'BatchSortByLabel'; ...
                'PdfMaxRowsField', 'PdfMaxRowsLabel'; ...
                'ApiKeyEditField', 'ApiKeyLabel'};
            for index = 1:size(pairs, 1)
                app.(pairs{index, 1}).Label = app.(pairs{index, 2});
            end
        end

        function tf = hasSearchQuery(app)
            % run_pipeline accepts an empty query when a seed ID starts a snowball search.
            tf = strlength(strtrim(string(app.QueryEditField.Value))) > 0 ...
                || strlength(strtrim(string(app.SeedIdEditField.Value))) > 0;
        end

        function proceed = confirmSeedLikeQuery(app)
            query = strtrim(string(app.QueryEditField.Value));
            seedId = strtrim(string(app.SeedIdEditField.Value));
            if ~AnyResearchApp.looksLikeSeedId(query) || strlength(seedId) > 0
                proceed = true;
                return;
            end

            if isempty(app.SeedHintAnswer)
                choice = uiconfirm(app.UIFigure, ...
                    ['This looks like a DOI or OpenAlex Work ID. Put it in the Seed field to fetch works ' ...
                    'citing it or its referenced works. Searching it as a keyword often returns only one unrelated result.'], ...
                    'Use Seed field?', 'Options', {'Move to Seed field', 'Search as keyword', 'Cancel'}, ...
                    'DefaultOption', 1, 'CancelOption', 3, 'Icon', 'warning');
            else
                choice = app.SeedHintAnswer;
            end

            switch string(choice)
                case {"Move to Seed field", "move"}
                    app.SeedIdEditField.Value = char(query);
                    app.QueryEditField.Value = '';
                    app.StatusLabel.Text = 'Moved to the Seed field. Choose Snowball mode (citing or referenced), then run the search.';
                    proceed = false;
                case {"Search as keyword", "keyword"}
                    proceed = true;
                otherwise
                    proceed = false;
            end
        end

        function setBusy(app, tf)
            buttonNames = ["SearchRunButton", "GenerateCandidatesButton", "ReviewCandidatesButton", ...
                "PromoteCandidatesButton", "RunBatchButton", "SaveApiKeyButton", ...
                "LoadInstitutionsButton", "StartNewListButton", "RunWithListButton", ...
                "LoadConditionsButton", "ClearCarriedConditionsButton", ...
                "BatchLoadConditionsButton", "BatchClearCarriedConditionsButton"];
            if tf
                value = 'off';
            else
                value = 'on';
            end
            for name = buttonNames
                app.(name).Enable = value;
            end
            if tf
                app.BatchBackButton.Enable = 'off';
            else
                app.showBatchStep(app.BatchStep);
                app.updateRunWithListButton();
            end
        end

        function restoreIdleAfterBusyError(app)
            app.setBusy(false);
        end

        function rememberOutputFolder(app, folder)
            app.LastOutputFolder = string(folder);
            app.OpenOutputButton.Enable = 'on';
            app.OpenOutputButton.Tooltip = "Open the output folder: " + app.LastOutputFolder;
            app.ExportCodeButton.Enable = 'on';
        end

        function updateExporterAvailability(app, exporterPath)
            app.CodeExporterPath = string(exporterPath);
            available = isfile(app.CodeExporterPath);
            app.ExportCodeButton.Visible = matlab.lang.OnOffSwitchState(available);
            widths = app.RootGrid.ColumnWidth;
            if available; widths{3} = 'fit'; else; widths{3} = 0; end
            app.RootGrid.ColumnWidth = widths;
        end

        function exportCode(app)
            folder = string(app.LastOutputFolder);
            if strlength(folder) == 0
                return;
            end
            addpath(fullfile(AnyResearchApp.resolveProjectRoot(), 'src', 'pipeline'));
            try
                scriptPath = export_run_code(folder);
            catch err
                app.StatusLabel.Text = "The code was not written: " + string(err.message);
                return;
            end
            app.StatusLabel.Text = "Code written: " + scriptPath;
        end

        function openOutputFolder(app)
            folder = string(app.LastOutputFolder);
            if strlength(folder) == 0
                return;
            end
            if ~isfolder(folder)
                app.StatusLabel.Text = "Output folder not found: " + folder;
                return;
            end
            if ~app.canOpenFolders()
                app.StatusLabel.Text = "This system cannot open folders (MATLAB Online, for example). " + ...
                    "Output folder: " + folder;
                return;
            end
            try
                if isempty(app.FolderOpener)
                    AnyResearchApp.openFolderInOs(folder);
                else
                    app.FolderOpener(folder);
                end
            catch err
                app.StatusLabel.Text = "Could not open the output folder: " + string(err.message);
            end
        end

        function tf = canOpenFolders(app)
            if ~isempty(app.CanOpenFoldersForTesting)
                tf = app.CanOpenFoldersForTesting;
            elseif ispc || ismac
                tf = true;
            else
                [status, ~] = system('command -v xdg-open');
                tf = status == 0;
            end
        end

        function announcePythonEnv(app)
            % The PDF fallback engine runs in the Python that MATLAB uses, which may not be venv/.
            app.EnablePdfTextCheckBox.Tooltip = app.PdfTextTooltip;
            if ~app.EnablePdfDownloadCheckBox.Value || ~app.EnablePdfTextCheckBox.Value
                return;
            end
            if isempty(app.PythonEnvForTesting)
                addpath(fullfile(AnyResearchApp.resolveProjectRoot(), 'src', 'util'));
                try
                    info = check_python_env();
                catch
                    return; % the notice is optional; extraction reports its own failures
                end
            else
                info = app.PythonEnvForTesting;
            end
            if info.status == "mismatch"
                app.EnablePdfTextCheckBox.Tooltip = app.PdfTextTooltip + " " + info.message;
                app.StatusLabel.Text = "MATLAB is not using the repository venv/, so the PDF fallback " + ...
                    "engine may not work. See the Python setup in the quickstart.";
            end
        end

        function searchOptions = getSearchOptions(app)
            AnyResearchApp.assertDateRange(app.FromDatePicker.Value, app.ToDatePicker.Value);
            if app.CitedByMaxField.Value > 0 && app.CitedByMinField.Value > app.CitedByMaxField.Value
                error('AnyResearch:invalidCitationRange', ...
                    'Minimum citations must not exceed maximum citations (set the maximum to 0 for no limit).');
            end
            query = AnyResearchApp.validatedQuery(app.QueryEditField.Value);
            country = AnyResearchApp.validatedCountry(app.CountryCodeEditField.Value);
            fromDate = ""; if ~isnat(app.FromDatePicker.Value); fromDate = string(app.FromDatePicker.Value, "yyyy-MM-dd"); end
            toDate = ""; if ~isnat(app.ToDatePicker.Value); toDate = string(app.ToDatePicker.Value, "yyyy-MM-dd"); end
            searchOptions = struct('query', query, 'fromDate', fromDate, 'toDate', toDate, ...
                'language', strtrim(string(app.LanguageEditField.Value)), 'requireOpenAccess', logical(app.RequireOpenAccessCheckBox.Value), ...
                'requireAbstract', logical(app.RequireAbstractCheckBox.Value), 'filterCountryCode', country, ...
                'sortBy', string(app.SortByDropDown.Value), 'searchField', string(app.SearchFieldDropDown.Value), 'filterType', strtrim(string(app.FilterTypeEditField.Value)), ...
                'citedByMin', double(app.CitedByMinField.Value), 'citedByMax', double(app.CitedByMaxField.Value), ...
                'seedId', strtrim(string(app.SeedIdEditField.Value)), 'snowballMode', string(app.SnowballModeDropDown.Value), ...
                'useArxiv', logical(app.UseArxivCheckBox.Value), ...
                'topN', double(app.TopNField.Value), 'maxRecords', double(app.MaxRecordsField.Value), ...
                'firstAuthorInstitution', strtrim(string(app.InstitutionEditField.Value)), ...
                'firstAuthorInstitutionId', strtrim(string(app.InstitutionIdEditField.Value)), ...
                'enablePdfDownload', logical(app.EnablePdfDownloadCheckBox.Value), 'pdfMaxRows', double(app.PdfMaxRowsField.Value), ...
                'enablePdfTextExtraction', logical(app.EnablePdfTextCheckBox.Value), ...
                'enableKeywordEvidence', logical(app.EnableKeywordEvidenceCheckBox.Value));
            searchOptions.carried = app.SearchCarried;
            searchOptions.loadedMaxRecords = app.LoadedMaxRecords;
        end

        function [options, cancelled] = chooseSearchInstitutions(app, options)
            cancelled = false;
            name = options.firstAuthorInstitution;
            if name == "" || options.firstAuthorInstitutionId ~= ""
                return;
            end
            addpath(fullfile(AnyResearchApp.resolveProjectRoot(), 'src', 'openalex'));
            try
                [~, ids, candidates, ambiguous] = resolve_institution_ids( ...
                    name, "", strings(0, 1), 30, options.filterCountryCode);
            catch
                return;
            end
            if ~isempty(ids) || isempty(candidates)
                return;
            end
            ids = app.showInstitutionPicker(name, candidates, ambiguous);
            if isempty(ids)
                cancelled = true;
                return;
            end
            options.firstAuthorInstitutionId = strjoin(ids, "|");
            app.InstitutionIdEditField.Value = char(options.firstAuthorInstitutionId);
        end

        function ids = showInstitutionPicker(app, name, candidates, ambiguous)
            ids = strings(0, 1);
            relation = string(candidates.relation);
            rank = 4 * ones(height(candidates), 1);
            rank(relation == "exact") = 1;
            rank(relation == "alternative") = 2;
            rank(relation == "child") = 3;
            [~, order] = sort(rank);
            candidates = candidates(order, :);
            relation = relation(order);
            labels = repmat("similar", height(candidates), 1);
            labels(relation == "exact") = "same name";
            labels(relation == "alternative") = "matches another name";
            labels(relation == "child") = "child organization";
            fig = uifigure('Name', 'Select institutions', 'WindowStyle', 'modal', ...
                'Position', [100 100 900 450]);
            grid = uigridlayout(fig, [3 2]);
            grid.RowHeight = {55, '1x', 35};
            grid.ColumnWidth = {'1x', '1x'};
            if isempty(ambiguous)
                message = "No institution is named """ + name + """.";
            else
                message = "Several institutions are named """ + name + """.";
            end
            label = uilabel(grid, 'Tag', 'InstitutionPickerMessage', ...
                'Text', char(message + " Select the institutions to search."), 'WordWrap', 'on');
            label.Layout.Column = [1 2];
            data = table(false(height(candidates), 1), string(candidates.display_name), ...
                string(candidates.id), string(candidates.country_code), labels, ...
                'VariableNames', {'Select', 'Name', 'ID', 'Country', 'Relation'});
            tbl = uitable(grid, 'Tag', 'InstitutionCandidates', 'Data', data, ...
                'ColumnEditable', [true false false false false], ...
                'ColumnWidth', {55, '1x', 120, 70, 180});
            tbl.Layout.Column = [1 2];
            confirm = uibutton(grid, 'Text', 'Search with selected', 'Tag', 'InstitutionPickerConfirm', ...
                'Enable', 'off', 'ButtonPushedFcn', @(~, ~) accept());
            uibutton(grid, 'Text', 'Cancel', 'Tag', 'InstitutionPickerCancel', ...
                'ButtonPushedFcn', @(~, ~) dismiss());
            tbl.CellEditCallback = @(~, ~) updateConfirm();
            fig.CloseRequestFcn = @(~, ~) dismiss();
            % The callbacks keep this workspace alive while the window exists, so
            % onCleanup cannot be relied on to delete it after an error.
            try
                if isempty(app.InstitutionPickerDriverForTesting)
                    uiwait(fig);
                else
                    app.InstitutionPickerDriverForTesting(fig);
                end
            catch err
                dismiss();
                rethrow(err);
            end
            dismiss();

            function updateConfirm()
                confirm.Enable = matlab.lang.OnOffSwitchState(any(tbl.Data{:, 1}));
            end
            function accept()
                selected = tbl.Data{:, 1};
                if any(selected)
                    ids = string(tbl.Data{selected, 3});
                    dismiss();
                end
            end
            function dismiss()
                % Deleting the window also ends uiwait.
                if isgraphics(fig)
                    delete(fig);
                end
            end
        end

        function loadCandidateReview(app)
            % The candidate CSV can carry columns the review table does not
            % show (works_count), and uitable rejects string cells, so select
            % the displayed columns by name and convert text to char.
            candidateTable = AnyResearchApp.readCandidateCsv(app.BatchCandidatePath);
            displayedNames = string(app.CandidateTable.ColumnName(:))';
            % "match" is derived from the other columns and is not in the CSV.
            csvNames = displayedNames(displayedNames ~= "match");
            missingNames = setdiff(csvNames, string(candidateTable.Properties.VariableNames));
            if ~isempty(missingNames)
                error('AnyResearch:candidateColumns', ...
                    'The candidate CSV is missing column(s): %s', strjoin(missingNames, ', '));
            end
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, 'src', 'openalex'));
            [matchLabels, matches] = describe_candidate_match(candidateTable.account, ...
                candidateTable.openalex_institution_id, candidateTable.display_name, ...
                candidateTable.note, candidateTable.status);
            cells = cell(height(candidateTable), numel(displayedNames));
            for column = 1:numel(displayedNames)
                if displayedNames(column) == "match"
                    cells(:, column) = cellstr(matchLabels);
                    continue;
                end
                values = candidateTable.(displayedNames(column));
                for row = 1:height(candidateTable)
                    if displayedNames(column) == "include"
                        cells{row, column} = AnyResearchApp.includeValue(values(row)) ~= 0;   % logical = checkbox
                    else
                        cells{row, column} = char(values(row));
                    end
                end
            end
            app.CandidateTable.Data = cells;
            app.styleCandidateRows(candidateTable, matches);
        end

        function styleCandidateRows(app, candidateTable, matches)
            % Background: the row is not the named institution (see the match
            % column). Grey font: carried over from the current list.
            removeStyle(app.CandidateTable);
            otherRows = find(~matches);
            if ~isempty(otherRows)
                addStyle(app.CandidateTable, uistyle('BackgroundColor', [1 0.91 0.7]), 'row', otherRows);
            end
            carriedRows = find(AnyResearchApp.carriedCandidateMask(candidateTable));
            if isempty(carriedRows)
                return;
            end
            carriedStyle = uistyle('FontColor', [0.65 0.65 0.65]);
            addStyle(app.CandidateTable, carriedStyle, 'row', carriedRows);
        end

        function setAllInclude(app, tf)
            % In bulk, only rows named exactly like the account are switched on; a
            % row the reviewer already switched on stays on.
            data = app.CandidateTable.Data;
            total = size(data, 1);
            columnNames = string(app.CandidateTable.ColumnName(:))';
            includeColumn = find(columnNames == "include", 1);
            if tf
                nameMatch = app.nameMatchedRows();
            end
            included = 0;
            for row = 1:total
                keep = tf && (nameMatch(row) || AnyResearchApp.includeValue(data{row, includeColumn}) == 1);
                data{row, includeColumn} = keep;
                included = included + keep;
            end
            app.CandidateTable.Data = data;
            status = sprintf('Included %d of %d rows.', included, total);
            if tf && included < total
                status = status + sprintf(" %d row(s) without a matching name or ID were left for you to tick.", total - included);
            end
            app.StatusLabel.Text = status;
        end

        function mask = nameMatchedRows(app)
            % Rows labelled "name matches". A name that several institutions of
            % one account share is left to the reviewer.
            data = app.CandidateTable.Data;
            mask = false(size(data, 1), 1);
            if isempty(data)
                return;
            end
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, 'src', 'openalex'));
            columnNames = string(app.CandidateTable.ColumnName(:))';
            column = @(name) string(data(:, find(columnNames == name, 1)));
            [~, mask] = describe_candidate_match(column("account"), column("openalex_institution_id"), ...
                column("display_name"), column("note"), column("status"));
        end

        function missing = accountsWithoutIncludedRow(app)
            data = app.CandidateTable.Data;
            missing = strings(0, 1);
            if isempty(data)
                return;
            end
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, 'src', 'openalex'));
            columnNames = string(app.CandidateTable.ColumnName(:))';
            column = @(name) data(:, find(columnNames == name, 1));
            missing = list_accounts_without_targets(string(column("account")), ...
                string(column("openalex_institution_id")), ...
                cellfun(@AnyResearchApp.includeValue, column("include")));
        end

        function proceed = confirmMissingAccounts(app, missing)
            % An account with no included row is not searched, so ask before
            % leaving the review step.
            proceed = true;
            if isempty(missing)
                return;
            end
            names = strjoin(missing, ", ");
            if isempty(app.MissingAccountsAnswerForTesting)
                choice = uiconfirm(app.UIFigure, ...
                    char("No row is included for: " + names + newline + newline + ...
                    "The batch will not search these institutions."), ...
                    'Institutions left out', 'Options', {'Back to review', 'Continue without them'}, ...
                    'DefaultOption', 1, 'CancelOption', 1, 'Icon', 'warning');
                proceed = strcmp(choice, 'Continue without them');
            else
                proceed = string(app.MissingAccountsAnswerForTesting) == "continue";
            end
            if ~proceed
                app.StatusLabel.Text = "Review not saved. No row is included for: " + names + ".";
            end
        end

        function [newRows, carriedRows] = countCandidateRows(app)
            candidateTable = AnyResearchApp.readCandidateCsv(app.BatchCandidatePath);
            carriedMask = AnyResearchApp.carriedCandidateMask(candidateTable);
            newRows = nnz(~carriedMask);
            carriedRows = nnz(carriedMask);
        end

        function onBatchRunComplete(app, result, err)
            if ~isempty(err)
                failure = AnyResearchApp.describeFailure(err, "Batch");
                app.StatusLabel.Text = failure.status;
                uialert(app.UIFigure, err.message, failure.title);
                return;
            end
            app.rememberOutputFolder(result.batch_dir);
            leftOut = "";
            if isfield(result, 'accounts_without_targets') && ~isempty(result.accounts_without_targets)
                leftOut = " Not searched (no included row): " + strjoin(result.accounts_without_targets, ", ") + ".";
            end
            if result.dry_run
                app.StatusLabel.Text = sprintf('Batch dry run complete: %d/%d institutions previewed (no works fetched).%s Output: %s', result.dry_run_count, result.total_institutions, leftOut, result.batch_dir);
                return;
            end
            app.StatusLabel.Text = sprintf('Batch complete: %d/%d institutions succeeded.%s Output: %s', result.success_count, result.total_institutions, leftOut, result.batch_dir);
        end

        function onPrepareInstitutionsComplete(app, result, err)
            if ~isempty(err)
                failure = AnyResearchApp.describeFailure(err, "Candidate generation");
                app.StatusLabel.Text = failure.status;
                uialert(app.UIFigure, err.message, failure.title);
                return;
            end
            app.BatchCandidatePath = string(result);
            app.loadCandidateReview();
            [newRows, carriedRows] = app.countCandidateRows();
            app.StatusLabel.Text = sprintf('Candidates generated: %d new rows, %d carried over from the current list. Review include, role and note.', newRows, carriedRows);
            app.showBatchStep(2);
        end

        function onSearchComplete(app, result, err, searchOptions)
            if nargin < 4
                searchOptions = struct();
            end
            if ~isempty(err)
                failure = AnyResearchApp.describeFailure(err, "Search");
                app.StatusLabel.Text = failure.status;
                uialert(app.UIFigure, err.message, failure.title);
                return;
            end
            app.rememberOutputFolder(result.run_dir);
            summary = AnyResearchApp.describeSearchSummary(result, searchOptions);
            if isfield(result, 'arxiv_skipped_reason') && strlength(string(result.arxiv_skipped_reason)) > 0
                summary = sprintf('%s (arXiv not added: %s)', summary, result.arxiv_skipped_reason);
            elseif isfield(result, 'arxiv_failed_reason')
                summary = sprintf('%s (arXiv not added: %s)', summary, result.arxiv_failed_reason);
            end
            app.StatusLabel.Text = sprintf('Search complete: %s. Output: %s', summary, result.run_dir);
        end

        function preview = getSearchCountPreview(app, searchOptions)
            if isempty(app.CountPreviewForTesting)
                preview = AnyResearchApp.previewSearchCount(searchOptions);
                return;
            end
            try
                preview = app.CountPreviewForTesting(searchOptions);
            catch err
                preview = struct('ok', false, 'total', NaN, 'message', string(err.message));
            end
        end

        function answer = getLimitAnswer(app, searchOptions, total)
            maxRecords = searchOptions.maxRecords;
            app.LastLimitQuestion = AnyResearchApp.describeLimitQuestion(total, searchOptions);
            if ~isempty(app.LimitAnswerForTesting)
                answer = string(app.LimitAnswerForTesting);
                return;
            end
            limitLabel = sprintf('Fetch first %d', maxRecords);
            allLabel = sprintf('Fetch all %d', total);
            choice = uiconfirm(app.UIFigure, ...
                char(app.LastLimitQuestion), ...
                'Search result limit', 'Options', {limitLabel, allLabel, 'Cancel'}, ...
                'DefaultOption', 1, 'CancelOption', 3, 'Icon', 'warning');
            if strcmp(choice, limitLabel)
                answer = "limit";
            elseif strcmp(choice, allLabel)
                answer = "all";
            else
                answer = "cancel";
            end
        end

        function settingsPath = resolveSettingsPath(app)
            if strlength(string(app.SettingsPathOverride)) > 0
                settingsPath = string(app.SettingsPathOverride);
                return;
            end
            projectRoot = AnyResearchApp.resolveProjectRoot();
            settingsPath = fullfile(projectRoot, 'config', 'settings.json');
        end

        function announceMissingApiKey(app)
            % Reads the environment variable and config/settings.json only.
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, 'src', 'config'));
            addpath(fullfile(projectRoot, 'src', 'openalex'));
            addpath(fullfile(projectRoot, 'src', 'util'));
            if ~app.showApiKeyStatus()
                app.StatusLabel.Text = 'OpenAlex API key is not set. Enter it in the Settings tab before searching.';
            end
        end

        function isSet = showApiKeyStatus(app)
            % Says whether a key is in use and where it comes from, never its value.
            isSet = load_openalex_api_key(app.resolveSettingsPath()) ~= "";
            if ~isSet
                app.ApiKeyStatusLabel.Text = 'Current key: not set.';
            elseif strlength(strtrim(string(getenv('ANYRESEARCH_OPENALEX_API_KEY')))) > 0
                app.ApiKeyStatusLabel.Text = 'Current key: set (environment variable ANYRESEARCH_OPENALEX_API_KEY).';
            else
                app.ApiKeyStatusLabel.Text = 'Current key: set (config/settings.json).';
            end
        end

        function saveApiKey(app)
            apiKey = strtrim(string(app.ApiKeyEditField.Value));
            if strlength(apiKey) == 0
                uialert(app.UIFigure, 'Enter an API key before saving.', 'API key required');
                return;
            end
            try
                settingsPath = app.resolveSettingsPath();
                if isfile(settingsPath); settings = jsondecode(fileread(settingsPath)); else; settings = struct(); end
                if ~isfield(settings, 'openalex'); settings.openalex = struct(); end
                settings.openalex.api_key = char(apiKey);
                settingsJson = string(jsonencode(settings, PrettyPrint=true));
                topLevelFields = string(fieldnames(settings));
                for fieldIndex = 1:numel(topLevelFields)
                    fieldName = topLevelFields(fieldIndex);
                    if startsWith(fieldName, 'x_')
                        restoredFieldName = '_' + extractAfter(fieldName, 'x_');
                        jsonField = string(newline) + string('  ') + char(34) + fieldName + char(34) + string(':');
                        restoredJsonField = string(newline) + string('  ') + char(34) + restoredFieldName + char(34) + string(':');
                        settingsJson = replace(settingsJson, jsonField, restoredJsonField);
                    end
                end
                writelines(settingsJson, settingsPath);
            catch err
                app.StatusLabel.Text = 'API key save failed.';
                uialert(app.UIFigure, err.message, 'API key save failed');
                return;
            end
            app.ApiKeyEditField.Value = '';
            app.showApiKeyStatus();
            if strlength(string(app.SettingsPathOverride)) > 0
                app.StatusLabel.Text = 'API key saved to the isolated test settings file.';
            else
                app.StatusLabel.Text = 'API key saved to config/settings.json. An environment variable still takes precedence.';
            end
        end

        function tf = confirmPromotion(app, savePath)
            % Ask before replacing an existing destination list. A new destination has
            % nothing to lose.
            summary = AnyResearchApp.describePromotion(app.BatchCandidatePath, savePath);
            if ~summary.replacesExisting
                tf = true;
                return;
            end
            if ~isempty(app.PromotionConfirmAnswer)
                tf = logical(app.PromotionConfirmAnswer);
            else
                choice = uiconfirm(app.UIFigure, char(summary.message), 'Replace institutions list?', ...
                    'Options', {'Promote', 'Cancel'}, 'DefaultOption', 2, 'CancelOption', 2, 'Icon', 'warning');
                tf = strcmp(choice, 'Promote');
            end
            if ~tf
                app.StatusLabel.Text = 'Promotion cancelled. The institutions list was not changed.';
            end
        end

        function saveCandidateReview(app)
            % Write back only the reviewer-editable columns so every other CSV
            % column (works_count included) and the row order stay untouched.
            candidateTable = AnyResearchApp.readCandidateCsv(app.BatchCandidatePath);
            reviewed = app.CandidateTable.Data;
            if size(reviewed, 1) ~= height(candidateTable)
                error('AnyResearch:candidateRows', ...
                    'The review table has %d rows but the candidate CSV has %d.', ...
                    size(reviewed, 1), height(candidateTable));
            end
            displayedNames = string(app.CandidateTable.ColumnName(:))';
            for name = ["include", "role", "note"]
                column = find(displayedNames == name, 1);
                if isempty(column); continue; end
                values = reviewed(:, column);
                if name == "include"
                    candidateTable.include = cellfun(@AnyResearchApp.includeValue, values);
                else
                    texts = strings(numel(values), 1);
                    for row = 1:numel(values)
                        texts(row) = string(values{row});
                    end
                    candidateTable.(name) = texts;
                end
            end
            writetable(candidateTable, app.BatchCandidatePath);
        end

        function ok = trySaveBatchFile(app, path, action)
            ok = false;
            try
                action();
                ok = true;
            catch err
                message = "Could not save " + string(path) + ". Check the file and folder permissions.";
                app.StatusLabel.Text = message;
                uialert(app.UIFigure, char(message + newline + newline + string(err.message)), 'Save failed');
            end
        end

        function showRunTargets(app)
            % Read again each time: the list may have been edited outside the app.
            listPath = app.ReviewedInstitutionsPath;
            if strlength(listPath) == 0
                lines = "No institutions list is selected.";
                names = strings(0, 1);
            else
                try
                    [names, leftOut] = AnyResearchApp.readRunTargets(listPath);
                    shownCount = min(numel(names), 10);
                    summary = "Institutions to search: " + numel(names);
                    if shownCount > 0
                        summary = summary + " - " + strjoin(names(1:shownCount), ", ");
                    end
                    if numel(names) > shownCount
                        summary = summary + " and " + (numel(names) - shownCount) + " more";
                    end
                    lines = [summary; "List: " + listPath];
                    if ~isempty(leftOut)
                        lines = [lines; "Not searched (no included row): " + strjoin(leftOut, ", ")];
                    end
                catch err
                    lines = ["The institutions list cannot be read: " + listPath; string(err.message)];
                    names = strings(0, 1);
                end
            end
            app.RunTargetsLabel.Text = cellstr(lines);
            app.RunTargetsLabel.Tooltip = cellstr([lines; names]);
        end

        function updateRunWithListButton(app)
            app.RunWithListButton.Enable = matlab.lang.OnOffSwitchState(strlength(app.ReviewedInstitutionsPath) > 0);
        end

        function runWithLoadedList(app)
            app.showBatchStep(4);
            app.RunStepFromList = true;
        end

        function goBackBatchStep(app)
            if app.BatchStep == 4 && app.RunStepFromList
                app.showBatchStep(1);
            else
                app.showBatchStep(max(1, app.BatchStep - 1));
            end
        end

        function updateInstitutionsListLabel(app)
            app.updateRunWithListButton();
            if strlength(app.ReviewedInstitutionsPath) == 0
                app.InstitutionsListLabel.Text = 'No list selected - candidates start fresh';
                app.InstitutionsListLabel.Tooltip = 'No institutions list is selected.';
            else
                app.InstitutionsListLabel.Text = app.ReviewedInstitutionsPath;
                app.InstitutionsListLabel.Tooltip = app.ReviewedInstitutionsPath;
            end
        end

        function updateInstitutionsListStatus(app, message)
            app.StatusLabel.Text = message;
            if isfile(app.BatchCandidatePath)
                app.StatusLabel.Text = string(app.StatusLabel.Text) + ' Generate candidates again to merge with this list.';
            end
        end

        function loadInstitutionsList(app)
            selectedPath = app.getInstitutionsListLoadPath();
            if strlength(selectedPath) == 0
                return;
            end
            if strcmpi(selectedPath, app.BatchCandidatePath)
                uialert(app.UIFigure, 'The candidate working file cannot be used as the institutions list.', ...
                    'Candidate file not allowed');
                return;
            end
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, 'src', 'openalex'));
            try
                [~, isLegacy] = read_institutions_review_csv(selectedPath);
            catch err
                uialert(app.UIFigure, err.message, 'Invalid institutions list');
                return;
            end
            app.ReviewedInstitutionsPath = selectedPath;
            app.updateInstitutionsListLabel();
            message = 'Institutions list loaded.';
            if isLegacy
                message = 'Institutions list loaded (old list format).';
            end
            app.updateInstitutionsListStatus(message);
        end

        function startNewInstitutionsList(app)
            app.ReviewedInstitutionsPath = "";
            app.updateInstitutionsListLabel();
            app.updateInstitutionsListStatus('Started a new institutions list.');
        end

        function selectedPath = getInstitutionsListLoadPath(app)
            if ~isempty(app.LoadListAnswerForTesting)
                selectedPath = string(app.LoadListAnswerForTesting);
                return;
            end
            projectRoot = AnyResearchApp.resolveProjectRoot();
            [fileName, folder] = uigetfile({'*.csv', 'CSV files (*.csv)'}, 'Load institutions list', ...
                fullfile(projectRoot, 'data', 'list'));
            if isequal(fileName, 0)
                selectedPath = "";
            else
                selectedPath = string(fullfile(folder, fileName));
            end
        end

        function savePath = getInstitutionsListSavePath(app)
            if ~isempty(app.SaveListAnswerForTesting)
                savePath = string(app.SaveListAnswerForTesting);
                return;
            end
            projectRoot = AnyResearchApp.resolveProjectRoot();
            initialPath = fullfile(projectRoot, 'data', 'list', app.suggestedListFileName());
            [fileName, folder] = uiputfile({'*.csv', 'CSV files (*.csv)'}, 'Save institutions list', initialPath);
            if isequal(fileName, 0)
                savePath = "";
            else
                savePath = string(fullfile(folder, fileName));
            end
        end

        function fileName = suggestedListFileName(app)
            stamp = string(datetime('now', 'Format', 'yyyyMMdd'));
            if strlength(app.ReviewedInstitutionsPath) == 0
                fileName = 'institutions_' + stamp + '.csv';
                return;
            end
            [~, baseName, extension] = fileparts(app.ReviewedInstitutionsPath);
            fileName = string(baseName) + '_' + stamp + string(extension);
        end

        function updateConditionsAvailability(app, loaderPath)
            app.ConditionsLoaderPath = string(loaderPath);
            available = isfile(app.ConditionsLoaderPath);
            app.LoadConditionsButton.Visible = matlab.lang.OnOffSwitchState(available);
            app.BatchLoadConditionsButton.Visible = matlab.lang.OnOffSwitchState(available);
            heights = app.BatchGenerateGrid.RowHeight;
            if available; heights{8} = 'fit'; else; heights{8} = 0; end
            app.BatchGenerateGrid.RowHeight = heights;
        end

        function path = getConditionsPath(app)
            if ~isempty(app.LoadConditionsAnswerForTesting)
                path = string(app.LoadConditionsAnswerForTesting);
                return;
            end
            [fileName, folder] = uigetfile({'*.json', 'Run or batch record (*.json)'}, ...
                'Load past conditions', fullfile(AnyResearchApp.resolveProjectRoot(), 'result'));
            if isequal(fileName, 0)
                path = "";
            else
                path = string(fullfile(folder, fileName));
            end
        end

        function loadConditions(app)
            path = app.getConditionsPath();
            if strlength(path) == 0
                return;
            end
            addpath(fullfile(AnyResearchApp.resolveProjectRoot(), 'src', 'pipeline'));
            try
                loaded = load_run_conditions(path);
                report = app.applyConditions(loaded);
            catch err
                app.LastLoadReport = string(err.message);
                app.StatusLabel.Text = 'The conditions were not loaded.';
                uialert(app.UIFigure, char(app.LastLoadReport), 'Could not load conditions');
                return;
            end
            app.LastLoadReport = report;
            app.StatusLabel.Text = 'Past conditions loaded. Check them before running.';
            uialert(app.UIFigure, char(report), 'Conditions loaded', 'Icon', 'info');
        end

        function fields = conditionFields(app, kind)
            % Argument name, component on screen, and the kind of value it holds.
            if kind == "batch"
                fields = {'query', app.BatchQueryEditField, "text"; ...
                    'fromDate', app.BatchFromDatePicker, "date"; ...
                    'toDate', app.BatchToDatePicker, "date"; ...
                    'language', app.BatchLanguageEditField, "text"; ...
                    'requireOpenAccess', app.BatchRequireOpenAccessCheckBox, "flag"; ...
                    'filterCountryCode', app.BatchCountryEditField, "text"; ...
                    'sortBy', app.BatchSortByDropDown, "sort"; ...
                    'dryRun', app.BatchDryRunCheckBox, "flag"};
                return;
            end
            fields = {'query', app.QueryEditField, "text"; ...
                'fromDate', app.FromDatePicker, "date"; ...
                'toDate', app.ToDatePicker, "date"; ...
                'language', app.LanguageEditField, "text"; ...
                'requireOpenAccess', app.RequireOpenAccessCheckBox, "flag"; ...
                'requireAbstract', app.RequireAbstractCheckBox, "flag"; ...
                'filterCountryCode', app.CountryCodeEditField, "text"; ...
                'sortBy', app.SortByDropDown, "sort"; ...
                'searchField', app.SearchFieldDropDown, "choice"; ...
                'filterType', app.FilterTypeEditField, "text"; ...
                'citedByMin', app.CitedByMinField, "number"; ...
                'citedByMax', app.CitedByMaxField, "number"; ...
                'seedId', app.SeedIdEditField, "text"; ...
                'snowballMode', app.SnowballModeDropDown, "choice"; ...
                'useArxiv', app.UseArxivCheckBox, "flag"; ...
                'topN', app.TopNField, "number"; ...
                'maxRecords', app.MaxRecordsField, "number"; ...
                'firstAuthorInstitution', app.InstitutionEditField, "text"; ...
                'firstAuthorInstitutionId', app.InstitutionIdEditField, "text"; ...
                'enablePdfDownload', app.EnablePdfDownloadCheckBox, "flag"; ...
                'pdfMaxRows', app.PdfMaxRowsField, "number"; ...
                'enablePdfTextExtraction', app.EnablePdfTextCheckBox, "flag"; ...
                'enableKeywordEvidence', app.EnableKeywordEvidenceCheckBox, "flag"};
        end

        function setConditionField(~, component, type, value)
            switch type
                case "date"
                    if strlength(value) == 0
                        component.Value = NaT;
                    else
                        component.Value = datetime(value, 'InputFormat', 'yyyy-MM-dd');
                    end
                case "flag"
                    component.Value = logical(value);
                case "number"
                    component.Value = double(value);
                case "sort"
                    % Code may run with a sort order the list does not offer, such as none.
                    offered = {'cited_by_count:desc', 'publication_date:desc', 'relevance_score'};
                    component.ItemsData = [];
                    component.Items = offered;
                    value = char(value);
                    if ~ismember(value, offered)
                        label = value;
                        if isempty(label); label = '(none: API default)'; end
                        component.Items = [offered, {label}];
                        component.ItemsData = [offered, {value}];
                    end
                    component.Value = value;
                otherwise
                    component.Value = char(strjoin(string(value), "|"));
            end
        end

        function text = describeConditionField(~, component, type)
            value = component.Value;
            if type == "date"
                if isnat(value); text = "(none)"; else; text = string(value, 'yyyy-MM-dd'); end
                return;
            end
            text = strjoin(string(value), " ");
            if strlength(text) == 0; text = "(empty)"; end
        end

        function report = applyConditions(app, loaded)
            options = loaded.options;
            options.query = loaded.query;
            options.fromDate = loaded.fromDate;
            options.toDate = loaded.toDate;
            recordedLimit = isfield(options, 'maxRecords');
            if loaded.kind == "pipeline" && ~recordedLimit && isfield(loaded.resolved, 'maxRecords')
                options.maxRecords = loaded.resolved.maxRecords;
            end

            fields = app.conditionFields(loaded.kind);
            changed = strings(0, 1);
            for row = 1:size(fields, 1)
                [name, component, type] = fields{row, :};
                if ~isfield(options, name); continue; end
                previous = app.describeConditionField(component, type);
                app.setConditionField(component, type, options.(name));
                current = app.describeConditionField(component, type);
                if previous ~= current
                    changed(end+1, 1) = string(name) + ": " + previous + " -> " + current; %#ok<AGROW>
                end
            end

            if loaded.kind == "batch"
                wanted = ["requireAbstract", "searchField", "filterType", "citedByMin", "citedByMax", ...
                    "maxPages", "maxRecords", "candidateMaxPages", "firstAuthorFilterMode", "useArxiv"];
                wanted = wanted(ismember(wanted, loaded.nonDefault));
            else
                wanted = ["excludeRetracted", "firstAuthorInstitutionAliases", "firstAuthorFilterMode", ...
                    "maxRowsForValidation", "samplingMode", "arxivMaxResults"];
                wanted = wanted(ismember(wanted, loaded.nonDefault));
                % Passing Max records would overwrite the page limits, so they are carried instead.
                if ~recordedLimit && isfield(options, 'candidateMaxPages') ...
                        && options.candidateMaxPages ~= options.maxPages
                    wanted = [wanted, "maxPages", "candidateMaxPages"];
                end
            end
            carried = struct();
            for name = wanted
                carried.(name) = options.(name);
            end

            notApplied = setdiff(loaded.nonDefault, ...
                [string(fields(:, 1)); wanted(:); "showCountPreview"], 'stable');
            if recordedLimit && loaded.kind == "pipeline"
                notApplied = setdiff(notApplied, ["maxPages"; "candidateMaxPages"], 'stable');
            end

            if loaded.kind == "batch"
                app.BatchCarried = carried;
                app.ReviewedInstitutionsPath = string(loaded.institutionsCsv);
                app.updateInstitutionsListLabel();
                app.MainTabGroup.SelectedTab = app.BatchTab;
                app.showBatchStep(4);
                app.RunStepFromList = true;
            else
                app.SearchCarried = carried;
                app.LoadedMaxRecords = app.MaxRecordsField.Value;
                app.MainTabGroup.SelectedTab = app.SearchTab;
                app.announcePythonEnv();
            end
            app.showCarriedConditions();

            report = strjoin([ ...
                "Changed on screen:"; AnyResearchApp.listOrNone(changed); ...
                ""; "Carried over (no field on screen; used when you run):"; ...
                AnyResearchApp.listOrNone(AnyResearchApp.describeSettings(carried)); ...
                ""; "Recorded but not applied in the app:"; AnyResearchApp.listOrNone(notApplied); ...
                ""; "Output settings, not loaded (defaults are used):"; ...
                AnyResearchApp.listOrNone(loaded.notRestored)], newline);
        end

        function showCarriedConditions(app)
            searchRow = app.showCarried(app.SearchCarried, app.CarriedConditionsLabel, ...
                app.ClearCarriedConditionsButton);
            heights = app.SearchGrid.RowHeight;
            heights{2} = searchRow;
            app.SearchGrid.RowHeight = heights;
            batchRow = app.showCarried(app.BatchCarried, app.BatchCarriedConditionsLabel, ...
                app.BatchClearCarriedConditionsButton);
            heights = app.BatchRunGrid.RowHeight;
            heights{13} = batchRow;
            app.BatchRunGrid.RowHeight = heights;
            if isfield(app.BatchCarried, 'maxRecords') || isfield(app.BatchCarried, 'maxPages')
                app.BatchLimitLabel.Text = 'The fetch limit per institution comes from the loaded conditions.';
            else
                app.BatchLimitLabel.Text = ['At most 1,000 matching works per institution are fetched ' ...
                    'and checked; the rest are not.'];
            end
        end

        function rowHeight = showCarried(~, carried, label, button)
            shown = ~isempty(fieldnames(carried));
            label.Visible = matlab.lang.OnOffSwitchState(shown);
            button.Visible = matlab.lang.OnOffSwitchState(shown);
            rowHeight = 0;
            label.Text = '';
            if shown
                rowHeight = 'fit';
                label.Text = char("Carried over from the loaded record: " + ...
                    strjoin(AnyResearchApp.describeSettings(carried), "; "));
            end
        end

        function clearCarriedConditions(app, kind)
            if kind == "batch"
                app.BatchCarried = struct();
            else
                app.SearchCarried = struct();
            end
            app.showCarriedConditions();
        end

        function showBatchStep(app, step)
            step = max(1, min(4, step));
            heights = {0, 0, 0, 0}; heights{step} = '1x';
            app.BatchContentGrid.RowHeight = heights;
            app.BatchGeneratePanel.Visible = step == 1; app.BatchReviewPanel.Visible = step == 2;
            app.BatchPromotePanel.Visible = step == 3; app.BatchRunPanel.Visible = step == 4;
            app.BatchBackButton.Enable = matlab.lang.OnOffSwitchState(step > 1);
            app.BatchStep = step;
            if step == 4
                app.showRunTargets();
            end
            if step ~= 4
                app.RunStepFromList = false;
            end
        end

    end

    methods (Access = public)

        function setLoadConditionsAnswerForTesting(app, answer)
            app.LoadConditionsAnswerForTesting = answer;
        end

        function report = getLoadReportForTesting(app)
            report = app.LastLoadReport;
        end

        function setCodeExporterForTesting(app, exporterPath)
            app.updateExporterAvailability(exporterPath);
        end

        function setConditionsLoaderForTesting(app, loaderPath)
            app.updateConditionsAvailability(loaderPath);
        end

        function options = getBatchRunOptionsForTesting(app)
            options = app.getBatchRunOptions();
        end

        function onBatchRunCompleteForTesting(app, result, err)
            app.onBatchRunComplete(result, err);
        end

        function onPrepareInstitutionsCompleteForTesting(app, result, err)
            app.onPrepareInstitutionsComplete(result, err);
        end

        function onSearchCompleteForTesting(app, result, err)
            app.onSearchComplete(result, err);
        end

        function loadCandidateReviewForTesting(app)
            app.loadCandidateReview();
        end

        function options = getBatchPrepareOptionsForTesting(app)
            options = app.getBatchPrepareOptions();
        end

        function searchOptions = getSearchOptionsForTesting(app)
            searchOptions = app.getSearchOptions();
        end

        function summary = describePromotionForTesting(app)
            summary = AnyResearchApp.describePromotion(app.BatchCandidatePath, app.ReviewedInstitutionsPath);
        end

        function setLoadListAnswerForTesting(app, answer)
            app.LoadListAnswerForTesting = answer;
        end

        function setSaveListAnswerForTesting(app, answer)
            app.SaveListAnswerForTesting = answer;
        end

        function loadInstitutionsListForTesting(app)
            app.loadInstitutionsList();
        end

        function startNewListForTesting(app)
            app.startNewInstitutionsList();
        end

        function path = getReviewedInstitutionsPathForTesting(app)
            path = app.ReviewedInstitutionsPath;
        end

        function fileName = suggestedListFileNameForTesting(app)
            fileName = app.suggestedListFileName();
        end

        function setPromotionConfirmForTesting(app, answer)
            app.PromotionConfirmAnswer = answer;
        end

        function setSeedHintAnswerForTesting(app, answer)
            app.SeedHintAnswer = answer;
        end

        function setInstitutionPickerDriverForTesting(app, fn)
            app.InstitutionPickerDriverForTesting = fn;
        end

        function setCountPreviewForTesting(app, fn)
            app.CountPreviewForTesting = fn;
        end

        function setSearchRunnerForTesting(app, fn)
            app.SearchRunnerForTesting = fn;
        end

        function setMissingAccountsAnswerForTesting(app, answer)
            app.MissingAccountsAnswerForTesting = answer;
        end

        function setLimitAnswerForTesting(app, answer)
            app.LimitAnswerForTesting = answer;
        end

        function question = getLimitQuestionForTesting(app)
            question = app.LastLimitQuestion;
        end

        function setCanOpenFoldersForTesting(app, tf)
            app.CanOpenFoldersForTesting = tf;
        end

        function setPythonEnvForTesting(app, info)
            app.PythonEnvForTesting = info;
        end

        function setFolderOpenerForTesting(app, fn)
            app.FolderOpener = fn;
        end

        function proceed = confirmSeedLikeQueryForTesting(app)
            proceed = app.confirmSeedLikeQuery();
        end

        function setBusyForTesting(app, tf)
            app.setBusy(tf);
        end

        function promoteCandidatesForTesting(app)
            app.PromoteCandidatesButtonPushed([]);
        end

        function reviewCandidatesForTesting(app)
            app.ReviewCandidatesButtonPushed([]);
        end

        function runBatchForTesting(app)
            app.RunBatchButtonPushed([]);
        end

        function runSearchForTesting(app)
            app.SearchRunButtonPushed([]);
        end

        function saveApiKeyForTesting(app)
            app.SaveApiKeyButtonPushed([]);
        end

        function setBatchPathsForTesting(app, candidatePath, reviewedPath)
            arguments
                app
                candidatePath (1,1) string
                reviewedPath (1,1) string
            end
            app.BatchCandidatePath = candidatePath;
            app.ReviewedInstitutionsPath = reviewedPath;
            app.updateInstitutionsListLabel();
        end

        function setBatchStepForTesting(app, step)
            arguments
                app
                step (1,1) double
            end
            app.showBatchStep(step);
        end

        function setSettingsPathForTesting(app, settingsPath)
            arguments
                app
                settingsPath (1,1) string
            end
            app.SettingsPathOverride = settingsPath;
            app.showApiKeyStatus();
        end

    end

    methods (Static)

        function openFolderInOs(folderPath)
            folderPath = char(string(folderPath));
            if ispc
                winopen(folderPath);
                return;
            end
            quotedPath = ['"' strrep(folderPath, '"', '\\"') '"'];
            if ismac
                [status, message] = system(['open ' quotedPath]);
            else
                [status, message] = system(['xdg-open ' quotedPath]);
            end
            if status ~= 0
                error('AnyResearch:openOutputFolder', '%s', strtrim(message));
            end
        end

        function lines = describeSettings(settings)
            names = string(fieldnames(settings));
            lines = strings(numel(names), 1);
            for index = 1:numel(names)
                lines(index) = names(index) + " = " + string(jsonencode(settings.(names(index))));
            end
        end

        function lines = listOrNone(items)
            lines = "  " + string(items(:));
            if isempty(lines); lines = "  (none)"; end
        end

        function period = defaultPeriod(asOf)
            toDate = dateshift(asOf, 'start', 'day');
            period = struct('from', toDate - calyears(1), 'to', toDate);
        end

        function assertDateRange(fromDate, toDate)
            % An unset (NaT) side leaves that end of the range open.
            if ~isnat(fromDate) && ~isnat(toDate) && fromDate > toDate
                error('AnyResearch:invalidDateRange', 'From date must not be later than To date.');
            end
        end

        function query = validatedQuery(text)
            % Same grammar as the OpenAlex search and the PDF evidence (docs/dev/adr.md ADR-004).
            AnyResearchApp.addExpressionPath();
            query = strtrim(string(text));
            try
                parse_search_expression(query);
            catch err
                error('AnyResearch:invalidQuery', 'Query: %s', err.message);
            end
        end

        function country = validatedCountry(text)
            AnyResearchApp.addExpressionPath();
            try
                country = normalize_country_expression(string(text));
            catch err
                error('AnyResearch:invalidCountry', '%s', err.message);
            end
        end

        function addExpressionPath()
            addpath(fullfile(AnyResearchApp.resolveProjectRoot(), "src", "util"));
        end

        function info = describeFailure(err, kind)
            kind = string(kind);
            inputErrorIds = ["AnyResearch:invalidDateRange", ...
                "AnyResearch:invalidCitationRange", "AnyResearch:emptyBatchQuery", ...
                "AnyResearch:invalidQuery", "AnyResearch:invalidCountry", "run_pipeline:InstitutionNotResolved"];
            if ismember(string(err.identifier), ["run_pipeline:NoApiKey", "openalex:NoApiKey"])
                info = struct('title', kind + " failed", ...
                    'status', kind + " failed: the API key is not set. Enter it in the Settings tab.");
            elseif ismember(string(err.identifier), inputErrorIds)
                info = struct('title', "Check your input", 'status', "Check your input.");
            else
                info = struct('title', kind + " failed", 'status', kind + " failed.");
            end
        end

        function preview = previewSearchCount(searchOptions)
            preview = struct('ok', false, 'total', NaN, 'message', "");
            try
                projectRoot = AnyResearchApp.resolveProjectRoot();
                addpath(fullfile(projectRoot, "src", "pipeline"));
                extra = struct();
                for name = ["excludeRetracted", "firstAuthorInstitutionAliases"]
                    if isfield(searchOptions, 'carried') && isfield(searchOptions.carried, name)
                        extra.(name) = searchOptions.carried.(name);
                    end
                end
                extra = namedargs2cell(extra);
                raw = preview_search_count(searchOptions.query, searchOptions.fromDate, searchOptions.toDate, ...
                    extra{:}, ...
                    language=searchOptions.language, requireOpenAccess=searchOptions.requireOpenAccess, ...
                    requireAbstract=searchOptions.requireAbstract, filterCountryCode=searchOptions.filterCountryCode, ...
                    filterType=searchOptions.filterType, citedByMin=searchOptions.citedByMin, ...
                    citedByMax=searchOptions.citedByMax, searchField=searchOptions.searchField, ...
                    firstAuthorInstitution=searchOptions.firstAuthorInstitution, ...
                    firstAuthorInstitutionId=searchOptions.firstAuthorInstitutionId);
                preview = struct('ok', true, 'total', double(raw.total_hits), 'message', "");
            catch err
                preview.message = string(err.message);
            end
        end

        function [names, leftOut] = readRunTargets(listPath)
            % The accounts a batch would search, and those it would skip, read the same way.
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, 'src', 'openalex'));
            addpath(fullfile(projectRoot, 'src', 'util'));
            previous = warning('off', 'all');
            restore = onCleanup(@() warning(previous));
            rows = read_institutions_review_csv(listPath);
            accounts = unique(rows.account(rows.account ~= ""), 'stable');
            try
                targets = load_institutions_list(listPath);
                names = string(targets.account);
            catch err
                if ~strcmp(err.identifier, 'load_institutions_list:NoTargets')
                    rethrow(err);
                end
                names = strings(0, 1);
            end
            leftOut = accounts(~ismember(accounts, names));
        end

        function question = describeLimitQuestion(total, searchOptions)
            % With a first-author institution the count is not the number of results.
            if strlength(searchOptions.firstAuthorInstitution) > 0 || strlength(searchOptions.firstAuthorInstitutionId) > 0
                question = sprintf(['%d works match this search before the first-author filter. ' ...
                    'Only fetched works are checked for the first author''s institution; ' ...
                    'works that are not fetched are not checked. Choose how many to fetch.'], total);
            else
                question = sprintf('%d works match this search. Choose how many to fetch.', total);
            end
            question = string(question);
        end

        function summary = describeSearchSummary(result, searchOptions)
            rows = double(result.rows_fetched);
            hasTotal = isfield(result, 'total_hits') && isfinite(double(result.total_hits));
            if hasTotal
                total = double(result.total_hits);
            else
                total = NaN;
            end
            limitReached = isfield(result, 'limit_reached') && logical(result.limit_reached);
            % The limit and the match count are OpenAlex's, so arXiv rows are counted apart.
            arxivRows = 0;
            if limitReached && isfield(result, 'arxiv_added_rows')
                arxivRows = double(result.arxiv_added_rows);
            end
            rows = rows - arxivRows;
            hasInstitution = isfield(searchOptions, 'firstAuthorInstitution') && ...
                strlength(strtrim(string(searchOptions.firstAuthorInstitution))) > 0;
            hasInstitutionId = isfield(searchOptions, 'firstAuthorInstitutionId') && ...
                strlength(strtrim(string(searchOptions.firstAuthorInstitutionId))) > 0;
            if hasInstitution || hasInstitutionId
                if limitReached && hasTotal
                    summary = sprintf('%d works (limit reached: not all of the %d matches were checked against the first-author institution)', rows, total);
                elseif hasTotal
                    summary = sprintf('%d works (OpenAlex matched %d before the first-author filter)', rows, total);
                else
                    summary = sprintf('%d works', rows);
                end
            elseif limitReached && hasTotal
                summary = sprintf('%d of %d works (limit reached)', rows, total);
            else
                summary = sprintf('%d works', rows);
            end
            if arxivRows > 0
                summary = sprintf('%s, plus %d from arXiv', summary, arxivRows);
            end
        end

        function tf = looksLikeSeedId(text)
            text = strtrim(string(text));
            doiPattern = '^(?:doi:|https://doi\.org/|http://dx\.doi\.org/)?10\.\d{4,9}/\S+$';
            workIdPattern = '^(?:https://openalex\.org/)?W\d{6,}$';
            tf = ~isempty(regexp(text, doiPattern, 'once', 'ignorecase')) ...
                || ~isempty(regexp(text, workIdPattern, 'once', 'ignorecase'));
        end

        function summary = describePromotion(candidatePath, reviewedPath)
            % What promoting will do to an existing reviewed list: how many institutions are
            % included in the new list and in the current one (a legacy two-column file counts
            % every row as included, as the batch does).
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, "src", "openalex"));
            candidate = AnyResearchApp.readCandidateCsv(candidatePath);
            newIncluded = nnz(arrayfun(@AnyResearchApp.includeValue, candidate.include) > 0);
            summary = struct('replacesExisting', isfile(reviewedPath), 'newIncluded', newIncluded, ...
                'currentIncluded', 0, 'currentIsLegacy', false, 'message', "");
            if ~summary.replacesExisting
                return;
            end
            try
                [current, isLegacy] = read_institutions_review_csv(reviewedPath);
                summary.currentIncluded = nnz(arrayfun(@AnyResearchApp.includeValue, current.include) > 0);
                summary.currentIsLegacy = isLegacy;
            catch
                summary.currentIncluded = -1;   % unreadable: still ask before replacing it
            end
            if summary.currentIncluded < 0
                currentText = "an unreadable list";
            else
                currentText = string(summary.currentIncluded) + " in the current list";
                if summary.currentIsLegacy
                    currentText = currentText + " (the old list format counts every row as included)";
                end
            end
            summary.message = "This replaces the current institutions list:" + newline + string(reviewedPath) + newline + newline + ...
                "Included institutions: " + newIncluded + " in the new list, " + currentText + "." + newline + ...
                "The current file is saved as a backup copy (.bak) first.";
        end

        function candidateTable = readCandidateCsv(csvPath)
            % Text columns are read as string with blanks as "" (an all-blank
            % column such as note would otherwise become NaN doubles and be
            % written back as "NaN"); only include and works_count are numeric.
            importOptions = detectImportOptions(csvPath, TextType="string", Delimiter=",");
            textVariables = setdiff(string(importOptions.VariableNames), ["include", "works_count"]);
            importOptions = setvartype(importOptions, cellstr(textVariables), "string");
            importOptions = setvaropts(importOptions, cellstr(textVariables), FillValue="");
            candidateTable = readtable(csvPath, importOptions);
        end

        function mask = carriedCandidateMask(candidateTable)
            mask = contains(string(candidateTable.note), "not returned by API on");
        end

        function value = includeValue(cellValue)
            % Include value of a table cell or CSV field -> 1/0 (blank or unparsable means skip).
            if isnumeric(cellValue) || islogical(cellValue)
                value = double(cellValue);
            else
                value = str2double(string(cellValue));
            end
            if isempty(value) || isnan(value)
                value = 0;
            end
        end

        function projectRoot = resolveProjectRoot()
            % mfilename('fullpath') does not resolve correctly when this
            % class is loaded from the packaged AnyResearchApp.mlapp (it
            % resolves to a path outside the repository), so project-root
            % lookups must go through which() on the class name instead,
            % which resolves correctly for both the plain-text src/app/
            % source and the packaged .mlapp.
            appFilePath = which('AnyResearchApp');
            if isempty(appFilePath)
                appFilePath = mfilename('fullpath');
            end
            projectRoot = AnyResearchApp.projectRootFor(appFilePath);
        end

        function projectRoot = projectRootFor(appFilePath)
            % The release .mlapp lives in mlapp/ (one level below the root); a file exported
            % before the move sits at the root. The plain-text source is in src/app/.
            appFilePath = char(appFilePath);
            if endsWith(lower(appFilePath), '.mlapp')
                projectRoot = fileparts(appFilePath);
                [parent, folderName] = fileparts(projectRoot);
                if strcmpi(folderName, 'mlapp')
                    projectRoot = parent;
                end
            else
                projectRoot = fileparts(fileparts(fileparts(appFilePath)));
            end
        end

        function candidatePath = prepareInstitutions(options)
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, "src", "openalex"));
            addpath(fullfile(projectRoot, "src", "config"));
            addpath(fullfile(projectRoot, "src", "util"));
            candidatePath = prepare_institutions_csv(options.targetNames, ...
                outputPath=options.candidatePath, countryFilter=options.countryFilter, ...
                maxCandidates=3, mergeWith=options.reviewedPath);
        end

        function result = runBatchPipeline(options)
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, "src", "pipeline"));
            carried = {};
            if isfield(options, 'carried'); carried = namedargs2cell(options.carried); end
            result = run_batch_from_institutions_list(options.institutionsCsv, options.query, options.fromDate, options.toDate, ...
                carried{:}, ...
                language=options.language, requireOpenAccess=options.requireOpenAccess, ...
                filterCountryCode=options.filterCountryCode, sortBy=options.sortBy, ...
                batchRootDir=options.batchRootDir, dryRun=options.dryRun);
        end

        function result = runSearchPipeline(searchOptions)
            projectRoot = AnyResearchApp.resolveProjectRoot();
            addpath(fullfile(projectRoot, "src", "pipeline"));
            carried = struct();
            if isfield(searchOptions, 'carried'); carried = searchOptions.carried; end
            limit = {'maxRecords', searchOptions.maxRecords};
            if isfield(carried, 'candidateMaxPages')
                if searchOptions.maxRecords == searchOptions.loadedMaxRecords
                    limit = {};
                else
                    carried = rmfield(carried, {'maxPages', 'candidateMaxPages'});
                end
            end
            extra = [limit, namedargs2cell(carried)];
            result = run_pipeline(searchOptions.query, searchOptions.fromDate, searchOptions.toDate, ...
                extra{:}, ...
                language=searchOptions.language, requireOpenAccess=searchOptions.requireOpenAccess, ...
                requireAbstract=searchOptions.requireAbstract, filterCountryCode=searchOptions.filterCountryCode, ...
                sortBy=searchOptions.sortBy, searchField=searchOptions.searchField, filterType=searchOptions.filterType, ...
                citedByMin=searchOptions.citedByMin, citedByMax=searchOptions.citedByMax, ...
                seedId=searchOptions.seedId, snowballMode=searchOptions.snowballMode, topN=searchOptions.topN, ...
                firstAuthorInstitution=searchOptions.firstAuthorInstitution, ...
                firstAuthorInstitutionId=searchOptions.firstAuthorInstitutionId, ...
                useArxiv=searchOptions.useArxiv, showCountPreview=false, ...
                enablePdfDownload=searchOptions.enablePdfDownload, pdfMaxRows=searchOptions.pdfMaxRows, ...
                enablePdfTextExtraction=searchOptions.enablePdfTextExtraction, ...
                enableKeywordEvidence=searchOptions.enableKeywordEvidence);
            if isfield(searchOptions, 'previewTotal') && isfinite(searchOptions.previewTotal)
                result.total_hits = int32(searchOptions.previewTotal);
                result.limit_reached = searchOptions.previewTotal > searchOptions.maxRecords;
            end
        end

    end

    % Callbacks that handle component events
    methods

        % Code that executes after component creation
        function startupFcn(app)
            app.UIFigure.AutoResizeChildren = 'off';
            app.UIFigure.SizeChangedFcn = @(~, ~) app.applyResponsiveLayout();
            app.applyResponsiveLayout();
            period = AnyResearchApp.defaultPeriod(datetime('now'));
            app.FromDatePicker.Value = period.from;
            app.ToDatePicker.Value = period.to;
            app.BatchFromDatePicker.Value = period.from;
            app.BatchToDatePicker.Value = period.to;
            projectRoot = AnyResearchApp.resolveProjectRoot();
            app.BatchCandidatePath = string(fullfile(projectRoot, 'data', 'list', 'institutions_candidate.csv'));
            defaultListPath = string(fullfile(projectRoot, 'data', 'list', 'institutions.csv'));
            if isfile(defaultListPath)
                app.ReviewedInstitutionsPath = defaultListPath;
            else
                app.ReviewedInstitutionsPath = "";
            end
            app.showBatchStep(1);
            app.updateInstitutionsListLabel();
            app.CandidateTable.ColumnEditable = logical([0 0 0 0 0 1 1 1 0]);
            app.associateFieldLabels();
            app.OpenOutputButton.ButtonPushedFcn = @(~, ~) app.openOutputFolder();
            app.ExportCodeButton.ButtonPushedFcn = @(~, ~) app.exportCode();
            app.updateExporterAvailability(fullfile(projectRoot, 'src', 'pipeline', 'export_run_code.m'));
            app.IncludeAllButton.ButtonPushedFcn = @(~, ~) app.setAllInclude(true);
            app.IncludeNoneButton.ButtonPushedFcn = @(~, ~) app.setAllInclude(false);
            app.LoadInstitutionsButton.ButtonPushedFcn = @(~, ~) app.loadInstitutionsList();
            app.StartNewListButton.ButtonPushedFcn = @(~, ~) app.startNewInstitutionsList();
            app.RunWithListButton.ButtonPushedFcn = @(~, ~) app.runWithLoadedList();
            app.LoadConditionsButton.ButtonPushedFcn = @(~, ~) app.loadConditions();
            app.BatchLoadConditionsButton.ButtonPushedFcn = @(~, ~) app.loadConditions();
            app.ClearCarriedConditionsButton.ButtonPushedFcn = @(~, ~) app.clearCarriedConditions("pipeline");
            app.BatchClearCarriedConditionsButton.ButtonPushedFcn = @(~, ~) app.clearCarriedConditions("batch");
            app.updateConditionsAvailability(fullfile(projectRoot, 'src', 'pipeline', 'load_run_conditions.m'));
            app.PdfTextTooltip = string(app.EnablePdfTextCheckBox.Tooltip);
            app.EnablePdfDownloadCheckBox.ValueChangedFcn = @(~, ~) app.announcePythonEnv();
            app.EnablePdfTextCheckBox.ValueChangedFcn = @(~, ~) app.announcePythonEnv();
            app.announceMissingApiKey();
        end

        % Close request function: UIFigure
        function CloseRequestFcn(app, event)
            delete(app.UIFigure);
        end

        % Button pushed function: SearchRunButton
        function SearchRunButtonPushed(app, event)
            if ~app.hasSearchQuery()
                uialert(app.UIFigure, 'Enter a search query or a seed DOI / OpenAlex work ID before running.', 'Query required');
                return;
            end
            if ~app.confirmSeedLikeQuery()
                return;
            end
            app.setBusy(true);
            busyCleanup = onCleanup(@() app.restoreIdleAfterBusyError());
            app.StatusLabel.Text = 'Search is running...';
            drawnow;
            try
                searchOptions = app.getSearchOptions();
                [searchOptions, cancelled] = app.chooseSearchInstitutions(searchOptions);
                if ~cancelled && searchOptions.seedId == ""
                    preview = app.getSearchCountPreview(searchOptions);
                    if preview.ok && isfinite(preview.total)
                        searchOptions.previewTotal = double(preview.total);
                        if preview.total > searchOptions.maxRecords
                            answer = app.getLimitAnswer(searchOptions, preview.total);
                            switch answer
                                case "all"
                                    searchOptions.maxRecords = double(preview.total);
                                case "cancel"
                                    cancelled = true;
                            end
                        end
                    end
                end
                if cancelled
                    app.StatusLabel.Text = 'Search cancelled before fetching works.';
                elseif isempty(app.SearchRunnerForTesting)
                    result = AnyResearchApp.runSearchPipeline(searchOptions);
                    app.onSearchComplete(result, [], searchOptions);
                else
                    result = app.SearchRunnerForTesting(searchOptions);
                    app.onSearchComplete(result, [], searchOptions);
                end
            catch err
                app.onSearchComplete([], err);
            end
            app.setBusy(false);
            if ~isempty(busyCleanup); clear busyCleanup; end
        end

        % Button pushed function: GenerateCandidatesButton
        function GenerateCandidatesButtonPushed(app, event)
            app.setBusy(true);
            busyCleanup = onCleanup(@() app.restoreIdleAfterBusyError());
            app.StatusLabel.Text = 'Generating institution candidates...';
            drawnow;
            try
                result = AnyResearchApp.prepareInstitutions(app.getBatchPrepareOptions());
                app.onPrepareInstitutionsComplete(result, []);
            catch err
                app.onPrepareInstitutionsComplete([], err);
            end
            app.setBusy(false);
            if ~isempty(busyCleanup); clear busyCleanup; end
        end

        % Button pushed function: ReviewCandidatesButton
        function ReviewCandidatesButtonPushed(app, event)
            if ~isfile(app.BatchCandidatePath)
                uialert(app.UIFigure, 'Generate institution candidates before reviewing.', 'Candidates required');
                return;
            end
            missing = app.accountsWithoutIncludedRow();
            if ~app.confirmMissingAccounts(missing)
                return;
            end
            if ~app.trySaveBatchFile(app.BatchCandidatePath, @() app.saveCandidateReview())
                return;
            end
            leftOut = "";
            if ~isempty(missing)
                leftOut = "Not searched (no included row): " + strjoin(missing, ", ") + ". ";
            end
            app.StatusLabel.Text = "Review saved. " + leftOut + "Promote the reviewed candidates to use them in a batch run.";
            app.showBatchStep(3);
        end

        % Button pushed function: PromoteCandidatesButton
        function PromoteCandidatesButtonPushed(app, event)
            if ~isfile(app.BatchCandidatePath)
                uialert(app.UIFigure, 'Generate institution candidates before promoting.', 'Candidates required');
                return;
            end
            if ~app.trySaveBatchFile(app.BatchCandidatePath, @() app.saveCandidateReview())
                return;
            end
            savePath = app.getInstitutionsListSavePath();
            if strlength(savePath) == 0
                return;
            end
            if strcmpi(savePath, app.BatchCandidatePath)
                uialert(app.UIFigure, 'The candidate working file cannot be the promotion destination.', ...
                    'Candidate file not allowed');
                return;
            end
            if ~app.confirmPromotion(savePath)
                return;
            end
            if ~app.trySaveBatchFile(savePath, @() promote_reviewed_institutions_csv(app.BatchCandidatePath, savePath))
                return;
            end
            app.ReviewedInstitutionsPath = savePath;
            app.updateInstitutionsListLabel();
            app.StatusLabel.Text = 'Reviewed institutions promoted.';
            app.showBatchStep(4);
        end

        % Button pushed function: RunBatchButton
        function RunBatchButtonPushed(app, event)
            if ~isfile(app.ReviewedInstitutionsPath)
                uialert(app.UIFigure, 'Promote reviewed candidates before running the batch.', 'Institutions required');
                return;
            end
            app.setBusy(true);
            busyCleanup = onCleanup(@() app.restoreIdleAfterBusyError());
            app.StatusLabel.Text = 'Batch is running...';
            drawnow;
            try
                result = AnyResearchApp.runBatchPipeline(app.getBatchRunOptions());
                app.onBatchRunComplete(result, []);
            catch err
                app.onBatchRunComplete([], err);
            end
            app.setBusy(false);
            if ~isempty(busyCleanup); clear busyCleanup; end
        end

        % Button pushed function: BatchBackButton
        function BatchBackButtonPushed(app, event)
            app.goBackBatchStep();
        end

        % Button pushed function: SaveApiKeyButton
        function SaveApiKeyButtonPushed(app, event)
            app.saveApiKey();
        end
    end

    % App creation
    methods (Access = public)

        % Construct app
        function app = AnyResearchApp(varargin)
            app = app@matlab.apps.App(varargin{:});

            if nargout == 0
                clear app
            end
        end
    end
end
