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

classdef TestExpandWildcard < Ad2cpTestCase
  % expand_wildcard - expands * and ? in any part of a path to the files and folders that exist

  properties
    Dir
  end

  methods (TestMethodSetup)
    function make_tree(tc)
      % sc0275a/ad2cp.dao, sc0275b/ad2cp.dao, sc0276a/ (empty), notes.txt
      tmp = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
      tc.Dir = tmp.Folder;
      for name = {'sc0275a', 'sc0275b', 'sc0276a'}
        mkdir(fullfile(tc.Dir, name{1}));
      end
      for name = {'sc0275a', 'sc0275b'}
        fclose(fopen(fullfile(tc.Dir, name{1}, 'ad2cp.dao'), 'w'));
      end
      fclose(fopen(fullfile(tc.Dir, 'notes.txt'), 'w'));
    end
  end

  methods (Test)
    function folder_wildcard(tc)
      p = expand_wildcard([tc.Dir, '/sc0275*/ad2cp.dao']);
      tc.verifyEqual(p, {[tc.Dir, '/sc0275a/ad2cp.dao']; [tc.Dir, '/sc0275b/ad2cp.dao']});
    end

    function folder_without_the_file(tc)
      tc.verifyEmpty(expand_wildcard([tc.Dir, '/sc0276*/ad2cp.dao']));
    end

    function file_wildcard(tc)
      tc.verifyEqual(expand_wildcard([tc.Dir, '/*.txt']), {[tc.Dir, '/notes.txt']});
    end

    function question_mark_not_expanded(tc)
      % As it is: ? is taken for a wildcard, but dir doesn't expand it, so nothing matches
      tc.verifyEmpty(expand_wildcard([tc.Dir, '/sc027?a/ad2cp.dao']));
    end

    function no_wildcard_kept_as_is(tc)
      % Without a wildcard the name comes back whether or not it exists
      tc.verifyEqual(expand_wildcard([tc.Dir, '/missing.dao']), {[tc.Dir, '/missing.dao']});
    end

    function cell_input(tc)
      p = expand_wildcard({[tc.Dir, '/sc0275a/ad2cp.dao'], [tc.Dir, '/*.txt']});
      tc.verifyEqual(p, {[tc.Dir, '/sc0275a/ad2cp.dao']; [tc.Dir, '/notes.txt']});
    end
  end
end
