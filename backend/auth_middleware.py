# auth_middleware.py
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
import jwt
from pydantic import ValidationError
from typing import Optional
import logging
from database import supabase
import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Get JWT secret from environment
JWT_SECRET = os.getenv("JWT_SECRET")
if not JWT_SECRET:
    logger.warning("JWT_SECRET not set in environment")
    JWT_SECRET = "your-default-secret-key-for-development"  # Only for development

# Set up security
security = HTTPBearer()

async def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(security)):
    """
    Dependency to get the current authenticated user from the JWT token
    """
    try:
        # Extract token
        token = credentials.credentials
        
        try:
            # For Supabase JWT token verification
            # First try to use Supabase to verify the token
            user_response = supabase.auth.get_user(token)
            user_id = user_response.user.id
            
            # If successful, get user details from the users table
            user_details = supabase.table('profiles').select('*').eq('user_id', user_id).execute()
            
            if not user_details.data:
                # Create basic user record if it doesn't exist
                user_role = "Student"  # Default role
                return {"id": user_id, "role": user_role}
            
            # Return user details
            user_data = user_details.data[0]
            user_data["id"] = user_id  # Ensure ID is included
            return user_data
            
        except Exception as supabase_error:
            # If Supabase token verification fails, fall back to manual JWT verification
            logger.warning(f"Supabase token verification failed: {str(supabase_error)}")
            
            # Manual JWT verification
            payload = jwt.decode(token, JWT_SECRET, algorithms=["HS256"])
            user_id = payload.get("sub")
            if not user_id:
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid authentication credentials",
                )
            
            # For local JWT tokens, extract role from token
            user_role = payload.get("role", "Student")
            return {"id": user_id, "role": user_role}
            
    except (jwt.PyJWTError, ValidationError) as e:
        logger.error(f"Authentication error: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication credentials",
        )
    except Exception as e:
        logger.error(f"Unexpected authentication error: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Authentication system error",
        )
def get_current_user_role(user: dict = Depends(get_current_user)):
    """Extract user role from authenticated user"""
    return user.get("role", "student")

def verify_admin_or_staff(role: str = Depends(get_current_user_role)):
    """Verify user has admin/staff privileges"""
    if role not in ["staff"]:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Insufficient permissions"
        )
    return role