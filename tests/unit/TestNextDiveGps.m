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

classdef TestNextDiveGps < Ad2cpTestCase
  % ad2cp_matlab_files - the next dive's GPS2 (its last fix before diving) is added to this dive's GPS fixes
  % when the next dive's netCDF file is there

  properties
    Dir     % a copy of data_example/sg219_SMODE1
    Param
  end

  methods (TestMethodSetup)
    function setup(tc)
      tc.Dir = tc.example_copy('sg219_SMODE1');
      ad2cp_matlab_config; % param, weights
      param.sg = 219;
      param.MISSION = 'SMODE1';
      param.dir_profiles = [fullfile(tc.Dir, 'profiles'), filesep];
      tc.Param = param;
    end
  end

  methods (Test)
    function no_next_dive_file(tc)
      own = read_netcdf(fullfile(tc.Dir, 'profiles', 'p2190275.nc'), {'log_gps_time'});
      [~, gps] = ad2cp_matlab_files(275, tc.Param);
      tc.verifyEqual(gps.time, own.log_gps_time);
      tc.verifyNumElements(gps.LL, numel(own.log_gps_time));
    end

    function next_dive_gps2_added(tc)
      own = read_netcdf(fullfile(tc.Dir, 'profiles', 'p2190275.nc'), {'log_gps_time'});
      t = own.log_gps_time(end) + [600; 1200; 9000];
      lon = [-120.5; -120.25; -120.75];
      lat = [33.5; 33.25; 33.75];
      next = fullfile(tc.Dir, 'profiles', 'p2190276.nc');
      for v = {{'log_gps_time', t}, {'log_gps_lon', lon}, {'log_gps_lat', lat}}
        nccreate(next, v{1}{1}, 'Dimensions', {'gps_info', 3}, 'Datatype', 'double', 'Format', 'netcdf4_classic');
        ncwrite(next, v{1}{1}, v{1}{2});
      end
      [~, gps] = ad2cp_matlab_files(275, tc.Param);
      tc.verifyEqual(gps.time, [own.log_gps_time; t(2)]);
      tc.verifyEqual(gps.LL(end), lon(2) + 1i * lat(2));
      tc.verifyNumElements(gps.LL, numel(own.log_gps_time) + 1);
    end
  end
end
