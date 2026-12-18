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

% LOAD the ADCP files.
function[adcp] = ad2cp_matlab_load_raw(fn_a,param, glider)

if ~isfield(param,'dheading')
  param.dheading=0;
end
if ~isfield(param,'dpitch')
  param.dpitch=0;
end
if ~isfield(param,'droll')
  param.droll=0;
end
if ~isfield(param,'use_glider_compass')
  param.use_glider_compass = 1;
end


[aUV,aW,aZ,atime,aZ0,aTiltFactor,aC,aA, aUx, aUy, aUz, aHeading, aPitch, aRoll, aSvel] = deal([]);

for k=1:length(fn_a)
  clear N
  if findstr(fn_a{k},'.mat')
    N{1}.Average = load(ADCP_file);
    names = fieldnames( N{1}.Average);
    for kk=1:length(names)
      Name = names{kk}; Name(1)=upper(Name(1));
      N{1}.Average.(Name)=N{1}.Average.(names{kk});
      N{1}.Average = rmfield(N{1}.Average, names{kk});
    end
    N{1}.Average.time =  N{1}.Average.T;
  else
    % Check if the file is big enough
    D=dir(fn_a{k});
    if D.bytes <1d4
      continue
    end
    N = ad2cp_matlab_read_dao(fn_a{k});
  end
  
  if ~iscell(N)
    N = {N};
  end
  

  % multiple chunks?!
  for c=1:length(N)
    
  
    if param.use_glider_compass == 1
      % USE THE GLIDER heading, pitch, and roll instead of ADCP ones!
      if min(N{c}.Average.time) < (datenum(2023,1,1)-datenum(1970,1,1))*86400 % early mount was backwards
        % Rotate the glider angles
        N{c}.Average.Heading = course_interp(glider.eng_time,glider.eng_head+glider.magnetic_variation+180,N{c}.Average.time);
        N{c}.Average.Pitch = interp1(glider.eng_time,-glider.eng_pitchAng, N{c}.Average.time);
        N{c}.Average.Roll = interp1(glider.eng_time,-glider.eng_rollAng, N{c}.Average.time);
      else
        N{c}.Average.Heading = course_interp(glider.eng_time,glider.eng_head+glider.magnetic_variation,N{c}.Average.time);
        N{c}.Average.Pitch = interp1(glider.eng_time,glider.eng_pitchAng, N{c}.Average.time);
        N{c}.Average.Roll = interp1(glider.eng_time,glider.eng_rollAng, N{c}.Average.time);
      end

    else
      % account for magnetic declination
      N{c}.Average.Heading = N{c}.Average.Heading + param.Mag_Dec;

      if min(N{c}.Average.Mtime) < (datenum(2023,1,1)-datenum(1970,1,1))*86400
        % Rotate the glider angles
        N{c}.Average.Heading = course_interp(N{c}.Average.time, N{c}.Average.Heading+180, N{c}.Average.time);
        N{c}.Average.Pitch = -N{c}.Average.Pitch;
        N{c}.Average.Roll = -N{c}.Average.Roll;
      end
    end

    % Mission-long corrections
    N{c}.Average.Heading = N{c}.Average.Heading +param.dheading;
    N{c}.Average.Pitch = N{c}.Average.Pitch +param.dpitch;
    N{c}.Average.Roll = N{c}.Average.Roll +param.droll;

    % transformation matrix?
    if ~isfield(N{c},'Average')
      continue;
    end
    
    
    if isfield(N{c},'Config')
      % transformation matrix saved - use it!
      XFAVG = N{c}.Config.XFAVG;
      A = Nortek_Rotate_LR(N{c}.Average,XFAVG);
    else
      % no config, so presume that the beam map can change!
      
      A = N{c}.Average;
      A.VelENU = A.Vel(:,:,1:3)*NaN;
      A.TiltFactor = A.Vel(1,:,1)*NaN;  
        
      % convert one orientation.... (descent)
      ii = N{c}.Average.Beam_map == hex2dec('421');
      XFAVG = [    1.3564   -0.5056   -0.5056;...
        0   -1.1831    1.1831;...
        0    0.5518    0.5518];
      a = Nortek_Rotate_LR(N{c}.Average,XFAVG);
      A.VelENU(:,ii,:) = a.VelENU(:,ii,:);
      A.VelXYZ(:,ii,:) = a.VelXYZ(:,ii,:); 
      A.TiltFactor(ii) = a.TiltFactor(ii);
      A.Pitch(ii)=a.Pitch(ii);
      A.Heading(ii)=a.Heading(ii);
      A.Roll(ii)=a.Roll(ii);
      A.Svel(ii)=a.Svel(ii);
      
      % convert the other orientation... (climb)
      ii = N{c}.Average.Beam_map == hex2dec('432');

      XFAVG = [  0.5056   -1.3564    0.5056;...
        -1.1831         0    1.1831;...
        0.5518         0    0.5518];
      a = Nortek_Rotate_LR(N{c}.Average,XFAVG);
      A.VelENU(:,ii,:) = a.VelENU(:,ii,:);
      A.VelXYZ(:,ii,:) = a.VelXYZ(:,ii,:);  
      A.TiltFactor(ii) = a.TiltFactor(ii);
      A.Pitch(ii)=a.Pitch(ii);
      A.Heading(ii)=a.Heading(ii);
      A.Roll(ii)=a.Roll(ii);
      A.Svel(ii)=a.Svel(ii);

      % In ARCTERX, sg528 had '321' configuration for a few dives, because
      % of a bug... 

    end

    % correlation/amplitude flags?
    
    % ia = within(A.time,param.time_limits);
    ia = A.time>=param.time_limits(1) & A.time<=param.time_limits(2);
    A.Z0 = A.Pressure*1d4/1030/9.8; % quick way to calculate depth from pressure
    A.Z = A.Z0 - A.Range*(A.zUP*2-1).*A.TiltFactor; 
    aUV = [aUV,double(A.VelENU(:,ia,1)+1i*A.VelENU(:,ia,2))];
    aW = [aW,double(A.VelENU(:,ia,3))];
    aC = [aC,mean(double(A.Cor),3)];
    aA = [aA,mean(double(A.Amp),3)];
    

    if size(A.VelXYZ,3)>=3 && size(A.VelXYZ,2)>0
      aUx = [aUx,double(A.VelXYZ(:,ia,1))];
      aUy = [aUy,double(A.VelXYZ(:,ia,2))];
      aUz = [aUz,double(A.VelXYZ(:,ia,3))];
    else
      aUx = [aUx,double(A.Vel(:,ia,1))*NaN]; % TiltFactor is all NaN...
      aUy = [aUy,double(A.Vel(:,ia,2))*NaN];
      aUz = [aUz,double(A.Vel(:,ia,3))*NaN];
    end

    aZ = [aZ,double(A.Z(:,ia))];
    aZ0 = [aZ0,double(A.Z0(ia))];
    atime = [atime,A.time(ia)];
    aTiltFactor = [aTiltFactor,A.TiltFactor(ia)];
    aHeading = [aHeading,A.Heading(ia)];
    aPitch = [aPitch,A.Pitch(ia)];
    aRoll = [aRoll,A.Roll(ia)];
    aSvel= [aSvel,A.Svel(ia)];
  end
  
