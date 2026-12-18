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

classdef TestDegenerateInputs < Ad2cpTestCase
  % What ad2cp_matlab_processing does today when a dive's input is missing or broken: each test takes the
  % sg219 SMODE1 dive 275 example, breaks one thing and pins down the result - empty, or the error.
  % Some of these are crashes a later version fixes; such a fix shows up here as a test to update.

  properties
    Dir
  end

  methods (TestMethodSetup)
    function copy_example(tc)
      tc.Dir = tc.example_copy('sg219_SMODE1');
    end
  end

  methods
    function [inv_realtime, inv_raw] = run_dive(tc)
      [inv_realtime, inv_raw] = tc.process_dive(tc.Dir, 219, 'SMODE1', 275, 1);
    end

    function set_dao(tc, bytes)
      % Replaces both of the dive's ad2cp.dao files with these bytes
      for f = dir(fullfile(tc.Dir, 'scicon', 'sc0275*', 'ad2cp.dao'))'
        fid = fopen(fullfile(f.folder, f.name), 'w');
        fwrite(fid, bytes);
        fclose(fid);
      end
    end

    function cut_dao(tc, n)
      % Keeps only the first n bytes of each ad2cp.dao
      for f = dir(fullfile(tc.Dir, 'scicon', 'sc0275*', 'ad2cp.dao'))'
        fid = fopen(fullfile(f.folder, f.name));
        bytes = fread(fid, n, '*uint8');
        fclose(fid);
        fid = fopen(fullfile(f.folder, f.name), 'w');
        fwrite(fid, bytes);
        fclose(fid);
      end
    end

    function drop_variables(tc, names)
      % Rewrites the dive's netCDF file without these variables
      nc = fullfile(tc.Dir, 'profiles', 'p2190275.nc');
      copy_netcdf_without(fullfile(Ad2cpTestCase.example_dir('sg219_SMODE1'), 'profiles', 'p2190275.nc'), nc, names);
    end
  end

  methods (Test)
    function example_dive(tc)
      % The example as it is: both inverses, down and up profiles on the 201-bin grid
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifySize(inv_realtime.profile_uocn, [201 2]);
      tc.verifySize(inv_raw.profile_uocn, [201 2]);
    end

    % Raw (scicon) files

    function no_scicon_folder(tc)
      rmdir(fullfile(tc.Dir, 'scicon'), 's');
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifyNotEmpty(inv_realtime);
      tc.verifyEmpty(inv_raw);
    end

    function empty_dao(tc)
      tc.set_dao(zeros(0, 1, 'uint8'));
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifyNotEmpty(inv_realtime);
      tc.verifyEmpty(inv_raw);
    end

    function dao_under_10kB_skipped(tc)
      % ad2cp_matlab_load_raw skips files under 10^4 bytes
      tc.cut_dao(5000);
      [~, inv_raw] = tc.run_dive();
      tc.verifyEmpty(inv_raw);
    end

    function truncated_dao(tc)
      % A file cut mid-record: the records before the cut are used
      tc.cut_dao(50000);
      [~, inv_raw] = tc.run_dive();
      tc.verifySize(inv_raw.profile_uocn, [201 2]);
    end

    function dao_without_records(tc)
      % 10 kB or more with no sync byte: no raw data, the realtime still processed (until ad2cp_matlab_read_dao,
      % "Output argument N not assigned")
      tc.set_dao(zeros(20000, 1, 'uint8'));
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifySize(inv_realtime.profile_uocn, [201 2]);
      tc.verifyEmpty(inv_raw);
    end

    function dao_with_only_bad_checksums(tc)
      % Record headers whose checksums all fail: no raw data, the realtime still processed (until 2025b,
      % "Output argument N not assigned")
      tc.set_dao(repmat(uint8([165 10 0 16 0 0 0 0 99 0])', 2000, 1));
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifySize(inv_realtime.profile_uocn, [201 2]);
      tc.verifyEmpty(inv_raw);
    end

    function dao_of_sync_bytes(tc)
      % Every byte a sync byte (0xA5): no record header, so no raw data (until ad2cp_matlab_read_dao, the
      % header read ran past the end of the file)
      tc.set_dao(repmat(uint8(165), 20000, 1));
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifySize(inv_realtime.profile_uocn, [201 2]);
      tc.verifyEmpty(inv_raw);
    end

    % The dive's netCDF file

    function no_realtime_adcp(tc)
      tc.drop_variables({'ad2cp_*'});
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifyEmpty(inv_realtime);
      tc.verifySize(inv_raw.profile_uocn, [201 2]);
    end

    function no_ctd(tc)
      % No ctd_time: ad2cp_matlab_adcp_data returns at once and the processing returns nothing (2026 crashed
      % here: gps.time was used before the ctd_time check)
      tc.drop_variables({'ctd_time'});
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifyEmpty(inv_realtime);
      tc.verifyEmpty(inv_raw);
    end

    function no_flight_model(tc)
      % No speed (the flight model): the gsm speeds are used instead (until 2025b, an error)
      tc.drop_variables({'speed'});
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifySize(inv_realtime.profile_uocn, [201 2]);
      tc.verifySize(inv_raw.profile_uocn, [201 2]);
    end

    function no_sound_velocity(tc)
      % No sound_velocity: the sound-speed correction is skipped (until 2025b, an error)
      tc.drop_variables({'sound_velocity'});
      [inv_realtime, inv_raw] = tc.run_dive();
      tc.verifySize(inv_realtime.profile_uocn, [201 2]);
      tc.verifySize(inv_raw.profile_uocn, [201 2]);
    end

    function no_gps(tc)
      tc.drop_variables({'log_gps_*'});
      tc.verifyError(@() tc.run_dive(), 'MATLAB:nonExistentField');
    end

    function no_magnetic_variation(tc)
      tc.drop_variables({'magnetic_variation'});
      tc.verifyError(@() tc.run_dive(), 'MATLAB:nonExistentField');
    end
  end
end
