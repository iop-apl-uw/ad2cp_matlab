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

function[adcp]=ad2cp_matlab_clean_adcp(adcp,glider,param)
% Correct (as of Sept 2024) if down-looking since adcp.TiltFactor<1 in that case. 

% what it was...
adcp.U0 = adcp.U;
adcp.V0 = adcp.V;
adcp.W0 = adcp.W;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% I'm not sure I trust the pressure on the ADCP. Use the glider one instead
if param.use_glider_pressure
  adcp.Z0 = interp1(glider.time, glider.ctd_depth, adcp.time);
  adcp.Z0(isnan(adcp.Z0))=0;
  adcp.Z = adcp.Z0 - adcp.range.*adcp.TiltFactor; % If the ADCP is downlooking, TiltFactor should be negative. 
end

% fix soundspeed
if isfield(adcp,'svel') && isfield(glider,'sound_velocity')
  ii = find(isfinite(glider.sound_velocity));
  Svel = interp1(glider.time(ii),glider.sound_velocity(ii),adcp.time); Svel(isnan(Svel))=median(Svel,'omitnan');
  adcp.U = adcp.U.*(Svel./adcp.svel);
  adcp.V = adcp.V.*(Svel./adcp.svel);
  adcp.W = adcp.W.*(Svel./adcp.svel);
end

% trim range bins
names = fieldnames(adcp);
if param.index_bins>size(adcp.U,1)
  param.index_bins=size(adcp.U,1); % Use the maximum number of bins, if too many are specified. 
end
NB = size(adcp.U,1);
for nv = 1:length(names)
  if size(adcp.(names{nv}),1)==NB
    adcp.(names{nv})=adcp.(names{nv})(param.index_bins,:);
  end
end

% Correlation mask
if isfield(adcp,'C')
  if size(adcp.C,2)==size(adcp.U,2)
  mask = adcp.C<param.Cmin;
  adcp.U(mask) = NaN;
  adcp.V(mask) = NaN;
  end
end

% surface mask
mask = (adcp.Z<=param.sfc_blank);
adcp.U(mask) = NaN;
adcp.V(mask) = NaN;
adcp.W(mask) = NaN;

% DO NOT remove the bins deeper than the ADCP grid, but post a warning. 
mask = (adcp.Z>param.max_z);
if sum(mask(:))>0
  fprintf(' ** ADCP data deeper than ocean grid: adjust param.max_z ** \r')
  fprintf(['   dive ',num2str(glider.dive,'%0.4i')])
end
% adcp.U(mask) = NaN;
% adcp.V(mask) = NaN;
% adcp.W(mask) = NaN;
% adcp.Z(mask) = NaN;

% Note the absolute value for tilt factor (for down-looking case). 
if ~isfield(adcp,'TiltFactor_ad2cp')
  adcp.TiltFactor_ad2cp=adcp.TiltFactor; % ad2cp is optimized for pitch of 17.4, but assuming that all beams are oriented the same way is okay (0.95 TiltFactor)
end
mask = abs(adcp.TiltFactor_ad2cp)<param.MAX_TILT;
adcp.U(:,mask) = NaN;
adcp.V(:,mask) = NaN;
adcp.W(:,mask) = NaN;

% W error
aW0 = interp1(glider.time,glider.model_wttw,adcp.time); % compare the vertical velocity to what is expected from the model...
mask = abs(adcp.W + aW0)>param.WMAX_error;
adcp.U(mask) = NaN;
adcp.V(mask) = NaN;
adcp.W(mask) = NaN;

% maximum relative velocity
mask = sqrt(adcp.U.^2+adcp.V.^2)>param.UMAX;
adcp.U(mask) = NaN;
adcp.V(mask) = NaN;
adcp.W(mask) = NaN;

% delete empty profiles
ie = all(isnan(adcp.U));
names = fieldnames(adcp);
nens = size(adcp.U,2);
for nv = 1:length(names)
  tmp = adcp.(names{nv});
  if size(tmp,2)==nens
    adcp.(names{nv})(:,ie)=[];
  end
end

% Apply the same filters to Ux and Uy (glider coordinate)

adcp.Ux( isnan(adcp.U)) = NaN;
adcp.Uy( isnan(adcp.U)) = NaN;