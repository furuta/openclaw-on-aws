#!/bin/bash
set -e

#############################################
# OpenClaw AWS Deployment Script
#############################################

STACK_NAME="openclaw-stack"
REGION="us-east-1"
KEY_PAIR_NAME="${1:-}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== OpenClaw AWS Deployment ===${NC}"
echo ""

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI is not installed.${NC}"
    echo "Please install AWS CLI: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html"
    exit 1
fi

# Check if AWS credentials are configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}Error: AWS credentials not configured.${NC}"
    echo "Run 'aws configure' to set up your credentials."
    exit 1
fi

# Check if KeyPairName is provided
if [ -z "$KEY_PAIR_NAME" ]; then
    echo -e "${YELLOW}Usage: ./deploy.sh <KeyPairName>${NC}"
    echo ""
    echo "Available key pairs in ${REGION}:"
    aws ec2 describe-key-pairs --region $REGION --query 'KeyPairs[*].KeyName' --output table
    echo ""
    echo "If you don't have a key pair, create one with:"
    echo "  aws ec2 create-key-pair --key-name openclaw-key --region $REGION --query 'KeyMaterial' --output text > ~/.ssh/openclaw-key.pem"
    echo "  chmod 400 ~/.ssh/openclaw-key.pem"
    exit 1
fi

# Verify the key pair exists
if ! aws ec2 describe-key-pairs --key-names "$KEY_PAIR_NAME" --region $REGION &> /dev/null; then
    echo -e "${RED}Error: Key pair '$KEY_PAIR_NAME' not found in region $REGION${NC}"
    echo ""
    echo "Available key pairs:"
    aws ec2 describe-key-pairs --region $REGION --query 'KeyPairs[*].KeyName' --output table
    exit 1
fi

echo "Stack Name:  $STACK_NAME"
echo "Region:      $REGION"
echo "Key Pair:    $KEY_PAIR_NAME"
echo ""

# Deploy CloudFormation stack
echo -e "${YELLOW}Deploying CloudFormation stack...${NC}"
echo "This may take 5-10 minutes..."
echo ""

aws cloudformation deploy \
    --template-file cloudformation/openclaw-stack.yaml \
    --stack-name $STACK_NAME \
    --region $REGION \
    --parameter-overrides KeyPairName=$KEY_PAIR_NAME \
    --capabilities CAPABILITY_NAMED_IAM \
    --no-fail-on-empty-changeset

# Wait for stack to complete
echo ""
echo -e "${YELLOW}Waiting for stack creation to complete...${NC}"
aws cloudformation wait stack-create-complete --stack-name $STACK_NAME --region $REGION 2>/dev/null || true

# Get outputs
echo ""
echo -e "${YELLOW}Getting stack outputs...${NC}"

INSTANCE_ID=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`InstanceId`].OutputValue' \
    --output text)

PUBLIC_IP=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`PublicIP`].OutputValue' \
    --output text)

echo ""
echo -e "${GREEN}=== Deployment Complete ===${NC}"
echo ""
echo "Instance ID: $INSTANCE_ID"
echo "Public IP:   $PUBLIC_IP"
echo ""
echo -e "${GREEN}Connect with SSH:${NC}"
echo "  ssh -i ~/.ssh/${KEY_PAIR_NAME}.pem ec2-user@$PUBLIC_IP"
echo ""
echo -e "${GREEN}Or with SSM Session Manager:${NC}"
echo "  aws ssm start-session --target $INSTANCE_ID --region $REGION"
echo ""
echo -e "${YELLOW}Note: Wait 2-3 minutes for OpenClaw installation to complete.${NC}"
echo "Then run:"
echo "  openclaw chat"
echo ""
echo -e "${YELLOW}Check installation logs:${NC}"
echo "  sudo cat /var/log/user-data.log"
echo ""
echo -e "${YELLOW}Check gateway status:${NC}"
echo "  sudo systemctl status openclaw-gateway"
