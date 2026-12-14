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

function make_goldens(out_dir)
% make_goldens - writes the golden stage outputs the tests compare against (tests/golden)
%
%   make_goldens            - into tests/golden
%   make_goldens(out_dir)   - somewhere else (e.g. to compare by hand before replacing them)
%
% Runs the example dives in data_example through each processing stage (reference_dive.m) and saves every
% stage's output as <label>_<stage>.mat, with the commit, MATLAB version and BLAS they came from.
% Regenerate only when a change to the results is meant, and say why in the commit.
tools_dir = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(tools_dir));
addpath(fullfile(repo, 'utils'));
if nargin < 1
  out_dir = fullfile(repo, 'tests', 'golden');
end
if ~exist(out_dir, 'dir')
  mkdir(out_dir);
end

commit = reference_commit(repo);
for f = golden_dives()'
  reference_dive(f', fullfile(repo, 'data_example'), out_dir, commit);
end
end


function dives = golden_dives()
% sg, mission, dive, {profiles, raw} under data_example, up-looking, max_z
dives = {
  219, 'SMODE1',            275, {'sg219_SMODE1/profiles', 'sg219_SMODE1/scicon'},                       1, 1000
  265, 'Shilshole_Jul24',     5, {'sg265_Shilshole_Jul24/profiles', 'sg265_Shilshole_Jul24/scicon'},     0, 1000
  258, 'Shilshole_05Apr25',   2, {'sg258_Shilshole_05Apr25/profiles', 'sg258_Shilshole_05Apr25/scicon'}, 1, 1000
};
end
