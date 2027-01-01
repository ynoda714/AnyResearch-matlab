function out = normalize_institution_name(names)
%NORMALIZE_INSTITUTION_NAME  Key for comparing institution names as whole names.
%
%   OUT = NORMALIZE_INSTITUTION_NAME(NAMES) ignores case, punctuation and extra
%   spaces, reads "&" as "and", and drops a leading "the". Letters of any script
%   are kept. Compare the results for equality only, never as substrings.

out = lower(string(names));
out(ismissing(out)) = "";
out = replace(out, "&", " and ");
for i = 1:numel(out)
    c = char(out(i));
    c(~isstrprop(c, 'alphanum')) = ' ';
    words = split(strtrim(string(c)));
    words = words(words ~= "");
    if numel(words) > 1 && words(1) == "the"
        words = words(2:end);
    end
    out(i) = strjoin(words, " ");
end
end
