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

function[glider,gps,adcp_realtime]=ad2cp_matlab_files(dive, param)
% [glider,gps,adcp_realtime]=ad2cp_matlab_files(dive, param)
%
%    param.sg: glider serial number (double).
%    param.dir_profiles: where all the netcdf profile (p*.nc) are
%    param.VEHICLE_MODEL: 'gsm' or 'FlightModel'
%
% Returns some of the variables that are in the p*.nc
%    - glider.W0:   vertical velocity of glider, from dp/dp
%    - glider.model_uttw:  horizontal velocity of glider, without DAC in it, in ENU coordinate
%    - glider.model_vttw:
%    - glider.model_wttw: glider vertial velocity from model.
%
%  ... all the adcp_realtime variables (ad2cp fields in the p*.nc files)
%  ... and the gps fixed before and after the dive
% 
% Also computes the ADCP data in glider and earth coordinates 

if ~isfield(param,'VEHICLE_MODEL')
  param.VEHICLE_MODEL= 'FlightModel';
end

if ~isfield(param,'use_glider_compass') % this is used only if the real-time data was averaged in glider coordinates
  param.use_glider_compass = 1;
end

fn_g = sprintf('p%d%04d.nc',param.sg,dive);

vars_glider = {'dive',...
  'ctd_depth',...
  'ctd_time',...
  'speed',...
  'vert_speed',...
  'speed_gsm',...
  'latitude',...
  'longitude',...
  'vert_speed_gsm',...
  'sound_velocity',...
  'log_gps_time',...
  'log_gps_lat',...
  'log_gps_lon',...
  'time',...
  'eng_head',...
  'eng_pitchAng',...
  'eng_rollAng',...
  'magnetic_variation',...
  'depth_avg_curr_east',...
  'depth_avg_curr_north'};

% Read the per-dive netcdf

ncid = netcdf.open([param.dir_profiles, fn_g],'NC_NOWRITE');
% Explore the Contents
[~,nvars] = netcdf.inq(ncid);

% Get the Data
clear glider
adcp_realtime = [];

attributes_glider = struct();

for ii = 1:nvars % Get data
  [name, ~, ~, natts] = netcdf.inqVar(ncid,ii-1);
  name_label = name;
  name_label(name_label== ' ')='_';

  %%%%%%%
  % compare to our glider variable list
  if sum(strcmp(name_label,vars_glider))==1

    % Get Variable Attributes
    for jj = 1:natts
      fieldname = netcdf.inqAttName(ncid, ii-1, jj-1);
      fieldname_label = fieldname;
      fieldname_label(fieldname_label== ' ')='_';
      if strcmp(fieldname_label(1),'_')
        fieldname_label=fieldname_label(2:end);
      end
      attributes_glider.(name_label).(fieldname_label) = netcdf.getAtt(ncid, ii-1, fieldname );
    end
    % Get Variable data
    data_tmp = netcdf.getVar(ncid,ii-1);
    if ~ischar(data_tmp)
      data_tmp(data_tmp>1d30)=NaN;
    end
    if flag==2
      eval(['glider.',name_label,' = double(squeeze(data_tmp));'])
    else
      eval(['glider.',name_label,' = squeeze(data_tmp);'])
    end
    clear data_tmp

    %%%%%%%
    % Real-time ADCP data
    % Before June 2026, Jason did the rotation in Earth coordinate.

  elseif contains(name, 'ad2cp_')

    % Get Variable data
    data_tmp = netcdf.getVar(ncid,ii-1);
    % modify a few names and/or variables
    if strcmp(name(7:end),'velX')
      adcp_realtime.U=data_tmp;
    elseif strcmp(name(7:end),'velY')
      adcp_realtime.V=data_tmp;
    elseif strcmp(name(7:end),'velZ')
      adcp_realtime.W=data_tmp;
    elseif strcmp(name(7:end),'soundspeed')
      adcp_realtime.svel=data_tmp/10;
    elseif strcmp(name(7:end),'time')
      adcp_realtime.time=transpose(data_tmp);
    else
      adcp_realtime.(lower(name(7:end)))=transpose(data_tmp);
    end
  end
end
netcdf.close(ncid);
clear ncid

