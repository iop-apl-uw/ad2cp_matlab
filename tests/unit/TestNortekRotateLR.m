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

classdef TestNortekRotateLR < Ad2cpTestCase
  % Nortek_Rotate_LR - beam to glider (x forward, y port, z up) with the given matrix, then to east-north-up

  methods (Static)
    function B = ensembles(heading, pitch, roll)
      % Two cells, one ensemble per angle, three beams; beam k of cell c is 10c + k
      n = numel(heading);
      B.Vel = single(repmat(reshape([11 21 12 22 13 23], 2, 1, 3), 1, n, 1));
      B.Heading = heading;
      B.Pitch = pitch;
      B.Roll = roll;
      B.CY = 3;
    end
  end

  methods (Test)
    function glider_frame_from_the_matrix(tc)
      T = [0 1 0; 1 0 0; 0 0 2];
      B = Nortek_Rotate_LR(TestNortekRotateLR.ensembles(90, 0, 0), T);
      tc.verifyEqual(squeeze(B.VelXYZ(1, 1, :))', single([12 11 26]));
      tc.verifyClass(B.VelXYZ, 'single');
    end

    function heading_90_is_east(tc)
      % Level, heading 90: x (forward) is east, y (port) north
      B = Nortek_Rotate_LR(TestNortekRotateLR.ensembles(90, 0, 0), eye(3));
      tc.verifyEqual(B.VelENU, B.VelXYZ, 'AbsTol', single(1e-5));
    end

    function heading_0_is_north(tc)
      % Level, heading 0: x is north, y (port) west
      B = Nortek_Rotate_LR(TestNortekRotateLR.ensembles(0, 0, 0), eye(3));
      tc.verifyEqual(squeeze(B.VelENU(2, 1, :))', single([-22 21 23]), 'AbsTol', single(1e-5));
    end

    function pitch_up_90(tc)
      % Nose straight up: x (forward) is up
      B = Nortek_Rotate_LR(TestNortekRotateLR.ensembles(90, 90, 0), eye(3));
      tc.verifyEqual(B.VelENU(1, 1, 3), single(11), 'AbsTol', single(1e-5));
    end

    function tilt_factor(tc)
      B = Nortek_Rotate_LR(TestNortekRotateLR.ensembles([0 0 0], [0 60 60], [0 0 60]), eye(3));
      tc.verifyEqual(B.TiltFactor, [1 0.5 0.25], 'AbsTol', 1e-12);
    end

    function config_matrix(tc)
      % The transformation as a Config text structure (ROWS, COLS, Mrc) gives the same as the matrix
      T.ROWS = 3;
      T.COLS = 3;
      M = [0 1 0; 1 0 0; 0 0 2];
      for r = 1:3
        for c = 1:3
          T.(sprintf('M%d%d', r, c)) = M(r, c);
        end
      end
      B = TestNortekRotateLR.ensembles(30, 10, 5);
      tc.verifyEqual(Nortek_Rotate_LR(B, T), Nortek_Rotate_LR(B, M));
    end

    function not_beam_coordinates(tc)
      B = TestNortekRotateLR.ensembles(0, 0, 0);
      B.CY = 2;
      tc.verifyError(@() Nortek_Rotate_LR(B, eye(3)), ?MException);
    end

    function no_matrix(tc)
      tc.verifyError(@() Nortek_Rotate_LR(TestNortekRotateLR.ensembles(0, 0, 0)), ?MException);
    end
  end
end
