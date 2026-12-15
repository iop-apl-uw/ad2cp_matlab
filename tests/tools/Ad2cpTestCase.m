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

classdef (Abstract) Ad2cpTestCase < matlab.unittest.TestCase
  % Ad2cpTestCase - base class of the ad2cp_matlab tests: puts utils/ on the path for the test class, and
  % gives the example data and a run of one dive through ad2cp_matlab_processing.

  methods (TestClassSetup)
    function add_utils(tc)
      tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(Ad2cpTestCase.repo, 'utils')));
    end
  end

  methods (Static)
    function r = repo()
      % The repository's top directory
      r = fileparts(fileparts(fileparts(which('Ad2cpTestCase'))));
    end

    function d = example_dir(name)
      % A data_example mission directory
      d = fullfile(Ad2cpTestCase.repo, 'data_example', name);
    end
  end

  methods
    function d = example_copy(tc, name)
      % A copy of a data_example mission in a temporary folder, removed after the test
      tmp = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
      d = fullfile(tmp.Folder, name);
      copyfile(Ad2cpTestCase.example_dir(name), d);
    end

    function [inv_realtime, inv_raw] = process_dive(~, d, sg, mission, dive, up_looking)
      % Runs one dive through ad2cp_matlab_processing, set up as SEAGLIDER_ADCP_PROCESSING_example.m does
      % (d holds profiles/ and scicon/)
      ad2cp_matlab_config; % param, weights
      param.sg = sg;
      param.MISSION = mission;
      param.UP_LOOKING = up_looking;
      param.dir_profiles = [fullfile(d, 'profiles'), filesep];
      param.dir_data_adcp = [fullfile(d, 'scicon'), filesep];
      param.max_z = 1000;
      param.process_realtime_raw = [1 1];
      [inv_realtime, inv_raw] = ad2cp_matlab_processing(dive, param, weights);
    end
  end
end
