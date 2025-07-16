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

function[data, fileinfo, attributes]=read_netcdf(file_nc, vars, flag)
% Load using Matlab's built-in NETCDF
%
% [data, fileinfo, attributes]=read_netcdf(file_nc, vars)
%
% Luc Rainville, April 2011


if nargin<3
  flag = 2;
end

ncid = netcdf.open(file_nc,'NC_NOWRITE');
% [numdims,nvars,natts] = netcdf.inq(ncid);



% Explore the Contents
[~,nvars,natts] = netcdf.inq(ncid);
if nvars==0
  data=[];
  fileinfo=[];
  attributes=[];
  return
end

% Get Global File Information
if natts==0
  fileinfo=[];
else
  for ii = 0:natts-1
    fieldname = netcdf.inqAttName(ncid, netcdf.getConstant('NC_GLOBAL'), ii);
    %if ~(strcmp(fieldname,'summary') | strcmp(fieldname,'references'))
    fieldname_label = fieldname;
    fieldname_label(fieldname_label== ' ')='_';
    if fieldname_label(1)~='_'
      fileinfo.(fieldname_label) = netcdf.getAtt(ncid,netcdf.getConstant('NC_GLOBAL'), fieldname );
    %end
    end
  end
end


% Get the Data
attributes = struct();
for ii = 1:nvars% Get raw data
  [name, ~, ~, natts] = netcdf.inqVar(ncid,ii-1);
  name_label = name;
  name_label(name_label== ' ')='_';
  % Get Variable Attributes
  for jj = 1:natts
    fieldname = netcdf.inqAttName(ncid, ii-1, jj-1);
    fieldname_label = fieldname;
    fieldname_label(fieldname_label== ' ')='_';
    if strcmp(fieldname_label(1),'_')
      fieldname_label=fieldname_label(2:end);
    end
    attributes.(name_label).(fieldname_label) = netcdf.getAtt(ncid, ii-1, fieldname );
  end
  if nargin>=2
    if sum(strcmp(name_label,vars))==1
      data_tmp = netcdf.getVar(ncid,ii-1);
      if ~ischar(data_tmp)
        data_tmp(data_tmp>1d30)=NaN;
      end
      if flag==2
        eval(['data.',name_label,' = double(squeeze(data_tmp));'])
      else
        eval(['data.',name_label,' = squeeze(data_tmp);'])
      end
      clear data_tmp
    end
  else  % keep everything.
    data_tmp = netcdf.getVar(ncid,ii-1);
    if ~ischar(data_tmp) && ~isstring(data_tmp)
      data_tmp(data_tmp>1d30)=NaN;
    end
    % data_tmp(data_tmp>1d34)=NaN;
    if flag==2
      eval(['data.',name,' = double(squeeze(data_tmp));'])
    else
      eval(['data.',name,' = squeeze(data_tmp);'])
    end
    clear data_tmp
  end
end


netcdf.close(ncid);
clear ncid

% Make FillValue NaN
names = fieldnames(data);
for n=1:length(names)

  if isfield(attributes,names{n})
    tmp = eval(['attributes.',names{n}]);
    if isfield(tmp,'FillValue')
      data.(names{n})(data.(names{n})==tmp.FillValue)=NaN;
    end
  end
end


% if length(vars)==1
%   data = eval(['data.',vars{1}]);
% end
