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

classdef TestLatlon2xy < Ad2cpTestCase
  % latlon2xy - (lon + i lat) to east + i north in km from an origin, with the local degree lengths

  methods (Test)
    function at_the_equator(tc)
      % 1 degree of longitude = 111415.13 - 94.55 m, of latitude = 111132.09 - 566.05 + 1.2 m
      tc.verifyEqual(latlon2xy(1 + 1i, 0), 111.32058 + 110.56724i, 'AbsTol', 1e-9);
    end

    function at_60_north(tc)
      % cos 60 = 1/2, cos 180 = -1, cos 120 = -1/2, cos 240 = -1/2
      xy = latlon2xy(1 + 61i, 60i);
      tc.verifyEqual(xy, (111415.13 / 2 + 94.55) / 1e3 + 1i * (111132.09 + 566.05 / 2 - 1.2 / 2) / 1e3, ...
                     'AbsTol', 1e-9);
    end

    function origin_defaults_to_the_mean(tc)
      [xy, ll0] = latlon2xy([0, 2 + 2i]);
      tc.verifyEqual(ll0, 1 + 1i);
      tc.verifyEqual(xy(1), -xy(2), 'AbsTol', 1e-12);
    end
  end
end
