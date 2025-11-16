#!/bin/bash

set -e
set -a
source .env
set +a

echo "🔄 Actualizando función Lambda..."

cd dist/lambda
zip -q -r function.zip . -x "*.map"
cd ../..

awslocal lambda update-function-code \
  --function-name $AWS_FUNCTION_NAME \
  --zip-file fileb://dist/lambda/function.zip >/dev/null

echo "✓ Lambda actualizada"
