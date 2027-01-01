function test_doc_test_groups(root)
%TEST_DOC_TEST_GROUPS  Every test belongs to exactly one run group.
%   The group list (tools/test_groups.json) is not published, so this test does
%   nothing in the public tree.

if nargin < 1, root = fileparts(fileparts(fileparts(mfilename('fullpath')))); end
file = fullfile(root, 'tools', 'test_groups.json');
if ~isfile(file)
    fprintf('Doc test skipped: tools/test_groups.json is not published\n');
    return
end
groups = jsondecode(fileread(file));
listed = [string(groups.offline); string(groups.network); string(groups.python); string(groups.e2e)];
found = strings(0, 1);
for folder = ["smoke", "onboarding", "e2e", "unit"]
    entries = dir(fullfile(root, 'test', folder, 'test_*.m'));
    found = [found; erase(string({entries.name})', ".m")]; %#ok<AGROW>
end
assert(~isempty(found), 'test_doc_test_groups:NothingChecked', 'No test file was found.');

[unique_, ~, index] = unique(listed);
twice = unique_(accumarray(index, 1) > 1);
absent = setdiff(found, listed);
gone = setdiff(listed, found);
documented = string(groups.docs);
outside = setdiff(documented, string(groups.offline));
assert(isempty(twice) && isempty(absent) && isempty(gone) && isempty(outside), ...
    'test_doc_test_groups:Mismatch', '%s', ...
    "In two groups: " + strjoin(twice, ", ") + newline + ...
    "In no group: " + strjoin(absent, ", ") + newline + ...
    "Listed but missing: " + strjoin(gone, ", ") + newline + ...
    "In docs but not in offline: " + strjoin(outside, ", "));
fprintf('Doc test passed: %d tests are grouped\n', numel(found));
end
