# This code was taken from an example on the internet and adapted to the dynamo table configuration.
import boto3, os

def lambda_handler(event, context):
    table_name = os.environ['TABLE']
    dynamodb = boto3.resource('dynamodb')
    table = dynamodb.Table(table_name)

response = table.scan()
items = response.get('Items', [])

for item in items:
    table.delete_item(Key={'id': item['id']})

return {
    'statusCode': 200,
    'body': {
        'status': 'maintenance-complete',
        'items_deleted': len(items)
    }
}