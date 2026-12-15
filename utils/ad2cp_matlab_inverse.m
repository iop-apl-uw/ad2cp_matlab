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

function[ad2cp_inv,param,variables_for_plots]=ad2cp_matlab_inverse(adcp,gps,glider,weights,param)
%
% 3/17/2023: Added a inverse for vertical ocean velocity. 
% 5/12/2023: Can handle single downcast or upcast profile.  
% 9/3/2024: Match python code
% 3/19/2025: ocean grid limits updated for down-looking


names = fieldnames(weights);
for nv=1:length(names)
  eval([names{nv},'=weights.(names{nv});'])
end

% The results will be on the regular depth grid precribed in config... We
% want the same grid for all dives. 

% initialize
profile.z = transpose((0:param.dz:param.max_z));
profile.UVocn=zeros(length(profile.z),2)*NaN;
profile.UVttw_solution=zeros(length(profile.z),2)*NaN;
profile.UVttw_model=zeros(length(profile.z),2)*NaN;
profile.time=zeros(length(profile.z),2)*NaN;
profile.UVerr=zeros(length(profile.z),2)*NaN;
profile.Wocn=zeros(length(profile.z),2)*NaN;
profile.Wttw_solution=zeros(length(profile.z),2)*NaN;
profile.Wttw_model=zeros(length(profile.z),2)*NaN;

% Raw data. 
profile.A=zeros(length(profile.z),2)*NaN; % acoustic intensity
profile.SH_x=zeros(length(profile.z),2)*NaN; % averaged shear
profile.SH_y=zeros(length(profile.z),2)*NaN; % averaged shear
profile.UH_x=zeros(length(profile.z),2)*NaN; % averaged horizontal velocity (first 2 bins) in glider direction
profile.UH_y=zeros(length(profile.z),2)*NaN; % averaged Uy (first 2 bins) during this estimate
profile.SH_z=zeros(length(profile.z),2)*NaN; % vertical velocity shear 
profile.W=zeros(length(profile.z),2)*NaN; % vertical velocity shear 

profile.pitch=zeros(length(profile.z),2)*NaN; % pitch of glider during this estimate
profile.mean_heading=zeros(1,2)*NaN;  % averaged heading during this dive or climb. 

% profile.SH_xx=zeros(length(profile.z),2)*NaN; % averaged shear


%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Make a new regular time grid, from the first to the last gps fixes, which
% has the same time interval as most ADCP emsembles. 

% typical ADCP interval
tmp = diff(adcp.time);
dt = max([15 median(tmp(tmp>2))]); % largest of 15 seconds or ADCP intervals

clear D
D.time = param.time_limits(1):dt:param.time_limits(end);
D.Z0 = interp1(glider.time, glider.ctd_depth, D.time);

% align (assign each ADCP ensemble to the nearest regular time grid). 
% For each element of D.time, find the closest to adcp.time
in = zeros(size(adcp.time))*NaN;
for n=1:length(in)
  [~,in(n)]=min(abs(D.time-adcp.time(n)));
end

toff = adcp.time-D.time(in);

D.time = D.time+median(toff); % if the regular time is constantly off by a few seconds, shift the regular time. 

D.time(in) = adcp.time; % now some of the times match, and others are close
D.UV = nan(size(adcp.Z,1),length(D.time)); D.UV(:,in) = (adcp.U+1i*adcp.V);  % observed horizontal velocity (relative)
D.W = nan(size(adcp.Z,1),length(D.time)); D.W(:,in) =  adcp.W;               % observed vertical velocity (relative)
D.Z = nan(size(adcp.Z,1),length(D.time));D.Z(:,in) = adcp.Z;                 % depth of each observation
D.heading = nan(1,length(D.time)); D.heading(:,in) =  adcp.heading;          % heading for each ping
D.pitch = nan(1,length(D.time)); D.pitch(:,in) =  adcp.pitch;                % pitch for each ping

