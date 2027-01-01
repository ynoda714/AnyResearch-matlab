function test_doc_code(root)
%TEST_DOC_CODE  The MATLAB code and file names in the documents exist in the code.
%   The examples call the network, so they are not run. Each ```matlab block must
%   parse, call only functions that exist, and pass only option names that the
%   called project function declares. Project paths written in backticks must
%   exist.

if nargin < 1, root = fileparts(fileparts(fileparts(mfilename('fullpath')))); end
[docs, files] = doc_files(root);
% The changelogs describe history and are not scanned.
docs = docs(~contains(docs, "CHANGELOG"));

functions = files(endsWith(files, ".m") & ~contains(files, "+"));
[~, names] = arrayfun(@fileparts, functions);

% Named in the documents, but a file of the EasyMolKit project.
external = "docs/repro_candidates.md";
% The release app is moved to mlapp/ when it is exported again.
if ismember("AnyResearchApp.mlapp", files), files(end+1) = "mlapp/AnyResearchApp.mlapp"; end

problems = strings(0, 1);
nBlocks = 0;
for doc = docs'
    txt = doc_text(fullfile(root, doc));
    blocks = regexp(txt, "^[ \t]*```matlab[ \t]*\n(.*?)^[ \t]*```", "tokens", "lineanchors");
    % A later block may use a variable that an earlier one set.
    assigned = strings(0, 1);
    for b = 1:numel(blocks)
        nBlocks = nBlocks + 1;
        label = doc + " (MATLAB block " + b + ")";
        code = doc_token(blocks{b}, 1);
        tree = mtree(char(code));
        if tree.count >= 1 && any(strcmp(tree.kinds, 'ERR'))
            problems(end+1, 1) = label + ": syntax error"; %#ok<AGROW>
            continue
        end
        bare = regexprep(code, "%[^\n]*", "");
        bare = regexprep(bare, "\.\.\.[^\n]*\n", " ");
        noStrings = regexprep(bare, """[^""\n]*""|'[^'\n]*'", """""");
        sets = regexp(noStrings, "^[ \t]*(\[[^\]\n]*\]|[A-Za-z]\w*)[\w.]*[ \t]*=(?!=)", ...
            "tokens", "lineanchors");
        for k = 1:numel(sets)
            assigned = [assigned; string(regexp(doc_token(sets{k}, 1), "[A-Za-z]\w*", "match"))']; %#ok<AGROW>
        end
        calls = [regexp(noStrings, "(?<![\w.])([A-Za-z]\w*)\(", "tokens"), ...
            regexp(noStrings, "^[ \t]*(test_\w+|main_\w+)[ \t]*;?[ \t]*$", "tokens", "lineanchors")];
        for k = 1:numel(calls)
            name = doc_token(calls{k}, 1);
            if ismember(name, assigned) || ismember(name, names), continue; end
            if exist(name, 'builtin') || is_shipped(name), continue; end
            problems(end+1, 1) = label + ": unknown function " + name; %#ok<AGROW>
        end
        problems = [problems; bad_options(bare, label, root, functions, names)]; %#ok<AGROW>
    end

    inline = regexp(regexprep(txt, "^[ \t]*```.*?^[ \t]*```", "", "lineanchors"), ...
        "`([^`\n]+)`", "tokens");
    for k = 1:numel(inline)
        item = doc_token(inline{k}, 1);
        if ~isempty(regexp(item, "^(src|test|examples|scripts|docs|mlapp)/[\w+./-]*\w\.\w+$", "once"))
            if ~ismember(item, [files; external])
                problems(end+1, 1) = doc + ": no such file " + item; %#ok<AGROW>
            end
        elseif ~isempty(regexp(item, "^(test_\w+|main_\w+)(\.m)?$", "once"))
            if ~ismember(erase(item, ".m"), names)
                problems(end+1, 1) = doc + ": no such script or test " + item; %#ok<AGROW>
            end
        end
    end
end

assert(nBlocks > 0, 'test_doc_code:NothingChecked', 'No MATLAB code block was found.');
assert(isempty(problems), 'test_doc_code:Stale', '%s', ...
    "The documents do not match the code:" + newline + strjoin(unique(problems), newline));
fprintf('Doc test passed: %d MATLAB blocks in %d documents\n', nBlocks, numel(docs));
end

function tf = is_shipped(name)
% A function file that comes with MATLAB or a toolbox, not one found on the
% current path of this project.
where = string(which(name));
tf = startsWith(where, string(matlabroot)) || startsWith(where, "built-in");
end

function problems = bad_options(code, label, root, functions, names)
problems = strings(0, 1);
text = char(code);
[starts, tokens] = regexp(text, "(?<![\w.])([A-Za-z]\w*)\(", "start", "tokens");
for k = 1:numel(starts)
    name = doc_token(tokens{k}, 1);
    hit = find(names == name, 1);
    if isempty(hit), continue; end
    declared = option_names(doc_text(fullfile(root, functions(hit))), name);
    arguments_ = split_call(text(starts(k) + strlength(name) + 1 : end));
    for i = 1:numel(arguments_)
        given = regexp(arguments_(i), "^\s*([A-Za-z]\w*)\s*=(?!=)", "tokens", "once");
        if ~isempty(given) && ~ismember(doc_token(given, 1), declared)
            problems(end+1, 1) = label + ": " + name + " has no option " + doc_token(given, 1); %#ok<AGROW>
        end
    end
end
end

function out = option_names(source, name)
% Fields of the name-value structs in the arguments block of one function.
source = regexprep(source, "%[^\n]*", "");
body = regexp(source, "^[ \t]*function[^\n]*\<" + name + "\>.*?^[ \t]*end\>", ...
    "match", "once", "lineanchors");
if ismissing(body), out = strings(0, 1); return; end
tokens = regexp(body, "^[ \t]*[A-Za-z]\w*\.([A-Za-z]\w*)", "tokens", "lineanchors");
out = strings(numel(tokens), 1);
for k = 1:numel(tokens)
    out(k) = doc_token(tokens{k}, 1);
end
end

function out = split_call(text)
% Top-level arguments of a call, given the text after its opening parenthesis.
out = strings(0, 1);
depth = 0; quote = ''; from = 1;
for i = 1:numel(text)
    c = text(i);
    if ~isempty(quote)
        if c == quote, quote = ''; end
    elseif c == '"' || c == ''''
        quote = c;
    elseif any(c == '([{')
        depth = depth + 1;
    elseif any(c == ')]}')
        if depth == 0
            out(end+1, 1) = string(text(from:i-1));
            return
        end
        depth = depth - 1;
    elseif c == ',' && depth == 0
        out(end+1, 1) = string(text(from:i-1)); %#ok<AGROW>
        from = i + 1;
    end
end
end
