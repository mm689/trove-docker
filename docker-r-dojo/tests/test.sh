#!/bin/bash -e
set -o errexit

# Check the script can generate what it needs to
$(dirname $0)/test.r

echo "Checking all R packages can be loaded..."
# The lambda image is Amazon Linux (yum/microdnf); the others are Ubuntu.
LAMBDA_FLAG="$( (command -v yum || command -v microdnf) >/dev/null && echo "--lambda" || echo "")"
./package-install.r --validate $LAMBDA_FLAG

echo -n "Checking error messages are in English... "
Rscript -e 'intentional.typo()' 2>&1 | grep -q "could not find function"
echo "success!"
