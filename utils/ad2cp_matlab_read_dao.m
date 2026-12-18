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

function N = ad2cp_matlab_read_dao(fn)
% N = ad2cp_matlab_read_dao(fn)
%
% Reads the Average ensembles of one Nortek AD2CP raw file, as the scicon
% records it (sc<dive><a|b>/ad2cp.dao).
%
% Returns {struct('Average', A)}, or {} when the file holds no Average
% ensembles or can't be read. A has, per ensemble, time (epoch seconds),
% Heading, Pitch, Roll, Pressure, Temperature, Svel, Beam_map, Status, ...;
% per cell, Range (m); and Vel (m/s), Amp and Cor as cells x ensembles x
% beams. The scaling and field types are those of Nortek_to_mat_quiet.m
% (A. Shcherbina 2017-18, L. Rainville 2024), which this replaces.
%
% The scicon files hold Average records, sometimes Burst records, and a copy
% of the instrument configuration that is always cut short. Only the Average
% records are read: the others are skipped, and so are ensembles of the
% alternate measurement plan (which the gliders don't use).

N = {};

f = fopen(fn, 'rb');
if f < 0
  say(['Error opening file: ', fn]);
  return
end
data = fread(f, '*uint8');
fclose(f);

% helper functions to read little-endian integers
get16 = @(ii) uint16(data(ii)) + 256*uint16(data(ii+1));
get16s = @(ii) typecast(get16(ii), 'int16');
get32 = @(ii) uint32(data(ii)) + 256*uint32(data(ii+1)) + 65536*uint32(data(ii+2)) + 16777216*uint32(data(ii+3));

% Record headers: sync byte 0xA5, header size 10, family 0x10, and the
% header checksum (0xB58C plus the header's first four 16-bit words)
ii = uint32(find(data == 165));
ii(ii > numel(data)-10) = [];
ii(data(ii+1) ~= 10 | data(ii+3) ~= 16) = [];
if isempty(ii)
  return
end
% (reshape: indexing a vector with one row of indices gives a column)
checksum = mod(46476 + sum(double(reshape(get16(ii + uint32([0 2 4 6])), [], 4)), 2), 65536);
bad = checksum ~= double(get16(ii+8));
if any(bad)
  say(sprintf('%d bad header checksums', nnz(bad)));
  ii(bad) = [];
end

% Each record must end where the next one starts (this drops a spurious sync
% byte, and the scicon's cut-off configuration), and inside the file
sz = uint32(get16(ii+4) + 10); % record size, header included
bad = diff(ii) ~= sz(1:end-1);
ii(bad) = [];
sz(bad) = [];
bad = ii + sz - 1 > numel(data);
if any(bad)
  say('An incomplete record at the end.');
  ii(bad) = [];
  sz(bad) = [];
end

% The Average records (ID 0x16) of the main plan (bit 0 of the status' third byte)
avg = find(data(ii+2) == hex2dec('16'));
alt = bitget(data(ii(avg)+10+70), 1) == 1;
if any(alt)
  say(sprintf('Ignore %d ensembles of the alternate plan.', nnz(alt)));
  avg(alt) = [];
end
% the ensemble size can't change within a file
if length(unique(sz(avg))) > 1
  bad = sz(avg) ~= median(sz(avg));
  say(sprintf('Ensemble size changes! Ignore %d outliers.', nnz(bad)));
  avg(bad) = [];
end
if isempty(avg)
  return
end
iii = ii(avg);
h = iii + 10; % start of each record's data

% configuration bits: which data the records hold
hasVel = bitget(data(h(1)+2), 5+1);
hasAmp = bitget(data(h(1)+2), 6+1);
hasCor = bitget(data(h(1)+2), 7+1);
if bitget(data(h(1)+3), 11-8+1)
  say('Echo sounder ensembles - not read.');
  return
end

% +8 time: year since 1900, month from 0, day, hour, minute, second, hundreds of microseconds
x = double(reshape(data(h + uint32(8:15)), [], 8));
x(:,1) = x(:,1) + 1900;
x(:,2) = x(:,2) + 1;
d.Mtime = datenum(x(:,1:6))';
d.Mtime = d.Mtime + (x(:,7)+256*x(:,8))'*100/1e6/86400;

d.Svel = single(get16s(h+16))'*0.1;          % sound speed (m/s)
d.Temperature = single(get16s(h+18))'*0.01;  % degC
d.Pressure = single(get32(h+20))'*0.001;     % dbar
d.Heading = single(get16(h+24))'*0.01;       % degrees
d.Pitch = single(get16s(h+26))'*0.01;
d.Roll = single(get16s(h+28))'*0.01;
d.NCells = mod(get16(h(1)+30), 2^10);         % can't change without changing the size
d.CY = unique(bitand(data(h+31), uint8(12))/4 + 1)'; % coordinate system(s): ENU, XYZ, BEAM
d.NBeams = bitand(data(h(1)+31), uint8(240))'/16;

cell_size = unique(get16(h+32));
if length(cell_size) > 1
  warning('Cell size varies?! Use most common.')
  cell_size = median(get16(h+32));
end
d.CellSize = single(cell_size)'*1e-3;        % m
blanking = unique(get16(h+34))';
if length(blanking) > 1
  warning('Blanking varies?! Use most common.')
  blanking = median(get16(h+34)');
end
d.BlankingDistance = single(blanking)'*1e-2; % m (given in cm)
d.NominalCorr = unique(data(h+36))';         % %
d.Battery = get16(h+38)';                    % 0.1 V
d.Magnetometer = [get16s(h+40) get16s(h+42) get16s(h+44)]';            % counts
d.Accelerometer = single([get16s(h+46) get16s(h+48) get16s(h+50)])'/16384; % g

% +52 ambiguity velocity: the same in every record, but the scaling can
% change - take those with the finest scaling (most significant digits)
scale = 10.^single(typecast(data(h+58), 'int8'));
amb = single(get16(h+52));
im = find(scale == min(scale));
d.AmbiguityVel = unique(amb(im).*scale(im))';
d.Beam_map = get16(h+54)';                   % in hex: 0x421 means beams 1, 2 and 4
d.Error = get16(h+64)';
d.Status0 = get16(h+66)';
d.Status = get32(h+68)';
d.zUP = mean(mod(d.Status/2^25, 2^3) == 4) > 0.5; % orientation: XUP = 1, XDOWN = 2, ZUP = 4, ZDOWN = 5
d.EnsembleCount = get32(h+72)';

% +76 velocity, then amplitude and correlation: cells x beams in each record
nc = double(d.NCells)*double(d.NBeams);
at = h + 76;
if hasVel
  x = single(get16s(reshape(at' + uint32(0:2:2*nc-1)', [], 1)))';
  x = reshape(x, d.NCells, d.NBeams, length(h));
  x(x == -32768) = NaN;
  d.Vel = permute(x, [1 3 2]).*scale'; % beam, XYZ or ENU, by CY
  at = at + 2*nc;
end
if hasAmp
  d.Amp = permute(reshape(data(at + uint32(0:nc-1))', d.NCells, d.NBeams, length(h)), [1 3 2]); % 0.5 dB/count
  at = at + nc;
else
  d.Amp = [];
end
if hasCor
  d.Cor = permute(reshape(data(at + uint32(0:nc-1))', d.NCells, d.NBeams, length(h)), [1 3 2]); % %
else
  d.Cor = [];
end

% the first cell is one cell size past the blanking distance
d.Range = d.BlankingDistance + d.CellSize*single(1:d.NCells)';
d.RecSize = sz(avg(1));

d.time = (d.Mtime - datenum(1970,1,1))*86400;
d = rmfield(d, 'Mtime');
N = {struct('Average', d)};


function say(msg)
% A message that keeps the mission loop's dive counter on its own line
fprintf([' ', msg, ' \r'])
fprintf(['   dive ', num2str(0, '%0.4i')])