% Make FillValue NaN
names = fieldnames(glider);
for n=1:length(names)
  if isfield(attributes_glider,names{n})
    tmp = eval(['attributes_glider.',names{n}]);
    if isfield(tmp,'FillValue')
      glider.(names{n})(glider.(names{n})==tmp.FillValue)=NaN;
    end
  end
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%%%%%%%%
% GPS

if ~isfield(glider,'log_gps_time')
  gps.time = glider.log_gps_time;
  gps.LL = glider.log_gps_lon+1i*glider.log_gps_lat;

  % last GPS before the dive...
  ig1 = find(gps.time<glider.time(1),1,'last');
  % first GPS after the dive...
  ig2 = find(gps.time>glider.time(end),1,'first');
  glider.time0 = gps.time(ig1);
  glider.time1 = gps.time(ig2);

  % Distance from the last gps before the dive.
  LL0 = gps.LL(ig1); % origin...
  gps.XY = latlon2xy(gps.LL,LL0)*1e3; % m
else
  gps=[];
end

%%%%%%%%%
% Check if we have CTD data.
if ~isfield(glider,'ctd_time')
  adcp_realtime=[];
  return
end

% rename a few things...
glider.eng_time = glider.time;
glider.time = glider.ctd_time;
glider.dive = dive;

%%%%%%%%%
% GPS

gps.time = glider.log_gps_time;
gps.LL = glider.log_gps_lon+1i*glider.log_gps_lat;

% One more GPS fix from the next dive (if its file is there): its GPS2, the last fix before it dives, so the
% surface drift after this dive is in the constraints. As ad2cp_read_glider_data.m did up to 2024b (dropping it
% after that was a bug), in seconds (gps.time) instead of datenum.
fn_g1 = sprintf('p%d%04d.nc',param.sg,dive+1);
if exist([param.dir_profiles, fn_g1],'file')
  G1 = read_netcdf([param.dir_profiles, fn_g1],{'log_gps_lon','log_gps_lat','log_gps_time'});
  if ~isempty(G1)
    ige = 2; % extra GPS fixe(s)
    gps.LL = [gps.LL;G1.log_gps_lon(ige)+1i*G1.log_gps_lat(ige)];
    gps.time = [gps.time;G1.log_gps_time(ige)];
  end
end

% last GPS before the dive...
ig1 = find(gps.time<glider.time(1),1,'last');
% first GPS after the dive...
ig2 = find(gps.time>glider.time(end),1,'first');
glider.time0 = gps.time(ig1);
glider.time1 = gps.time(ig2);

% Distance from the last gps before the dive.
LL0 = gps.LL(ig1); % origin...
gps.XY = latlon2xy(gps.LL,LL0)*1e3; % m

%%%%%%%%%
% Flight model
if strcmp(param.VEHICLE_MODEL,'gsm') || (~isfield(glider,'speed') && isfield(glider,'speed_gsm'))
  % glider.Wmod = glider.vert_speed_gsm/100;
  glider.model_wttw = glider.vert_speed_gsm/100;
  % from the flight model:
  h = course_interp(glider.eng_time,glider.eng_head,glider.time)+glider.magnetic_variation;
  %glider.UV1 = sqrt(glider.speed_gsm.^2-glider.vert_speed_gsm.^2)/100.*cos((90-h)*pi/180) + 1i*sqrt(glider.speed_gsm.^2-glider.vert_speed_gsm.^2)/100.*sin((90-h)*pi/180);
  UV1 = sqrt(glider.speed_gsm.^2-glider.vert_speed_gsm.^2)/100.*cos((90-h)*pi/180) + 1i*sqrt(glider.speed_gsm.^2-glider.vert_speed_gsm.^2)/100.*sin((90-h)*pi/180);
  glider.model_uttw = real(UV1);
  glider.model_vttw = imag(UV1);

  glider.depth_avg_curr_east=NaN;
  glider.depth_avg_curr_north=NaN;

  if ~isfield(glider,'latitude')
    glider.longitude = interp1(gps.time, real(gps.LL),glider.time);
    glider.latitude = interp1(gps.time, imag(gps.LL),glider.time);
  end

