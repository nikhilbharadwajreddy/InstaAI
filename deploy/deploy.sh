#!/bin/bash

# InstaAI Backend Deployment Script
# This script deploys all AWS resources for the Instagram API backend

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Load configuration
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "${SCRIPT_DIR}"

if [ ! -f "config.sh" ]; then
    echo -e "${RED}Error: config.sh not found${NC}"
    echo "Please copy config.sh.example to config.sh and update with your values"
    exit 1
fi

source config.sh

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}InstaAI Backend Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Verify AWS credentials
echo -e "${YELLOW}Verifying AWS credentials...${NC}"
if ! aws sts get-caller-identity &>/dev/null; then
    echo -e "${RED}Error: AWS credentials not configured${NC}"
    exit 1
fi
echo -e "${GREEN}✓ AWS credentials verified${NC}"
echo ""

# Step 1: Create DynamoDB Tables
echo -e "${YELLOW}Step 1: Creating DynamoDB Tables...${NC}"
bash scripts/1_create_dynamodb_tables.sh
echo ""

# Step 2: Deploy Lambda Functions
echo -e "${YELLOW}Step 2: Deploying Lambda Functions...${NC}"
bash scripts/2_deploy_lambdas.sh
echo ""

# Step 3: Create/Update API Gateway
echo -e "${YELLOW}Step 3: Setting up API Gateway...${NC}"
bash scripts/3_setup_api_gateway.sh
echo ""

# Step 4: Get API Gateway URL
echo -e "${YELLOW}Step 4: Getting API Gateway URL...${NC}"
API_ID=$(cat api_id.txt 2>/dev/null || echo "")
if [ -z "$API_ID" ]; then
    echo -e "${RED}Warning: API ID not found${NC}"
else
    API_URL="https://${API_ID}.execute-api.${AWS_REGION}.amazonaws.com/${API_STAGE}"
    echo -e "${GREEN}✓ API Gateway URL: ${API_URL}${NC}"
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Deployment Complete!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "API Endpoints:"
    echo "  POST   ${API_URL}/exchange-token"
    echo "  POST   ${API_URL}/store-token"
    echo "  GET    ${API_URL}/get-conversations?user_id={user_id}"
    echo "  GET    ${API_URL}/get-messages?user_id={user_id}&conversation_id={id}"
    echo "  POST   ${API_URL}/send-message"
    echo "  GET    ${API_URL}/get-events?user_id={user_id}&last_minutes=30"
    echo "  POST   ${API_URL}/delete-user"
    echo "  GET    ${API_URL}/webhook"
    echo "  POST   ${API_URL}/webhook"
    echo ""
fi

