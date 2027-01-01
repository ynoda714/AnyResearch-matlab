function q = build_arxiv_query(searchQuery, searchField, fromDate, toDate, category)
%BUILD_ARXIV_QUERY  arXiv search_query value for the shared Query grammar (ADR-004).
%
%   Q = BUILD_ARXIV_QUERY(SEARCHQUERY, SEARCHFIELD, FROMDATE, TODATE, CATEGORY)
%
%   The query is parsed with PARSE_SEARCH_EXPRESSION, so AND / OR / phrases /
%   parentheses mean the same as for OpenAlex. SEARCHFIELD "all" searches every
%   arXiv field; "title_and_abstract" searches ti: and abs:. A top-level OR is
%   parenthesized before the date and category filters are added. The result is
%   already URL-encoded.
arguments
    searchQuery (1,1) string
    searchField (1,1) string = "all"
    fromDate    (1,1) string = ""
    toDate      (1,1) string = ""
    category    (1,1) string = ""
end

parts = strings(0, 1);
expr = parse_search_expression(searchQuery);
if expr.tree.type ~= "empty"
    parts(end+1) = local_render(expr.tree, searchField);
end

fd = strtrim(fromDate);
td = strtrim(toDate);
hasDate = fd ~= "" || td ~= "";
if ~isempty(parts) && expr.tree.type == "or" && (hasDate || strtrim(category) ~= "")
    parts(1) = "%28" + parts(1) + "%29";
end
if hasDate
    if fd == "", fd = "1900-01-01"; end
    if td == "", td = "2100-12-31"; end
    parts(end+1) = "submittedDate:[" + erase(fd, "-") + "0000+TO+" + erase(td, "-") + "2359]";
end
if strtrim(category) ~= ""
    parts(end+1) = "cat:" + strtrim(category);
end

if isempty(parts)
    q = "";
else
    q = strjoin(parts, "+AND+");
end
end

function s = local_render(node, searchField)
switch node.type
    case "term"
        value = string(urlencode(char(node.value)));
        if node.isPhrase
            value = "%22" + value + "%22";
        end
        if searchField == "title_and_abstract"
            s = "%28ti:" + value + "+OR+abs:" + value + "%29";
        else
            s = "all:" + value;
        end
    case "group"
        s = local_render(node.child, searchField);
        if node.child.type == "and" || node.child.type == "or"
            s = "%28" + s + "%29";
        end
    otherwise
        rendered = strings(numel(node.children), 1);
        for k = 1:numel(node.children)
            rendered(k) = local_render(node.children{k}, searchField);
        end
        s = strjoin(rendered, "+" + upper(node.type) + "+");
end
end