elseif strcmp(param.VEHICLE_MODEL, 'FlightModel')
  glider.model_wttw = glider.vert_speed/100;
  % from the flight model:
  h = course_interp(glider.eng_time,glider.eng_head,glider.time)+glider.magnetic_variation;
  % glider.UV1 = sqrt(glider.speed.^2-glider.vert_speed.^2)/100.*cos((90-h)*pi/180) + 1i*sqrt(glider.speed.^2-glider.vert_speed.^2)/100.*sin((90-h)*pi/180);
  UV1 = sqrt(glider.speed.^2-glider.vert_speed.^2)/100.*cos((90-h)*pi/180) + 1i*sqrt(glider.speed.^2-glider.vert_speed.^2)/100.*sin((90-h)*pi/180);
  glider.model_uttw = real(UV1);
  glider.model_vttw = imag(UV1);
end

% Vertical speed.
W0 = -(diff(glider.ctd_depth))./diff(glider.time); % estimated vertical glider speed
W0 = [W0(1) ; 0.5*(W0(1:end-1)+W0(2:end)) ; W0(end)];
% smooth W0
glider.W0 = conv2(W0,ones(3,1)/3,'same');
clear W0

% glider.model_uttw, glider.model_vttw here is horizontal velocity of the
% glider relative to the water, in ENU coordinate, from the flight model. 

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Clean up the realtime ADCP data

