import os
import requests
import logging
from functools import wraps
from flask import request, jsonify
from store import users

OPA_URL = os.getenv("OPA_URL", "http://localhost:8181")

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

def check_auth(action):
    def decorator(fn):
        @wraps(fn)
        def wrapper(*args, **kwargs):
            auth = request.headers.get("Authorization", "")
            # check if bearer token is present
            if not auth.startswith("Bearer "):
                return jsonify({"success": False, "error": "Unauthorized"}), 401
            # get role for the user id
            user_id = auth.split(" ", 1)[1]
            role = users.get(user_id, {}).get("role", "")
            # This is for first entry as admin
            if not role  and user_id == "superadmin":
                role = "admin"
            
            try:
                resp = requests.post(
                    f"{OPA_URL}/v1/data/userapi/policy",
                    json={
                        "input": {
                            "user_id": user_id,
                            "role": role,
                            "action": action,
                            "path": request.path,
                            "method": request.method,
                        }
                    },
                )
                if resp.status_code == 200:
                    data = resp.json().get("result", {})
                    allowed = data.get("allow", False)
                    if allowed:
                        logger.info(f"User ID: {user_id} successfully authenticated to {action} user.")
                        return fn(*args, **kwargs)
                else:
                    return jsonify({"success": False, "error": "Access denied"}), 403
            except Exception as e:
                logger.error(f"Error checking auth: {e}")
                pass
            
            return jsonify({"success": False, "error": "Access denied"}), 403
        return wrapper
    return decorator

