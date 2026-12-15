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

function[adcp_grid_raw, adcp_grid_realtime, timeseries_adcp, n_dive_raw, n_dive_realtime]=ad2cp_matlab_save_dive(adcp_grid_raw, adcp_grid_realtime, timeseries_adcp, adcp_inv_raw, adcp_inv_realtime, glider, n_dive_raw ,n_dive_realtime, dive, param)

% Save this dive

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% RAW data
if ~isempty(adcp_inv_raw)

  name_variables = fieldnames(adcp_inv_raw);

  n_dive_raw=n_dive_raw+1;

  % A couple of basic ones... 
  adcp_grid_raw.z = adcp_inv_raw.profile_z;
  adcp_grid_raw.direction(2*n_dive_raw-1:2*n_dive_raw) = [1 2]; % dn and up
  adcp_grid_raw.dive(2*n_dive_raw-1:2*n_dive_raw) = dive;
  % average time, and position of the profile. 
  [~,imax]=min(glider.ctd_depth);
  adcp_grid_raw.time(2*n_dive_raw-1) = mean(glider.ctd_time(1:imax),'omitnan')/60/60/24 + datenum(1970,1,1,0,0,0);  % in Matlab days
  adcp_grid_raw.time(2*n_dive_raw) = mean(glider.ctd_time(imax:end),'omitnan')/60/60/24 + datenum(1970,1,1,0,0,0);
  adcp_grid_raw.lat(2*n_dive_raw-1) = mean(glider.latitude(1:imax),'omitnan');
  adcp_grid_raw.lat(2*n_dive_raw) = mean(glider.latitude(imax:end),'omitnan');
  adcp_grid_raw.lon(2*n_dive_raw-1) = mean(glider.longitude(1:imax),'omitnan');
  adcp_grid_raw.lon(2*n_dive_raw) = mean(glider.longitude(imax:end),'omitnan');

  % save everything we put into the .profile_*
  for nv = 1:length(name_variables)
    tmp = adcp_inv_raw.(name_variables{nv});
    if contains(name_variables{nv},'profile_') & size(tmp,2)==2
      new_name = name_variables{nv}(9:end);
      adcp_grid_raw.(new_name)(:,2*n_dive_raw-1:2*n_dive_raw) = adcp_inv_raw.(name_variables{nv});
    end
  end

  adcp_grid_raw.mean_heading(1,2*n_dive_raw-1:2*n_dive_raw) = adcp_inv_raw.mean_heading;

  if isfield(adcp_inv_raw,'timeseries_adcp')
    timeseries_adcp.time = [timeseries_adcp.time adcp_inv_raw.timeseries_adcp.time];
    timeseries_adcp.Ux = [timeseries_adcp.Ux adcp_inv_raw.timeseries_adcp.Ux];
    timeseries_adcp.Uy = [timeseries_adcp.Uy adcp_inv_raw.timeseries_adcp.Uy];
    timeseries_adcp.Uz = [timeseries_adcp.Uz adcp_inv_raw.timeseries_adcp.Uz];

    timeseries_adcp.glider_time= [timeseries_adcp.glider_time adcp_inv_raw.glider_time];
    timeseries_adcp.latitude_solution= [timeseries_adcp.latitude_solution adcp_inv_raw.latitude_solution];
    timeseries_adcp.longitude_solution = [timeseries_adcp.longitude_solution adcp_inv_raw.longitude_solution];
  end
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% REALTIME data
if ~isempty(adcp_inv_realtime)
  name_variables = fieldnames(adcp_inv_realtime);

  n_dive_realtime=n_dive_realtime+1;

  % A couple of basic ones... 
  adcp_grid_realtime.z = adcp_inv_realtime.profile_z;
  adcp_grid_realtime.dive(2*n_dive_realtime-1:2*n_dive_realtime) = dive;
  adcp_grid_realtime.direction(2*n_dive_realtime-1:2*n_dive_realtime) = [1 2]; % dn and up
  % average time, and position of the profile. 
  [~,imax]=min(glider.ctd_depth);
  adcp_grid_realtime.time(2*n_dive_realtime-1) = mean(glider.ctd_time(1:imax),'omitnan')/60/60/24 + datenum(1970,1,1,0,0,0);  % in Matlab days
  adcp_grid_realtime.time(2*n_dive_realtime) = mean(glider.ctd_time(imax:end),'omitnan')/60/60/24 + datenum(1970,1,1,0,0,0);
  adcp_grid_realtime.lat(2*n_dive_realtime-1) = mean(glider.latitude(1:imax),'omitnan');
  adcp_grid_realtime.lat(2*n_dive_realtime) = mean(glider.latitude(imax:end),'omitnan');
  adcp_grid_realtime.lon(2*n_dive_realtime-1) = mean(glider.longitude(1:imax),'omitnan');
  adcp_grid_realtime.lon(2*n_dive_realtime) = mean(glider.longitude(imax:end),'omitnan');

  % save everything we put into the .profile_*
  for nv = 1:length(name_variables)
    tmp = adcp_inv_realtime.(name_variables{nv});
    if contains(name_variables{nv},'profile_') & size(tmp,2)==2
      new_name = name_variables{nv}(9:end);
      adcp_grid_realtime.(new_name)(:,2*n_dive_realtime-1:2*n_dive_realtime) = adcp_inv_realtime.(name_variables{nv});
    end
  end

  adcp_grid_realtime.mean_heading(1,2*n_dive_realtime-1:2*n_dive_realtime) = adcp_inv_realtime.mean_heading;

  if isfield(adcp_inv_realtime,'timeseries_adcp') & param.process_realtime_raw(2)==0
    timeseries_adcp.time = [timeseries_adcp.time adcp_inv_realtime.timeseries_adcp.time];
    timeseries_adcp.Ux = [timeseries_adcp.Ux adcp_inv_realtime.timeseries_adcp.Ux];
    timeseries_adcp.Uy = [timeseries_adcp.Uy adcp_inv_realtime.timeseries_adcp.Uy];
    timeseries_adcp.Uz = [timeseries_adcp.Uz adcp_inv_realtime.timeseries_adcp.Uz];

    timeseries_adcp.glider_time= [timeseries_adcp.glider_time adcp_inv_realtime.glider_time];
    timeseries_adcp.latitude_solution= [timeseries_adcp.latitude_solution adcp_inv_realtime.latitude_solution];
    timeseries_adcp.longitude_solution = [timeseries_adcp.longitude_solution adcp_inv_realtime.longitude_solution];

  end

end