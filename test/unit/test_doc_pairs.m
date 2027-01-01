function test_doc_pairs(root)
%TEST_DOC_PAIRS  Each English document and its Japanese counterpart match.
%   Compares the structure, not the wording: heading levels, table rows, code
%   without comments, and numbers. Numbers are compared as sets, so a value that
%   moved to another place is not detected.

if nargin < 1, root = fileparts(fileparts(fileparts(mfilename('fullpath')))); end
docs = doc_files(root);
% English-only documents.
% The changelogs are compared by test_doc_version.
single = ["CHANGELOG.md", "CONTRIBUTING.md", "THIRD_PARTY_NOTICES.md", "examples/README.md"];
english = docs(~startsWith(docs, ["docs/ja/", ".github/"]) & ~ismember(docs, single));
japanese = docs(startsWith(docs, "docs/ja/") & docs ~= "docs/ja/CHANGELOG.ja.md");

expected = strings(size(english));
for i = 1:numel(english)
    name = regexprep(english(i), "^docs/", "");
    expected(i) = "docs/ja/" + regexprep(name, "\.md$", ".ja.md");
end

problems = "no Japanese document for " + english(~ismember(expected, japanese));
problems = [problems; "no English document for " + japanese(~ismember(japanese, expected))];

names = ["heading levels", "table rows", "code lines", "numbers"];
extractors = {@heading_levels, @table_rows, @code_lines, @numbers};
for i = find(ismember(expected, japanese))'
    en = doc_text(fullfile(root, english(i)));
    ja = doc_text(fullfile(root, expected(i)));
    for k = 1:numel(extractors)
        a = extractors{k}(en);
        b = extractors{k}(ja);
        if isequal(a, b), continue; end
        problems(end+1, 1) = sprintf("%s: %s differ (en only: %s / ja only: %s)", english(i), ...
            names(k), strjoin(setdiff(a, b), " | "), strjoin(setdiff(b, a), " | ")); %#ok<AGROW>
    end
end

assert(~isempty(english), 'test_doc_pairs:NothingChecked', 'No document was found.');
assert(isempty(problems), 'test_doc_pairs:Mismatch', '%s', ...
    "English and Japanese documents differ:" + newline + strjoin(problems, newline));
fprintf('Doc test passed: %d document pairs\n', numel(english));
end

function txt = prose(txt)
txt = regexprep(txt, "^[ \t]*```.*?^[ \t]*```", "", "lineanchors");
end

function out = heading_levels(txt)
marks = regexp(prose(txt), "^#+(?= )", "match", "lineanchors");
out = strjoin(string(strlength(string(marks))), "");
end

function out = table_rows(txt)
out = string(numel(regexp(prose(txt), "^\|", "match", "lineanchors")));
end

function out = code_lines(txt)
% Untagged and text blocks hold diagrams and sample output, which are translated.
blocks = regexp(txt, "^[ \t]*```(matlab|powershell|json|csv)\>.*?^[ \t]*```", "match", "lineanchors");
out = strings(0, 1);
for block = string(blocks)
    out = [out; splitlines(block)]; %#ok<AGROW>
end
out = strip(regexprep(out, "(^|\s)([%#]|//).*$", ""));
out = out(out ~= "");
end

function out = numbers(txt)
% "1,055" and "1055" are the same number. Heading anchors are translated text.
txt = regexprep(txt, "\]\([^)]*\)", "]");
txt = regexprep(txt, "(?<=\d),(?=\d{3}(?!\d))", "");
out = unique(string(regexp(txt, "\d+(?:\.\d+)*", "match")));
out = out(:);
end
