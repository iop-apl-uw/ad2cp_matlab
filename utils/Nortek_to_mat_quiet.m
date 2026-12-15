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

function N = Nortek_to_mat_quiet(fn,varargin)
% NORTEK_TO_MAT - ingest an AD2CP file(s)
%   N = Nortek_to_mat(fn)
%   Nortek_to_mat(..., ens1, ens2) only processes certain ensemble types
%   (e.g., Burst or Echo)

% 2017-2018 ashcherbina@apl.uw.edu 
% modified by Luc Rainville, Sept. 2024

fn = expand_wildcard(fn);
if isempty(fn)
    % disp('No files found.');
    fprintf(' No files found \r')
    fprintf(['   dive ',num2str(0,'%0.4i')])
    N = [];
    return
end
savefile = (nargout==0); % if no output arguments, just save (return nothing)

N = {};
if ~iscell(fn),
    N = Nortek_to_mat_run(fn,varargin,savefile);
else
    % call recursively for each file of the list...
    for k=1:length(fn)
        % fprintf('%s...\n',fn{k});
        N = [N, Nortek_to_mat_run(fn{k},varargin,savefile)]; % may return a cell!
    end
end
if iscell(N) & length(N)==1,
    N = N{1};
    return
end

if nargout==0,
    clear N;
end
return;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
%   Actual reading is done here (single-file)
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function N = Nortek_to_mat_run(fn,ens,savefile)
% Process a single AD2CP file.
% Return (or save, if savefile==1) one or several N-structures, splitting on new config (or size?)
% Need to split Alt-plan as well!

% It does not seem practical to use memory mapping (unless the files become
% too large), because we are loading the whole file right away when doing
% the find(m.Data==165) search. Doesn't seem to be a way around it...
MEMMAP = 0; % memory map or direct load?

tt_ = @(x) uint32(x); % indexing type (uint32)
% tt_ = @(x) double(x); % indexing type (double)

% known IDs
IDs = {...
    hex2dec('15'), 'Burst';
    hex2dec('16'), 'Average';
    hex2dec('18'), 'IBurst';
    hex2dec('1C'), 'Echo';
    hex2dec('A0'), 'Text'; % "Text" but not a config
    hex2dec('FF'), 'Config'... % "Config" will be assigned a fake ID (0xFF)!
    }; 


if ~isempty(ens)
    % process only selected...
    ii = find(ismember(lower(IDs(:,2)), lower(ens)));
    %     % ... but be sure to include Text (config)
    %     ii = unique([ii, size(IDs,1)]);
    IDs = IDs(ii,:);
end


%
if MEMMAP
    % map the file to avoid loading
    m = memmapfile(fn);
else
    % just load the file, but make a fake structure m
    f = fopen(fn,'rb');
    if (f<0)
        fprintf('Error opening file: %s  \r',fn);
        fprintf(['   dive ',num2str(0,'%0.4i')])
        N = [];
        return
    end
    clear m;
    m.Data = fread(f,'*uint8');
    fclose(f);
end

% helper functions to read multi-byte integers
get16 = @(X,ii) uint16(X(ii))+256*uint16(X(ii+1));
get16s = @(X,ii) typecast(uint16(X(ii))+256*uint16(X(ii+1)),'int16');

get32 = @(X,ii) uint32(X(ii))+256*uint32(X(ii+1))+65536*uint32(X(ii+2))+16777216*uint32(X(ii+3));
get32s = @(X,ii) typecast(uint32(X(ii))+256*uint32(X(ii+1))+65536*uint32(X(ii+2))+16777216*uint32(X(ii+3)),'int32');
get32float = @(X,ii) typecast(uint32(X(ii))+256*uint32(X(ii+1))+65536*uint32(X(ii+2))+16777216*uint32(X(ii+3)),'single');



% look for the ensembles
ii = tt_(find(m.Data==165)); % 165=0xA5 is the "sync byte" -- this will likely cause the whole file to load!
ilast = find(ii>numel(m.Data)-10,1,'last');
ii(ilast:end) = [];

% but those can be spurios!
% check for header size and family signature bytes(could also verify checksum, but
% this seems to work just fine):
ii(m.Data(ii+1)~=10 | m.Data(ii+3)~=16) = [];
if isempty(ii)
    return;
end

% verify checksum lower byte
cs = mod(140 + sum(m.Data(ii+tt_([0:2:6])),2),256)-double(m.Data(ii+8)); % need to do it in double
ibad = find(cs~=0);
if length(ibad)>0,
    fprintf('  %d bad checksums\n',length(ibad));
    fprintf(['   dive ',num2str(0,'%0.4i')])
    ii(ibad) = [];
