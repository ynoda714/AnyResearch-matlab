function test_app_narrow_layout_smoke()
%TEST_APP_NARROW_LAYOUT_SMOKE  Nothing is cut off in a 420 px wide window; the output path is readable.
%
%   At width 420 the right side of the Search tab, the Analytics text and the Batch step line were
%   cut off, and a long output path ran out of the status line. (docs/dev/v2_plan.md, A10.)

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir));
clear AnyResearchApp;
cd(app_source_dir(projectRoot));
app = AnyResearchApp;
appCleanup = onCleanup(@() local_delete(app));
drawnow;

%% Case 1: at 420 px every input stays inside the panels around it
local_resize(app, 420);
local_assert_search_tab(app, "Case1");
for label = [app.CitedByMinLabel, app.CitedByMaxLabel]
    position = getpixelposition(label, true);
    assert(string(label.WordWrap) == "on" && position(4) > 25, "Case1: the label '%s' is cut off", label.Text);
end
fprintf("[PASS] Case1: Search tab fits in 420 px\n");

app.MainTabGroup.SelectedTab = app.AnalyticsPdfTab; drawnow; pause(1);
local_assert_inside(app.AnalyticsStatusLabel, "Case2: Analytics text");
local_assert_inside(app.PdfMaxRowsField, "Case2: PDF rows field");
assert(string(app.AnalyticsStatusLabel.WordWrap) == "on", "Case2: the Analytics text must wrap");
fprintf("[PASS] Case2: Analytics tab fits in 420 px\n");

app.MainTabGroup.SelectedTab = app.BatchTab; drawnow; pause(1);
assert(string(app.BatchStepLabel.WordWrap) == "on", "Case3: the step line must wrap");
position = getpixelposition(app.BatchStepLabel, true);
assert(position(4) > 25, "Case3: the step line needs a second line at 420 px (height %.0f)", position(4));
local_assert_inside(app.PrepareCountryEditField, "Case3: step 1 country");
local_assert_inside(app.StartNewListButton, "Case3: step 1 Start new list");
local_assert_inside(app.RunWithListButton, "Case3: step 1 Run with this list");
app.setBatchStepForTesting(4); drawnow; pause(1);
local_assert_inside(app.BatchQueryEditField, "Case3: step 4 query");
local_assert_inside(app.BatchToDatePicker, "Case3: step 4 To date");
local_assert_inside(app.RunTargetsLabel, "Case3: step 4 targets");
for name = ["BatchCountryEditField", "BatchLanguageEditField", "BatchRequireOpenAccessCheckBox", "BatchSortByDropDown", "BatchLimitLabel", "RunBatchButton"]
    local_assert_inside(app.(name), "Case3: step 4 " + name);
end
% A long institutions list makes the run step taller than the window, so it must scroll.
assert(string(app.BatchRunGrid.Scrollable) == "on", "Case3: the run step must scroll");
app.setBatchStepForTesting(1);
fprintf("[PASS] Case3: Batch tab fits in 420 px\n");

%% Case 4: a long output path wraps and stays inside the window
app.StatusLabel.Text = "Search complete: 50 of 2984 works (limit reached). Output: " + ...
    "shared/research/projects/literature_review/AnyResearch/result/runs/20260115_103000";
drawnow; pause(2);
position = getpixelposition(app.StatusLabel, true);
assert(string(app.StatusLabel.WordWrap) == "on" && position(4) > 25, ...
    "Case4: a long status must wrap (height %.0f)", position(4));
assert(position(1) + position(3) <= app.UIFigure.Position(3), "Case4: the status runs out of the window");
fprintf("[PASS] Case4: a long output path wraps\n");

%% Case 5: widening the window brings back the compact layout
app.StatusLabel.Text = 'Ready.';
local_resize(app, 1000);
app.MainTabGroup.SelectedTab = app.SearchTab; drawnow; pause(1);
assert(isequal(app.BasicGrid.ColumnWidth, {170, 170, '1x'}), "Case5: the wide layout must be unchanged");
local_assert_search_tab(app, "Case5");
fprintf("[PASS] Case5: the wide layout is unchanged\n");

fprintf("Smoke test passed: narrow window layout\n");
end

function local_resize(app, width)
app.UIFigure.Position(1:3) = [50 50 width];
drawnow; pause(3);
end

function local_assert_search_tab(app, label)
names = ["QueryEditField", "ToDatePicker", "SortByDropDown", "SearchFieldDropDown", "FilterTypeEditField", ...
    "CitedByMaxField", "CountryCodeEditField", "SeedIdEditField", "InstitutionEditField", "SearchRunButton"];
for name = names
    local_assert_inside(app.(name), label + ": " + name);
end
end

function local_assert_inside(component, label)
% The component's right edge is not past the right edge of any panel holding it.
position = getpixelposition(component, true);
right = position(1) + position(3);
ancestor = component.Parent;
while ~isa(ancestor, "matlab.ui.Figure")
    if isa(ancestor, "matlab.ui.container.Panel")
        outer = getpixelposition(ancestor, true);
        assert(right <= outer(1) + outer(3), "%s: right edge %.0f is past the panel edge %.0f", ...
            label, right, outer(1) + outer(3));
    end
    ancestor = ancestor.Parent;
end
end

function local_delete(app)
if isvalid(app) && isvalid(app.UIFigure)
    delete(app.UIFigure);
end
end
