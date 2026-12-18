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

classdef TestReadDao < Ad2cpTestCase
  % ad2cp_matlab_read_dao - the Average ensembles of a scicon AD2CP file, on small files written by the test

  properties
    Dir
  end

  methods (TestMethodSetup)
    function make_dir(tc)
      tmp = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
      tc.Dir = tmp.Folder;
    end
  end

  methods (Test)
    function decodes_one_ensemble(tc)
      A = tc.read_one(TestReadDao.average());
      tc.verifyEqual(A.time, posixtime(datetime(2025, 3, 4, 5, 6, 7, 'TimeZone', 'UTC')) + 0.1234, 'AbsTol', 1e-5);
      tc.verifyEqual(A.Svel, single(1480.5), 'AbsTol', single(1e-3));
      tc.verifyEqual(A.Pressure, single(123.456), 'AbsTol', single(1e-4));
      tc.verifyEqual(A.Heading, single(270.5), 'AbsTol', single(1e-4));
      tc.verifyEqual(A.Pitch, single(-17.25), 'AbsTol', single(1e-4));
      tc.verifyEqual(A.Roll, single(1.5), 'AbsTol', single(1e-4));
      tc.verifyEqual([A.NCells, A.NBeams], [uint16(2), uint16(3)]);
      tc.verifyEqual(A.Range, single([0.1 + 2; 0.1 + 4]), 'AbsTol', single(1e-6));
      tc.verifyEqual(A.Beam_map, uint16(hex2dec('421')));
      tc.verifyTrue(A.zUP);
      % velocity in mm (scale 10^-3), cells x ensembles x beams; -32768 is missing
      tc.verifySize(A.Vel, [2 1 3]);
      tc.verifyEqual(squeeze(A.Vel)', single([0.1 -0.2 NaN; 0.4 0.5 -0.6]'), 'AbsTol', single(1e-6));
      tc.verifyEqual(squeeze(A.Amp)', uint8([10 11 12; 13 14 15]'));
      tc.verifyEqual(squeeze(A.Cor)', uint8([90 91 92; 93 94 95]'));
      tc.verifyEqual(A.RecSize, uint32(10 + 76 + 2*6 + 6 + 6));
    end

    function several_ensembles(tc)
      A = tc.read_one([TestReadDao.average(), TestReadDao.average(), TestReadDao.average()]);
      tc.verifySize(A.Vel, [2 3 3]);
      tc.verifySize(A.time, [1 3]);
      tc.verifySize(A.Magnetometer, [3 3]);
    end

    function burst_and_cut_off_config_skipped(tc)
      % The scicon's configuration claims more bytes than it has, so it ends where the next record doesn't start
      config = TestReadDao.record(hex2dec('A0'), [16, double('GETAVG,NC=2'), 13, 10]);
      config(5:6) = typecast(uint16(500), 'uint8');
      config(9:10) = TestReadDao.header_checksum(config);
      burst = TestReadDao.record(hex2dec('15'), TestReadDao.payload(2, 3));
      A = tc.read_one([config, burst, TestReadDao.average()]);
      tc.verifySize(A.time, [1 1]);
    end

    function bad_header_checksum_dropped(tc)
      % The record after a bad header is kept; the one before is dropped too, as it no longer ends where the
      % next one starts (as Nortek_to_mat_quiet)
      bad = TestReadDao.average();
      bad(9) = mod(bad(9) + 1, 256);
      A = tc.read_one([TestReadDao.average(), bad, TestReadDao.average(), TestReadDao.average()]);
      tc.verifySize(A.time, [1 2]);
    end

    function record_cut_at_the_end(tc)
      last = TestReadDao.average();
      A = tc.read_one([TestReadDao.average(), last(1:50)]);
      tc.verifySize(A.time, [1 1]);
    end

    function alternate_plan_skipped(tc)
      alt = TestReadDao.average(struct('alt_plan', true));
      A = tc.read_one([TestReadDao.average(), alt]);
      tc.verifySize(A.time, [1 1]);
    end

    function odd_ensemble_size_skipped(tc)
      odd = TestReadDao.average(struct('ncells', 3));
      A = tc.read_one([TestReadDao.average(), odd, TestReadDao.average()]);
      tc.verifySize(A.Vel, [2 2 3]);
    end

    function varying_cell_size_and_blanking(tc)
      % The most common value is used (with a warning)
      A = tc.read_one([TestReadDao.average(), TestReadDao.average(), ...
                       TestReadDao.average(struct('cell_size_mm', 1000, 'blanking_cm', 50))]);
      tc.verifyEqual(A.CellSize, single(2), 'AbsTol', single(1e-6));
      tc.verifyEqual(A.BlankingDistance, single(0.1), 'AbsTol', single(1e-6));
    end

    function velocity_only(tc)
      A = tc.read_one(TestReadDao.average(struct('velocity_only', true)));
      tc.verifySize(A.Vel, [2 1 3]);
      tc.verifyEmpty(A.Amp);
      tc.verifyEmpty(A.Cor);
    end

    function echo_sounder_not_read(tc)
      tc.verifyEqual(tc.read([TestReadDao.average(struct('echo', true))]), {});
    end

    function no_records(tc)
      tc.verifyEqual(tc.read(zeros(1, 2000)), {});
      tc.verifyEqual(tc.read(repmat(165, 1, 2000)), {});
      tc.verifyEqual(tc.read([]), {});
    end

    function only_other_records(tc)
      tc.verifyEqual(tc.read(TestReadDao.record(hex2dec('15'), TestReadDao.payload(2, 3))), {});
    end

    function missing_file(tc)
      tc.verifyEqual(evalc_free(@() ad2cp_matlab_read_dao(fullfile(tc.Dir, 'none.dao'))), {});
    end
  end

  methods
    function N = read(tc, bytes)
      fn = fullfile(tc.Dir, 'ad2cp.dao');
      f = fopen(fn, 'w');
      fwrite(f, uint8(bytes), 'uint8');
      fclose(f);
      N = evalc_free(@() ad2cp_matlab_read_dao(fn));
    end

    function A = read_one(tc, bytes)
      N = tc.read(bytes);
      tc.assertSize(N, [1 1]);
      A = N{1}.Average;
    end
  end

  methods (Static)
    function r = average(opts)
      % An Average record: 2 cells, 3 beams, velocity, amplitude and correlation
      if nargin < 1
        opts = struct();
      end
      ncells = 2;
      if isfield(opts, 'ncells')
        ncells = opts.ncells;
      end
      p = TestReadDao.payload(ncells, 3);
      if isfield(opts, 'alt_plan')
        p(71) = bitor(p(71), 1);
      end
      if isfield(opts, 'echo')
        p(4) = bitor(p(4), 8);
      end
      if isfield(opts, 'cell_size_mm')
        p(33:34) = typecast(uint16(opts.cell_size_mm), 'uint8');
      end
      if isfield(opts, 'blanking_cm')
        p(35:36) = typecast(uint16(opts.blanking_cm), 'uint8');
      end
      if isfield(opts, 'velocity_only')
        p(3) = hex2dec('20');
        p = p(1:76 + 2*ncells*3);
      end
      r = TestReadDao.record(hex2dec('16'), p);
    end

    function p = payload(ncells, nbeams)
      % A data record's payload (offsets as the AD2CP data record format; MATLAB indexes from 1)
      p = zeros(1, 76);
      put16 = @(v) double(typecast(int16(v), 'uint8'));
      p(3) = hex2dec('E0');                    % velocity, amplitude, correlation
      p(9:16) = [125 2 4 5 6 7 typecast(uint16(1234), 'uint8')]; % 2025-03-04 05:06:07.1234
      p(17:18) = put16(14805);                 % sound speed 1480.5 m/s
      p(21:24) = typecast(uint32(123456), 'uint8'); % 123.456 dbar
      p(25:26) = typecast(uint16(27050), 'uint8');  % heading 270.5
      p(27:28) = put16(-1725);                 % pitch -17.25
      p(29:30) = put16(150);                   % roll 1.5
      p(31:32) = typecast(uint16(ncells + nbeams*4096), 'uint8'); % cells, beams (coordinate system 0)
      p(33:34) = typecast(uint16(2000), 'uint8');  % cell size 2 m
      p(35:36) = typecast(uint16(10), 'uint8');    % blanking 0.1 m
      p(55:56) = typecast(uint16(hex2dec('421')), 'uint8');
      p(59) = double(typecast(int8(-3), 'uint8')); % velocity scaling 10^-3
      p(69:72) = typecast(uint32(4*2^25), 'uint8'); % ZUP
      vel = [100 -200 -32768 400 500 -600];        % beam by beam: cells of beam 1, then beam 2, ...
      vel = reshape(reshape(vel, 3, 2)', 1, []);   % (the record holds cells x beams, cells first)
      vel = [vel, zeros(1, ncells*nbeams - numel(vel))];
      vel = vel(1:ncells*nbeams);
      amp = [10 13 11 14 12 15 zeros(1, max(0, ncells*nbeams - 6))];
      cor = [90 93 91 94 92 95 zeros(1, max(0, ncells*nbeams - 6))];
      p = [p, double(typecast(int16(vel), 'uint8')), amp(1:ncells*nbeams), cor(1:ncells*nbeams)];
    end

    function r = record(id, payload)
      % A record: header (sync, size, ID, family, data size, data checksum, header checksum) and payload
      r = [165, 10, id, 16, double(typecast(uint16(numel(payload)), 'uint8')), 0, 0, 0, 0, payload];
      r(9:10) = TestReadDao.header_checksum(r);
    end

    function c = header_checksum(r)
      words = double(typecast(uint8(r(1:8)), 'uint16'));
      c = double(typecast(uint16(mod(hex2dec('B58C') + sum(words), 65536)), 'uint8'));
    end
  end
end


function out = evalc_free(f)
% f() with its printing captured
out = [];
evalc('out = f();');
end
