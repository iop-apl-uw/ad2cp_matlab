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

function[glider,gps,adcp_realtime,adcp_raw]=ad2cp_matlab_adcp_data(dive,param,weights)
% Seaglider ADCP processing
%
% Luc Rainville, 2025
%
% Put the data into the glider coordinate frame (and grid it). 

% Read the glider data, including ADCP data
[glider,gps,adcp_realtime]=ad2cp_matlab_files(dive, param);

adcp_raw=[];

% Check if we have CTD data. If not, go to next dive. 
if ~isfield(glider,'ctd_time')
  return
end

glider.gps = gps;
% Clean the data
if ~isempty(adcp_realtime)
  adcp_realtime = ad2cp_matlab_clean_adcp(adcp_realtime,glider,param);
end

% if no good profiles, empty the whole structure
if ~isempty(adcp_realtime)
  if size(adcp_realtime.U,2)==0
    adcp_realtime = [];
    fprintf(' no data in realtime file \r')
    fprintf(['   dive ',num2str(dive,'%0.4i')])
  end
end

% A few parameters... (for this dive)
% param.Mag_Dec = glider.magnetic_variation;
param.time_limits = [min(gps.time) max(gps.time)]; % needed in reading the raw data. 
% param.lat0 = mean(glider.log_gps_lat);
% param.dive = dive;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% RAW DATA
if param.process_realtime_raw(2) % if we are even looking

if exist(param.dir_data_adcp,'dir')
  ADCP_file = [param.dir_data_adcp,'sc%04d*/ad2cp.dao'];

  % list the ADCP files
  fn_a = expand_wildcard( sprintf(ADCP_file,mod(dive,1e4)));

  % load the files, using the glider heading, pitch, and roll...
  adcp_raw = ad2cp_matlab_load_raw(fn_a, param, glider);

 % Check the content
  if isempty(adcp_raw.U)
    fprintf(' no raw data file \r')
    fprintf(['   dive ',num2str(dive,'%0.4i')])
    adcp_raw=[];
  else
    % Clean the ADCP data (and use glider for depth, instead of ADCP pressure).
    adcp_raw=ad2cp_matlab_clean_adcp(adcp_raw,glider,param);
  end
else 
  fprintf(' no raw data file \r')
  fprintf(['   dive ',num2str(dive,'%0.4i')])
  adcp_raw=[];
end
else
  adcp_raw=[];
end

% if no good profiles, empty the whole structure
if ~isempty(adcp_raw)
if size(adcp_raw.U,2)==0
  adcp_raw = [];
  fprintf(' no data in raw file \r')
  fprintf(['   dive ',num2str(dive,'%0.4i')])
end
end

