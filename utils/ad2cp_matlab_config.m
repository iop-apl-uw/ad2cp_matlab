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

% Seaglider ADCP processing
%
% ADCPConfig.py - Routines to process SG ADCP config file

clear param


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ADCP processing parameters

% Size of vertical grid bins used in inverse solution in meters
param.dz = 5; 

% 'gsm' or 'FlightModel'
param.VEHICLE_MODEL= 'FlightModel';

% Vertical grid of the ADCP ocean solution
param.gz = (0:param.dz:1000)';

param.UP_LOOKING = 1;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Cleaning parameters

% Use the glider pressure sensor as opposed to ADCP's
param.use_glider_pressure = 1;
% Should we use all the ADCP bins?
param.index_bins = 1:15;
% Correlation mask (raw data)
param.Cmin = 20;
% surface blank (if W_SURFACE ~=0, glider velocity is zero AND ADCP data is ignored above that depth). Default  = 3;
param.sfc_blank = 3;
% maximum tilt (*** probably not correct, since Nortek is using a 3-beam
% solution with different beam angles. It assumes a non-zero pitch). 
param.MAX_TILT = 0.7; % 0.7 instead of typical 0.8. (0.7 is about a 45+17.4 degree pitch!)
% difference between vertical velocity measured by ADCP and vertical motion of the glider. 
param.WMAX_error = 0.05; 
% maximum relative velocity
param.UMAX = 0.5;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Inverse weights

% clear weights
% weights.W_MEAS = 1;         % measurement weight: ~ 1/(0.05);
% weights.OCN_SMOOTH = 1;     % 100/param.dz; % smoothness factors
% weights.VEH_SMOOTH = 1;     % smoothness factors
% weights.W_DAC = 4;          % Weight for the total barotropic constraint (gps)
% weights.W_MODEL = 1;        % vehicle flight model weight (when we don't have ADCP data).
% weights.W_MODEL_DAC = 2;    % vehicle model dac weight
% weights.W_SURFACE = 1;      % Weight for surface constraint (gps - surface drift)
% weights.W_OCN_DNUP = 2;     % Weight for down and up ocean profile to be the same.
% weights.W_deep = 0.1;       % Weight to make velocities below W_deep_z0 small.
% weights.W_deep_z0 = 500;    % Weight to make velocities below W_deep_z0 small.

clear weights
weights.W_MEAS = 1;         % 1 measurement weight: ~ 1/(0.05);
weights.OCN_SMOOTH = 2;     % 1 smoothness factors
weights.VEH_SMOOTH = 1;     % 2 smoothness factors
weights.W_MODEL_DAC = 0;        % 2 vehicle model dac weight
weights.W_DAC = 5;          % 4 Weight for the total barotropic constraint
weights.W_SURFACE = 1;      % 5 Weight for surface constraint
weights.W_OCN_DNUP = 10;    % 2 Weight for down and up ocean profile to be the same.