end
if isempty(ii)
  N=[];
    return;
end
% now, ii points to the start of all the ensembles

% extract record sizes:
sz = tt_(get16(m.Data,ii+4)+10); % add 10 header bytes



% ********* get rid of the broken records in the middle (check sz vs diff(ii))
ibad = (diff(ii)~=sz(1:end-1));
if sum(ibad)>0,
    % fprintf('%d bad record(s).\n',sum(ibad));
    ii(ibad) = [];
    sz(ibad) = [];
end

% get rid of the broken record at the end
ibad = ((ii+sz-1)>numel(m.Data));
if sum(ibad)>0, % can it ever be greater than one?
    fprintf('An incomplete record at the end.\r');
    fprintf(['   dive ',num2str(0,'%0.4i')])
    ii(ibad) = [];
    sz(ibad) = [];
end

% extract record IDs...
ID = m.Data(ii+2);
% special case: Config is a Text with string ID set to 0x10=16
ic = find(ID==hex2dec('A0') & m.Data(ii+10)==16);
ID(ic) = uint8(hex2dec('FF'));

iNonText = find(ID<160); % need to know which are non-text records


% extract the Alt-plan flag (+68 Status bit 16, or +70 bit 1)
plan = ii*0;
plan(iNonText) = bitget(m.Data(ii(iNonText)+10+70),1);

NPLANS = any(plan>0)+1; % if not all plan==0, we have 2 plans

% identify configuration changes (chunks) on config change
% ichunk = tt_(find(ID == hex2dec('A0'))); % this could be config OR text!
ichunk = tt_(find(ID == hex2dec('FF'))); 
ichunk = unique([1;ichunk]);

% merge chunks that don't have data
ig = find(diff(ichunk)>1);
ig = unique([1;ig+1]);
ichunk = ichunk(ig);

% check: config has the string ID (+11) set to 0x10=16
% ichunk( m.Data(ii(ichunk)+10)~=16 ) = [];
ichunk = unique([1;ichunk;length(ID)+1]);

