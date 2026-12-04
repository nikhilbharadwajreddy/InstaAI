import json
import os
import boto3
import requests
from botocore.exceptions import ClientError

# Initialize DynamoDB client and table
dynamodb = boto3.resource('dynamodb')
TOKEN_TABLE_NAME = os.environ.get('TOKEN_TABLE_NAME', 'InstaAI-Tokens')
token_table = dynamodb.Table(TOKEN_TABLE_NAME)

def lambda_handler(event, context):
    try:
        # Handle CORS preflight (OPTIONS request)
        http_method = event.get("httpMethod") or event.get("requestContext", {}).get("httpMethod", "")
        if http_method == "OPTIONS":
            return {
                "statusCode": 200,
                "headers": {
                    "Access-Control-Allow-Origin": "https://instagram360.vercel.app",
                    "Access-Control-Allow-Methods": "GET, OPTIONS",
                    "Access-Control-Allow-Headers": "Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token",
                    "Access-Control-Max-Age": "86400"
                },
                "body": ""
            }
        
        print("Received Event:", json.dumps(event))
        
        # Parse query parameters from the event
        query_params = event.get('queryStringParameters') or {}
        user_id = query_params.get('user_id')
        
        if not user_id:
            return {
                'statusCode': 400,
                'headers': {
                    "Content-Type": "application/json",
                    "Access-Control-Allow-Origin": "https://instagram360.vercel.app",
                    "Access-Control-Allow-Methods": "GET, OPTIONS"
                },
                'body': json.dumps({'error': 'Missing user_id parameter'})
            }
        
        # Ensure user_id is a string (DynamoDB key)
        user_id = str(user_id)
        
        # Retrieve the stored access token from DynamoDB
        try:
            response = token_table.get_item(Key={'user_id': user_id})
            item = response.get('Item')
            
            if not item:
                return {
                    'statusCode': 404,
                    'headers': {
                        "Content-Type": "application/json",
                        "Access-Control-Allow-Origin": "https://instagram360.vercel.app"
                    },
                    'body': json.dumps({'error': 'User token not found'})
                }
                
            access_token = item.get('access_token')
            if not access_token:
                return {
                    'statusCode': 401,
                    'headers': {
                        "Content-Type": "application/json",
                        "Access-Control-Allow-Origin": "https://instagram360.vercel.app"
                    },
                    'body': json.dumps({'error': 'Access token not found'})
                }
        except ClientError as e:
            print(f"Error retrieving token: {e}")
            return {
                'statusCode': 500,
                'headers': {
                    "Content-Type": "application/json",
                    "Access-Control-Allow-Origin": "https://instagram360.vercel.app"
                },
                'body': json.dumps({'error': str(e)})
            }
        
        # Instagram API with Instagram Login uses graph.instagram.com endpoints
        # No Facebook Page required - use Instagram Business Account ID directly
        # Reference: https://developers.facebook.com/docs/instagram-platform/instagram-api-with-instagram-login
        
        # Get conversations using Instagram Graph API
        # The user_id is the Instagram Business Account ID
        api_url = f"https://graph.instagram.com/v22.0/{user_id}/conversations"
        params = {
            'fields': 'id,participants{id,username,profile_pic_url},updated_time',
            'access_token': access_token
        }
        
        # Call the Instagram Graph API
        api_response = requests.get(api_url, params=params)
        result = api_response.json()
        print("Instagram API Response (truncated):", json.dumps(result)[:500])
        
        if api_response.status_code == 200:
            return {
                'statusCode': 200,
                'headers': {
                    "Content-Type": "application/json",
                    "Access-Control-Allow-Origin": "https://instagram360.vercel.app",
                    "Access-Control-Allow-Methods": "GET, OPTIONS"
                },
                'body': json.dumps(result)
            }
        else:
            error_details = result.get('error', {})
            return {
                'statusCode': api_response.status_code,
                'headers': {
                    "Content-Type": "application/json",
                    "Access-Control-Allow-Origin": "https://instagram360.vercel.app"
                },
                'body': json.dumps({
                    'error': error_details.get('message', 'Unknown error'),
                    'error_code': error_details.get('code', 'unknown'),
                    'error_subcode': error_details.get('error_subcode', 'unknown')
                })
            }
            
    except Exception as e:
        print(f"Lambda Error: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                "Content-Type": "application/json",
                "Access-Control-Allow-Origin": "https://instagram360.vercel.app"
            },
            'body': json.dumps({'error': str(e)})
        }
