#!/bin/bash -e

# Store in the dependent repository an upgraded commit's tag

rm -rf trove
if [[ -n "$GIT_IDENTITY_TROVE" ]]; then
  # CircleCI holds a deploy key per repo, so name the one for trove.
  ssh-agent bash -c "ssh-add $GIT_IDENTITY_TROVE && git clone --depth 1 git@github.com:mm689/trove.git trove"
else
  git clone --depth 1 git@github.com:mm689/trove.git trove
fi

CURRENT_COMMIT=$(git rev-parse HEAD)
here=$(pwd)

# Remove any comments etc. in our version of the R package list.
sed -E '/^(#|$)/d' package-list.r >trove/package-list.new.r

cd trove

# Replace git commit hashes (and any old digests) with the current commit's
for f in dkr/* .circleci/config.yml; do
  # NB for loop is necessary as 'sed -i' behaviour varies between Linux and OSX
  mv $f $f.bak
  sed -E \
  "s~(trovediary/((diary|trove)-)?[a-z-]+):([a-z]+-)?([a-f0-9]{40})(@sha256:[a-f0-9]{64})?~\1:\4$CURRENT_COMMIT~g" \
  $f.bak >$f
  rm $f.bak
done

# Pin each image by digest too, so a re-pushed tag can't change what trove runs.
refs=$(grep -rhoE "trovediary/[a-z-]+:([a-z]+-)?$CURRENT_COMMIT" dkr .circleci/config.yml | sort -u)
if [[ -z "$refs" ]]; then
  echo "Found no images to pin in trove" >&2
  exit 1
fi
for ref in $refs; do
  digest=$("$here/image-digest.sh" "$ref")
  # In CI, the digest must be the one this pipeline's push job recorded.
  recorded="$here/digests/$(echo "$ref" | tr '/:' '__')"
  if [[ -f "$recorded" && "$(cat "$recorded")" != "$digest" ]]; then
    echo "$ref has changed since it was pushed" >&2
    exit 1
  elif [[ ! -f "$recorded" && "$1" == "--ci" ]]; then
    echo "No digest was recorded when $ref was pushed" >&2
    exit 1
  fi
  for f in dkr/* .circleci/config.yml; do
    mv $f $f.bak
    sed "s~$ref~$ref@$digest~g" $f.bak >$f
    rm $f.bak
  done
done

# Work out where the package list is in package-list.r
mv package-list.r package-list.orig.r
package_list_start=$(grep --fixed -n " c(" package-list.orig.r | cut -d: -f1)
package_list_end=$(grep -n ")$" package-list.orig.r | cut -d: -f1)

# Replace only the package list within the R file.
head -n $(( $package_list_start - 1 )) package-list.orig.r >package-list.r
cat package-list.new.r >>package-list.r
tail -n +$(( $package_list_end + 1 )) package-list.orig.r >>package-list.r

# Remove packages from package-list.extra.r now they're in package-list.r
mv package-list.extra.r package-list.extra.orig.r
sed -E "s/c\(.+\)/c()/" package-list.extra.orig.r >package-list.extra.r

rm package-list.orig.r package-list.extra.orig.r package-list.new.r

# Make the commit, unless a rerun finds trove already up to date
git add .
if git diff --cached --quiet; then
  echo "trove already uses these images" >&2
  exit 0
fi
git commit -m "[Automatic] Upgrade versions of docker images"

if [[ "$1" == "--ci" ]]; then
    if [[ -n "$GIT_IDENTITY_TROVE" ]]; then
        ssh-agent bash -c "ssh-add $GIT_IDENTITY_TROVE && git push origin"
    else
        git push origin
    fi
fi

cd ~-
