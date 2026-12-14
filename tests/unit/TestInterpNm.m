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

classdef TestInterpNm < Ad2cpTestCase
  % interp_nm - interpolates y(x) onto xi when x is not monotonic (repeated values are nudged apart)

  methods (Test)
    function monotonic_increasing(tc)
      tc.verifyEqual(interp_nm([0 1 2 3], [0 10 20 30], [0.5 2.5]), [5 25], 'AbsTol', 1e-12);
    end

    function decreasing_trend(tc)
      % y falls with x: the points are sorted with x decreasing, the interpolation is the same
      tc.verifyEqual(interp_nm([0 1 2 3], [30 20 10 0], [0.5 2.5]), [25 5], 'AbsTol', 1e-12);
    end

    function repeated_x_nudged(tc)
      % The second x = 1 moves up by 1e-4 of the median spacing (1)
      yi = interp_nm([0 1 1 2], [0 10 12 20], [0.5 1.5]);
      tc.verifyEqual(yi, [5, 12 + (1.5 - 1.0001) / (2 - 1.0001) * 8], 'AbsTol', 1e-12);
    end

    function columns(tc)
      tc.verifyEqual(interp_nm([0; 1; 2; 3], [0; 10; 20; 30], 1.5), 15, 'AbsTol', 1e-12);
    end

    function nan_points_left_out(tc)
      tc.verifyEqual(interp_nm([0 1 2 3], [0 NaN 20 30], 1), 10, 'AbsTol', 1e-12);
    end

    function too_few_points(tc)
      % Two finite points or fewer: NaN, the size of xi
      tc.verifyEqual(interp_nm([0 1 2], [0 1 NaN], [0.5 1 1.5]), [NaN NaN NaN]);
    end
  end
end
