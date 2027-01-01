function test_doc_links(root)
%TEST_DOC_LINKS  Links between the public documents resolve and stay public.
%   Relative links, HTML href/src and links to this project's public GitHub
%   repository are checked, with their heading anchors. Code is ignored and
%   nothing is fetched. In the development repository a link to a file on the
%   private list of the publish manifest is also an error.

if nargin < 1, root = fileparts(fileparts(fileparts(mfilename('fullpath')))); end
[docs, files] = doc_files(root);
assert(ismember("README.md", docs), 'test_doc_links:NoReadme', 'README.md was not found.');

private = strings(0, 1);
manifest = fullfile(root, 'config', 'publish_manifest.json');
if isfile(manifest)
    private = string(jsondecode(fileread(manifest)).private);
end

problems = strings(0, 1);
checked = 0;
for doc = docs'
    for link = links_in(doc_text(fullfile(root, doc)))'
        [target, anchor] = resolve(link, doc);
        if ismissing(target), continue; end
        checked = checked + 1;
        isFile = ismember(target, files);
        isFolder = target == "" || any(startsWith(files, target + "/"));
        if ~isFile && ~isFolder
            problems(end+1, 1) = doc + " -> " + link + " (no such file)"; %#ok<AGROW>
        elseif any(arrayfun(@(p) is_private(p, target), private))
            problems(end+1, 1) = doc + " -> " + link + " (not published)"; %#ok<AGROW>
        elseif anchor ~= "" && isFile && endsWith(target, ".md") && ...
                ~ismember(anchor, anchors(doc_text(fullfile(root, target))))
            problems(end+1, 1) = doc + " -> " + link + " (no such heading)"; %#ok<AGROW>
        end
    end
end

assert(checked > 0, 'test_doc_links:NothingChecked', 'No link was checked.');
assert(isempty(problems), 'test_doc_links:Broken', '%s', ...
    "Broken links:" + newline + strjoin(problems, newline));
fprintf('Doc test passed: %d links in %d documents\n', checked, numel(docs));
end

function txt = prose(txt)
txt = regexprep(txt, "^[ \t]*(```|~~~).*?^[ \t]*(```|~~~)", "", "lineanchors");
end

function out = links_in(txt)
txt = regexprep(prose(txt), "`[^`\n]*`", "");
tokens = [regexp(txt, "\]\(\s*<?([^)>\s]+)", "tokens"), ...
    regexp(txt, "(?:href|src)\s*=\s*[""']([^""']+)[""']", "tokens"), ...
    regexp(txt, "^\s*\[[^\]\n]+\]:\s*<?([^>\s]+)", "tokens", "lineanchors")];
out = strings(numel(tokens), 1);
for k = 1:numel(tokens)
    out(k) = doc_token(tokens{k}, 1);
end
end

function [target, anchor] = resolve(link, doc)
% TARGET is missing for a link that does not point into this project.
anchor = "";
own = regexp(link, "^https://github\.com/ynoda714/AnyResearch-matlab/(?:blob|tree)/master/(.*)$", ...
    "tokens", "once");
if ~isempty(own)
    link = doc_token(own, 1);
    base = strings(0, 1);
elseif ~isempty(regexp(link, "^[A-Za-z][A-Za-z0-9+.-]*:", "once")) || contains(link, "../../issues")
    target = string(missing);
    return
else
    base = split(doc, "/");
    base = reshape(base(1:end-1), [], 1);
end
parts = split(link, "#");
if numel(parts) > 1, anchor = parts(2); end
path = extractBefore(parts(1) + "?", "?");
if path == "" && isempty(own)
    target = doc;
    return
end
for piece = split(path, "/")'
    if piece == ".."
        base = reshape(base(1:end-1), [], 1);
    elseif piece ~= "." && piece ~= ""
        base(end+1, 1) = piece; %#ok<AGROW>
    end
end
if isempty(base), target = ""; else, target = strjoin(base, "/"); end
end

function tf = is_private(pattern, target)
expression = regexptranslate("escape", pattern);
expression = replace(expression, "\*\*", ".*");
expression = replace(expression, "\*", "[^/]*");
tf = ~isempty(regexp(target, "^" + expression + "$", "once"));
end

function out = anchors(txt)
% Heading anchors as GitHub makes them.
heads = regexp(prose(txt), "^#{1,6}[ \t]+([^\n]*)", "tokens", "lineanchors");
out = strings(0, 1);
for k = 1:numel(heads)
    head = lower(strip(doc_token(heads{k}, 1)));
    head = regexprep(head, "\[([^\]]*)\]\([^)]*\)", "$1");
    c = char(head);
    keep = isstrprop(c, 'alphanum') | c == ' ' | c == '-' | c == '_' | c == char(12540);
    slug = replace(string(c(keep)), " ", "-");
    repeat = sum(~cellfun(@isempty, regexp(cellstr(out), ...
        "^" + regexptranslate("escape", slug) + "(-\d+)?$", "once")));
    if repeat > 0, slug = slug + "-" + repeat; end
    out(end+1, 1) = slug; %#ok<AGROW>
end
end
