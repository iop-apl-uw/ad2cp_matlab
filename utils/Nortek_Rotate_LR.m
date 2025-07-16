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

function B = Nortek_Rotate_LR(B,T)
% NORTEK_ROTATE - rotate from Beam to Earth coordinates
%  B = Nortek_Rotate(B) takes a structure witn Nortek ensemble data (B) and
%  returns it with the fields  B.VelENU and B.TiltFactor added.
% B.TiltFactor=cos(tilt) <1 reflects vertical compression of the cells due to the instrument tilt and should multiply the ranges
% 
% At a minimum, the structure B should include the following fields:
%   B.Vel   -   beam velocity data (dimensions are: cells x samples x beams); make sure it is in beam coordinates!
%   B.Headig -  heading (dimensions are: 1 x samples)
%   B.Pitch  -  pitch (same dimensions)
%   B.Roll   -  roll (same dimensions)
%   B.zUP    -  flag, =true for an upward-looking instrument (same dimensions as Pitch, or scalar)
%
% Nortek_Rotate(..., T) specifies the beam-to-vessel transformation matrix for non-standard AD2CP (e.g., for glider)
%
% Modified from Andrey Shcherbina by Luc Rainville to have the right
% glider coordinate system (x=forward, y=port, z= top of glider) and ENU transformation 
% 
% Leads to the same earth velocity, but I can understand mine! 

% check if the data are in beam coordinates
if isfield(B,'CY')
    if B.CY~=3
        error('Nortek data are NOT in beam coordinates!');
    end
else
    warning('Assuming beam coordinates!')
end
% slanted beams
BEAM_ANGLE = 25;
a = 1/(2*sin(BEAM_ANGLE*pi/180)); %1.1831
b = 1/(4*cos(BEAM_ANGLE*pi/180));% 0.2758 = 0.5518/2
d = a/sqrt(2); % this is normalization of error velocity RDI uses.
    

sz = size(B.Vel); % cells x samples x beams
if length(sz)==2
    sz(3) = 1;
end


    
if nargin<2
%     % My own beam-to-vessel transformation matrix is different from Nortek's in
%     % several respects (I make it consistent with RDI's)
% 
%     NBeams = sz(3);
%
%     if NBeams == 1
%         % this must be the vertical beam
%         T = [0;...
%             0;...
%             1;...
%             0];
%     elseif NBeams == 4
%         
%         T = [0   a   0  -a;...
%             a   0  -a   0;...
%             b   b   b   b;...
%             -d   d  -d   d;...
%             ];
%         
%     else
%         error('Number of beams?');
%     end
      error('beam coordinates to glider coordinates - work needed!')

else
    % transformation matrix is given!
    % (maybe this is Glider AD2CP, where it changes)
    if isstruct(T)
        % text form (from Config)
        nc = T.COLS;
        nr = T.ROWS;
        Tn = zeros(nr,nc);
        for r=1:nr
            for c=1:nc
                v = sprintf('M%d%d',r,c);
                Tn(r,c) = T.(v);
            end
        end
    else
        Tn = T; % matrix form is given
    end
    T = Tn;
    T(1,:) = Tn(1,:); % X [FWD], +-ve pitch is around the y axis with x up. (Modified from Andrey)
    T(2,:) = Tn(2,:); % Y [PORT], +-ve roll is around the x axis with y up. 
    if size(T,1)>3
        T(3,:) = (Tn(3,:)+Tn(4,:))/2;
        T(4,:) = (Tn(4,:)-Tn(3,:))*(d/2/b); % error velocity? normalized?
    end
end

%    disp('Transformation matrix used:');   disp(T);
   
v = B.Vel; % we'd better make sure it is in beam coordinates!!!
v = reshape(v,sz(1)*sz(2),sz(3))';

% transform to vehicle coordinates
v = T*v;
v = reshape(v',sz);
B.VelXYZ = v;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% now, Earth rotation (from Nortek)

B.VelENU = B.VelXYZ*NaN;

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

% Tilt factor 
% for a symmetric instrument, this is just the Z component of (0,0,1) vector transformed
B.TiltFactor =  cos(pi*B.Pitch/180).*cos(pi*B.Roll/180);
