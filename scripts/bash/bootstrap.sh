#!/usr/bin/env bash
# Bootstrap Terraform state backend (S3 + DynamoDB) before first apply
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-us-east-1}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET_NAME="terraform-state-${ACCOUNT_ID}-${REGION}"
TABLE_NAME="terraform-state-lock"

echo "=== Landing Zone Terraform Bootstrap ==="
echo "Account : $ACCOUNT_ID"
echo "Region  : $REGION"
echo "Bucket  : $BUCKET_NAME"
echo ""

# Create S3 state bucket
if aws s3api head-bucket --bucket "$BUCKET_NAME" 2>/dev/null; then
  echo "[OK] State bucket already exists: $BUCKET_NAME"
else
  echo "[+] Creating state bucket..."
  aws s3api create-bucket \
    --bucket "$BUCKET_NAME" \
    --region "$REGION" \
    $([[ "$REGION" != "us-east-1" ]] && echo "--create-bucket-configuration LocationConstraint=$REGION")

  aws s3api put-bucket-versioning \
    --bucket "$BUCKET_NAME" \
    --versioning-configuration Status=Enabled

  aws s3api put-bucket-encryption \
    --bucket "$BUCKET_NAME" \
    --server-side-encryption-configuration '{
      "Rules": [{
        "ApplyServerSideEncryptionByDefault": {"SSEAlgorithm": "aws:kms"},
        "BucketKeyEnabled": true
      }]
    }'

  aws s3api put-public-access-block \
    --bucket "$BUCKET_NAME" \
    --public-access-block-configuration \
      "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

  echo "[OK] State bucket created and configured."
fi

# Create DynamoDB lock table
if aws dynamodb describe-table --table-name "$TABLE_NAME" --region "$REGION" 2>/dev/null; then
  echo "[OK] DynamoDB lock table already exists: $TABLE_NAME"
else
  echo "[+] Creating DynamoDB lock table..."
  aws dynamodb create-table \
    --table-name "$TABLE_NAME" \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region "$REGION" \
    --tags Key=ManagedBy,Value=Bootstrap Key=Purpose,Value=TerraformStateLock

  aws dynamodb wait table-exists --table-name "$TABLE_NAME" --region "$REGION"
  echo "[OK] DynamoDB lock table created."
fi

echo ""
echo "=== Bootstrap Complete ==="
echo ""
echo "Update terraform/environments/prod/main.tf backend block:"
echo "  bucket         = \"$BUCKET_NAME\""
echo "  dynamodb_table = \"$TABLE_NAME\""
echo "  region         = \"$REGION\""
echo ""
echo "Then run: terraform init"