if ~isempty(adcp_realtime)

  if ~isfield(adcp_realtime,'U')
    adcp_realtime = [];
    return
  end

  % adcp_realtime.coordinateSystem = 1; % XYZ
  if ~isfield(adcp_realtime,'coordinatesystem')
    adcp_realtime.coordinatesystem = 0; % Earth coordinates
  end


  %%%%%%%%%%%%%%%%%%%%%%

  if adcp_realtime.coordinatesystem == 1 % real-time data in GLIDER COORDINATES
    
    if param.use_glider_compass == 1
      % USE THE GLIDER heading, pitch, and roll instead of ADCP ones!
      adcp_realtime.heading = course_interp(glider.eng_time,glider.eng_head+glider.magnetic_variation,adcp_realtime.time);
      adcp_realtime.pitch = interp1(glider.eng_time,glider.eng_pitchAng, adcp_realtime.time);
      adcp_realtime.roll = interp1(glider.eng_time,glider.eng_rollAng, adcp_realtime.time);
    end

    % Real-time data is in glider coordinate (rename)
    adcp_realtime.Ux=adcp_realtime.U;  adcp_realtime=rmfield(adcp_realtime,'U');
    adcp_realtime.Uy=adcp_realtime.V;  adcp_realtime=rmfield(adcp_realtime,'V');
    adcp_realtime.Uz=adcp_realtime.W;  adcp_realtime=rmfield(adcp_realtime,'W');

    % Transform in Earth coordinate
    clear B
    B.VelXYZ(:,:,1)=adcp_realtime.Ux;
    B.VelXYZ(:,:,2)=adcp_realtime.Uy;
    B.VelXYZ(:,:,3)=adcp_realtime.Uz;
    B.Pitch = adcp_realtime.pitch;
    B.Roll = adcp_realtime.roll;
    B.Heading = adcp_realtime.heading;

    for nn = 1:length(B.Pitch)
      % heading, pitch and roll are the angles output in the data in degrees
      hh = pi*(B.Heading(nn)-90)/180';
      pp = pi*B.Pitch(nn)/180';
      rr = pi*B.Roll(nn)/180';

      xyz = [B.VelXYZ(:,nn,1)';...
        B.VelXYZ(:,nn,2)';...
        B.VelXYZ(:,nn,3)'];

      % Make heading matrix
      H = [cos(hh) sin(hh) 0; -sin(hh) cos(hh) 0; 0 0 1];

      % Make tilt matrix
      P = [cos(pp) -sin(pp)*sin(rr) -cos(rr)*sin(pp);...
        0             cos(rr)          -sin(rr);  ...
        sin(pp) sin(rr)*cos(pp)  cos(pp)*cos(rr)];

      % Make resulting transformation matrix
      xyz2enu = H*P;

      ENU = xyz2enu * xyz;
      B.VelENU(:,nn,1) = ENU(1,:)';
      B.VelENU(:,nn,2) = ENU(2,:)';
      B.VelENU(:,nn,3) = ENU(3,:)';
    end

    adcp_realtime.U = B.VelENU(:,:,1);
    adcp_realtime.V = B.VelENU(:,:,2);
    adcp_realtime.W = B.VelENU(:,:,3);

    %%%%%

  elseif adcp_realtime.coordinatesystem == 0 % real-time data in EARTH COORDINATES: coordinateSystem=0;

      % if the real-time data was sent in Earth coordinates,
      % we calculate the glider coordinates using the
      % ADCP pitch and roll, which was used on the glider.

      % Inverse transformation to get the velocities in instrument frame.
      clear B
      B.VelENU(:,:,1)=adcp_realtime.U;
      B.VelENU(:,:,2)=adcp_realtime.V;
      B.VelENU(:,:,3)=adcp_realtime.W;
      B.Pitch = adcp_realtime.pitch;
      B.Roll = adcp_realtime.roll;
      B.Heading = adcp_realtime.heading; % this was done without the magnetic deviation - don't correct it yet! 

      B.VelXYZ = B.VelENU*NaN;
      for nn = 1:length(B.Pitch)
        % heading, pitch and roll are the angles output in the data in degrees
        hh = pi*(B.Heading(nn)-90)/180';
        pp = pi*B.Pitch(nn)/180';
        rr = pi*B.Roll(nn)/180';

        ENU = [B.VelENU(:,nn,1)';...
          B.VelENU(:,nn,2)';...
          B.VelENU(:,nn,3)'];

        % Make heading matrix
        H = [cos(hh) sin(hh) 0; -sin(hh) cos(hh) 0; 0 0 1];

        % Make tilt matrix
        P = [cos(pp) -sin(pp)*sin(rr) -cos(rr)*sin(pp);...
          0             cos(rr)          -sin(rr);  ...
          sin(pp) sin(rr)*cos(pp)  cos(pp)*cos(rr)];

        % Make resulting transformation matrix
        xyz2enu = H*P;
        xyz = xyz2enu\ENU; %inv(xyz2enu)*ENU;
        B.VelXYZ(:,nn,1) = xyz(1,:)';
        B.VelXYZ(:,nn,2) = xyz(2,:)';
        B.VelXYZ(:,nn,3) = xyz(3,:)';
      end
      adcp_realtime.Ux = B.VelXYZ(:,:,1);
      adcp_realtime.Uy = B.VelXYZ(:,:,2);
      adcp_realtime.Uz = B.VelXYZ(:,:,3);


      %%%%%%%%%%%%%%%%%%%%%%%%%%
      % Real-time onboard processing does not include the magnetic declination
      UU = (adcp_realtime.U+1i*adcp_realtime.V)*exp(-1i*pi*glider.magnetic_variation/180);
      adcp_realtime.U=real(UU);
      adcp_realtime.V=imag(UU); clear UU

      % include the magnetic declination
      adcp_realtime.heading=adcp_realtime.heading+glider.magnetic_variation; % NOW, correct it. 
  end


  %%%%%%%%%%%%%%%%%%%%%%

  if isfield(adcp_realtime,'U')
    % Tilt factor : the Z component of (0,0,1) vector transformed
    % AD2CP Tilt factor : Nortek ad2cp is optimized for pitch of 17.4 degrees
    if param.UP_LOOKING
      adcp_realtime.TiltFactor =  cos(pi*adcp_realtime.pitch/180).*cos(pi*adcp_realtime.roll/180);
      adcp_realtime.TiltFactor_ad2cp =  cos(pi*(adcp_realtime.pitch-sign(adcp_realtime.pitch)*17.4)/180).*cos(pi*adcp_realtime.roll/180);
    else
      adcp_realtime.TiltFactor = -cos(pi*adcp_realtime.pitch/180).*cos(pi*adcp_realtime.roll/180);
      adcp_realtime.TiltFactor_ad2cp =  cos(pi*(adcp_realtime.pitch-sign(adcp_realtime.pitch)*17.4)/180).*cos(pi*adcp_realtime.roll/180);
    end
    % in 2019, missing fields
    if ~isfield(adcp_realtime,'cellsize')
      adcp_realtime.range=double(adcp_raw.Range);
    else
      adcp_realtime.range = (1:size(adcp_realtime.U,1))'*adcp_realtime.cellsize/1000+adcp_realtime.blanking/100;
    end  

  else % if there is no velocity, erase the content...

    adcp_realtime = [];
  end



end

