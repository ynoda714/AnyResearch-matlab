function missing = list_accounts_without_targets(accounts, ids, include)
%LIST_ACCOUNTS_WITHOUT_TARGETS  Accounts that a batch would leave out.
%
%   missing = list_accounts_without_targets(accounts, ids, include) returns, in
%   order of first appearance, the accounts that have no row with a non-zero
%   include and a non-blank institution ID.

accounts = strtrim(string(accounts(:)));
ids = strtrim(string(ids(:)));
accounts(ismissing(accounts)) = "";
ids(ismissing(ids)) = "";
usable = double(include(:)) ~= 0 & ids ~= "";

named = unique(accounts(accounts ~= ""), "stable");
missing = named(~ismember(named, accounts(usable)));
missing = reshape(missing, [], 1);
end
