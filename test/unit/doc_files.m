function [docs, files] = doc_files(root)
%DOC_FILES  Public Markdown documents of a project tree, and every file in it.
%   DOCS and FILES are relative paths with "/". FILES keeps the case on disk, so
%   a link with the wrong case is reported as it would be on GitHub.

patterns = ["*.md", "docs/*.md", "docs/workflows/*.md", "docs/ja/*.md", ...
    "docs/ja/workflows/*.md", "examples/*.md", ".github/ISSUE_TEMPLATE/*.md"];
internal = ["AGENTS.md", "CLAUDE.md", "PLAN.md"];
docs = strings(0, 1);
for pattern = patterns
    found = dir(fullfile(root, pattern));
    folder = regexprep(pattern, "[^/]*$", "");
    docs = [docs; folder + string({found.name})']; %#ok<AGROW>
end
docs = docs(~ismember(docs, internal));
if nargout > 1
    files = list_files(root, "");
end
end

function out = list_files(root, folder)
out = strings(0, 1);
entries = dir(fullfile(root, folder));
for i = 1:numel(entries)
    name = string(entries(i).name);
    if any(name == [".", "..", ".git", "venv", "result", "tmp", "local"]), continue; end
    rel = folder + name;
    if entries(i).isdir
        out = [out; list_files(root, rel + "/")]; %#ok<AGROW>
    else
        out(end+1, 1) = rel; %#ok<AGROW>
    end
end
end
