# scripts

`bootstrap.sh` is what `make bootstrap` runs ([bootstrap](../bootstrap/README.md)): it applies `deploy/bootstrap` after showing its plan, moves a first run's state into the bucket that run created, sets the GitHub repository variables the workflows read, and creates the GitHub environment `prod` if it is missing.

Pointing the capture jobs at an image is not a script: the release workflow does it ([workflows](../../.github/workflows/README.md#the-release)), and undoing a release is the same workflow run on the earlier commit.
