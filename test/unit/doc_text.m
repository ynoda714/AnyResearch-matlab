function txt = doc_text(file)
%DOC_TEXT  A UTF-8 document without BOM and carriage returns.
txt = string(fileread(file, Encoding="UTF-8"));
txt = erase(txt, [string(char(65279)), string(char(13))]);
end
