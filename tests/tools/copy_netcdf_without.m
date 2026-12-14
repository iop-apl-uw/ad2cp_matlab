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

function copy_netcdf_without(src, dst, drop)
% copy_netcdf_without - copies a netCDF file, leaving out some variables (for tests of missing inputs)
%
%   copy_netcdf_without(src, dst, drop)
%
%   src  - netCDF file to copy
%   dst  - the copy (overwritten)
%   drop - variable names to leave out (cell array); a name ending in '*' drops every variable starting
%          with what comes before it (e.g. 'ad2cp_*')
%
% The values are copied as stored (netcdf.getVar/putVar), so fill values and types are unchanged.
drop = cellstr(drop);
info = ncinfo(src);
names = {info.Variables.Name};
keep = true(size(names));
for k = 1:length(drop)
  if endsWith(drop{k}, '*')
    keep = keep & ~startsWith(names, drop{k}(1:end-1));
  else
    keep = keep & ~strcmp(names, drop{k});
  end
end
info.Variables = info.Variables(keep);
if exist(dst, 'file')
  delete(dst);
end
ncwriteschema(dst, info);

src_id = netcdf.open(src, 'NC_NOWRITE');
dst_id = netcdf.open(dst, 'NC_WRITE');
for name = names(keep)
  data = netcdf.getVar(src_id, netcdf.inqVarID(src_id, name{1}));
  if ~isempty(data)
    netcdf.putVar(dst_id, netcdf.inqVarID(dst_id, name{1}), data);
  end
end
netcdf.close(src_id);
netcdf.close(dst_id);
end
