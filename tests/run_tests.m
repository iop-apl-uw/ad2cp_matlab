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

function results = run_tests(folder)
% run_tests - runs the ad2cp_matlab tests, with a code coverage report
%
%   run_tests            - every test under tests/
%   run_tests(folder)    - only the tests in tests/<folder> (e.g. 'unit')
%   results = run_tests(...)
%
% Writes tests/results/: results.xml (JUnit), coverage.xml (Cobertura) and coverage/index.html, for the
% code in utils/ (the plotting excepted). Errors if a test fails, or (a full run) if the line coverage is
% below MIN_COVERAGE, so "matlab -batch run_tests" exits non-zero.
import matlab.unittest.TestRunner
import matlab.unittest.TestSuite
import matlab.unittest.plugins.CodeCoveragePlugin
import matlab.unittest.plugins.XMLPlugin
import matlab.unittest.plugins.codecoverage.CoberturaFormat
import matlab.unittest.plugins.codecoverage.CoverageReport

tests_dir = fileparts(mfilename('fullpath'));
repo = fileparts(tests_dir);
addpath(fullfile(repo, 'utils'), fullfile(tests_dir, 'tools'));

if nargin < 1
  suite = TestSuite.fromFolder(tests_dir, 'IncludingSubfolders', true);
else
  suite = TestSuite.fromFolder(fullfile(tests_dir, folder), 'IncludingSubfolders', true);
end

% A test file that doesn't load (a syntax error, a clash with the framework) is only a warning in
% TestSuite.fromFolder - make it an error, so a broken file can't drop its tests unnoticed
files = dir(fullfile(tests_dir, '**', 'Test*.m'));
if nargin >= 1
  files = dir(fullfile(tests_dir, folder, '**', 'Test*.m'));
end
[~, expected] = cellfun(@fileparts, {files.name}, 'UniformOutput', false);
loaded = unique(arrayfun(@(t) string(t.TestClass), suite));
missing = setdiff(string(expected), loaded);
if ~isempty(missing)
  error('run_tests:notLoaded', 'Test files that did not load: %s', strjoin(missing, ', '));
end

out_dir = fullfile(tests_dir, 'results');
if ~exist(out_dir, 'dir')
  mkdir(out_dir);
end
code = dir(fullfile(repo, 'utils', '*.m'));
code = code(~strcmp({code.name}, 'ad2cp_matlab_plot_dive_results.m'));

runner = TestRunner.withTextOutput;
runner.addPlugin(XMLPlugin.producingJUnitFormat(fullfile(out_dir, 'results.xml')));
runner.addPlugin(CodeCoveragePlugin.forFile(fullfile(repo, 'utils', {code.name}), 'Producing', ...
                 [CoberturaFormat(fullfile(out_dir, 'coverage.xml')), ...
                  CoverageReport(fullfile(out_dir, 'coverage'))]));
results = runner.run(suite);
disp(table(results));
assertSuccess(results);

% Line coverage of utils/ must not fall (a full run only - a subset covers less). 78% was the coverage when the
% tests were written (2026-12), 84% once ad2cp_matlab_read_dao.m replaced Nortek_to_mat_quiet.m (whose Nortek
% burst/echo decoding the Seaglider processing never reached); most of the rest is ad2cp_read_glider_data.m,
% which nothing calls, and the plotting.
MIN_COVERAGE = 0.84;
if nargin < 1
  coverage = str2double(xmlread(fullfile(out_dir, 'coverage.xml')).getDocumentElement.getAttribute('line-rate'));
  fprintf('Line coverage of utils/: %.1f%% (at least %.0f%%)\n', 100 * coverage, 100 * MIN_COVERAGE);
  if coverage < MIN_COVERAGE
    error('run_tests:coverage', 'Line coverage %.1f%% is below %.0f%%', 100 * coverage, 100 * MIN_COVERAGE);
  end
end
end