D.A = nan(size(adcp.Z,1),length(D.time));
if isfield(adcp,'A')
  D.A(:,in) = adcp.A;    % acoustic intensity
end

% Earth-coordinate velocity oriented towards the glider
theta = (90 - adcp.heading)*pi/180;
UU = (adcp.U + 1i*adcp.V).*(ones(size(adcp.U,1),1)*exp(-1i*theta));

% % horizontal velocity and shear in glider coordinates
D.UH_x = nan(size(adcp.Z,1),length(D.time));
D.UH_y = nan(size(adcp.Z,1),length(D.time));
D.UH_x(:,in) = real(UU);
D.UH_y(:,in) = imag(UU);

% D.SH_x = nan(size(adcp.Z,1),length(D.time));
% D.SH_y = nan(size(adcp.Z,1),length(D.time));
% D.SH_z = nan(size(adcp.Z,1),length(D.time));
% Sx = diff(real(UU),1,1)./diff(adcp.Z,1,1);
% Sy = diff(imag(UU),1,1)./diff(adcp.Z,1,1);
% Sz = diff(adcp.W,1,1)./diff(adcp.Z,1,1);
% D.SH_x(:,in) = [Sx(1,:); 0.5*(Sx(1:end-1,:)+Sx(2:end,:)); Sx(end,:)];
% D.SH_y(:,in) = [Sy(1,:); 0.5*(Sy(1:end-1,:)+Sy(2:end,:)); Sy(end,:)];
% D.SH_z(:,in) = [Sz(1,:); 0.5*(Sz(1:end-1,:)+Sz(2:end,:)); Sz(end,:)];
% clear Sx Sy Sz

% Estimate the mean shear of that ensemble from a linear fit... 
D.SH_x = nan(1,length(D.time));
D.SH_y = nan(1,length(D.time));
D.SH_z = nan(1,length(D.time));
for k=1:size(UU,2)
  index = 2:8;
  ii = find(isfinite(real(UU(index,k))));
  if length(ii)>3
    P=polyfit(adcp.Z(index(ii),k), real(UU(index(ii),k)),1);
    D.SH_x(1,in(k))=P(1);
    P=polyfit(adcp.Z(index(ii),k), imag(UU(index(ii),k)),1);
    D.SH_y(1,in(k))=P(1);
    P=polyfit(adcp.Z(index(ii),k), adcp.W(index(ii),k),1);
    D.SH_z(1,in(k))=P(1);
  end
end


D.Z0(in) = adcp.Z0;   
ii = find(isfinite(D.Z0));
if length(ii)>2
  D.Z0 = interp1(D.time(ii),D.Z0(ii),D.time);    % depth of the ADCP (glider).
else
 D.Z0 = D.time*NaN;
end
% peg the surface intervals
D.Z0(D.Z0<1 | isnan(D.Z0)) = 0;

% separate down/up casts
[~,ibot] = max(D.Z0);
D.upcast = (1:length(D.time))>ibot;

% model velocity
% glider model_uttw does not include DAC
D.UVttw_model = interp1(glider.time, glider.model_uttw+1i*glider.model_vttw, D.time); % make sure the model is available at all times
D.UVttw_model(isnan(D.UVttw_model)) = 0;

D.Wttw_model = interp1(glider.time, glider.model_wttw, D.time); % make sure the model is available at all times

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% prepare the inverse
% the unknown state vector consists of U_ttw (one for each ping) and
% U_ocean (on a regular vertical grid gz), down- and up-casts back-to-front
% Vehicle velocity is TTW, Ocean velocity is Earth-referenced,
% So,
% ADCP measurement = U_ocean - (U_ttw+U_drift);
% Total vehicle motion = (U_ttw+U_drift)
% through-the-water motion =  U_ttw;
% where U_drift is U_ocean interpolated onto the vehicle location