end

clear adcp
adcp.U=real(aUV);
adcp.V=imag(aUV);
adcp.W=aW;
adcp.Z=aZ;
adcp.time=atime;
adcp.Z0=aZ0;
adcp.TiltFactor = aTiltFactor;
adcp.C = aC;
adcp.A = aA;
adcp.Ux = aUx;
adcp.Uy = aUy;
adcp.Uz = aUz;
adcp.heading = aHeading;
adcp.pitch = aPitch;
adcp.roll = aRoll;
adcp.svel = aSvel;
if exist('A','var')
  adcp.range = A.Range;
  adcp.cellsize = A.CellSize;
else
  adcp.range = [];
  adcp.cellsize = [];
end

% AD2CP Tilt factor : Nortek ad2cp is optimized for pitch of 17.4 degrees
adcp.TiltFactor_ad2cp =  cos(pi*(adcp.pitch-sign(adcp.pitch)*17.4)/180).*cos(pi*adcp.roll/180);


% Tilt factor should be negative if downlooking (by definition). 
if ~param.UP_LOOKING
  adcp.TiltFactor = -adcp.TiltFactor;
  adcp.TiltFactor_ad2cp = -adcp.TiltFactor_ad2cp;
end

names = fieldnames(adcp);
for nv = 1:length(names)
  adcp.(names{nv})= double(adcp.(names{nv}));
end

