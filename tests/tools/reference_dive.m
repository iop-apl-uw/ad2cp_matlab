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

function reference_dive(fixture, testdata_dir, out_dir, commit)
% reference_dive - runs ad2cp_matlab on one dive and saves each stage's output (see make_goldens.m)
%
%   reference_dive(fixture, testdata_dir, out_dir, commit)
%
%   fixture      - {sg, mission, dive, input directory, up-looking, max_z}. The input directory holds the
%                  p<sg><dive>.nc file and the sc<dive>*/ad2cp.dao raw files; or it is {profiles, raw}, two
%                  directories (as data_example/<mission>/profiles and .../scicon). Relative to testdata_dir
%                  (pass testdata_dir '' for absolute ones).
%   testdata_dir - directory the input directories are relative to
%   out_dir      - where <label>_<stage>.mat are written
%   commit       - the ad2cp_matlab commit, as reference_commit returns it
%
% The steps follow ad2cp_matlab_processing.m and ad2cp_matlab_adcp_data.m; only the saves are added. The raw stages run when the raw
% directory holds sc<dive>*/ad2cp.dao. This copies the processing's internals, so it changes when they do.
[sg, mission, dive, in_dir, up_looking, max_z] = fixture{:};
if iscell(in_dir)
  [profiles_dir, raw_dir] = in_dir{:};
else
  [profiles_dir, raw_dir] = deal(in_dir);
end
label = sprintf('sg%03d_%s_d%04d', sg, mission, dive);
fprintf('%s\n', label);

% As SEAGLIDER_ADCP_PROCESSING_example.m sets up a run
ad2cp_matlab_config; % param, weights
param.sg = sg;
param.MISSION = mission;
param.UP_LOOKING = up_looking;
param.dir_profiles = [fullfile(testdata_dir, profiles_dir), filesep];
param.dir_data_adcp = [fullfile(testdata_dir, raw_dir), filesep];
param.max_z = max_z;
param.process_realtime_raw = [1 1];

ref_info.fixture = label;
ref_info.ad2cp_matlab_commit = commit;
ref_info.matlab_version = version;
ref_info.blas_version = version('-blas');
ref_info.lapack_version = version('-lapack');
ref_info.computer = computer;
ref_info.input_dir = profiles_dir;
ref_info.input_raw_dir = raw_dir;
param_in = param;
weights_in = weights;
save_stage = @(stage, vars) save_vars(fullfile(out_dir, [label, '_', stage, '.mat']), vars, ...
                                      ref_info, param_in, weights_in);

%% From here on, ad2cp_matlab_adcp_data.m and ad2cp_matlab_processing.m with the saves added

[glider, gps, adcp_realtime] = ad2cp_matlab_files(dive, param);
if ~isfield(glider, 'ctd_time')
  error('reference_dive:ctd', '%s has no CTD data', label);
end
save_stage('realtime_files', struct('glider', glider, 'gps', gps, 'adcp_realtime', adcp_realtime));

glider.gps = gps;
if ~isempty(adcp_realtime)
  adcp_realtime = ad2cp_matlab_clean_adcp(adcp_realtime, glider, param);
end
if ~isempty(adcp_realtime) && size(adcp_realtime.U, 2) == 0
  adcp_realtime = [];
end

param.time_limits = [min(gps.time) max(gps.time)]; % adcp_data sets only this before the raw load (2026)
if ~isempty(adcp_realtime)
  save_stage('realtime_clean', struct('adcp_realtime', adcp_realtime, 'param', param));
end

% Raw: load and clean (the processing does both before either inverse)
adcp_raw = [];
fn_a = {};
if exist(param.dir_data_adcp, 'dir')
  fn_a = expand_wildcard(sprintf([param.dir_data_adcp, 'sc%04d*/ad2cp.dao'], mod(dive, 1e4)));
end
if ~isempty(fn_a)
  nortek = struct();
  for k = 1:length(fn_a)
    N = ad2cp_matlab_read_dao(fn_a{k});
    if ~iscell(N)
      N = {N};
    end
    for c = 1:length(N)
      nortek.(sprintf('N_%d_%d', k, c)) = N{c};
    end
  end
  % File names relative to testdata_dir (<raw dir>/sc<dive><x>/ad2cp.dao), not this machine's paths
  rel = cell(size(fn_a));
  for k = 1:length(fn_a)
    [sc_dir, name, ext] = fileparts(fn_a{k});
    [~, sc_name] = fileparts(sc_dir);
    rel{k} = [raw_dir, '/', sc_name, '/', name, ext];
  end
  nortek.files = strjoin(rel, ';');
  save_stage('raw_nortek', nortek);

  adcp_raw = ad2cp_matlab_load_raw(fn_a, param, glider);
  if isempty(adcp_raw.U)
    adcp_raw = [];
  else
    save_stage('raw_load', struct('adcp_raw', adcp_raw));
    adcp_raw = ad2cp_matlab_clean_adcp(adcp_raw, glider, param);
  end
