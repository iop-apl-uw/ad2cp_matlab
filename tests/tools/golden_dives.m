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

function dives = golden_dives()
% golden_dives - the example dives the golden stage outputs are made from (make_goldens.m, TestStages.m)
%
% One row a dive: sg, mission, dive, {profiles, raw} directories under data_example, up-looking, max_z.
% sg258_Shilshole_05Apr25 and the RIOT dives have no raw data, so they have realtime stages only; sg197_RIOT_Aug26's
% realtime data comes in glider (XYZ) coordinates.
dives = {
  219, 'SMODE1',            275, {'sg219_SMODE1/profiles', 'sg219_SMODE1/scicon'},                       1, 1000
  265, 'Shilshole_Jul24',     5, {'sg265_Shilshole_Jul24/profiles', 'sg265_Shilshole_Jul24/scicon'},     0, 1000
  258, 'Shilshole_05Apr25',   2, {'sg258_Shilshole_05Apr25/profiles', 'sg258_Shilshole_05Apr25/scicon'}, 1, 1000
  196, 'RIOT_Mar26',          9, {'sg196_RIOT_Mar26/profiles', 'sg196_RIOT_Mar26/scicon'},               1, 1000
  197, 'RIOT_Aug26',          8, {'sg197_RIOT_Aug26/profiles', 'sg197_RIOT_Aug26/scicon'},               1, 1000
};
end
