function test_doc_version(root)
%TEST_DOC_VERSION  VERSION and the two changelogs name the same releases.

if nargin < 1, root = fileparts(fileparts(fileparts(mfilename('fullpath')))); end
version = strip(doc_text(fullfile(root, 'VERSION')));
assert(~isempty(regexp(version, "^\d+\.\d+\.\d+$", "once")), ...
    'test_doc_version:Format', 'VERSION is not x.y.z.');

english = releases(doc_text(fullfile(root, 'CHANGELOG.md')));
japanese = releases(doc_text(fullfile(root, 'docs', 'ja', 'CHANGELOG.ja.md')));
assert(~isempty(english), 'test_doc_version:NoRelease', 'CHANGELOG.md has no release.');
assert(startsWith(english(1), version + " "), 'test_doc_version:Latest', ...
    'VERSION is %s, but the newest release in CHANGELOG.md is %s.', version, english(1));
% The Japanese changelog may stop at an older release, but it must not skip one.
n = numel(japanese);
assert(n > 0 && n <= numel(english) && isequal(english(1:n), japanese), 'test_doc_version:Languages', '%s', ...
    "The changelogs differ. en only: " + strjoin(setdiff(english, japanese), ", ") + ...
    " / ja only: " + strjoin(setdiff(japanese, english), ", "));
fprintf('Doc test passed: version %s, %d releases\n', version, numel(english));
end

function out = releases(txt)
% "x.y.z date" for each released heading, in file order.
tokens = regexp(txt, "^## \[?(\d+\.\d+\.\d+)\]?([^\n]*)", "tokens", "lineanchors");
out = strings(numel(tokens), 1);
for k = 1:numel(tokens)
    date = regexp(doc_token(tokens{k}, 2), "\d{4}-\d{2}(-\d{2})?", "match", "once");
    if ismissing(date), date = ""; end
    out(k) = doc_token(tokens{k}, 1) + " " + date;
end
end
