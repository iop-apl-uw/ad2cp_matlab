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

classdef TestStages < Ad2cpTestCase
  % TestStages - every processing stage of the example dives against its golden output (tests/golden)
  %
  % Each dive runs through reference_dive.m once (a temporary folder); each stage's .mat is then compared
  % with the golden one, variable by variable. A mismatch names the variable's path (e.g.
  % raw_inverse: ad2cp_inv.profile_uocn) with how many values differ and by how much.
  %
  % Tolerances (measured, 2026-12-15, adcp's reference build): R2023b reproduces its own goldens exactly; a
  % release change (R2023b -> R2026b, OpenBLAS -> Accelerate) moved double arithmetic by ~1e-15, the inverses
  % by ~1e-13 (realtime) and ~1e-7 (raw - carried from its single-precision input), and single precision by
  % its last bit (4.8e-7 m/s). GitHub's x86_64 runner (MKL) moves the raw velocities by up to 9.5e-7 - a
  % single-precision last bit, in values stored as double: raw_load and raw_clean use the single tolerance. The tolerances below leave room for that, so another CPU or BLAS (CI) passes,
  % while any change to the processing - at least ~1e-5 in what the drops change - fails.

  properties (ClassSetupParameter)
    dive = TestStages.dive_rows()
  end

  properties (TestParameter)
    stage = {'realtime_files', 'realtime_clean', 'realtime_inverse', ...
             'raw_nortek', 'raw_load', 'raw_clean', 'raw_inverse', 'processing'}
  end

  properties
    out_dir   % this run's stage outputs
    label     % e.g. sg219_SMODE1_d0275
  end

  methods (TestClassSetup)
    function run_dive(tc, dive)
      tc.label = sprintf('sg%03d_%s_d%04d', dive{1}, dive{2}, dive{3});
      tmp = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
      tc.out_dir = tmp.Folder;
      evalc('reference_dive(dive, fullfile(Ad2cpTestCase.repo, ''data_example''), tc.out_dir, '''')');
    end
  end

  methods (Test)
    function matches_golden(tc, stage)
      name = [tc.label, '_', stage, '.mat'];
      golden = fullfile(Ad2cpTestCase.repo, 'tests', 'golden', name);
      actual_file = fullfile(tc.out_dir, name);
      % A stage must exist on both sides or neither (sg258_Shilshole_05Apr25 has no raw data: no raw stages)
      tc.assertEqual(isfile(actual_file), isfile(golden), ...
                     sprintf('%s: produced %d, golden %d - a stage on one side only', stage, ...
                             isfile(actual_file), isfile(golden)));
      if ~isfile(golden)
        return
      end
      expected = load(golden);
      actual = load(actual_file);
      expected = rmfield(expected, intersect(fieldnames(expected), {'ref_info'}));
      actual = rmfield(actual, intersect(fieldnames(actual), {'ref_info'}));
      TestStages.check(tc, actual, expected, stage, TestStages.tolerance(stage));
    end
  end

  methods (Static)
    function rows = dive_rows()
      % The golden dives as a struct of rows, named by label (ClassSetupParameter needs names)
      rows = struct();
      d = golden_dives();
      for k = 1:size(d, 1)
        rows.(sprintf('sg%03d_%s_d%04d', d{k, 1}, d{k, 2}, d{k, 3})) = d(k, :);
      end
    end

    function t = tolerance(stage)
      % Per stage and class: |actual - golden| <= atol + rtol * |golden|
      t.double = struct('rtol', 1e-10, 'atol', 1e-12);
      t.single = struct('rtol', 8 * eps('single'), 'atol', 1e-6);
      if any(strcmp(stage, {'raw_load', 'raw_clean'}))
        t.double = t.single;  % stored as double, computed in single precision (the rotations): its last bit
      elseif strcmp(stage, 'realtime_inverse')
        t.double = struct('rtol', 1e-9, 'atol', 1e-9);       % solver rounding
      elseif strcmp(stage, 'raw_inverse')
        t.double = struct('rtol', 1e-6, 'atol', 1e-6);       % single-precision input, carried through
      elseif strcmp(stage, 'processing')
        % As raw_inverse, but the track over ground (m) sums those velocities over the dive from 0 at its start,
        % so near the origin only atol applies: 1 mm (CI on x86_64 differed by 8e-6 m)
        t.double = struct('rtol', 1e-6, 'atol', 1e-3);
      end
    end

    function check(tc, a, e, where, tol)
      % Compares a value with its golden one, recursing through structs and cells
      if isstruct(e)
        if ~isstruct(a) || ~isequal(size(a), size(e))
          tc.verifyFail(sprintf('%s: a %s %s, expected a struct %s', where, mat2str(size(a)), class(a), mat2str(size(e))));
          return
        end
        fa = sort(fieldnames(a)); fe = sort(fieldnames(e));
        if ~isequal(fa, fe)
          tc.verifyFail(sprintf('%s: fields differ - only actual: %s; only golden: %s', where, ...
                                strjoin(setdiff(fa, fe), ', '), strjoin(setdiff(fe, fa), ', ')));
        end
        fields = intersect(fa, fe);
        for k = 1:numel(e)
          for f = fields'
            sub = [where, '.', f{1}];
            if numel(e) > 1
              sub = sprintf('%s(%d).%s', where, k, f{1});
            end
            TestStages.check(tc, a(k).(f{1}), e(k).(f{1}), sub, tol);
          end
        end
      elseif iscell(e)
        if ~iscell(a) || ~isequal(size(a), size(e))
          tc.verifyFail(sprintf('%s: a %s %s, expected a cell %s', where, mat2str(size(a)), class(a), mat2str(size(e))));
          return
        end
        for k = 1:numel(e)
          TestStages.check(tc, a{k}, e{k}, sprintf('%s{%d}', where, k), tol);
        end
      elseif isfloat(e)
        if ~isa(a, class(e)) || ~isequal(size(a), size(e))
          tc.verifyFail(sprintf('%s: a %s %s, expected a %s %s', where, mat2str(size(a)), class(a), ...
                                mat2str(size(e)), class(e)));
          return
        end
        t = tol.(class(e));
        TestStages.check_floats(tc, real(a), real(e), where, t);
        if ~isreal(e) || ~isreal(a)
          TestStages.check_floats(tc, imag(a), imag(e), [where, ' (imaginary)'], t);
        end
      elseif ~isequal(a, e) % integers, logicals, text
        tc.verifyFail(sprintf('%s: differs', where));
      end
    end

    function check_floats(tc, a, e, where, t)
      % Real floating-point arrays: the same NaNs and infinities, finite values within the tolerance
      na = isnan(a); ne = isnan(e);
      if any(na(:) ~= ne(:))
        tc.verifyFail(sprintf('%s: NaN in %d place(s) on one side only', where, nnz(na ~= ne)));
      end
      if ~isequal(isinf(a), isinf(e)) || ~isequal(a(isinf(e)), e(isinf(e)))
        tc.verifyFail(sprintf('%s: infinities differ', where));
      end
      f = isfinite(e) & isfinite(a);
      d = abs(double(a(f)) - double(e(f)));
      bad = d > t.atol + t.rtol * abs(double(e(f)));
      if any(bad)
        tc.verifyFail(sprintf('%s: %d of %d values differ, by up to %.3g', where, nnz(bad), nnz(f), max(d(bad))));
      end
    end
  end
end
