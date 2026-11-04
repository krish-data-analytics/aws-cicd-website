#!/usr/bin/env bash
# One-time AWS setup. Run inside AWS CloudShell (the >_ icon in the AWS console).
# It does: bucket policy, CloudFront home page + HTTPS redirect, IAM user for GitHub.
set -euo pipefail

BUCKET="krish-bhatia-website-2026"
REGION="ap-southeast-2"
DIST="E15GW0BGBPX8W1"
USER_NAME="github-actions-deployer"
POLICY_NAME="github-deploy-policy"

ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
echo "Account: $ACCOUNT"

echo "1/4 Checking the CloudFront distribution..."
aws cloudfront get-distribution --id "$DIST" --query 'Distribution.Status' --output text

echo "2/4 Setting the private bucket policy (CloudFront only)..."
aws s3api put-public-access-block --bucket "$BUCKET" --region "$REGION" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
cat > /tmp/bucket-policy.json << POLICY
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowCloudFrontServicePrincipal",
      "Effect": "Allow",
      "Principal": { "Service": "cloudfront.amazonaws.com" },
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::${BUCKET}/*",
      "Condition": {
        "StringEquals": {
          "AWS:SourceArn": "arn:aws:cloudfront::${ACCOUNT}:distribution/${DIST}"
        }
      }
    }
  ]
}
POLICY
aws s3api put-bucket-policy --bucket "$BUCKET" --region "$REGION" --policy file:///tmp/bucket-policy.json

echo "3/4 Setting home page = index.html and HTTP -> HTTPS redirect..."
aws cloudfront get-distribution-config --id "$DIST" > /tmp/cfg.json
ETAG=$(jq -r '.ETag' /tmp/cfg.json)
jq '.DistributionConfig
    | .DefaultRootObject = "index.html"
    | .DefaultCacheBehavior.ViewerProtocolPolicy = "redirect-to-https"' /tmp/cfg.json > /tmp/newcfg.json
aws cloudfront update-distribution --id "$DIST" --if-match "$ETAG" \
  --distribution-config file:///tmp/newcfg.json > /dev/null

echo "4/4 Creating the IAM user for GitHub Actions..."
cat > /tmp/deploy-policy.json << POLICY
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "UploadToBucket",
      "Effect": "Allow",
      "Action": ["s3:PutObject", "s3:DeleteObject", "s3:ListBucket"],
      "Resource": ["arn:aws:s3:::${BUCKET}", "arn:aws:s3:::${BUCKET}/*"]
    },
    {
      "Sid": "ClearCache",
      "Effect": "Allow",
      "Action": "cloudfront:CreateInvalidation",
      "Resource": "arn:aws:cloudfront::${ACCOUNT}:distribution/${DIST}"
    }
  ]
}
POLICY
POLICY_ARN=$(aws iam create-policy --policy-name "$POLICY_NAME" \
  --policy-document file:///tmp/deploy-policy.json --query Policy.Arn --output text)
aws iam create-user --user-name "$USER_NAME" > /dev/null
aws iam attach-user-policy --user-name "$USER_NAME" --policy-arn "$POLICY_ARN"
KEY=$(aws iam create-access-key --user-name "$USER_NAME" \
  --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)

echo
echo "=============== DONE. Copy these into GitHub Secrets ==============="
echo "AWS_ACCESS_KEY_ID           = $(echo "$KEY" | awk '{print $1}')"
echo "AWS_SECRET_ACCESS_KEY       = $(echo "$KEY" | awk '{print $2}')"
echo "AWS_REGION                  = $REGION"
echo "S3_BUCKET                   = $BUCKET"
echo "CLOUDFRONT_DISTRIBUTION_ID  = $DIST"
echo "Website address: https://$(aws cloudfront get-distribution --id "$DIST" --query 'Distribution.DomainName' --output text)"
echo "====================================================================="
echo "The secret key is shown only once. Never share it or put it in code."
