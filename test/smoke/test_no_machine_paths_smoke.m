function test_no_machine_paths_smoke()
%TEST_NO_MACHINE_PATHS_SMOKE  No source or document points at one particular machine.
%   History documents (docs/dev) are not scanned.

thisDir = fileparts(mfilename('fullpath'));
root    = fileparts(fileparts(thisDir));

patterns = ["*.m", "*.md", "src/**/*.*", "test/**/*.*", "examples/**/*.*", ...
    "scripts/**/*.*", "config/**/*.*", "docs/**/*.md"];
extensions = [".m", ".md", ".py", ".ps1", ".json", ".txt", ".csv"];
skipped = ["docs/dev/", "config/settings.json", "scripts/tmp/"];
% A drive letter followed by a personal or project folder.
machinePath = '[A-Za-z]:[\\/]+(workspace|dev|users)([\\/]|\>)';

hits = strings(0, 1);
for pattern = patterns
    files = dir(fullfile(root, char(pattern)));
    files = files(~[files.isdir]);
    for i = 1:numel(files)
        full = string(fullfile(files(i).folder, files(i).name));
        rel = replace(extractAfter(full, strlength(string(root)) + 1), "\", "/");
        [~, ~, ext] = fileparts(full);
        if ~any(lower(ext) == extensions) || any(startsWith(rel, skipped))
            continue;
        end
        lines = splitlines(string(fileread(full)));
        found = find(~cellfun(@isempty, regexpi(cellstr(lines), machinePath, 'once')));
        for k = reshape(found, 1, [])
            hits(end+1, 1) = rel + ":" + k; %#ok<AGROW>
        end
    end
end

hits = unique(hits);
assert(isempty(hits), 'Machine-specific paths found:\n%s', strjoin(hits, newline));
fprintf('Smoke test passed: no machine-specific paths\n');
end