dz = param.dz;
% ocean vertical grid (gz) reaches the maximum measured depth (not just the maximum glider depth)
gz = transpose(0:dz:max([max(glider.ctd_depth) max(adcp.Z(:))])+dz);
% Note: gz might be smaller, or larger, than profile.z because it is
% optimized for this dive only, while profile.z is the same for the whole
% mission. 

Nz = numel(gz);


[Nbin,Nt] = size(D.UV);

dc = D.UV;  % measured speed relative to the glider. 

% select valid data
ia = ~isnan(dc);
d_adcp = W_MEAS*dc(ia); % RHS, long vector of weighted measured velocities


dw_adcp = W_MEAS*D.W(ia); % RHS, long vector of weighted measured vertical velocities


z = D.Z(ia); % ...and depth
D.T=ones(size(dc,1),1)*D.time; % Time of each observations
TT=D.T(ia);
Z0 = ones(size(D.Z,1),1)*D.Z0; % depth of the glider at each observation
Z0 = Z0(ia);

upcast = repmat(D.upcast,size(D.Z,1),1);
upcast = upcast(ia);
Na = numel(d_adcp);

%%%%%%%%%% 
% Av is matrix selecting the vehicle ttw velocity at the time of each ADCP measurement
jprof = cumsum(ones(Nbin,Nt),2);  %corresponding profile number (i.e. U_ttw index)
jprof = jprof (ia);
Av = sparse(1:Na, jprof, ones(1,Na),Na,Nt); 

%%%%%%%%%% 
% AiM is a matrix assigning the vertical (ocean profile) grid to the measurement position

% Since the bins don't exactly match the ocean grid, we use 'fractional'
% indices to indicate how much each ocean bin contributes to the
% measurements. In the end, sum(AiM,2)==1 everywhere. 

