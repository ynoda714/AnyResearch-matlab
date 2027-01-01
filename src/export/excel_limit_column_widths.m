function excel_limit_column_widths(ws, headers)
%EXCEL_LIMIT_COLUMN_WIDTHS  Cap the column widths of a COM worksheet and keep rows one line high.
%
%   excel_limit_column_widths(ws, headers)
%
%   Call after AutoFit. A title column is limited to 60, an abstract column to 80
%   and every other column to 40 (ADR-007).

ws.UsedRange.WrapText = false;
for c = 1:numel(headers)
    switch string(headers{c})
        case "title"
            limit = 60;
        case "abstract"
            limit = 80;
        otherwise
            limit = 40;
    end
    column = ws.Range(char(excel_a1_range(1, c)));
    if column.ColumnWidth > limit
        column.ColumnWidth = limit;
    end
end
end
