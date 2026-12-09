# Trove Diary Docker Images

Docker images created for the [Trove](https://diary.martinmccaffery.com/) diary-writing project

These images are intended to speed up and render more consistent the deployment of short programming tasks - such as running integration tests, or CI/CD steps - in different languages. They come pre-installed with:
- relevant language-specific packages where appropriate, and
- [Dojo](https://github.com/kudulab/dojo), a system for cleanly running ephemeral [Docker](https://docs.docker.com/install/) containers

## Images

The images provided by this repository can be found on [DockerHub](https://hub.docker.com/):
- [trove-r-base](https://hub.docker.com/repository/docker/trovediary/trove-r-base/), an [R](https://www.r-project.org/) image with all [packages](package-list.r) required for Trove installed
- [trove-r-dojo](https://hub.docker.com/repository/docker/trovediary/trove-r-dojo/), simply [trove-r-base](Dockerfile-trove-r-base) with [Dojo](https://github.com/kudulab/dojo), the AWS CLI and the Session Manager plugin installed on top
- [trove-r-lambda](https://hub.docker.com/repository/docker/trovediary/trove-r-lambda/), R and the [R API's packages](package-list.lambda.r) on the AWS Lambda base image, for Trove's R API
- [trove-node-dojo](https://hub.docker.com/repository/docker/trovediary/trove-node-dojo/), a [node.js](https://nodejs.org/)-capable image with [Dojo](https://github.com/kudulab/dojo)
- [tex-dojo](https://hub.docker.com/repository/docker/trovediary/tex-dojo/), a [LaTeX](https://www.latex-project.org/) image (Ubuntu's `texlive-full`) with [Dojo](https://github.com/kudulab/dojo) installed on top

- [trove-composite](https://hub.docker.com/repository/docker/trovediary/trove-composite/), a _pair_ of combined images, tagged as `circleci-<hash>` or `dojo-<hash>`, with most of the above installed in the following order:
  1. _[circleci-,dojo-]_ `R` as per [trove-r-base](Dockerfile-trove-r-base)
  1. _[circleci-,dojo-]_ `node.js` as per [trove-node-base](Dockerfile-trove-node-base)
  1. _[circleci-,dojo-]_ `ansible`, `terraform` and `aws` as per [composite-misc](Dockerfile-composite-misc)
  1. _[circleci-,~dojo-~]_ Various [CircleCI-recommended](https://github.com/CircleCI-Public/cimg-base/blob/main/26.04/Dockerfile) tools as per [composite-circleci](Dockerfile-composite-circleci)
  1. `dojo`
    - _[circleci-,~dojo-~]_ Simply a [fake binary](docker-composite/fake_dojo.sh) which ignores the command
    - _[~circleci-~,dojo-]_ Standard `dojo` as per [r-dojo](Dockerfile-trove-r-dojo)
  1. _[circleci-,dojo-]_ `terraform` modules as per [composite-final](Dockerfile-composite-final), installed on both the above images

## Usage
This repository is for generating images. Full details on the process of generating, testing and deploying them can be found in the [CircleCI](https://app.circleci.com/pipelines/github/mm689/trove-docker) [workflow spec](.circleci/config.yml). The main elements of these are:

To build local images:
- `make build` or `make build-docker-<image name>`

To verify locally built images:
- `make test-docker-<image name>`

To retrieve updates to the list of R packages to pre-install:
- `make dependencies-get-updates`

To prepare a commit of updated package lists and docker image pins for the main [Trove](https://github.com/mm689/trove) repository (CI pushes it; locally it's left in the throwaway `./trove` clone for inspection):
- `make dependencies-push-updates`


## Notes on updates

### Terraform plugin caching

`terraform` is somewhat picky when it comes to using plugins from the shared plugin cache. It is likely to be necessary to do the following in order to ensure these are used with an updated image:

1. Update the provider versions and their sha256 checksums in [`Dockerfile-composite-final`](Dockerfile-composite-final)
1. Build the image containing Terraform, e.g. with `make docker-build-composite`
1. Delete the relevant [`.terraform.lock.hcl`](docker-composite/.terraform.lock.hcl) file entirely
1. Comment out the `null` provider section of [`terraform.test.tf`](docker-composite/terraform.test.tf)
1. Run `make test-docker-composite` to generate a `.terraform.lock.hcl` with hashes based on the Docker-installed plugin versions
1. Uncomment the `null` provider section of [`terraform.test.tf`](docker-composite/terraform.test.tf)
1. (Optional) Run `make terraform-update-lockfile` to generate other hashes.
    - These hashes are only relevant when running `terraform` outside this Docker image, e.g. in other projects
1. Copy the `.terraform.lock.hcl` file - or any relevant provider portions of it - to any projects this Docker image is to be used for.