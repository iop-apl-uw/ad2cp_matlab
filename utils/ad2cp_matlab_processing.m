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

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Get the glider and ADCP data
[glider,gps,adcp_realtime,adcp_raw]=ad2cp_matlab_adcp_data(dive,param);

% Check if we have CTD data. 
if ~isfield(glider,'ctd_time')
  return
end

% A few parameters... (for this dive)
param.Mag_Dec = glider.magnetic_variation;
param.time_limits = [min(gps.time) max(gps.time)];
param.lat0 = mean(glider.log_gps_lat);
param.dive = dive;



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% INVERSE for REAL-TIME data
if ~isempty(adcp_realtime)
  if param.process_realtime_raw(1)==1  % flag for realtime processing
    if size(adcp_realtime.U,2)>2       % more than a couple of pings
      [adcp_inv_realtime,param]=ad2cp_matlab_inverse(adcp_realtime,gps,glider,weights,param);

      % For raw data, also save the time series of ADCP measurements closest to the glider
      % in glider frame of reference
      iz =1:2;
      timeseries_adcp.time = adcp_realtime.time;
      timeseries_adcp.Ux = mean(adcp_realtime.Ux(iz,:),1,'omitnan');
      timeseries_adcp.Uy = mean(adcp_realtime.Uy(iz,:),1,'omitnan');
      timeseries_adcp.Uz = mean(adcp_realtime.Uz(iz,:),1,'omitnan');

      timeseries_adcp.speed_ttw_solution = interp1(adcp_inv_realtime.glider_time, sqrt(adcp_inv_realtime.glider_uttw.^2+adcp_inv_realtime.glider_vttw.^2+adcp_inv_realtime.glider_wttw.^2),adcp_realtime.time);
 
      adcp_inv_realtime.timeseries_adcp=timeseries_adcp;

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

%% Track over ground. 
for pass=1:2
  if pass==1 & ~isempty(adcp_realtime)
    adcp_inv = adcp_inv_realtime;
  elseif pass==2 & ~isempty(adcp_raw)
    adcp_inv= adcp_inv_raw;
  else
    continue
  end
  if isempty(adcp_inv)
    continue
  end
  % glider flight model
  dt = diff(glider.ctd_time');  dt = [dt(1) 0.5*(dt(1:end-1)+dt(2:end)) dt(end)]; % in seconds
  [~,i0]=min(abs(glider.ctd_time-glider.time0));
  x_ttw_model = cumsum(glider.model_uttw'.*dt,'omitnan');
  adcp_inv.x_ttw_model=bindata(glider.ctd_time, transpose(x_ttw_model-x_ttw_model(i0)), adcp_inv.glider_time); % adjust origin to beginning of the dive
  y_ttw_model = cumsum(glider.model_vttw'.*dt,'omitnan');
  adcp_inv.y_ttw_model=bindata(glider.ctd_time, transpose(y_ttw_model-y_ttw_model(i0)), adcp_inv.glider_time);; % adjust origin to beginning of the dive

  x_total_model = cumsum((glider.model_uttw'+glider.depth_avg_curr_east).*dt,'omitnan');
  adcp_inv.x_total_model=bindata(glider.ctd_time, transpose(x_total_model-x_total_model(i0)), adcp_inv.glider_time); % adjust origin to beginning of the dive
  y_total_model = cumsum((glider.model_vttw'+glider.depth_avg_curr_north).*dt,'omitnan');
  adcp_inv.y_total_model=bindata(glider.ctd_time, transpose(y_total_model-y_total_model(i0)), adcp_inv.glider_time); % adjust origin to beginning of the dive


  % Solution
  dt = diff(adcp_inv.glider_time);  dt = [dt(1) 0.5*(dt(1:end-1)+dt(2:end)) dt(end)]; % in seconds
  [~,i0]=min(abs(adcp_inv.glider_time-glider.time0));
  x_total_solution = cumsum((adcp_inv.glider_uttw+adcp_inv.glider_uocn).*dt,'omitnan');
  adcp_inv.x_total_solution=x_total_solution-x_total_solution(i0); % adjust origin to beginning of the dive
  x_ttw_solution = cumsum(adcp_inv.glider_uttw.*dt,'omitnan');
  adcp_inv.x_ttw_solution=x_ttw_solution-x_ttw_solution(i0); % adjust origin to beginning of the dive

  y_total_solution = cumsum((adcp_inv.glider_vttw+adcp_inv.glider_vocn).*dt,'omitnan');
  adcp_inv.y_total_solution=y_total_solution-y_total_solution(i0); % adjust origin to beginning of the dive
  y_ttw_solution = cumsum(adcp_inv.glider_vttw.*dt,'omitnan');
  adcp_inv.y_ttw_solution=y_ttw_solution-y_ttw_solution(i0); % adjust origin to beginning of the dive


  % calculate lat and lon for underwater tracks
  [~,ii]=min(abs(glider.gps.time-glider.time0));
  lat0 = imag(glider.gps.LL(ii,1));
  lon0 = real(glider.gps.LL(ii,1));
  % degrees per km of latitude
  dlat = 1/111320;  % [deg/m]
  % degrees per m of longitude
  dlon = 1/(111320*cos(lat0*pi/180));  % [deg/km]

  adcp_inv.latitude_model = lat0 + adcp_inv.y_total_model*dlat;
  adcp_inv.longitude_model = lon0 + adcp_inv.x_total_model*dlon;

  adcp_inv.latitude_solution= lat0 + adcp_inv.y_total_solution*dlat;
  adcp_inv.longitude_solution = lon0 + adcp_inv.x_total_solution*dlon;

  if pass==1
    adcp_inv_realtime = adcp_inv;
  elseif pass==2
    adcp_inv_raw = adcp_inv;
  end

end

% remove parameters specific to the dive.
param=rmfield(param,'Mag_Dec');
param=rmfield(param,'time_limits');
param=rmfield(param,'lat0');
param=rmfield(param,'dive');


