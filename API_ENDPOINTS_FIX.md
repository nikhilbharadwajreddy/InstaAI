# Instagram API Endpoints Fix

## Overview

Based on the [Instagram API with Instagram Login documentation](https://developers.facebook.com/docs/instagram-platform/instagram-api-with-instagram-login), all API endpoints have been updated to use the correct Instagram Graph API endpoints.

## Key Changes

### What We're Using: Instagram API with Instagram Login

- ✅ **No Facebook Page Required** - Uses Instagram Business Account directly
- ✅ **Uses `graph.instagram.com` endpoints** (not `graph.facebook.com`)
- ✅ **Uses Instagram Business Account ID** (the `user_id` from token exchange)
- ✅ **Requires scope**: `instagram_business_manage_messages`

### Updated Endpoints

#### 1. Get Conversations
- **Endpoint**: `GET https://graph.instagram.com/v22.0/{user_id}/conversations`
- **File**: `lambdas/get_conversations.py`
- **Parameters**:
  - `fields`: `id,participants{id,username,profile_pic_url},updated_time`
  - `access_token`: Instagram access token

#### 2. Get Messages
- **Endpoint**: `GET https://graph.instagram.com/v22.0/{conversation_id}/messages`
- **File**: `lambdas/get_messages.py`
- **Parameters**:
  - `fields`: `id,created_time,from,to,message,attachments`
  - `access_token`: Instagram access token

#### 3. Send Message
- **Endpoint**: `POST https://graph.instagram.com/v22.0/{user_id}/messages`
- **File**: `lambdas/send_message.py`
- **Body**: 
  ```json
  {
    "recipient": {"id": "recipient_id"},
    "message": {"text": "message text"}
  }
  ```
- **Parameters**: `access_token` as query parameter

#### 4. OAuth Token Exchange
- **Short-lived token**: `POST https://api.instagram.com/oauth/access_token`
- **Long-lived token**: `GET https://graph.instagram.com/access_token`
- **File**: `lambdas/exchange_token.py`

## What Was Wrong Before

1. ❌ Used `graph.facebook.com` endpoints (requires Facebook Page)
2. ❌ Tried to get Page ID (not needed for Instagram API with Instagram Login)
3. ❌ Used incorrect endpoint structure

## What's Correct Now

1. ✅ Uses `graph.instagram.com` endpoints
2. ✅ Uses Instagram Business Account ID directly (no Page ID needed)
3. ✅ Follows Instagram API with Instagram Login specification

## Required App Configuration

### Scopes Required

When requesting authorization, include these scopes:

```
instagram_business_basic
instagram_business_manage_messages
```

**Note**: The old scope values (`business_basic`, `business_manage_messages`) will be deprecated on **January 27, 2025**. Use the new scope values above.

### Authorization URL

```
https://www.instagram.com/oauth/authorize?
  client_id=2388890974807228
  &redirect_uri=https://instagram360.vercel.app/dashboard/instagram/callback
  &scope=instagram_business_basic,instagram_business_manage_messages
  &response_type=code
```

## Testing

After deployment, test the endpoints:

1. **Get Conversations**:
   ```bash
   curl "https://YOUR_API_GATEWAY/prod/get-conversations?user_id=INSTAGRAM_BUSINESS_ACCOUNT_ID"
   ```

2. **Get Messages**:
   ```bash
   curl "https://YOUR_API_GATEWAY/prod/get-messages?user_id=INSTAGRAM_BUSINESS_ACCOUNT_ID&conversation_id=CONVERSATION_ID"
   ```

3. **Send Message**:
   ```bash
   curl -X POST https://YOUR_API_GATEWAY/prod/send-message \
     -H "Content-Type: application/json" \
     -d '{
       "user_id": "INSTAGRAM_BUSINESS_ACCOUNT_ID",
       "recipient_id": "RECIPIENT_ID",
       "message": "Hello!"
     }'
   ```

## References

- [Instagram API with Instagram Login](https://developers.facebook.com/docs/instagram-platform/instagram-api-with-instagram-login)
- [Instagram Graph API Documentation](https://developers.facebook.com/docs/instagram-api)

