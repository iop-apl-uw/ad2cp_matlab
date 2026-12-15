% Copyright (c) 2025  University of Washington.

% Redistribution and use in source and binary forms, with or without
% modification, are permitted provided that the following conditions are met:

% 1. Redistributions of source code must retain the above copyright notice, this
%    list of conditions and the following disclaimer.

% 2. Redistributions in binary form must reproduce the above copyright notice,
%    this list of conditions and the following disclaimer in the documentation
%    and/or other materials provided with the distribution.

% 3. Neither the name of the University of Washington nor the names of its
%    contributors may be used to endorse or promote products derived from this
%    software without specific prior written permission.

% THIS SOFTWARE IS PROVIDED BY THE UNIVERSITY OF WASHINGTON AND CONTRIBUTORS “AS
% IS” AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
% IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
% DISCLAIMED. IN NO EVENT SHALL THE UNIVERSITY OF WASHINGTON OR CONTRIBUTORS BE
% LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
% CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE
% GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
% HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
% LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT
% OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

function[adcp_inv_realtime, adcp_inv_raw, glider, param]=ad2cp_matlab_processing(dive,param,weights)
% Seaglider ADCP processing
%
% Luc Rainville, 2025
%
% Based on L-ADCP code (Visbeck et al. 2002 and coauthors), Spray glider
% processing (Todd et al. 2012 and 2018), some work by Andrey Shcherbina
% during CABAGE, etc.
%
%
% The unknown state vector consists of U_ttw (one for each ping) and
% U_ocean (on a regular vertical grid gz)
%
% ADCP measurement = U_ocean - (U_ttw+U_drift);
% Total vehicle motion = (U_ttw+U_drift)
%   where through-the-water motion =  U_ttw;
%   where U_drift is U_ocean interpolated onto the vehicle location
%
% Constraints are smooth U_ttw and U_ocean, barotropic dac and surface
% drift, and vehicle speed close to the flight model solution, and the up
% and down ocean profile should be similar... (weighted by time interval)

% REAL-TIME data, selected dives or all the dives

% Change to match the python code - matches ADCP.py

adcp_inv_raw = [];
adcp_inv_realtime = [];

% Read the glider data, including ADCP data
[glider,gps,adcp_realtime]=ad2cp_matlab_files(dive, param);

% Check if we have CTD data. 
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
param.Mag_Dec = glider.magnetic_variation;
param.time_limits = [min(gps.time) max(gps.time)];
param.lat0 = mean(glider.log_gps_lat);
param.dive = dive;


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

% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% INVERSE for REAL-TIME data
if ~isempty(adcp_realtime)
  if param.process_realtime_raw(1)==1  % flag for realtime processing
    if size(adcp_realtime.U,2)>2       % more than a couple of pings
      [adcp_inv_realtime,param]=ad2cp_matlab_inverse(adcp_realtime,gps,glider,weights,param);
    end
  end
end
%% INVERSE for RAW data
if ~isempty(adcp_raw)
  if param.process_realtime_raw(2)==1 % flag for raw processing
    [adcp_inv_raw,param]=ad2cp_matlab_inverse(adcp_raw,gps,glider,weights,param);

    % For raw data, also save the time series of ADCP measurements closest to the glider
    % in glider frame of reference
    iz =1:2;
    timeseries_adcp.time = adcp_raw.time;
    timeseries_adcp.Ux = mean(adcp_raw.Ux(iz,:),1,'omitnan');
    timeseries_adcp.Uy = mean(adcp_raw.Uy(iz,:),1,'omitnan');
    timeseries_adcp.Uz = mean(adcp_raw.Uz(iz,:),1,'omitnan');

    timeseries_adcp.speed_ttw_solution = interp1(adcp_inv_raw.glider_time, sqrt(adcp_inv_raw.glider_uttw.^2+adcp_inv_raw.glider_vttw.^2+adcp_inv_raw.glider_wttw.^2),adcp_raw.time);

    adcp_inv_raw.timeseries_adcp=timeseries_adcp;

  end
end


