function test_app_project_root_smoke()
%TEST_APP_PROJECT_ROOT_SMOKE  The project root is found from wherever the app file lives.
%
%   The release .mlapp moves from the repository root to mlapp/. The old location keeps working,
%   so that a file exported before the move still finds config/, data/ and result/.
%
%   Interface used (new): AnyResearchApp.projectRootFor(appFilePath)

projectRoot = fileparts(fileparts(fileparts(mfilename("fullpath"))));
originalDir = pwd;
dirCleanup = onCleanup(@() cd(originalDir)); %#ok<NASGU>
clear AnyResearchApp;
cd(app_source_dir(projectRoot));

root = fullfile(tempdir, "anyresearch_root");
cases = {
    "mlapp folder",    fullfile(root, "mlapp", "AnyResearchApp.mlapp")
    "repository root", fullfile(root, "AnyResearchApp.mlapp")
    "source",          fullfile(root, "src", "app", "AnyResearchApp.m")
    };
for i = 1:size(cases, 1)
    actual = string(AnyResearchApp.projectRootFor(cases{i, 2}));
    assert(actual == root, "Case %s: expected %s, got %s", cases{i, 1}, root, actual);
    fprintf("[PASS] %s\n", cases{i, 1});
end

assert(string(AnyResearchApp.resolveProjectRoot()) == string(projectRoot), ...
    "resolveProjectRoot must give the repository root for the copy under test");
fprintf("Smoke test passed: app project root\n");
end