end
if ~isempty(adcp_raw) && size(adcp_raw.U, 2) == 0
  adcp_raw = [];
end
if ~isempty(adcp_raw)
  save_stage('raw_clean', struct('adcp_raw', adcp_raw));
end

% ad2cp_matlab_processing.m, after ad2cp_matlab_adcp_data
param.Mag_Dec = glider.magnetic_variation;
param.time_limits = [min(gps.time) max(gps.time)];
param.lat0 = mean(glider.log_gps_lat);
param.dive = dive;

if ~isempty(adcp_realtime) && size(adcp_realtime.U, 2) > 2
  [ad2cp_inv, param, variables_for_plots] = ad2cp_matlab_inverse(adcp_realtime, gps, glider, weights, param);
  iz = 1:2;
  timeseries_adcp.time = adcp_realtime.time;
  timeseries_adcp.Ux = mean(adcp_realtime.Ux(iz, :), 1, 'omitnan');
  timeseries_adcp.Uy = mean(adcp_realtime.Uy(iz, :), 1, 'omitnan');
  timeseries_adcp.Uz = mean(adcp_realtime.Uz(iz, :), 1, 'omitnan');
  timeseries_adcp.speed_ttw_solution = interp1(ad2cp_inv.glider_time, sqrt(ad2cp_inv.glider_uttw.^2 + ...
    ad2cp_inv.glider_vttw.^2 + ad2cp_inv.glider_wttw.^2), adcp_realtime.time); % 2026b
  save_stage('realtime_inverse', struct('ad2cp_inv', ad2cp_inv, 'variables_for_plots', variables_for_plots, ...
                                        'timeseries_adcp', timeseries_adcp, 'param', param));
end

if ~isempty(adcp_raw)
  [ad2cp_inv, param, variables_for_plots] = ad2cp_matlab_inverse(adcp_raw, gps, glider, weights, param);
  iz = 1:2;
  timeseries_adcp.time = adcp_raw.time;
  timeseries_adcp.Ux = mean(adcp_raw.Ux(iz, :), 1, 'omitnan');
  timeseries_adcp.Uy = mean(adcp_raw.Uy(iz, :), 1, 'omitnan');
  timeseries_adcp.Uz = mean(adcp_raw.Uz(iz, :), 1, 'omitnan');
  timeseries_adcp.speed_ttw_solution = interp1(ad2cp_inv.glider_time, sqrt(ad2cp_inv.glider_uttw.^2 + ...
    ad2cp_inv.glider_vttw.^2 + ad2cp_inv.glider_wttw.^2), adcp_raw.time); % 2025b
  save_stage('raw_inverse', struct('ad2cp_inv', ad2cp_inv, 'variables_for_plots', variables_for_plots, ...
                                   'timeseries_adcp', timeseries_adcp, 'param', param));
end

% What ad2cp_matlab_processing itself returns: the inverses above plus what it adds after them (the track over
% ground, 2026b), so that code is checked without being copied here
[adcp_inv_realtime, adcp_inv_raw] = ad2cp_matlab_processing(dive, param_in, weights_in);
save_stage('processing', struct('adcp_inv_realtime', adcp_inv_realtime, 'adcp_inv_raw', adcp_inv_raw));
end


function save_vars(filename, vars, ref_info, param_in, weights_in)
% Saves each field of vars as its own variable, with the run's provenance and settings.
% The input directories are stored relative to testdata_dir (as in ref_info), not as this machine's paths.
names = fieldnames(vars);
for n = 1:length(names)
  if strcmp(names{n}, 'param')
    vars.param = relative_dirs(vars.param, ref_info);
  end
end
param_in = relative_dirs(param_in, ref_info);
vars.ref_info = ref_info;
vars.param_in = param_in;
vars.weights_in = weights_in;
save(filename, '-struct', 'vars', '-v7.3');
fprintf('  wrote %s\n', filename);
end


function param = relative_dirs(param, ref_info)
% Replaces the absolute input directories with the fixture's, relative to testdata_dir
if isfield(param, 'dir_profiles')
  param.dir_profiles = [ref_info.input_dir, '/'];
end
if isfield(param, 'dir_data_adcp')
  param.dir_data_adcp = [ref_info.input_raw_dir, '/'];
end
end
