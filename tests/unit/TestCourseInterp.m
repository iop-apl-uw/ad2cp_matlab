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

classdef TestCourseInterp < Ad2cpTestCase
  % course_interp - interpolates headings (degrees) the short way round, result in [0, 360)

  methods (Test)
    function across_north(tc)
      yi = course_interp([0 1], [350 10], [0 0.25 0.5 0.75 1]);
      tc.verifyEqual(mod(yi - [350 355 0 5 10] + 180, 360) - 180, zeros(1, 5), 'AbsTol', 1e-10);
      tc.verifyTrue(all(yi >= 0 & yi <= 360));
    end

    function north_can_come_out_as_360(tc)
      % As it is: the result is in [0, 360] - a heading a rounding error below north is 360, not 0
      tc.verifyEqual(course_interp([0 1], [350 10], 0.5), 360, 'AbsTol', 1e-10);
    end

    function outside_the_data_is_nan(tc)
      tc.verifyEqual(course_interp([0 1], [10 20], [-1 2]), [NaN NaN]);
    end

    function nan_times_left_out(tc)
      tc.verifyEqual(course_interp([0 NaN 2], [10 99 30], 1), 20, 'AbsTol', 1e-10);
    end

    function one_point_first(tc)
      % As it is: one finite time gives that heading, as a scalar whatever xi is
      tc.verifyEqual(course_interp([1 NaN], [5 20], [0 7]), 5, 'AbsTol', 1e-10);
    end

    function one_point_not_first(tc)
      % As it is: an index error when the only finite time isn't the first
      tc.verifyError(@() course_interp([NaN 1], [5 20], [0 7]), 'MATLAB:badsubscript');
    end
  end
end
