% Copyright (c) 2026  University of Washington.
%
% Redistribution and use in source and binary forms, with or without
% modification, are permitted provided that the following conditions are met:
%
% 1. Redistributions of source code must retain the above copyright notice, this
%    list of conditions and the following disclaimer.
%
% 2. Redistributions in binary form must reproduce the above copyright notice,
%    this list of conditions and the following disclaimer in the documentation
%    and/or other materials provided with the distribution.
%
% 3. Neither the name of the University of Washington nor the names of its
%    contributors may be used to endorse or promote products derived from this
%    software without specific prior written permission.
%
% THIS SOFTWARE IS PROVIDED BY THE UNIVERSITY OF WASHINGTON AND CONTRIBUTORS "AS
% IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
% IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
% DISCLAIMED. IN NO EVENT SHALL THE UNIVERSITY OF WASHINGTON OR CONTRIBUTORS BE
% LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
% CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE
% GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
% HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
% LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT
% OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

function T = compare_dao_readers(root, old_dir)
% T = compare_dao_readers(root, old_dir)
%
% Reads every .dao under root with ad2cp_matlab_read_dao and with the old
% reader, Nortek_to_mat_quiet.m from old_dir (e.g. a copy taken from master
% before the switch), and compares the Average ensembles with isequaln.
%
% Returns a table with one row per file: the outcome (same, differ,
% old_failed, new_failed, both_empty), the number of ensembles each read,
% and the first differing field or the error. Not part of the test suite:
% the raw data isn't public.

files = dir(fullfile(root, '**', '*.dao'));
old_reader = make_old_reader(old_dir);
n = numel(files);
[name, outcome, detail] = deal(cell(n, 1));
[n_old, n_new] = deal(zeros(n, 1));
for k = 1:n
  fn = fullfile(files(k).folder, files(k).name);
  name{k} = fn(length(root)+2:end);
  [A_old, n_old(k), err_old] = average_of(old_reader, fn);
  [A_new, n_new(k), err_new] = average_of(@ad2cp_matlab_read_dao, fn);
  detail{k} = '';
  if ~isempty(err_new)
    outcome{k} = 'new_failed';
    detail{k} = err_new;
  elseif ~isempty(err_old)
    outcome{k} = 'old_failed';
    detail{k} = err_old;
  elseif isempty(A_old) && isempty(A_new)
    outcome{k} = 'both_empty';
  elseif isequaln(A_old, A_new)
    outcome{k} = 'same';
  else
    outcome{k} = 'differ';
    detail{k} = first_difference(A_old, A_new);
  end
  if mod(k, 500) == 0
    fprintf('%d/%d\n', k, n);
  end
end
T = table(name, outcome, n_old, n_new, detail);
disp(groupsummary(T, 'outcome'));


function reader = make_old_reader(old_dir)
% The old reader, called from its own directory (so it can't shadow utils/)
reader = @(fn) call_in(old_dir, 'Nortek_to_mat_quiet', fn);


function N = call_in(dir_name, fname, fn)
here = cd(dir_name);
cleanup = onCleanup(@() cd(here));
f = str2func(fname);
N = evalc_quiet(f, fn);


function N = evalc_quiet(f, fn)
% Calls f(fn) with its printing captured (the readers print progress and warnings)
N = [];
evalc('N = f(fn);');


function [A, n, err] = average_of(reader, fn)
% The Average struct a reader returns for fn (empty if none), its ensemble count, and any error
A = [];
n = 0;
err = '';
D = dir(fn);
if D.bytes < 1e4 % load_raw skips these
  return
end
try
  N = reader(fn);
catch e
  err = [e.identifier, ' ', e.message];
  return
end
if isempty(N)
  return
end
if ~iscell(N)
  N = {N};
end
if numel(N) > 1
  err = sprintf('%d chunks/plans', numel(N));
end
if isfield(N{1}, 'Average')
  A = N{1}.Average;
  n = numel(A.time);
end


function s = first_difference(a, b)
% The first field of two structs that differs (or their field lists)
fa = fieldnames(a);
fb = fieldnames(b);
if ~isequal(sort(fa), sort(fb))
  s = ['fields: ', strjoin(setxor(fa, fb), ',')];
  return
end
for k = 1:numel(fa)
  if ~isequaln(a.(fa{k}), b.(fa{k}))
    s = fa{k};
    return
  end
end
s = 'field order';
