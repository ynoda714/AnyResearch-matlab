function value = condition_path(value)
%CONDITION_PATH  A path argument as it is written to a run record.
%
%   A relative path stays as given. An absolute path inside the project becomes
%   relative to it; one outside keeps only its last name, so that the user's
%   folder names are not recorded (ADR-006 D3).
if strlength(value) == 0 || ~is_absolute_path(value)
    return;
end
relative = to_project_relative_path(value);
if relative ~= value
    value = relative;
else
    value = replace(value, "\", "/");
    value = regexprep(value, '/+$', '');
    parts = split(value, "/");
    value = "<outside-project>/" + parts(end);
end
end

