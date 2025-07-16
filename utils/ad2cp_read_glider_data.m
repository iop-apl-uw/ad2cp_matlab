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

function[glider,gps]=ad2cp_read_glider_data(dive, param)
% ad2cp_read_glider_data(dive, param)
%  
%    param.sg: glider serial number (double). 
%    param.dir_profiles: where all the netcdf profile (p*.nc) are
%    param.VEHICLE_MODEL: 'gsm' or 'FlightModel'
%
% Returns all the variables that are in the p*.nc file, AND
%    - glider.UV0:  horizontal velocity of glider, with DAC in it, in ENU coordinate
%    - glider.W0:   vertical velocity of glider, from dp/dp
%    - glider.UV1:  horizontal velocity of glider, without DAC in it, in ENU coordinate
%    - glider.xy:   total horizontal displacement of the glider, with DAC. 

%  ... and the gps fixed before and after the dive


fn_g = sprintf('p%d%04d.nc',param.sg,dive);

[glider, ~, ~] = read_netcdf([param.dir_profiles, fn_g]);

if ~isfield(glider,'latitude')
  gps = [];
  return
end
  
glider.Mtime = glider.ctd_time/86400+datenum(1970,1,1);

%%%%%%%%%

gps.LL = glider.log_gps_lon+1i*glider.log_gps_lat;
gps.Mtime = glider.log_gps_time/86400+datenum(1970,1,1);
% get one (two?) more GPS fix from the next dive (if available)
fn_g1 = sprintf('p%d%04d.nc',param.sg,dive+1);
if exist([param.dir_profiles, fn_g1],'file')
  G1 = read_netcdf([param.dir_profiles, fn_g1],{'log_gps_lon','log_gps_lat','log_gps_time'});
  if ~isempty(G1)
    ige = 2; % extra GPS fixe(s)
    gps.LL = [gps.LL;G1.log_gps_lon(ige)+1i*G1.log_gps_lat(ige)];
    gps.Mtime = [gps.Mtime;G1.log_gps_time(ige)/86400+datenum(1970,1,1)];
  end
end

LLgsm = glider.longitude_gsm+1i*glider.latitude_gsm;
LL = glider.longitude+1i*glider.latitude; % best estimate? includes dac.

glider.Mtime = glider.ctd_time/86400+datenum(1970,1,1);

% last GPS before the dive...
ig1 = find(gps.Mtime<glider.Mtime(1),1,'last');
% first GPS after the dive...
ig2 = find(gps.Mtime>glider.Mtime(end),1,'first');
% for_each_field gps '*=*([ig1 ig2]);'
LL0 = gps.LL(ig1); % origin... 
glider.Mtime0 = gps.Mtime(ig1);
glider.Mtime1 = gps.Mtime(ig2);
gps.XY = latlon2xy(gps.LL,LL0)*1e3; % m

if strcmp(param.VEHICLE_MODEL,'gsm')
  xy = latlon2xy(LLgsm,LL0);
  glider.Wmod = glider.vert_speed_gsm/100;
  % from the flight model:
  h = course_interp(glider.time/86400+datenum(1970,1,1),glider.eng_head,glider.Mtime)+glider.magnetic_variation;
  glider.UV1 = sqrt(glider.speed_gsm.^2-glider.vert_speed_gsm.^2)/100.*cos((90-h)*pi/180) + 1i*sqrt(glider.speed_gsm.^2-glider.vert_speed_gsm.^2)/100.*sin((90-h)*pi/180);
elseif strcmp(param.VEHICLE_MODEL, 'FlightModel')
  xy = latlon2xy(LL,LL0);
  glider.Wmod = glider.vert_speed/100;
  % from the flight model:
  h = course_interp(glider.time/86400+datenum(1970,1,1),glider.eng_head,glider.Mtime)+glider.magnetic_variation;
  glider.UV1 = sqrt(glider.speed.^2-glider.vert_speed.^2)/100.*cos((90-h)*pi/180) + 1i*sqrt(glider.speed.^2-glider.vert_speed.^2)/100.*sin((90-h)*pi/180);
end
glider.xy = black_filt(xy,5);
clear xy
UV0 = (diff(glider.xy)*1e3)./diff(glider.Mtime)/86400; % estimated horizontal glider speed from flight model (including dac). 
glider.UV0 = [UV0(1) ; 0.5*(UV0(1:end-1)+UV0(2:end)) ; UV0(end)];
clear UV0

% Vertical speed. 
W0 = -(diff(glider.ctd_depth))./diff(glider.Mtime)/86400; % estimated vertical glider speed
W0 = [W0(1) ; 0.5*(W0(1:end-1)+W0(2:end)) ; W0(end)];
% smooth W0
glider.W0 = conv2P(W0,ones(3,1)/3);
clear W0

% % time gap - 
glider.UV0(abs(glider.UV0)>1)=NaN;
ii = find(diff(glider.Mtime)*86400>60);
glider.UV0([ii ii+1])=NaN; % larger than a minute


% Speed does not have DAC in it. 
% speed is the forward velocity: speed^2 = U^2+W^2 

% plot(glider.Mtime, interp1(mpoint(glider.Mtime), imag(UV0), glider.Mtime)-G.depth_avg_curr_north, glider.Mtime, imag(UV1)) % agree exactly, with smoothing.
% plot(glider.Mtime, interp1(mpoint(glider.Mtime), real(UV0), glider.Mtime)-G.depth_avg_curr_east, glider.Mtime, real(UV1)) % agree exactly, with smoothing.

% UV0 here still has the DAC in it, in ENU coordinate
% UV1 here is velocity of the glider relative to the water, in ENU coordinate


