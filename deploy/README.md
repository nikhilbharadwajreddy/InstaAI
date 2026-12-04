# InstaAI Backend Deployment

Complete deployment guide for AWS backend resources.

## Quick Start

### 1. Setup Environment

```bash
# Copy .env.example to .env
cp .env.example ../.env

# Edit .env with your values
nano ../.env
```

### 2. Setup Configuration

```bash
# Copy config template
cp config.sh.example config.sh

# Edit config.sh (or it will auto-load from .env)
nano config.sh
```

### 3. Deploy Everything

```bash
# Run full deployment
bash deploy.sh
```

## Manual Deployment Steps

### Step 1: Create DynamoDB Tables

```bash
cd scripts
source ../config.sh
bash 1_create_dynamodb_tables.sh
```

Creates:
- `InstaAITokens` - Stores access tokens
- `InstaAIWebhookEvents` - Stores webhook events
- `InstaAIMessages` - Stores message cache

### Step 2: Deploy Lambda Functions

```bash
bash 2_deploy_lambdas.sh
```

Deploys 8 Lambda functions:
- InstaAIExchangeToken
- InstaAIStoreToken
- InstaAIGetConversations
- InstaAIGetMessages
- InstaAISendMessage
- InstaAIGetEvents
- InstaAIDeleteUser
- InstaAIWebhook

### Step 3: Setup API Gateway

```bash
bash 3_setup_api_gateway.sh
```

Creates:
- REST API
- All endpoints with CORS
- Lambda integrations
- API deployment

## Environment Variables

All configuration is in `.env` file:

```bash
# AWS
AWS_REGION=us-east-1
AWS_ACCOUNT_ID=your-account-id
AWS_ACCESS_KEY_ID=your-access-key-id
AWS_SECRET_ACCESS_KEY=your-secret-access-key

# Instagram
INSTAGRAM_CLIENT_SECRET=your-secret
INSTAGRAM_REDIRECT_URI=https://instagram360.vercel.app/dashboard/instagram/callback

# IAM Role
IAM_ROLE_ARN=arn:aws:iam::account-id:role/role-name
```

## Verification

After deployment, verify resources:

```bash
# Check DynamoDB tables
aws dynamodb list-tables --region us-east-1

# Check Lambda functions
aws lambda list-functions --region us-east-1 --query "Functions[?starts_with(FunctionName, 'InstaAI')].FunctionName"

# Check API Gateway
aws apigateway get-rest-apis --region us-east-1 --query "items[?name=='InstaAIAPI']"
```

## API Endpoints

After deployment, get your API URL:

```bash
cat api_id.txt
# API URL: https://{API_ID}.execute-api.us-east-1.amazonaws.com/prod
```

## Troubleshooting

### Lambda Deployment Fails
- Check IAM role exists and has correct permissions
- Verify AWS credentials are configured
- Check CloudWatch logs

### API Gateway Errors
- Ensure Lambda functions are deployed first
- Check Lambda permissions for API Gateway
- Verify CORS configuration

### DynamoDB Table Creation Fails
- Check if tables already exist
- Verify AWS credentials have DynamoDB permissions
- Check table name conflicts

## Cleanup

To remove all resources:

```bash
# Delete API Gateway
API_ID=$(cat api_id.txt)
aws apigateway delete-rest-api --rest-api-id ${API_ID} --region us-east-1

# Delete Lambda functions
aws lambda list-functions --query "Functions[?starts_with(FunctionName, 'InstaAI')].FunctionName" --output text | xargs -I {} aws lambda delete-function --function-name {} --region us-east-1

# Delete DynamoDB tables
aws dynamodb delete-table --table-name InstaAITokens --region us-east-1
aws dynamodb delete-table --table-name InstaAIWebhookEvents --region us-east-1
aws dynamodb delete-table --table-name InstaAIMessages --region us-east-1
```
