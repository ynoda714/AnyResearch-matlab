function value = to_project_relative_path(value)
%TO_PROJECT_RELATIVE_PATH  Shows a path inside the project relative to the project root.
%
%   relative = to_project_relative_path(value)
%
%   Recorded outputs (run_meta.json, the Excel Config sheet) must not carry the user's
%   folder names. A string or char path under the project root comes back relative, with
%   "/" separators; any other value is returned unchanged.

if ~(isstring(value) || ischar(value))
    return;
end
root = string(fileparts(fileparts(fileparts(mfilename('fullpath')))));
prefix = replace(root, "\", "/") + "/";
wasChar = ischar(value);
value = string(value);
for i = 1:numel(value)
    p = replace(value(i), "\", "/");
    if (ispc && startsWith(lower(p), lower(prefix))) || (~ispc && startsWith(p, prefix))
        value(i) = extractAfter(p, strlength(prefix));
    end
end
if wasChar
    value = char(value);
end
end