NCHUNKS = length(ichunk)-1;
N = {};
for c = 1:NCHUNKS
    for p=1:NPLANS
        for k=1:size(IDs,1)
            % get pointers to ensembles of this type, plan, and chunk
            
            ix = tt_(find(ID==IDs{k,1} & plan==p-1));

            % ix = ix(within(ix,[ichunk(c) ichunk(c+1)-1]));
            ix = ix(ix>=ichunk(c) & ix<=ichunk(c+1)-1);
            
            if isempty(ix),
                % this ensemble is not present
                continue
            end
            % fprintf('CHUNK: %d/%d, PLAN: %d/%d, Ensemble: %s (%d records)... ',c,NCHUNKS,p,NPLANS,IDs{k,2},length(ix));
            if IDs{k,1}<hex2dec('A0') % anything but tex/config
                % this is not text/config
                
                % in this processing scheme, ensemble size cannot change within a
                % chunk. Check:
                if length(unique(sz(ix)))>1,
                    ibad = find(sz(ix)~=median(sz(ix)));
                    fprintf('Ensemble size changes! Ignore %d outliers.\r',length(ibad));
                    fprintf(['   dive ',num2str(0,'%0.4i')])
                    ix(ibad) = [];
                end
                
                iii = ii(ix);
                %% configuration bits will tell us whether Velocity/Amplitude/Correlation data are included
                cfg = m.Data(iii+10+2); % cfg LSB
                hasVel = bitget(cfg,5+1);  % these should not ever change within a file!
                hasAmp = bitget(cfg,6+1);
                hasCor = bitget(cfg,7+1);
                
                cfg = m.Data(iii+10+3); % cfg MSB
                %         hasAlt = bitget(cfg,8-8+1); % Altimeter
                %         hasAltRaw = bitget(cfg,9-8+1); % Raw altimeter
                %         hasAST = bitget(cfg,10-8+1); % ???
                hasEcho = bitget(cfg,11-8+1); % Echo Sounder
                hasAHRS = bitget(cfg,12-8+1);
                
                %% timing ?
                iid = iii+10+8;
                len = 8; % 8 bytes (y,m,d,h,m,s + 2 bytes for microseconds)
                iid = (iid'+tt_(0:len-1)'); iid=iid(:);
                %
                x = double(reshape(m.Data(iid),len,[]))';
                x(:,1) = x(:,1)+1900; % year
                x(:,2) = x(:,2)+1; % month
                d.Mtime = datenum(x(:,1:6))'; % convert everything except microseconds
                % add microseconds
                d.Mtime = d.Mtime + (x(:,7)+256*x(:,8))'*100/1e6/86400;
                %% +16 Soundspeed -- I always use 1500.
                d.Svel = single(get16s(m.Data,iii+10+16))'*0.1;
                %% +18 Temperature
                d.Temperature = single(get16s(m.Data,iii+10+18))'*0.01;
                %% +20 Pressure
                d.Pressure = single(get32(m.Data,iii+10+20))'*0.001;
                %% +24 Heading
                d.Heading = single(get16(m.Data,iii+10+24))'*0.01;
                %% +26 Pitch
                d.Pitch = single(get16s(m.Data,iii+10+26))'*0.01;
                %% +28 Roll
                d.Roll = single(get16s(m.Data,iii+10+28))'*0.01;
                
                
                if ~hasEcho(1)
                    %% +30 # of cells -- it cannot change without changing the size, so just
                    % take the first
                    d.NCells = mod(get16(m.Data,iii(1)+10+30),2^10);
                    %% +31 # of beams and coordinate system?
                    %        CYs = {'ENU','XYZ','BEAM','???'};
                    d.CY = unique(bitand(m.Data(iii + 10+31),uint8(12))/4+1)'; % coord system IDs
                    
                    % # of beams -- it cannot change without changing the size, so just
                    % take the first
                    d.NBeams = bitand(m.Data(iii(1) + 10+31),uint8(240))'/16; % # of beams
                else
                    % echo cell # are elsewhere...
                    d.NCells = get16(m.Data,iii(1)+10+30);
                end
                
                %% +32 Cell Size -- should not change
                d.CellSize = get16(m.Data,iii+10+32);
                u = unique(d.CellSize);
                if length(u)>1,
                    warning('Cell size varies?! Use most common.')
                    u = median(d.CellSize);
                end
                d.CellSize = single(u)'*1e-3; % m
                %% +34 BlankingDistance
                if ~hasEcho(1)
                    d.BlankingDistance = get16(m.Data,iii+10+34)';
                    u = unique(d.BlankingDistance);
                    if length(u)>1,
                    warning('Blanking varies?! Use most common.')
                    u = median(d.BlankingDistance);
                end
                    d.BlankingDistance = single(u)'*1e-2; % m ***NB: given in cm for regular ensembels...
                else
                    d.BlankingDistance = single(unique(get16(m.Data,iii+10+34)))'*1e-3; % m ***... but in mm for Echo (Sven confirms)
                end
                %% +36 Nominal Correlation
                d.NominalCorr = unique(m.Data(iii+10+36))'; % %
                %% +37 Temperature pressure sensor -- not interested
                %% +38 Battery
                d.Battery = get16(m.Data,iii+10+38)'; % in units of dV = 0.1V
                %% +40 Magnetometer x/y/z
                d.Magnetometer(1,:) = get16s(m.Data,iii+10+40)'; % counts
                d.Magnetometer(2,:) = get16s(m.Data,iii+10+42)'; % counts
                d.Magnetometer(3,:) = get16s(m.Data,iii+10+44)'; % counts
                %% +46 Accelerometer x/y/z
                d.Accelerometer(1,:) = single(get16s(m.Data,iii+10+46))'/16384; % g
                d.Accelerometer(2,:) = single(get16s(m.Data,iii+10+48))'/16384; % g
                d.Accelerometer(3,:) = single(get16s(m.Data,iii+10+50))'/16384; % g
                %% +52 Ambiguity vel.
                scale = 10.^single(typecast(m.Data(iii+10+58),'int8')); % Scale *does* change!
                amb = single(get16(m.Data,iii+10+52));
                % ambiguity velocities are all the same (supposedely, but have different scalings)
                % so pick the one with the smallest scale (it has most significant digits)
                im = find(scale==min(scale));
                d.AmbiguityVel = unique(amb(im).*scale(im))';
                %% +54 Beam mapping -- not interested
                d.Beam_map = get16(m.Data,iii+10+54)'; % best interpreted in hex: 0x421 means beams 1,2, and 4             
                %% +56 Transmit energy -- not interested
