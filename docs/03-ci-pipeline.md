# CI pipeline

## What the scripts do

- `build.sh`: Validates execution environment prerequisites, runs ShellCheck analysis on Bash scripts, and ensures core repository files exist.
- `test.sh`: Performs automated sanity checks verifying file existence, executable permissions, and required documentation headers.

## The failure the pipeline caught

I intentionally removed the main heading from the `README.md` file to test the quality gate, and the pipeline failed with exit code 1 at the test script step. The corresponding [failed run](https://github.com/tommyullberg/DevOps-ITHS/actions/runs/37791288930) can be viewed here.
