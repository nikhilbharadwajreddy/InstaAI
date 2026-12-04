# InstaAI - Instagram API Backend

Backend infrastructure for Instagram messaging and management using AWS Lambda, DynamoDB, and API Gateway.

## Architecture

- **AWS Lambda Functions** - Serverless compute for API endpoints
- **Amazon DynamoDB** - NoSQL database for tokens, events, and messages
- **Amazon API Gateway** - REST API endpoints
- **Instagram Graph API** - Instagram messaging and data access

## AWS Resources

### DynamoDB Tables

1. **InstaAITokens** - Stores Instagram access tokens and user metadata
   - Primary Key: `user_id` (String)
   - Attributes: `access_token`, `token_type`, `username`, `created_at`, `updated_at`

2. **InstaAIWebhookEvents** - Stores webhook events from Instagram
   - Primary Key: `event_id` (String)
   - Attributes: `user_id`, `event_data`, `timestamp`, `event_type`

3. **InstaAIMessages** - Optional caching for message history
   - Primary Key: `message_id` (String)
   - Attributes: `conversation_id`, `user_id`, `message`, `created_time`

### Lambda Functions

All functions use Python 3.11 runtime:

1. **InstaAIExchangeToken** - Exchanges Instagram auth code for access token
   - Environment: `INSTAGRAM_CLIENT_SECRET`
   - Endpoint: `POST /exchange-token`

2. **InstaAIStoreToken** - Stores tokens in DynamoDB
   - Environment: `TOKEN_TABLE_NAME=InstaAITokens`
   - Endpoint: `POST /store-token`

3. **InstaAIGetConversations** - Retrieves Instagram conversations
   - Environment: `TOKEN_TABLE_NAME=InstaAITokens`
   - Endpoint: `GET /get-conversations?user_id={user_id}`

4. **InstaAIGetMessages** - Retrieves messages from conversations
   - Environment: `TOKEN_TABLE_NAME=InstaAITokens`, `MESSAGES_TABLE_NAME=InstaAIMessages`
   - Endpoint: `GET /get-messages?user_id={user_id}&conversation_id={conversation_id}`

5. **InstaAISendMessage** - Sends messages via Instagram API
   - Environment: `TOKEN_TABLE_NAME=InstaAITokens`
   - Endpoint: `POST /send-message`

6. **InstaAIGetEvents** - Retrieves webhook events
   - Environment: `EVENTS_TABLE_NAME=InstaAIWebhookEvents`
   - Endpoint: `GET /get-events?user_id={user_id}&last_minutes={minutes}`

7. **InstaAIDeleteUser** - Marks user data as deleted
   - Environment: `TOKEN_TABLE_NAME=InstaAITokens`
   - Endpoint: `POST /delete-user`

8. **InstaAIWebhook** - Handles Instagram webhook verification and events
   - Environment: `VERIFY_TOKEN=InstaAI_Webhook_Verify_2024`, `EVENTS_TABLE_NAME=InstaAIWebhookEvents`
   - Endpoints: `GET /webhook`, `POST /webhook`

### API Gateway

- **API Name**: InstaAIAPI
- **API ID**: mdpc9wjdgc
- **Stage**: prod
- **Base URL**: `https://mdpc9wjdgc.execute-api.us-east-1.amazonaws.com/prod`

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/exchange-token` | Exchange auth code for access token |
| POST | `/store-token` | Store token in DynamoDB |
| GET | `/get-conversations` | Get user conversations |
| GET | `/get-messages` | Get messages for a conversation |
| POST | `/send-message` | Send a message |
| GET | `/get-events` | Get webhook events |
| POST | `/delete-user` | Mark user as deleted |
| GET/POST | `/webhook` | Instagram webhook handler |

## Setup

### Prerequisites

- AWS CLI configured with appropriate credentials
- Python 3.11+
- Instagram App created in Meta App Dashboard
- IAM Role with Lambda execution permissions

### Configuration

1. **Set Environment Variables**:
   ```bash
   export AWS_REGION=us-east-1
   export AWS_ACCOUNT_ID=your-account-id
   export AWS_ACCESS_KEY_ID=your-access-key-id
   export AWS_SECRET_ACCESS_KEY=your-secret-access-key
   export INSTAGRAM_CLIENT_SECRET=your-instagram-client-secret
   ```

2. **Update `deploy/config.sh`**:
   ```bash
   cp deploy/config.sh.example deploy/config.sh
   # Edit deploy/config.sh with your values
   ```

### Deployment

Run the deployment script:

```bash
cd deploy
bash deploy.sh
```

Or deploy individual components:

```bash
# 1. Create DynamoDB tables
cd deploy/scripts
source ../config.sh
bash 1_create_dynamodb_tables.sh

