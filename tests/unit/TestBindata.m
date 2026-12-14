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

classdef TestBindata < Ad2cpTestCase
  % bindata - averages (or medians) the data falling in each bin of a monotonic grid

  methods (Test)
    function means_each_bin(tc)
      % Bins [0.5 1.5), [1.5 2.5), [2.5 3.5)
      [yi, s, N] = bindata([0.9 1.1 2 2.9 3.2], [1 3 5 7 9], [1 2 3]);
      tc.verifyEqual(yi, [2 5 8], 'AbsTol', 1e-12);
      tc.verifyEqual(s, [sqrt(2) 0 sqrt(2)], 'AbsTol', 1e-12);
      tc.verifyEqual(N, [2 1 2]);
    end

    function median_when_asked(tc)
      tc.verifyEqual(bindata([0.9 1 1.1 2], [1 3 10 5], [1 2], 1), [3 5]);
      tc.verifyEqual(bindata([0.9 1 1.1 2], [1 3 10 5], [1 2]), [14/3 5], 'AbsTol', 1e-12);
    end

    function one_bin_grid(tc)
      % As it is: the bin edges come from the grid spacing, so a one-point grid is an index error
      tc.verifyError(@() bindata([0.9 1 1.1], [1 3 10], 1), 'MATLAB:badsubscript');
    end

    function empty_bin_is_nan(tc)
      [yi, s, N] = bindata([1 3], [1 3], [1 2 3]);
      tc.verifyEqual(yi, [1 NaN 3]);
      tc.verifyEqual(s, [0 NaN 0]);
      tc.verifyEqual(N, [1 NaN 1]);
    end

    function nan_data_left_out(tc)
      [yi, ~, N] = bindata([0.9 1 1.1 2], [1 NaN 3 5], [1 2]);
      tc.verifyEqual(yi, [2 5]);
      tc.verifyEqual(N, [2 1]);
    end

    function decreasing_grid(tc)
      % Bins (2.5 3.5], (1.5 2.5], (0.5 1.5]
      tc.verifyEqual(bindata([0.9 1.1 2 2.9 3.2], [1 3 5 7 9], [3 2 1]), [8 5 2], 'AbsTol', 1e-12);
    end

    function column_inputs(tc)
      % As it is: with column x, y and xi, yi comes back a column but std and N stay rows
      [yi, s, N] = bindata([0.9; 1.1; 2], [1; 3; 5], [1; 2]);
      tc.verifyEqual(yi, [2; 5], 'AbsTol', 1e-12);
      tc.verifySize(s, [1 2]);
      tc.verifySize(N, [1 2]);
    end
  end
end
