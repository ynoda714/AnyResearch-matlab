function result = resolve_project_path(value)
%RESOLVE_PROJECT_PATH Resolve relative paths against the repository root.
root = string(fileparts(fileparts(fileparts(mfilename('fullpath')))));
result = string(value);
for k = 1:numel(result)
    p = result(k);
    if strlength(p) == 0
        continue;
    end
    if ispc
        absolute = ~isempty(regexp(char(p), '^(?:[A-Za-z]:[\\/]|[\\/]{2})', 'once'));
    else
        absolute = startsWith(p, "/");
    end
    if ~absolute
        result(k) = fullfile(root, p);
    end
end
end
