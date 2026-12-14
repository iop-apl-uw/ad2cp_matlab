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

classdef TestReadNetcdf < Ad2cpTestCase
  % read_netcdf - reads a netCDF file's variables (fill values and values over 1e30 become NaN), global
  % attributes and variable attributes

  properties
    File
  end

  methods (TestMethodSetup)
    function make_file(tc)
      tmp = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
      tc.File = fullfile(tmp.Folder, 'test.nc');
      nccreate(tc.File, 'a', 'Dimensions', {'n', 4}, 'Datatype', 'double', 'FillValue', -999, 'Format', 'netcdf4_classic');
      ncwrite(tc.File, 'a', [1 -999 2e31 4]);
      ncwriteatt(tc.File, 'a', 'units', 'm');
      nccreate(tc.File, 'b', 'Dimensions', {'n', 4}, 'Datatype', 'single');
      ncwrite(tc.File, 'b', single([1 2 3 4]));
      ncwriteatt(tc.File, '/', 'title', 'test file');
    end
  end

  methods (Test)
    function all_variables(tc)
      [data, fileinfo, attributes] = read_netcdf(tc.File);
      tc.verifyEqual(data.a, [1; NaN; NaN; 4]);
      tc.verifyEqual(data.b, [1; 2; 3; 4]);
      tc.verifyClass(data.b, 'double');
      tc.verifyEqual(fileinfo.title, 'test file');
      tc.verifyEqual(attributes.a.units, 'm');
      tc.verifyEqual(attributes.a.FillValue, -999);
    end

    function chosen_variables(tc)
      data = read_netcdf(tc.File, {'b'});
      tc.verifyEqual(fieldnames(data), {'b'});
    end

    function stored_type_kept(tc)
      % A third argument other than 2 keeps the type in the file
      data = read_netcdf(tc.File, {'b'}, 1);
      tc.verifyClass(data.b, 'single');
    end

    function example_profile(tc)
      [data, fileinfo] = read_netcdf(fullfile(Ad2cpTestCase.example_dir('sg219_SMODE1'), 'profiles', ...
                                              'p2190275.nc'), {'ctd_time', 'ctd_depth'});
      tc.verifyEqual(double(fileinfo.dive_number), 275);
      tc.verifySize(data.ctd_depth, size(data.ctd_time));
      tc.verifyGreaterThan(max(data.ctd_depth), 100);
    end
  end
end
