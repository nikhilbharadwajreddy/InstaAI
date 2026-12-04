#!/bin/bash

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
DEPLOY_DIR="$( cd "${SCRIPT_DIR}/.." && pwd )"

# Load configuration
if [ -f "${DEPLOY_DIR}/config.sh" ]; then
    source "${DEPLOY_DIR}/config.sh"
else
    echo "Error: config.sh not found in ${DEPLOY_DIR}"
    exit 1
fi

echo "Setting up API Gateway..."

# Check if API already exists
API_ID=$(cat "${DEPLOY_DIR}/api_id.txt" 2>/dev/null || echo "")

if [ -z "$API_ID" ]; then
    echo "Creating new API Gateway..."
    API_ID=$(aws apigateway create-rest-api \
        --name "${PREFIX}API" \
        --description "Instagram API Backend" \
        --region ${AWS_REGION} \
        --query 'id' --output text)
    
    echo "${API_ID}" > "${DEPLOY_DIR}/api_id.txt"
    echo "Created API Gateway: ${API_ID}"
else
    echo "Using existing API Gateway: ${API_ID}"
fi

# Get root resource ID
ROOT_RESOURCE_ID=$(aws apigateway get-resources \
    --rest-api-id ${API_ID} \
    --region ${AWS_REGION} \
    --query 'items[?path==`/`].id' --output text)

echo "Root Resource ID: ${ROOT_RESOURCE_ID}"

# Function to create endpoint
create_endpoint() {
    local PATH_NAME=$1
    local METHOD=$2
    local FUNCTION_NAME=$3
    
    echo "Creating endpoint: ${METHOD} ${PATH_NAME}"
    
    # Remove leading slash
    PATH_PART=$(echo ${PATH_NAME} | sed 's|^/||')
    
    # Check if resource exists
    RESOURCE_ID=$(aws apigateway get-resources \
        --rest-api-id ${API_ID} \
        --region ${AWS_REGION} \
        --query "items[?path=='${PATH_NAME}'].id" --output text 2>/dev/null)
    
    if [ -z "$RESOURCE_ID" ]; then
        echo "  Creating resource: ${PATH_NAME}"
        RESOURCE_ID=$(aws apigateway create-resource \
            --rest-api-id ${API_ID} \
            --parent-id ${ROOT_RESOURCE_ID} \
            --path-part ${PATH_PART} \
            --region ${AWS_REGION} \
            --query 'id' --output text)
        echo "  Resource created: ${RESOURCE_ID}"
    else
        echo "  Resource exists: ${RESOURCE_ID}"
    fi
    
    # Create method if it doesn't exist
    if ! aws apigateway get-method \
        --rest-api-id ${API_ID} \
        --resource-id ${RESOURCE_ID} \
        --http-method ${METHOD} \
        --region ${AWS_REGION} &>/dev/null; then
        
        echo "  Creating ${METHOD} method..."
        aws apigateway put-method \
            --rest-api-id ${API_ID} \
            --resource-id ${RESOURCE_ID} \
            --http-method ${METHOD} \
            --authorization-type NONE \
            --region ${AWS_REGION} &>/dev/null
    fi
    
    # Create/Update OPTIONS method for CORS (always ensure it's configured)
    if [ "${METHOD}" != "OPTIONS" ]; then
        echo "  Ensuring OPTIONS method for CORS..."
        
        # Create or update OPTIONS method
        aws apigateway put-method \
            --rest-api-id ${API_ID} \
            --resource-id ${RESOURCE_ID} \
            --http-method OPTIONS \
            --authorization-type NONE \
            --region ${AWS_REGION} &>/dev/null || true
        
        # Create or update mock integration for OPTIONS
        aws apigateway put-integration \
            --rest-api-id ${API_ID} \
            --resource-id ${RESOURCE_ID} \
            --http-method OPTIONS \
            --type MOCK \
            --request-templates '{"application/json":"{\"statusCode\":200}"}' \
            --region ${AWS_REGION} &>/dev/null || true
        
        # Set method response for OPTIONS
        aws apigateway put-method-response \
            --rest-api-id ${API_ID} \
            --resource-id ${RESOURCE_ID} \
            --http-method OPTIONS \
            --status-code 200 \
            --response-parameters '{"method.response.header.Access-Control-Allow-Origin":true,"method.response.header.Access-Control-Allow-Methods":true,"method.response.header.Access-Control-Allow-Headers":true}' \
            --region ${AWS_REGION} &>/dev/null || true
        
        # Set integration response for OPTIONS
        aws apigateway put-integration-response \
            --rest-api-id ${API_ID} \
            --resource-id ${RESOURCE_ID} \
            --http-method OPTIONS \
            --status-code 200 \
            --response-parameters '{"method.response.header.Access-Control-Allow-Origin":"'\''https://instagram360.vercel.app'\''","method.response.header.Access-Control-Allow-Methods":"'\''GET,POST,OPTIONS'\''","method.response.header.Access-Control-Allow-Headers":"'\''Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token'\''"}' \
            --region ${AWS_REGION} &>/dev/null || true
    fi
    
    # Create Lambda integration
    LAMBDA_ARN="arn:aws:lambda:${AWS_REGION}:${AWS_ACCOUNT_ID}:function:${FUNCTION_NAME}"
    
    echo "  Creating Lambda integration..."
    aws apigateway put-integration \
        --rest-api-id ${API_ID} \
        --resource-id ${RESOURCE_ID} \
        --http-method ${METHOD} \
        --type AWS_PROXY \
        --integration-http-method POST \
        --uri "arn:aws:apigateway:${AWS_REGION}:lambda:path/2015-03-31/functions/${LAMBDA_ARN}/invocations" \
        --region ${AWS_REGION} &>/dev/null || true
    
    # Add permission for API Gateway to invoke Lambda
    STATEMENT_ID="api-invoke-${FUNCTION_NAME}-${METHOD}"
    aws lambda add-permission \
        --function-name ${FUNCTION_NAME} \
        --statement-id "${STATEMENT_ID}" \
        --action lambda:InvokeFunction \
        --principal apigateway.amazonaws.com \
        --source-arn "arn:aws:execute-api:${AWS_REGION}:${AWS_ACCOUNT_ID}:${API_ID}/*/${METHOD}${PATH_NAME}" \
        --region ${AWS_REGION} &>/dev/null || true
    
    echo "  ✓ Endpoint configured"
}

# Create all endpoints
create_endpoint "/exchange-token" "POST" ${EXCHANGE_TOKEN_FUNCTION}
create_endpoint "/store-token" "POST" ${STORE_TOKEN_FUNCTION}
create_endpoint "/get-conversations" "GET" ${GET_CONVERSATIONS_FUNCTION}
create_endpoint "/get-messages" "GET" ${GET_MESSAGES_FUNCTION}
create_endpoint "/send-message" "POST" ${SEND_MESSAGE_FUNCTION}
create_endpoint "/get-events" "GET" ${GET_EVENTS_FUNCTION}
create_endpoint "/delete-user" "POST" ${DELETE_USER_FUNCTION}
create_endpoint "/webhook" "GET" ${WEBHOOK_FUNCTION}
create_endpoint "/webhook" "POST" ${WEBHOOK_FUNCTION}

# Deploy API
echo "Deploying API Gateway..."
DEPLOYMENT_ID=$(aws apigateway create-deployment \
    --rest-api-id ${API_ID} \
    --stage-name ${API_STAGE} \
    --region ${AWS_REGION} \
    --query 'id' --output text)

echo "✓ API Gateway deployed successfully!"
echo "Deployment ID: ${DEPLOYMENT_ID}"