% % interpolation from the vertical grid to the measurement positions
rz = (z(:)-gz(1))/dz; % fractional z-index
iz = [floor(rz)+1,floor(rz)+2]; % interpolant indices
wz = [1-(rz-floor(rz)), rz-floor(rz)]; % interpolant weights
% to allow for down-/up-cast...
iz(upcast,:) = iz(upcast,:)+Nz;
% Two ocean profiles
AiM = sparse(repmat( (1:Na)',1,2 ), iz, wz,Na,2*Nz);        

%%%%%%%%%%
% AiO is a matrix assigning the vertical (ocean profile) grid at the vehicle position
% AiG is a matrix assigning the vertical (ocean profile) grid at the vehicle position, expressed at every measurement position

% interpolation from the vertical grid to the vehicle position
rz = (D.Z0(:)-gz(1))/dz; % fractional z-index
iz = [floor(rz)+1,floor(rz)+2]; % interpolant indices ** this shouldn't be larger than Nz, but technically can!?! 
wz = [1-(rz-floor(rz)), rz-floor(rz)]; % interpolant weights
% to allow for down-/up-cast...
iz(D.upcast,:) = iz(D.upcast,:)+Nz;
% Two ocean profiles, each with Nz depths
Ai0 = sparse(repmat( (1:Nt)',1,2 ), iz, wz,Nt, 2*Nz);

AiG = Av*Ai0;

%%%%%%%%%%

% G_adcp = W_MEAS*[-Av, AiM];  % "G" matrix (Eq. B4; in Todd et al. 2011)
G_adcp = W_MEAS*[-Av, AiM-Av*Ai0];  % 


%% CONSTRAINTS

%% SURFACE and GPS
% Note that we may have multiple GPS fixes - add a constraint per each
% pair. This may automatically constrain the surface velocity!

% Constrain the glider speed to be zero before and after the dive. 
if W_SURFACE~=0
  ii_surface = find(D.Z0<=param.sfc_blank);
  G_sfc = sparse(length(ii_surface),Nt+2*Nz);
  for kk=1:length(ii_surface)
    G_sfc(kk,ii_surface(kk))=1;
  end
  d_sfc = zeros(length(ii_surface),1);  
else
  G_sfc =[];
  d_sfc =[];
end


clear gps_constraints
for k=1:length(gps.time)-1 % all GPS
    %  for k=length(gps.time)-1% just two last GPS
    Dt = diff(gps.time([k k+1])); % sec, dive time
    UVbt = diff(gps.XY([k k+1]))./Dt; % mean velocity during this segment (vehicle + ocean)
    % ii = find(within(D.time,gps.time([k k+1])));
    ii = find(D.time>=gps.time(k) & D.time<=gps.time(k+1) );
    if length(ii)<5
      continue
    end
    if Dt>3600 || max(D.Z0(ii))==max(D.Z0)
      % dive DAC
      
      gps_constraints.dac(k) = 1;
      gps_constraints.TL(k,1:2) = D.time(ii([1 end]));
      gps_constraints.UVbt(k) = UVbt;  
      
      dti = diff(D.time(ii));
      % make it so that the individual weights *average* (or sum?) to 1
      % (needs to be consistent below!)
      %     dt = dt/mean(dt)*WBT ; %AVG! This is a stronger constatint (I think...)
      dti = dti/sum(dti) ; %SUM!
      
      % time-average using trapezoid rule
      w = D.time*0;
      w(ii(1:end-1)) = 0.5*dti;
      w(ii(2:end)) = w(ii(2:end)) + 0.5*dti; % "w" is non zero only during the time of these measurements...
      
      G_dac = [+w w*Ai0]*W_DAC;
      d_dac = UVbt*W_DAC;

    elseif Dt<3600 && W_SURFACE~=0
      % Surface drift (-> Constrain OCEAN VELOCITY to be like drift, glider speed to be zero)
      
      gps_constraints.dac(k) = 0;
      gps_constraints.UVbt(k) = UVbt;  
      gps_constraints.TL(k,1:2) = D.time(ii([1 end]));
      
      dti = diff(D.time(ii));
      dti = dti/sum(dti) ; %SUM!
      % time-average using trapezoid rule
      w = D.time*0;
      w(ii(1:end-1)) = 0.5*dti;
      w(ii(2:end)) = w(ii(2:end)) + 0.5*dti; % "w" is non zero only during the time of these measurements...
      
      G_sfc = [G_sfc ; [zeros(size(w)) w*Ai0]*W_SURFACE];
      d_sfc = [d_sfc ; UVbt*W_SURFACE ];
    end 
end

%% %%%%%%  % Flight model dac
if exist('W_MODEL_DAC','var')

  ii = find(D.Z0>3);
  % time-average using trapezoid rule
  dti = diff(D.time(ii));
  dti = dti/sum(dti) ; %SUM!
  w = D.time*0;
  w(ii(1:end-1)) = 0.5*dti;
  w(ii(2:end)) = w(ii(2:end)) + 0.5*dti; % "w" is non zero only during the time of these measurements...
  
  MODEL_DAC = glider.depth_avg_curr_east+1i*glider.depth_avg_curr_north;
  
  G_dac = [G_dac ; [+w*0 w*Ai0]*W_MODEL_DAC]; % averaged ocean velocity is the flight model dac
  d_dac = [d_dac ; MODEL_DAC*W_MODEL_DAC];
end


%% %% REGULARIZATION
% regularization of ocean velocity profile
% dd = spdiags(repmat([-1 1]/dz, 2*Nz-1,1),[0 1], 2*Nz-1,2*Nz); % d/dz
% % instead of Nz:Nz+1 continuity at the bottom of the profile (Nz+1 is surface!), enforce Nz,2*Nz continuity:
% dd(Nz,:) = 0;
% dd(Nz,Nz) = -0.5; dd(Nz,2*Nz) = +0.5;
% Do = [ sparse(2*Nz-1,Nt), dd ]*OCN_SMOOTH;
% clear dd

if OCN_SMOOTH~=0
  % Smoothness of ocean velocity
  dd = spdiags(repmat([-1 2 -1]/dz, 2*Nz-2,1),[0 1 2], 2*Nz-2,2*Nz);
  dd(Nz,:) = 0;
  dd(Nz,Nz-1) = -1/dz; dd(Nz,Nz) = 2/dz; dd(Nz,2*Nz) = -1/dz;
  Do = [ sparse(2*Nz-2,Nt), dd ]*OCN_SMOOTH;
else
  Do = [];
end

% Up and down ocean profile should be similar... (weighted by time interval)
if exist('W_OCN_DNUP','var')
  dd = speye(Nz,Nz);
  [~,imax]=max(glider.ctd_depth);
  time1 = interp_nm(glider.ctd_depth(1:imax), glider.time(1:imax), gz);
  time2 = interp_nm(glider.ctd_depth(imax:end), glider.time(imax:end), gz);
  ss = 1-(time2-time1)/3600/24; % 1-diff in days
  ss(ss<0)=0; % limit to zero.
  for k=1:length(ss)
    dd(k,k)=ss(k);
  end
  ii = find(ss>0 & isfinite(ss));
  dd=dd(ii,:);
  % dd = diag(ss);
  Do2 = [sparse(length(ii),Nt) dd/dz -dd/dz]*W_OCN_DNUP; % constrait (weight) is effectively less as time increases.
else
  Do2 = [];
end

% Smoothness of vehicle velocity
Dv = [spdiags(repmat([-1 2 -1], Nt-2,1),[0 1 2], Nt-2,Nt), sparse(Nt-2,2*Nz) ]*VEH_SMOOTH  ; % d/dt

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% %%EXTRA CONSTRAINTS

% % Make the vehicle speed close to the model solution
%       THIS is pretty unstable, because there isn't much contraining the
%       low-frequency ocean velocity. The ADCP data is all about the  
%       relative velocity... 
%
% However, I use this to make the vehicle speed close to the fligth model  
% solution if I don't have ADCP data there (one-way profile)

if exist('W_MODEL','var')

  ii_no_adcp = find(isnan(mean(real(D.UV),1,'omitnan')));
  G_model = sparse(length(ii_no_adcp),Nt+2*Nz);
  for kk=1:length(ii_no_adcp)
    G_model(kk,ii_no_adcp(kk))=1;
  end
  d_model = W_MODEL*transpose(D.UVttw_model(ii_no_adcp));  
else
  G_model = [];
  d_model = [];
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Make deep ocean velocity small...  
% That can be useful to make the velocity profiles look nice, to get rid of
% large mean shear bias. 

% I don't really use this anyway... 

if exist('W_deep','var')
  ii = find(gz<W_deep_z0); % depths above the place were we minimize deep velocities ** this was a mistake, I had ">"
  tmp = hanning(length(ii)*2);
  ww = [tmp(1:length(ii)) ; ones(Nz-length(ii),1)];
  dd = speye(Nz,Nz);
  for k=1:length(ww)
    dd(k,k)=ww(k);
  end
  dd=dd(ii,:);
  G_deep = [sparse(length(ii),Nt) dd dd]*W_deep;
  d_deep=zeros(size(G_deep,1),1);
else
  G_deep=[];
  d_deep=[];
end


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% % Make the ttw speed zero at the bottom (when the flight model says it's zero)
if exist('W_MODEL_bottom','var')
  ii = find(D.UVttw_model==0 & D.Z0>0.5*max(D.Z0));
  G_bottom = zeros(length(ii), size(G_adcp,2));
  for k=1:length(ii)
    G_bottom(k,ii(k))=W_MODEL_bottom;
  end
  d_bottom = zeros(length(ii),1);
else
  G_bottom = [];
  d_bottom = [];
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% so we have a LSQ problem
% [H;D;Dv]*M-[d;0;0] = 0

M = [G_adcp;G_dac;G_sfc;Do;Do2;Dv;G_model;G_deep;G_bottom]\[d_adcp;d_dac;d_sfc;zeros(size(Do,1)+size(Do2,1)+size(Dv,1),1);d_model; d_deep; d_bottom];

UVttw = transpose(M(1:Nt)); % solved-for TTW component

UVocn = M(Nt+1:end);
UVocn = reshape(UVocn,[],2);

% INVERSE SOLUTION
% I could write these directly into "ad2cp_inv.glider_*", but I like having
% a single large structure array "D" with the data and the solution, for
% debugging. 

% U_drift = Ocean velocity at the glider
D.UVocn_solution = transpose(Ai0*UVocn(:));

% Glider speed through the water
D.UVttw_solution = UVttw;

% Total vehicle speed: U_ttw (speed through the water) + U_drift (ocean speed at the glider). 
D.UVveh_solution =  UVttw+transpose(Ai0*UVocn(:));

% ADCP measurement (D.UV) = u_ocean(t,z) - u_drift( u_ocean @ glider) - u_ttw(@ glider)
% Ocean velocity at the measurement location:
D.UVocn_adcp= D.UV+D.UVttw_solution + D.UVocn_solution; % Measured ocean velocity measurements

D.UVerr = D.UVocn_adcp-D.UVocn_solution;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%  Vertical velocity inverse

Gw_adcp = W_MEAS*[-Av, +AiM-Av*Ai0];  % same as horizontal velocity

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Make vertical ocean velocity small... and here close to the glider measured 
% vertical velocity ('W0' from dp/dt) minus flight model. 

W_VERT_VEL = 0.5;

  ii = find(gz<=max(gz)); 
  ww = [ones(length(ii),1) ; zeros(Nz-length(ii),1)];
  dd = speye(Nz,Nz);
  for k=1:length(ww)
    dd(k,k)=ww(k);
  end
  dd=dd(ii,:);
  G_small = [sparse(length(ii),Nt) dd dd]*W_VERT_VEL;
  d_small= bindata(glider.ctd_depth,glider.W0-glider.model_wttw,gz(ii))*W_VERT_VEL;
  d_small(isnan(d_small))=0;

M = [Gw_adcp;G_dac;G_sfc;Do;Do2;Dv;G_small]\[dw_adcp;0*d_dac;0*d_sfc;zeros(size(Do,1)+size(Do2,1)+size(Dv,1),1);d_small];

% Glider speed through the water
D.Wttw_solution = transpose(M(1:Nt)); % solved-for TTW component

% Ocean velocity
Wocn = M(Nt+1:end);
Wocn = reshape(Wocn,[],2);

% U_drift = Ocean velocity at the glider
D.Wocn_solution = transpose(Ai0*Wocn(:));


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Gridded version of the results (on the ocean vertical grid). 

[~,iiz, itmp] = intersect(gz, profile.z);

profile.UVocn(itmp,:) = UVocn(iiz,:);
idn = find(D.upcast==0);
iup = find(D.upcast==1);

profile.UVttw_solution(itmp,1)=bindata(D.Z0(idn), D.UVttw_solution(idn),gz(iiz));
profile.UVttw_solution(itmp,2)=bindata(D.Z0(iup), D.UVttw_solution(iup),gz(iiz));
profile.UVttw_model(itmp,1)=bindata(D.Z0(idn), D.UVttw_model(idn),gz(iiz));
profile.UVttw_model(itmp,2)=bindata(D.Z0(iup), D.UVttw_model(iup),gz(iiz));

profile.time(itmp,1)=bindata(D.Z0(idn), D.time(idn),gz(iiz));
profile.time(itmp,2)=bindata(D.Z0(iup), D.time(iup),gz(iiz));

profile.UVerr(itmp,1)=bindata(D.Z0(idn), std(D.UVerr(:,idn),'omitnan'),gz(iiz));
profile.UVerr(itmp,2)=bindata(D.Z0(iup), std(D.UVerr(:,iup),'omitnan'),gz(iiz));

profile.Wttw_solution(itmp,1)=bindata(D.Z0(idn), D.Wttw_solution(idn),gz(iiz));
profile.Wttw_solution(itmp,2)=bindata(D.Z0(iup), D.Wttw_solution(iup),gz(iiz));
profile.Wttw_model(itmp,1)=bindata(D.Z0(idn), D.Wttw_model(idn),gz(iiz));
profile.Wttw_model(itmp,2)=bindata(D.Z0(iup), D.Wttw_model(iup),gz(iiz));

profile.Wocn(itmp,:) = Wocn(iiz,:);

tmp_x = cos((90-D.heading)*pi/180);
tmp_y = sin((90-D.heading)*pi/180);
profile.mean_heading(1,1)=90-atan2(mean(tmp_y(idn),'omitnan'),mean(tmp_x(idn),'omitnan'))*180/pi;
profile.mean_heading(1,2)=90-atan2(mean(tmp_y(iup),'omitnan'),mean(tmp_x(iup),'omitnan'))*180/pi;

% Acoustic amplitude, and mean shear in glider coordinates. 
tmp_z = D.Z(:,idn);
tmp_A = D.A(:,idn);
% tmp_Sx = D.SH_x(:,idn);
% tmp_Sy = D.SH_y(:,idn);
% tmp_Sz = D.SH_z(:,idn);
profile.A(itmp,1)=bindata(tmp_z(:), tmp_A(:), gz(iiz));
% profile.SH_x(itmp,1)=bindata(tmp_z(:), tmp_Sx(:), gz(iiz));
% profile.SH_y(itmp,1)=bindata(tmp_z(:), tmp_Sy(:), gz(iiz));
% profile.SH_z(itmp,1)=bindata(tmp_z(:), tmp_Sz(:), gz(iiz));

tmp_z = D.Z(:,iup);
tmp_A = D.A(:,iup);
% tmp_Sx = D.SH_x(:,iup);
% tmp_Sy = D.SH_y(:,iup);
% tmp_Sz = D.SH_z(:,iup);
profile.A(itmp,2)=bindata(tmp_z(:), tmp_A(:), gz(iiz));
% profile.SH_x(itmp,2)=bindata(tmp_z(:), tmp_Sx(:), gz(iiz));
% profile.SH_y(itmp,2)=bindata(tmp_z(:), tmp_Sy(:), gz(iiz));
% profile.SH_z(itmp,2)=bindata(tmp_z(:), tmp_Sz(:), gz(iiz));

bins_to_average = 2:3;
tmp_z = mean(D.Z(bins_to_average,idn),1,'omitnan');
tmp_Ux = mean(D.UH_x(bins_to_average,idn),1,'omitnan');
tmp_Uy = mean(D.UH_y(bins_to_average,idn),1,'omitnan');
profile.UH_x(itmp,1)=bindata(tmp_z(:), tmp_Ux(:), gz(iiz));
profile.UH_y(itmp,1)=bindata(tmp_z(:), tmp_Uy(:), gz(iiz));
tmp_z = mean(D.Z(bins_to_average,iup),1,'omitnan');
tmp_Ux = mean(D.UH_x(bins_to_average,iup),1,'omitnan');
tmp_Uy = mean(D.UH_y(bins_to_average,iup),1,'omitnan');
profile.UH_x(itmp,2)=bindata(tmp_z(:), tmp_Ux(:), gz(iiz));
profile.UH_y(itmp,2)=bindata(tmp_z(:), tmp_Uy(:), gz(iiz));

tmp_z = mean(D.Z(bins_to_average,idn),1,'omitnan');
tmp_W = mean(D.W(bins_to_average,idn),1,'omitnan');
profile.W(itmp,1)=bindata(tmp_z(:), tmp_W(:), gz(iiz));
tmp_z = mean(D.Z(bins_to_average,iup),1,'omitnan');
tmp_W = mean(D.W(bins_to_average,iup),1,'omitnan');
profile.W(itmp,2)=bindata(tmp_z(:), tmp_W(:), gz(iiz));

profile.pitch(itmp,1)=bindata(D.Z0(idn), D.pitch(idn), gz(iiz));
profile.pitch(itmp,2)=bindata(D.Z0(iup), D.pitch(iup), gz(iiz));

profile.SH_x(itmp,1)=bindata(D.Z0(idn), D.SH_x(idn), gz(iiz));
profile.SH_x(itmp,2)=bindata(D.Z0(iup), D.SH_x(iup), gz(iiz));
profile.SH_y(itmp,1)=bindata(D.Z0(idn), D.SH_y(idn), gz(iiz));
profile.SH_y(itmp,2)=bindata(D.Z0(iup), D.SH_y(iup), gz(iiz));
profile.SH_z(itmp,1)=bindata(D.Z0(idn), D.SH_z(idn), gz(iiz));
profile.SH_z(itmp,2)=bindata(D.Z0(iup), D.SH_z(iup), gz(iiz));

clear tmp_z tmp_*


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Variables for plotting or debugging... 
variables_for_plots.gps_constraints = gps_constraints;
variables_for_plots.TT=TT;
variables_for_plots.G_adcp = G_adcp;
variables_for_plots.M = M;
variables_for_plots.AiM = AiM;
variables_for_plots.AiG = AiG;
variables_for_plots.Av = Av;
variables_for_plots.Nt = Nt;
variables_for_plots.Nz = Nz;
variables_for_plots.D = D;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Clean-up and simpler version of the results

ad2cp_inv.glider_time = D.time;
ad2cp_inv.glider_z  =  D.Z0;
ad2cp_inv.glider_uttw  =  real(D.UVttw_solution); % glider horizontal velocity thought the water vs time
ad2cp_inv.glider_vttw  =  imag(D.UVttw_solution);  
ad2cp_inv.glider_wttw  =  D.Wttw_solution; %  glider vertical velocity thought the water vs time
ad2cp_inv.glider_uocn  =  real(D.UVocn_solution); % that is  profile.UVocn re-mapped onto the adcp time grid
ad2cp_inv.glider_vocn  =  imag(D.UVocn_solution); 
ad2cp_inv.glider_wocn  =  D.Wocn_solution;

ad2cp_inv.profile_z = profile.z;
ad2cp_inv.profile_uocn = real(profile.UVocn); % — ocean horizontal velocity vs depth
ad2cp_inv.profile_vocn = imag(profile.UVocn);
ad2cp_inv.profile_wocn = profile.Wocn;         % ocean vertical velocity vs depth

ad2cp_inv.mean_heading = profile.mean_heading;         % mean heading for the profile

ad2cp_inv.profile_A = profile.A;         % acoustic intensity
ad2cp_inv.profile_SH_x = profile.SH_x;         % horizontal shear of measured total velocity in glider direction (x) 
ad2cp_inv.profile_SH_y = profile.SH_y;         % horizontal shear of measured total velocity in glider direction (y) 
ad2cp_inv.profile_SH_z = profile.SH_z;


ad2cp_inv.profile_UH_x = profile.UH_x;         % closest Recorded ADCP horizontal velocity in glider direction (x) (first 2 bins)
ad2cp_inv.profile_UH_y = profile.UH_y;         % closest Recorded ADCP horizontal velocity in glider direction (y) (first 2 bins)
ad2cp_inv.profile_W = profile.W; 

ad2cp_inv.profile_pitch = profile.pitch;    % 

% Fixing zeros in north components (imag), instead of nan
ad2cp_inv.glider_vttw(isnan(ad2cp_inv.glider_uttw))=NaN;
ad2cp_inv.glider_vocn(isnan(ad2cp_inv.glider_uocn))=NaN;
ad2cp_inv.profile_vocn(isnan(ad2cp_inv.profile_uocn))=NaN;

% add this (for plotting and for reference)
param.gps_constraints = gps_constraints;