# 2. Deploy Lambda functions
bash 2_deploy_lambdas.sh

# 3. Create API Gateway
bash 4_fix_api_gateway.sh
```

## Instagram App Configuration

### Required Settings

1. **Basic Display**:
   - Client ID: `2388890974807228`
   - Add redirect URI: `https://instagram360.vercel.app/dashboard/instagram/callback`
   - Enable Instagram Graph API

2. **Permissions**:
   - `instagram_graph_user_profile`
   - `instagram_graph_user_media`
   - `instagram_basic`
   - `instagram_manage_messages`

3. **Webhook**:
   - Callback URL: `https://mdpc9wjdgc.execute-api.us-east-1.amazonaws.com/prod/webhook`
   - Verify Token: `InstaAI_Webhook_Verify_2024`
   - Subscribe to: `messages`, `comments`, `mentions`

## Testing

### Using Postman

Import `Instagram API Testing.postman_collection.json` into Postman.

**Environment Variables**:
- `access_token` - Instagram access token
- `user_id` - Instagram user ID
- `conversation_id` - Conversation ID
- `recipient_id` - Recipient user ID

### Example API Calls

**Exchange Token**:
```bash
curl -X POST https://mdpc9wjdgc.execute-api.us-east-1.amazonaws.com/prod/exchange-token \
  -H "Content-Type: application/json" \
  -d '{"code":"AUTHORIZATION_CODE"}'
```

**Get Conversations**:
```bash
curl "https://mdpc9wjdgc.execute-api.us-east-1.amazonaws.com/prod/get-conversations?user_id=USER_ID"
```

**Get Messages**:
```bash
curl "https://mdpc9wjdgc.execute-api.us-east-1.amazonaws.com/prod/get-messages?user_id=USER_ID&conversation_id=CONVERSATION_ID"
```

**Send Message**:
```bash
curl -X POST https://mdpc9wjdgc.execute-api.us-east-1.amazonaws.com/prod/send-message \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": "USER_ID",
    "recipient_id": "RECIPIENT_ID",
    "message": "Hello!"
  }'
```

## Authentication Flow

1. User authorizes Instagram app
2. Instagram redirects with authorization code
3. Exchange code for access token via `/exchange-token`
4. Store token via `/store-token`
5. Use token for subsequent API calls

## Webhook Setup

1. Configure webhook in Instagram App Dashboard
2. Set callback URL: `https://mdpc9wjdgc.execute-api.us-east-1.amazonaws.com/prod/webhook`
3. Set verify token: `InstaAI_Webhook_Verify_2024`
4. Subscribe to desired webhook fields
5. Enable subscriptions via API: `POST /me/subscribed_apps`

## Environment Variables

### Lambda Functions

- `INSTAGRAM_CLIENT_SECRET` - Instagram app secret
- `TOKEN_TABLE_NAME` - DynamoDB table for tokens
- `MESSAGES_TABLE_NAME` - DynamoDB table for messages
- `EVENTS_TABLE_NAME` - DynamoDB table for events
- `VERIFY_TOKEN` - Webhook verification token

## Troubleshooting

### Common Issues

1. **CORS Errors**: API Gateway CORS is configured. Check browser console for specific errors.

2. **Token Not Found**: Ensure token was stored via `/store-token` endpoint.

3. **Invalid Authorization Code**: Codes expire quickly. Use fresh codes.

4. **Webhook Not Receiving Events**: 
   - Verify webhook URL is accessible
   - Check verify token matches
   - Ensure app is in Live mode
   - Verify subscriptions are enabled

### Check Logs

```bash
# Lambda logs
aws logs tail /aws/lambda/InstaAIExchangeToken --follow --region us-east-1

# API Gateway logs
aws apigateway get-deployments --rest-api-id mdpc9wjdgc --region us-east-1
```

## Security Notes

- Never commit AWS credentials or secrets
- Use environment variables for sensitive data
- Rotate access tokens regularly
- Monitor CloudWatch logs for suspicious activity
- Use IAM roles with least privilege

## Support

For issues or questions:
1. Check CloudWatch logs
2. Review API Gateway logs
3. Test endpoints with Postman collection
4. Verify Instagram App configuration

## License

MIT

