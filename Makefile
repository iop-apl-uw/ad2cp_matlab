# ad2cp_matlab tests - MATLAB on the PATH, or e.g. make test MATLAB=/Applications/MATLAB_R2023b.app/bin/matlab
MATLAB ?= matlab

.PHONY: test goldens

# Every test, with a coverage report in tests/results/
test:
	$(MATLAB) -batch "addpath('tests'); run_tests"

# Regenerates the golden stage outputs in tests/golden/ (when a change to the processing is meant)
goldens:
	$(MATLAB) -batch "addpath('tests', 'tests/tools'); make_goldens"
