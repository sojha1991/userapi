from datetime import datetime
import uuid
from flask import Flask, request, jsonify
from opa_auth import check_auth
from store import users
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
app = Flask(__name__)

@app.route('/users', methods=['GET'])
@check_auth('read')
def get_userslist_endpoint():
    """
    Get Endpoint to list the users.
    Any authenticated user can access this endpoint.
    """
    logger.info("Inside get_userslist_endpoint function.")

    auth_header = request.headers.get("Authorization", "")
    if auth_header.startswith("Bearer "):
        user_id = auth_header.split(" ", 1)[1]
    else:
        user_id = ""
    role = users.get(user_id, {}).get('role', 'unknown')

    logger.info(f"User ID: {user_id} having role: {role} successfully authenticated to retrieve users list .")
    try:
        users_list = []

        for user in users.values():
            
            if role == 'reader':
                users_list.append({
                    'name': user['name'],
                    'email': user['email']
                })
            if role == 'admin' or user_id == 'superadmin':
                users_list.append({
                    'name': user['name'],
                    'email': user['email'],
                    'id': user['id'],
                    'role': user['role']
                })  
        return jsonify({
            'success': True,
            'data': users_list,
            'count': len(users_list)
        }), 200
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/users', methods=['POST'])
@check_auth('create')
def create_user_endpoint():
    """
    POST endpoint to create a new user
    Input parametere: name and email
    """
    try:
        logger.info("Inside create_user_endpoint function.")
        
        logger.debug("verify Request body: %s", request.get_json())
        request_body = request.get_json()
        if not request_body:
            return jsonify({
                'success': False,
                'error': 'No data provided to create User'
            }), 400
        if 'name' not in request_body or not request_body['name']:
            return jsonify({
                'success': False,
                'error': 'name is required'
            }), 400
        if 'email' not in request_body or not request_body['email']:
            return jsonify({
                'success': False,
                'error': 'email is required'
            }), 400
        # setting the default role to reader if not provided.
        if 'role' not in request_body or not request_body['role']:
            request_body['role'] = 'reader'
    
        # Check if email already exists
        for user in users.values():
            if user['email'] == request_body['email']:
                return jsonify({
                    'success': False,
                    'error': 'User already exists with same email id'
                }), 409
        
        user_id = str(uuid.uuid4())
        
        user = {
            'id': user_id,
            'name': request_body['name'],
            'email': request_body['email'],
            'role': request_body['role']
        }
        
        users[user_id] = user
        
        return jsonify({
            'success': True,
            'data': user,
            'message': 'User created successfully'
        }), 201
        logger.info(f"User Name: {user['name']} created successfully")
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

if __name__ == '__main__':
    app.run(debug=True, host='0.0.0.0', port=5000)
