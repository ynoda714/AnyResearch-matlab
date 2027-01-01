function out = doc_token(tokens, n)
%DOC_TOKEN  The N-th token of one regexp match, whatever container it came in.
out = string(tokens);
out = out(n);
end