%                 d.Transmit_energy = get16(m.Data,iii+10+56)';
                %% +58 Velocity scaling (used above)
                %% +59 Power level -- not interested
                %% +60 Magnetometer temp -- not interested
                %% +62 RTC temp -- not interested
                %% +64 Error
                d.Error = get16(m.Data,iii+10+64)';
                %% +66 Status0 (processor load)
                d.Status0 = get16(m.Data,iii+10+66)';
                %% +68 Status (and extract some useful info)
                d.Status = get32(m.Data,iii+10+68)';
                d.zUP = mean(mod(d.Status/2^25,2^3)==4)>0.5; % XUP = 1, XDOWN =2, ZUP = 4, ZDOWN = 5
                if hasEcho(1),
                    d.EchoIDX = mod(d.Status/2^12,2^3); % Echogram index
                end
                %% +72 EnsembleCounter ?
                d.EnsembleCount = get32(m.Data,iii+10+72)';
                %% +76 Velocity data
                iid = iii+10+76;
                if hasVel(1)
                    len = 2*double(d.NBeams)*double(d.NCells); %
                    iix = (iid'+tt_(0:2:len-1)'); iix=iix(:);
                    %
                    %             x = uint16(m.Data(iix))'; % need to interpret as int16 (NOT uint16!)
                    %             x = single(typecast(x(1:2:end)+256*x(2:2:end),'int16'));
                    x = single(get16s(m.Data,iix))'; % signed int16
                    x = reshape(x,d.NCells,d.NBeams,length(iii));
                    x(x==-32768) = NaN;
                    d.Vel = permute(x,[1 3 2]).*scale'; % Whether this is BEAM of ENY, depends on CY!..
                    % advance the data pointer:
                    iid = iid + len;
                else
                    %             d.Vel = nan(d.NCells,length(iii),d.NBeams,'single');
                end
                %% +??? Amplitude data
                if hasAmp(1),
                    len = double(d.NBeams)*double(d.NCells); %
                    iix = (iid' + tt_(0:len-1)'); iix=iix(:);
                    %
