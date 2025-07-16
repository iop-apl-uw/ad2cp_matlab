% Copyright (c) 2025  University of Washington.

% Redistribution and use in source and binary forms, with or without
% modification, are permitted provided that the following conditions are met:

% 1. Redistributions of source code must retain the above copyright notice, this
%    list of conditions and the following disclaimer.

% 2. Redistributions in binary form must reproduce the above copyright notice,
%    this list of conditions and the following disclaimer in the documentation
%    and/or other materials provided with the distribution.

% 3. Neither the name of the University of Washington nor the names of its
%    contributors may be used to endorse or promote products derived from this
%    software without specific prior written permission.

% THIS SOFTWARE IS PROVIDED BY THE UNIVERSITY OF WASHINGTON AND CONTRIBUTORS “AS
% IS” AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
% IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
% DISCLAIMED. IN NO EVENT SHALL THE UNIVERSITY OF WASHINGTON OR CONTRIBUTORS BE
% LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
% CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE
% GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
% HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
% LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT
% OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

function p = expand_wildcard(f)
% EXPAND_WILDCARD - expands '*' into paths...
% e.g. expand_wildcard('*\data.mat') may return
% {'test1\data.mat','test2\data.mat','test3\data.mat'}...

if iscellstr(f)
    % call recursively...
    p={};
    for k=1:length(f)
        p1 = expand_wildcard(f{k});
        p = {p{:},p1{:}}';
    end
    return
end

% find asterisk
ia = min(find(f=='*' | f=='?'));
if isempty(ia), 
    p={f};
    return
end
% find slashes...
is = find(f=='\' | f=='/'); 
% "post-asterisk" part
i2 = min(is(is>ia)):length(f);
if isempty(i2),
    i2 = length(f)+1;
end
% "pre-asterisk" part
i1 = 1:max(is(is<ia));
if isempty(i1),
    i1 = 0;
end
% "wildcard" part
    i0 = [i1(end)+1:i2(1)-1];
% if ~isempty(i2),
%     i0 = [i1(end)+1:i2(1)-1];
% else
%     i0 = [i1(end)+1:length(f)];
% end
i1(i1==0)=[];
i2(i2>length(f))=[];

% expand the asterisk...
D = dir(f([i1,i0]));
if ~isempty(i2),
    D = D([D.isdir]); % only interested in folders...
end
p = {D.name}';
idok = find(~(strcmp(p,'.') | strcmp(p,'..') )); % get rid of '.' and '..'
p = p(idok);
% assemble...
for k=1:length(p)
    p{k} = [f(i1),p{k},f(i2)];
end
if any([p{:}]=='*') || any([p{:}]=='?')
    % wildcards left - run again
    p = expand_wildcard(p);
else
    % check if folders exist...
    bad = zeros(length(p),1);
    for k=1:length(p)
        if ~exist(p{k},'file')
            bad(k) = 1;
            p{k} = [p{k},'#'];
        end
    end
    p = p(find(~bad));
end