%                     x = single(m.Data(iix))'*0.5; % 0.5 dB/count
                    x = uint8(m.Data(iix))'; % 0.5 dB/count
                    x = reshape(x,d.NCells,d.NBeams,length(iii));
                    d.Amp = permute(x,[1 3 2]);
                    % advance the data pointer:
                    iid = iid + len;
                else
                    d.Amp = [];
                    %             d.Amp = nan(d.NCells,length(iii),d.NBeams,'single');
                end
                %% +??? Correlation data
                if hasCor(1),
                    len = double(d.NBeams)*double(d.NCells); %
                    iix = (iid' + tt_(0:len-1)' ); iix=iix(:);
                    %
                    x = uint8(m.Data(iix))';
                    x = reshape(x,d.NCells,d.NBeams,length(iii));
                    d.Cor = permute(x,[1 3 2]);
                    % advance the data pointer:
                    iid = iid + len;
                else
                    d.Cor = [];
                    %             d.Cor = nan(d.NCells,length(iii),d.NBeams,'single');
                end
                
                %         % Altimeter distance...
                %         % ??
                %         iid = iid+4;
                %         % Altimeter quality...
                %         % ??
                %         iid = iid+2;
                %         % Altimeter Status...
                %         % ??
                %         iid = iid+2;
                %
                % AST?
                %% +??? Echo data
                if hasEcho(1)
                    len = 2*tt_(d.NCells); %
                    iix = (iid' + tt_(0:2:len-1)'); iix=iix(:);
                    %x = single(get16(m.Data,iix))'*0.01; %dB/count
                    x = get16(m.Data,iix)'; % keep in "mB"
                    x = reshape(x,d.NCells,length(iii));
                    d.Echo = x;
                    % advance the data pointer:
                    iid = iid + len;
                else
                    %             d.Echo = nan(d.NCells,length(iii),d.NBeams,'single');
                end
                if hasAHRS(1)
                    %% 9x4=36 bytes rotation matrix (order: M11,M12,M13, M21, etc.)
                    len = 4*9; %
                    iix = (iid' + tt_(0:4:len-1)'); iix=iix(:);
                    x = single(get32float(m.Data,iix))'; % float
                    x = reshape(x,9,length(iii));
                    d.AHRSRotationMatrix = x;
                    % advance the data pointer:
                    iid = iid + len;
                    %% 4x4=16 bytes quaternions
                    len = 4*4; %
                    iix = (iid' + tt_(0:4:len-1)'); iix=iix(:);
                    x = single(get32float(m.Data,iix))'; % float
                    x = reshape(x,4,length(iii));
                    d.AHRSQaternion = x;
                    % advance the data pointer:
                    iid = iid + len;
                    % 3x4=12 bytes AHRS gyro, degrees per second
                    len = 3*4; %
                    iix = column(iid' +tt_(0:4:len-1)');
                    x = single(get32float(m.Data,iix))'; % float
                    x = reshape(x,3,length(iii));
                    d.AHRSGyro = x;
                    % advance the data pointer:
                    iid = iid + len;
                else
                    
                end
                %%
                % we can calculate the range here
                d.Range = d.BlankingDistance + d.CellSize*single(1:d.NCells)'; % NB: the first cell is at CellSize past BlankingDistance not CellSize/2!
                
                % check - size(2) of all fields should be either 1 or the same as Mtime
                n = length(d.Mtime);
                % for_each_field d 'if size(*,2)>1 && size(*,2)~=n; disp("$ is not a scalar?!");end'
                d.RecSize = sz(ix(1)); % save the data record size - will use to merge records
                
                % SAVE
                if savefile,
                    [pth,ff] = fileparts(fn);
                    % Chunk
                    if NCHUNKS>1
                        s_ch = ['-',num2str(c)];
                    else
                        s_ch = '';
                    end
                    % plan
                    if p>1,
                        s_pl = '1';
                    else
                        s_pl = '';
                    end
                    
                    
                    ff = fullfile(pth,[ff,s_ch,'_',IDs{k,2},s_pl]);
                    
                    fprintf('Saving %s\n',ff);
                    save(ff,'-struct','d');
                else
                    N{NPLANS*(c-1)+p}.(IDs{k,2}) = d;
                end
                clear d;
            elseif IDs{k,1}==255
                %%  Config
                % each record is considered unique
                d = [];
                for v=1:length(ix)
                    iix = ix(v);
                    szx = sz(iix);
                    iii = ii(iix);
                    s = char(m.Data(iii+[0:szx-1])');
                    d(v).raw = s(12:end); % save the raw text (without ID)
                    d(v).FWID = uint8(s(11));
                    s = s(11+1:end); % skip the header and the FWRITE ID
                    % change double to single quotes
                    s(s=='"') = '''';
                    % process line-by-line
                    il = [1, find(s==10)+1];
                    
                    for l=1:length(il)-1
                        sl = s(il(l):(il(l+1)-3));
                        [nm,sl] = strtok(sl,',');
                        if strncmp(nm,'GET',3)
                            nm = nm(4:end);
                        elseif strncmp(nm,'ID',2)
                            nm = nm;
                        else
                            continue; % not interested
                        end
                        % now, nm is the structure name. make it parse the values
                        % (some may be overwritten, but I don't care)
                        sl = strrep(sl,',',[';d(v).',nm,'.']);
                        sl = [sl(2:end),';'];
                        try
                            eval(sl);
                        catch
                            error('Error evaluating: %s',sl);
                        end
                    end
                end
                if savefile
                    % just save
                    [pth,ff] = fileparts(fn);
                    % Chunk
                    if NCHUNKS>1
                        s_ch = ['-',num2str(c)];
                    else
                        s_ch = '';
                    end
                    
                    
                    ff = fullfile(pth,[ff,s_ch,'_Config']);
                    fprintf('Saving %s... ',ff);
                    Config = d;
                    save(ff,'Config');
                    clear Config
                else
                    N{NPLANS*(c-1)+p}.Config = d;
                end
                clear d;
            else
                % text
                d = [];
                for v=1:length(ix)
                    iix = ix(v);
                    szx = sz(iix);
                    iii = ii(iix);
                    s = char(m.Data(iii+[0:szx-1])');
                    d(v).Text = s(12:end); % save the raw text (without ID)
                    d(v).FWID = uint8(s(11));
                end
                if savefile
                    % just save
                    [pth,ff] = fileparts(fn);
                    % Chunk
                    if NCHUNKS>1
                        s_ch = ['-',num2str(c)];
                    else
                        s_ch = '';
                    end
                    
                    
                    ff = fullfile(pth,[ff,s_ch,'_Text']);
                    fprintf('Saving %s... ',ff);
                    Text = d;
                    save(ff,'Text');
                    clear Text
                else
                    N{NPLANS*(c-1)+p}.Text = d;
                end
                clear d;
            end
            % fprintf('Done.\n');
        end
    end
end

N{1}.Average.time =  (N{1}.Average.Mtime-datenum(1970,1,1))*86400;
N{1}.Average = rmfield(N{1}.Average,'Mtime');
